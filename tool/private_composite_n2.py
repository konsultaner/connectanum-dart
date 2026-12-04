"""PRIVATE current N2 ownership diagnostic; original full shard 11/32, not full inventory."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

BASE = '6f1c4b8003499d387db3bbed332c0ebdc792ab66'
N2 = '03a218dc0d9f90ee217690880d00cdb172a76718f0b3cdc92ffeee6622601e3f'
NATIVE = '5557e814dc3359d8b649f010c3d5cf99a336b6762aa0e8e5f0efc735babd779c'
LOCK = '5371dede4aa23ae3a6962d9319f777b35ba10aabaa0c540afe54e9a82e6f3541'
sha = lambda p: hashlib.sha256(Path(p).read_bytes()).hexdigest()


def save(path, value):
    path.write_text(json.dumps(value, indent=2) + '\n')


def inputs(root):
    files = subprocess.check_output(['git', 'ls-files', '-z'], cwd=root).decode().split('\0')
    return {f: sha(root / f) for f in files if f}


def phase(source, output):
    # Observe the actual freshly compiled bundles, retaining original compiler,
    # executable path, strict argument validation and temporary-file cleanup.
    sys.path.insert(0, str(source / 'tool'))
    import run_mqtt_gateway_benchmark as gate
    original = gate.compile_worker
    compiled = []

    def observe(directory, target='bin/mqtt_gateway_worker.dart'):
        worker = original(directory, target)
        bundle = Path(directory) / 'bundle'
        snapshot = output / 'compiled-programs' / Path(target).stem / 'bundle'
        shutil.copytree(bundle, snapshot)
        actual = {str(f.relative_to(bundle)): sha(f) for f in bundle.rglob('*') if f.is_file()}
        copied = {str(f.relative_to(snapshot)): sha(f) for f in snapshot.rglob('*') if f.is_file()}
        assert actual == copied
        compiled.append(dict(target=target, actualExecutable=str(worker), files=actual))
        save(output / 'compiled-programs.json', compiled)
        return worker

    gate.compile_worker = observe
    return gate.main(['--matrix', 'release', '--shard', '11/32',
                      '--output', str(output),
                      '--budget', str(source / 'tool/mqtt_gateway_arm64_benchmark_budgets.json'),
                      '--paho-python', sys.executable, '--mosquitto', shutil.which('mosquitto')])


def compare():
    root = Path.cwd()
    out = root / 'out/n2-json-fanout'
    out.mkdir(exist_ok=True, parents=True)
    sys.path.insert(0, str(root / 'tool'))
    import ci_native_artifact
    import run_mqtt_gateway_benchmark as gate
    assert gate.cpu_signature_sha256() == N2
    assert not os.environ.get('DART_VM_OPTIONS')
    assert not subprocess.check_output(['git', 'status', '--porcelain'], cwd=root)
    assert not subprocess.check_output(['git', 'diff', '--name-only', BASE, 'HEAD', '--',
                                        'native/transport', 'bin/common.sh',
                                        'tool/run_mqtt_gateway_benchmark.py',
                                        'tool/mqtt_gateway_arm64_benchmark_budgets.json'], cwd=root)
    reference = out / 'reference-native'
    manifest = json.loads((reference / 'manifest.json').read_text())
    identity = ci_native_artifact.identity()
    # Explicit input equivalence, not a retag of the original manifest.
    assert {k: v for k, v in identity.items() if k != 'commit'} == {
        k: manifest[k] for k in identity if k != 'commit'}
    assert manifest['librarySha256'] == sha(reference / 'libct_ffi.so') == NATIVE
    assert manifest['cargoLockSha256'] == sha(reference / 'Cargo.lock') == LOCK
    lock = root / 'native/transport/Cargo.lock'
    assert not lock.exists() or sha(lock) == LOCK
    shutil.copy2(reference / 'Cargo.lock', lock)
    subprocess.run(['bash', '-c', 'set -euo pipefail; source bin/common.sh; build_native_ffi_test_release'], check=True)
    native = root / 'native/transport/target/ffi-test/release/libct_ffi.so'
    assert sha(native) == NATIVE and sha(lock) == LOCK
    ci_native_artifact.record(out / 'actual-current-native', native)
    before = inputs(root)
    receipt = dict(diagnosticOnly=True, canonicalQualification=False,
                   scope='Single original release profile, shard 11/32; final all-32 inventory still mandatory',
                   actualHardware=N2, candidateCommit=identity['commit'],
                   referenceNativeManifest=manifest, actualNativeManifest=json.loads(
                       (out / 'actual-current-native/manifest.json').read_text()), sourceHashes=before)
    save(out / 'receipt.json', receipt)
    command = [sys.executable, str(Path(__file__).resolve()), '--phase-source', str(root),
               '--phase-output', str(out / 'current')]
    with (out / 'current.log').open('w') as log:
        result = subprocess.run(command, cwd=root,
                                env={**os.environ, 'CONNECTANUM_NATIVE_LIB': str(native)},
                                stdout=log, stderr=subprocess.STDOUT)
    receipt.update(exitCode=result.returncode, sourceFrozen=inputs(root)==before,
                   nativeFrozen=sha(native)==NATIVE and sha(lock)==LOCK,
                   cleanAfter=not subprocess.check_output(['git','status','--porcelain'],cwd=root))
    save(out / 'receipt.json', receipt)
    assert receipt['sourceFrozen'] and receipt['nativeFrozen'] and receipt['cleanAfter']
    raise SystemExit(result.returncode)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--phase-source', type=Path)
    parser.add_argument('--phase-output', type=Path)
    args = parser.parse_args()
    if args.phase_source:
        raise SystemExit(phase(args.phase_source, args.phase_output))
    compare()
