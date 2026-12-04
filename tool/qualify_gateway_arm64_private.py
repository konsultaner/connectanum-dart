#!/usr/bin/env python3
"""PRIVATE hardware investigation. Never port this driver/workflow to the PR.

Run the unchanged numeric gateway gates for paired original/current programs
under one current harness. Only the private budget's CPU identity is replaced.
This does not constitute a pass of a canonical workflow or an automatic CPU
registration. Completed per-shard pairs retain all original counts/deadlines.
"""
import argparse
import datetime
import hashlib
from importlib.metadata import version
import json
import os
from pathlib import Path
import platform
import signal
import shutil
import subprocess
import sys
import time
from urllib.parse import unquote, urljoin, urlparse

ROOT = Path(__file__).resolve().parents[1]
REFERENCE_PROGRAM = 'de06a4d1ba8de2d058873a7b87fd408c5e8595b2'
REFERENCE_HARNESS = '6f02182fc08be7eefb489f4c2b7ac644789d1288'
CURRENT_PROGRAM = '7e94194100887ce9984c7a945f7bb771e0ddb234'
TARGET_CPU = 'a5b37f4c56129e12aa4cdd3185be47b1d04f6488210487086d874b3d3a76d5d9'
NATIVE = {
    'reference': ('cc624f4a201608a0d822e9e084a5cfde1a1a631e83e1258c506316fe0d74819a',
                  '0cb8ef90485ccae06b2981d023ea44d46c6309ba46a1186dffab581169f9f0c3'),
    'current': ('5557e814dc3359d8b649f010c3d5cf99a336b6762aa0e8e5f0efc735babd779c',
                '5371dede4aa23ae3a6962d9319f777b35ba10aabaa0c540afe54e9a82e6f3541'),
}


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def git(root, *args):
    return subprocess.check_output(['git', *args], cwd=root)



def prepare_native_artifact(root, directory, phase):
    """Reuse a fixed historical artifact without rewriting its provenance.

    Canonical same-run reuse requires HEAD identity too. These private paired
    workspaces intentionally overlay ONLY measurement/test setup. Compare every
    other canonical identity field exactly, bind both literal artifact commits,
    and prove the complete native tree equals its actual program-source commit.
    """
    import importlib.util
    root = root.resolve()
    directory = directory.resolve()
    program = {'reference': REFERENCE_PROGRAM, 'current': CURRENT_PROGRAM}[phase]
    recorded_commit = {'reference': REFERENCE_PROGRAM,
                       'current': '34baced304ff7848230fc53c219a03f08828e4df'}[phase]
    spec = importlib.util.spec_from_file_location('private_native_identity', root / 'tool/ci_native_artifact.py')
    identity = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(identity)
    manifest_path = directory / 'manifest.json'
    manifest_bytes = manifest_path.read_bytes()
    manifest = json.loads(manifest_bytes)
    expected = {**identity.identity(), 'librarySha256': sha(directory / 'libct_ffi.so'),
                'cargoLockSha256': sha(directory / 'Cargo.lock')}
    assert manifest == dict(expected, commit=recorded_commit), 'Native artifact identity differs beyond the fixed recorded commit'
    assert (manifest['librarySha256'], manifest['cargoLockSha256']) == NATIVE[phase]
    assert not git(root, 'diff', '--name-only', program, 'HEAD', '--', 'native/transport').strip()
    lock = root / 'native/transport/Cargo.lock'
    if lock.exists():
        assert sha(lock) == manifest['cargoLockSha256'], 'Existing native lock differs'
    else:
        shutil.copy2(directory / 'Cargo.lock', lock)
    destination = root / 'native/transport/target/ffi-test/release/libct_ffi.so'
    destination.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(directory / 'libct_ffi.so', destination)
    assert sha(destination) == manifest['librarySha256']
    assert manifest_path.read_bytes() == manifest_bytes, 'Historical manifest must remain unchanged'
    print(json.dumps(dict(privateNativePreparation=True, phase=phase,
                          recordedArtifactCommit=recorded_commit, programCommit=program,
                          workspaceCommit=expected['commit'], librarySha256=sha(destination),
                          cargoLockSha256=sha(lock), manifestSha256=sha(manifest_path),
                          allOtherCanonicalIdentityFieldsEqual=True)), flush=True)
    return destination.resolve()

def snapshot(root):
    assert not git(root, 'status', '--porcelain').strip(), root
    files = git(root, 'ls-files', '-z').decode().split('\0')
    hashes = {name: sha(root / name) for name in files if name}
    for name in ['pubspec.lock', '.dart_tool/package_config.json', 'native/transport/Cargo.lock']:
        if (root / name).is_file():
            hashes[name] = sha(root / name)
    return {'head': git(root, 'rev-parse', 'HEAD').decode().strip(), 'hashes': hashes}


def phase_outcome(summary, exit_code):
    """Preserve complete failed gates as failed; continue collecting other pairs."""
    rows = [*summary['results'], *summary['overload']]
    assert rows and len(summary['profiles']) == 2 and len(summary['results']) == 4
    for row in rows:
        assert row['checks'] and all(type(value) is bool for value in row['checks'].values())
        assert type(row['passed']) is bool and row['passed'] == all(row['checks'].values())
    passed = all(row['passed'] for row in rows)
    assert exit_code == (0 if passed else 1), ('unexpected process/gate outcome', exit_code)
    return passed


def run_phase(program_root, library, output, budget, shard):
    # Keep every runner/peer/source-identity global on the current harness.
    # Clone only the unchanged compiler function's globals to choose the worker
    # workspace; replacing the module ROOT would also switch to OLD Python peers.
    code = ('import sys,types,json;from pathlib import Path;sys.path.insert(0,sys.argv[1]);'
            'import run_mqtt_gateway_benchmark as g;f=g.compile_worker;'
            'print("PRIVATE_HARNESS "+json.dumps(dict(runner=str(Path(g.__file__).resolve()),'
            'root=str(g.ROOT),reference=str(Path(g.reference.__file__).resolve()),'
            'programRoot=str(Path(sys.argv[2]).resolve()))),flush=True);'
            'g.compile_worker=types.FunctionType(f.__code__,dict(f.__globals__,ROOT=Path(sys.argv[2])),'
            'f.__name__,f.__defaults__,f.__closure__);'
            'result=g.main(sys.argv[3:]);'
            'print("PRIVATE_PHASE_RETURN "+json.dumps(dict(exitCode=result)),flush=True);'
            'sys.exit(result)')
    command = [sys.executable, '-c', code, str(ROOT / 'tool'), str(program_root),
               '--matrix', 'release', '--shard', f'{shard}/16', '--output', str(output),
               '--budget', str(budget), '--paho-python', sys.executable,
               '--mosquitto', shutil.which('mosquitto')]
    environment = {**os.environ, 'CONNECTANUM_NATIVE_LIB': str(library),
                   'CONNECTANUM_SKIP_NATIVE_BUILD': '1'}
    assert not environment.get('DART_VM_OPTIONS')
    log = output.parent / (output.name + '.log')
    started = time.monotonic()
    with log.open('w') as stream:
        child = subprocess.Popen(command, cwd=program_root, env=environment,
                                 stdout=stream, stderr=subprocess.STDOUT,
                                 start_new_session=True)
        try:
            result = child.wait(timeout=90 * 60)  # Original gateway job budget.
        except subprocess.TimeoutExpired:
            os.killpg(child.pid, signal.SIGINT)
            try:
                child.wait(timeout=10)
            except subprocess.TimeoutExpired:
                os.killpg(child.pid, signal.SIGKILL)
                child.wait()
            raise RuntimeError('Original 90-minute phase budget exceeded')
    observed = [json.loads(line.removeprefix('PRIVATE_HARNESS '))
                for line in log.read_text().splitlines() if line.startswith('PRIVATE_HARNESS ')]
    assert observed == [dict(runner=str(ROOT / 'tool/run_mqtt_gateway_benchmark.py'),
                             root=str(ROOT), reference=str(ROOT / 'tool/run_mqtt_benchmark_gate.py'),
                             programRoot=str(program_root))]
    terminal = [json.loads(line.removeprefix('PRIVATE_PHASE_RETURN '))
                for line in log.read_text().splitlines() if line.startswith('PRIVATE_PHASE_RETURN ')]
    assert terminal == [dict(exitCode=result)]
    summary = json.loads((output / 'summary.json').read_text())
    import run_mqtt_gateway_benchmark as gate
    assert summary['profiles'] == gate.shard_profiles(gate.profiles('release'), f'{shard}/16')
    assert summary['overload_profiles'] == gate.shard_profiles(gate.overload_profiles(), f'{shard}/16')
    assert not summary['diagnostic_only'] and not summary['source_dirty']
    assert summary['retention_protocol'] == 'bounded_nursery_v1'
    assert summary['cpu_signature_sha256'] == TARGET_CPU
    assert summary['workload'] == dict(matrix='release', shard=f'{shard}/16', runs=5,
                                      messages=5000, warmup=200, warmup_seconds=1,
                                      drain_seconds=.5, load_timeout_seconds=300,
                                      overload_runs=3, overload_messages=2048,
                                      overload_stall_ms=20000)
    assert len(summary['profiles']) == 2 and len(summary['results']) == 4
    passed = phase_outcome(summary, result)
    assert summary['source_commit'] == git(ROOT, 'rev-parse', 'HEAD').decode().strip()
    return {'harnessSourceCommit': summary['source_commit'],
            'observedHarness': {key: value for key, value in observed[0].items() if key != 'programRoot'},
            'programSourceCommit': git(program_root, 'rev-parse', 'HEAD').decode().strip(),
            'elapsedSeconds': time.monotonic() - started,
            'nativeSha256': sha(library), 'profiles': summary['profiles'],
            'summarySha256': sha(output / 'summary.json'), 'logSha256': sha(log),
            'allFiles': {str(p.relative_to(output)): sha(p) for p in sorted(output.rglob('*'))
                         if p.is_file()}, 'exitCode': result, 'allOriginalNumericalChecksPassed': passed,
            'failedChecks': [dict(profile=row['profile'], direction=row['direction'],
                                  checks=[name for name, value in row['checks'].items() if not value])
                             for row in [*summary['results'], *summary['overload']]
                             if not row['passed']]}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--reference', type=Path, required=True)
    parser.add_argument('--reference-native', type=Path, required=True)
    parser.add_argument('--current-native', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--shards', default=','.join(map(str, range(16))))
    args = parser.parse_args()
    shards = [int(n) for n in args.shards.split(',')]
    assert shards and len(set(shards)) == len(shards) and all(0 <= n < 16 for n in shards)
    output = args.output.resolve()
    assert not output.exists()
    output.mkdir(parents=True)
    import run_mqtt_gateway_benchmark as gate
    cpuinfo = Path('/proc/cpuinfo').read_text()
    (output / 'cpuinfo.txt').write_text(cpuinfo)
    hardware = {'cpuSignature': gate.cpu_signature_sha256(cpuinfo),
                'architecture': platform.machine(), 'logicalCpus': os.cpu_count()}
    (output / 'hardware.json').write_text(json.dumps(hardware, indent=2) + '\n')
    receipt = {'canonicalWorkflow': False, 'privateHardwareInvestigation': True,
               'referenceProgram': REFERENCE_PROGRAM, 'currentProgram': CURRENT_PROGRAM,
               'targetCpu': TARGET_CPU, 'hardware': hardware, 'requestedShards': shards,
               'completeConfiguredSubset': False, 'hardwareFullyQualified': False,
               'pairs': [], 'startedAtUtc': datetime.datetime.now(datetime.timezone.utc).isoformat()}
    receipt_path = output / 'qualification.json'
    def save():
        receipt_path.write_text(json.dumps(receipt, indent=2) + '\n')
    save()
    if hardware != dict(cpuSignature=TARGET_CPU, architecture='aarch64', logicalCpus=4):
        receipt['hardwareUnavailable'] = True
        save()
        print('Requested V3 identity not present. No workload executed or qualification inferred.', flush=True)
        return 78
    reference = args.reference.resolve()
    roots = {'reference': reference, 'current': ROOT}
    libraries = {'reference': args.reference_native.resolve(), 'current': args.current_native.resolve()}
    assert git(reference, 'rev-parse', 'HEAD').decode().strip() == REFERENCE_HARNESS
    changes = git(reference, 'diff', '--name-only', REFERENCE_PROGRAM, 'HEAD').decode().splitlines()
    assert changes and all(n.startswith('packages/connectanum_bench/') for n in changes)
    private_changes = git(ROOT, 'diff', '--name-only', CURRENT_PROGRAM, 'HEAD').decode().splitlines()
    assert set(private_changes) <= {
        '.github/workflows/mqtt-gateway-benchmarks.yml', 'tool/qualify_gateway_arm64_private.py',
        'docs/private-v3-environment-qualification.md',
        'packages/connectanum_router/test/fixtures/owned_send_failure.c',
        'packages/connectanum_router/test/native/owned_send_failure_test.dart'}
    assert version('paho-mqtt') == '2.1.0' and version('coverage') == '7.16.2'
    receipt['pythonInterpreter'] = sys.executable
    receipt['peerVersions'] = {'paho-mqtt': version('paho-mqtt'), 'coverage': version('coverage')}
    receipt['harnessHashes'] = {name: sha(ROOT / 'tool' / name) for name in [
        'run_mqtt_gateway_benchmark.py', 'run_mqtt_benchmark_gate.py',
        'mqtt_gateway_reference_server.py', 'mqtt_gateway_paho_peer.py']}
    for root in roots.values():
        config_path = root / '.dart_tool/package_config.json'
        packages = {p['name']: p for p in json.loads(config_path.read_text())['packages']}
        for name in ['connectanum_bench', 'connectanum_router', 'connectanum_client', 'connectanum_core']:
            uri = urljoin(config_path.as_uri(), packages[name]['rootUri'])
            actual = Path(unquote(urlparse(uri).path)).resolve()
            assert actual == (root / 'packages' / name).resolve(), (root, name, actual)
    # Harness source is the same in both workspaces; only the original reference
    # dependency manifest differs, to retain its actual server package versions.
    for name in git(ROOT, 'ls-files', 'packages/connectanum_bench').decode().splitlines():
        if name != 'packages/connectanum_bench/pubspec.yaml':
            assert (ROOT / name).read_bytes() == (reference / name).read_bytes(), name
    for phase, library in libraries.items():
        assert sha(library) == NATIVE[phase][0]
        manifest = json.loads((library.parent / 'manifest.json').read_text())
        assert manifest['librarySha256'] == NATIVE[phase][0]
        assert manifest['cargoLockSha256'] == NATIVE[phase][1]
        assert sha(library.parent / 'Cargo.lock') == NATIVE[phase][1]
        assert manifest['features'] == ['ffi-test'] and manifest['profile'] == 'release'
        assert not manifest['rustflags'] and not manifest['encodedRustflags']
        assert not manifest['buildTarget'] and not manifest['profileOverrides']
        for name, digest in manifest['sourceHashes'].items():
            assert sha(roots[phase] / name) == digest, (phase, name)
    frozen = {name: snapshot(root) for name, root in roots.items()}
    receipt['frozenInputs'] = frozen
    budget_path = ROOT / 'tool/mqtt_gateway_arm64_benchmark_budgets.json'
    original = json.loads(budget_path.read_text())
    assert original['baseline_source_commit'] == REFERENCE_PROGRAM
    qualified = json.loads(json.dumps(original))
    qualified['hardware']['cpu_signature_sha256'] = TARGET_CPU
    normalized = json.loads(json.dumps(qualified))
    normalized['hardware']['cpu_signature_sha256'] = original['hardware']['cpu_signature_sha256']
    assert normalized == original
    budget = output / 'private-hardware-budget.json'
    budget.write_text(json.dumps(qualified, indent=2) + '\n')
    (output / 'original-budget.json').write_bytes(budget_path.read_bytes())
    receipt.update(originalBudgetSha256=sha(budget_path), effectiveBudgetSha256=sha(budget),
                   onlyPrivateHardwareIdentityChanged=True)
    save()
    started = time.monotonic()
    try:
        for shard in shards:
            if time.monotonic() - started > 5 * 3600:
                raise RuntimeError('Private investigation window exhausted; retain partial pairs without qualifying the CPU')
            pair = {'shard': shard, 'count': 16, 'phases': {}, 'complete': False}
            receipt['pairs'].append(pair)
            save()
            for phase in ['reference', 'current']:
                print(f'Starting {phase} full original shard {shard}/16', flush=True)
                record = run_phase(roots[phase], libraries[phase], output / f'{shard}-{phase}', budget, shard)
                assert {name: snapshot(root) for name, root in roots.items()} == frozen
                pair['phases'][phase] = record
                save()
            assert pair['phases']['reference']['observedHarness'] == pair['phases']['current']['observedHarness']
            pair['complete'] = True
            save()
        assert [pair['shard'] for pair in receipt['pairs']] == shards
        assert all(pair['complete'] and set(pair['phases']) == {'reference', 'current'}
                   for pair in receipt['pairs'])
        receipt['completeConfiguredSubset'] = True
        all_passed = all(record['allOriginalNumericalChecksPassed']
                         for pair in receipt['pairs'] for record in pair['phases'].values())
        receipt['allOriginalNumericalChecksPassed'] = all_passed
        receipt['allCurrentOriginalNumericalChecksPassed'] = all(
            pair['phases']['current']['allOriginalNumericalChecksPassed'] for pair in receipt['pairs'])
        receipt['hardwareFullyQualified'] = set(shards) == set(range(16)) and all_passed
        return 0 if all_passed else 1
    except BaseException as error:
        receipt['error'] = repr(error)
        raise
    finally:
        receipt['completedAtUtc'] = datetime.datetime.now(datetime.timezone.utc).isoformat()
        save()


if __name__ == '__main__':
    raise SystemExit(main())
