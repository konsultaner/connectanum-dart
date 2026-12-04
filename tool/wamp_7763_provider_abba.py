"""Private matched provider experiment. No production or qualification change."""
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import time

root = Path.cwd()
out = root / 'out/wamp-7763-provider-abba'
out.mkdir(parents=True, exist_ok=True)
sha = lambda p: hashlib.sha256(p.read_bytes()).hexdigest()
assert 'AMD EPYC 7763' in subprocess.check_output(['lscpu'], text=True)
base = '2e242a403bd61434570cf57c5656947b7ce384d9'
changed = subprocess.check_output(['git', 'diff', '--name-only', base, 'HEAD'], text=True).splitlines()
assert set(changed) <= {'tool/wamp_7763_provider_abba.py', '.github/workflows/wamp-7763-provider-abba.yml', 'docs/exec-plans/2026-11-19-wamp-mutation-diagnostics.md'}, changed
paths = subprocess.check_output(['git', 'ls-files', 'packages', 'native', 'bin', 'tool', 'pubspec.lock', 'pubspec.yaml', '.tool-versions'], text=True).splitlines()
source = {p: sha(root / p) for p in paths if (root / p).is_file()}
tls = root / 'native/transport/ct_core/src/tls.rs'
assert sha(root/'pubspec.lock') == 'a4c83bb8a2fc13ab0310c00408aa34b8435ed71abd20e755a1b09decdd441b35'
shutil.copy2(root/'pubspec.lock',out/'actual-pubspec.lock')
original = tls.read_bytes()
old = b'let accelerated = rustls::crypto::aws_lc_rs::default_provider();'
assert original.count(old) == 1
variant = original.replace(old, b'let accelerated = ring_provider();')
(out / 'exact-private-variant.patch').write_text('Replace exactly one line in native/transport/ct_core/src/tls.rs:\n' + old.decode() + '\nwith:\nlet accelerated = ring_provider();\n')
receipt = {'diagnosticOnly': True, 'qualification': False, 'actualCommit': subprocess.check_output(['git','rev-parse','HEAD'],text=True).strip(), 'baselineSource': base, 'dartLockSha256':sha(root/'pubspec.lock'), 'orderedRounds': ['A','B','B','A'], 'variants': {}, 'rounds': []}
def save(): (out / 'receipt.json').write_text(json.dumps(receipt, indent=2) + '\n')
def run(command, log, **kwargs):
    with (out / log).open('w') as f:
        return subprocess.run(command, cwd=root, stdout=f, stderr=subprocess.STDOUT, **kwargs)
save()
try:
    for label, code in [('A', original), ('B', variant)]:
        tls.write_bytes(code)
        commands = ['set -euo pipefail', 'source bin/common.sh', 'build_native_ffi_test_release', 'CARGO_TARGET_DIR="$PWD/native/transport/target/ffi-test" cargo test --release --manifest-path native/transport/Cargo.toml -p ct_core tls::tests', f'python3 tool/ci_native_artifact.py record --directory "out/wamp-7763-provider-abba/{label}" --library "$CONNECTANUM_NATIVE_LIB"']
        run(['bash','-c','\n'.join(commands)],label+'-build-and-controls.log',check=True)
        folder = out / label
        manifest = json.loads((folder / 'manifest.json').read_text())
        assert manifest['sourceHashes']['native/transport/ct_core/src/tls.rs'] == sha(tls)
        assert manifest['cargoLockSha256'] == '5371dede4aa23ae3a6962d9319f777b35ba10aabaa0c540afe54e9a82e6f3541'
        receipt['variants'][label] = manifest
        save()
finally:
    tls.write_bytes(original)
assert source == {p: sha(root / p) for p in paths if (root / p).is_file()}
a = receipt['variants']['A']; b = receipt['variants']['B']
assert {k:v for k,v in a['sourceHashes'].items() if k != 'native/transport/ct_core/src/tls.rs'} == {k:v for k,v in b['sourceHashes'].items() if k != 'native/transport/ct_core/src/tls.rs'}
assert {k:v for k,v in a.items() if k not in ['sourceHashes','librarySha256']} == {k:v for k,v in b.items() if k not in ['sourceHashes','librarySha256']}
run(['cargo','build','--release','--manifest-path','native/bench/Cargo.toml','--bin','http_stream'],'driver-build.log',check=True)
worker_dir = out / 'fixed-worker'
with (out / 'worker-build.log').open('w') as f:
    subprocess.run(['dart','build','cli','--target','bin/wamp_client_worker.dart','--output',str(worker_dir)],cwd=root/'packages/connectanum_bench',stdout=f,stderr=subprocess.STDOUT,check=True)
worker = worker_dir / 'bundle/bin/wamp_client_worker'
driver = root / 'native/bench/target/release/http_stream'
scenario = root / 'native/bench/scenarios/wamp_websocket_fragmentation_throughput.toml'
policy = root / 'native/bench/artifact_gate/wamp_websocket_fragmentation_throughput.json'
libs = {label: out / label / 'libct_ffi.so' for label in ['A','B']}
inputs = [driver, scenario, policy, root/'pubspec.lock', *libs.values(), *[p for p in worker_dir.rglob('*') if p.is_file()]]
frozen = {str(p.relative_to(root)):sha(p) for p in inputs}
receipt['frozenInputs'] = frozen
save()
for index, label in enumerate(receipt['orderedRounds']):
    folder = out / f'round-{index}-{label}'
    folder.mkdir()
    command = [str(driver),'--native-lib',str(libs[label]),'--scenario',str(scenario),'--results',str(folder/'bench_results.jsonl'),'--artifact-dir',str(folder),'--router-worker-counts','1','--native-runtime-thread-counts','1','--workload-timeout-ms','300000','--wamp-worker-executable',str(worker)]
    started = time.monotonic()
    result = run(command,f'round-{index}-{label}.log')
    record = {'index':index,'variant':label,'nativeLibrarySha256':sha(libs[label]),'command':command,'exitCode':result.returncode,'elapsedSeconds':time.monotonic()-started}
    if result.returncode == 0:
        record['gateExitCode'] = run(['bin/check-bench-artifacts','--summary',str(folder/'bench_results.summary.json'),'--policy',str(policy)],f'round-{index}-{label}-gate.log').returncode
    receipt['rounds'].append(record)
    save()
assert frozen == {str(p.relative_to(root)):sha(p) for p in inputs}
assert source == {p:sha(root/p) for p in paths if (root/p).is_file()}
receipt['allFrozenInputsUnchanged'] = True
save()
print(json.dumps({'diagnosticOnly':True,'rounds':receipt['rounds'],'allFrozenInputsUnchanged':True}),flush=True)
assert all(r['exitCode']==0 and r.get('gateExitCode')==0 for r in receipt['rounds']), 'Original gate failure retained; no numerical retry selected'
