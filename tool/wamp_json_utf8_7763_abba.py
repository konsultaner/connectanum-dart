"""Private matched WebSocket JSON UTF-8 experiment, with identical TLS selection. No production or qualification change."""
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import time

root = Path.cwd()
out = root / 'out/wamp-json-utf8-7763-abba'
out.mkdir(parents=True, exist_ok=True)
sha = lambda p: hashlib.sha256(p.read_bytes()).hexdigest()
assert 'AMD EPYC 7763' in subprocess.check_output(['lscpu'], text=True)
base = 'efba7fd6b523f66bc7ac27fdcbb5c5f9a39829ff'
changed = subprocess.check_output(['git', 'diff', '--name-only', base, 'HEAD'], text=True).splitlines()
assert set(changed) <= {'tool/wamp_json_utf8_7763_abba.py', '.github/workflows/wamp-json-utf8-7763-abba.yml', 'docs/exec-plans/2026-11-19-wamp-mutation-diagnostics.md'}, changed
paths = subprocess.check_output(['git', 'ls-files', 'packages', 'native', 'bin', 'tool', 'pubspec.lock', 'pubspec.yaml', '.tool-versions'], text=True).splitlines()
source = {p: sha(root / p) for p in paths if (root / p).is_file()}
# Hold the production CPU/suite implementation selector fixed on both sides.
changed_paths = ['native/transport/ct_core/src/lib.rs', 'native/transport/ct_core/src/wamp.rs', 'native/transport/ct_core/src/websocket_read_buffer_tests.rs']
original = {p: (root/p).read_bytes() for p in changed_paths}
old = {p: subprocess.check_output(['git','show','9c7eeb4a38e10ce526d86923c0d94ce191a7f77c:'+p],cwd=root) for p in changed_paths}
assert sha(root/'pubspec.lock') == 'a4c83bb8a2fc13ab0310c00408aa34b8435ed71abd20e755a1b09decdd441b35'
shutil.copy2(root/'pubspec.lock', out/'actual-pubspec.lock')
receipt = {'diagnosticOnly': True, 'qualification': False, 'commonTlsSourceSha256':sha(root/'native/transport/ct_core/src/tls.rs'), 'A':'old byte parser with repeated UTF8 validation', 'B':'candidate exact-span validated-text parser', 'actualCommit': subprocess.check_output(['git','rev-parse','HEAD'],text=True).strip(), 'baselineSource': base, 'dartLockSha256':sha(root/'pubspec.lock'), 'orderedRounds': ['A','B','B','A'], 'variants': {}, 'rounds': []}
def save(): (out / 'receipt.json').write_text(json.dumps(receipt, indent=2) + '\n')
def run(command, log, **kwargs):
    with (out / log).open('w') as f:
        return subprocess.run(command, cwd=root, stdout=f, stderr=subprocess.STDOUT, **kwargs)
save()
try:
    for label, files in [('A', old), ('B', original)]:
        for path, content in files.items(): (root/path).write_bytes(content)
        commands = ['set -euo pipefail', 'source bin/common.sh', 'build_native_ffi_test_release', 'CARGO_TARGET_DIR="$PWD/native/transport/target/ffi-test" cargo test --release --manifest-path native/transport/Cargo.toml -p ct_core', f'python3 tool/ci_native_artifact.py record --directory "out/wamp-json-utf8-7763-abba/{label}" --library "$CONNECTANUM_NATIVE_LIB"']
        run(['bash','-c','\n'.join(commands)],label+'-build-and-controls.log',check=True)
        folder = out / label
        manifest = json.loads((folder / 'manifest.json').read_text())
        assert all(manifest['sourceHashes'][p] == sha(root/p) for p in changed_paths)
        assert manifest['cargoLockSha256'] == '5371dede4aa23ae3a6962d9319f777b35ba10aabaa0c540afe54e9a82e6f3541'
        receipt['variants'][label] = manifest
        save()
finally:
    for path, content in original.items(): (root/path).write_bytes(content)
assert source == {p: sha(root / p) for p in paths if (root / p).is_file()}
a = receipt['variants']['A']; b = receipt['variants']['B']
assert a['sourceHashes']['native/transport/ct_core/src/tls.rs'] == b['sourceHashes']['native/transport/ct_core/src/tls.rs'] == receipt['commonTlsSourceSha256']
assert {k:v for k,v in a['sourceHashes'].items() if k not in changed_paths} == {k:v for k,v in b['sourceHashes'].items() if k not in changed_paths}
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
