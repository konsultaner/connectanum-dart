"""Private CPU investigation of the unchanged WAMP TLS workload; no qualification."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import time

root = Path.cwd()
out = root / 'out/wamp-7763-cpu'
out.mkdir(parents=True, exist_ok=True)
sha = lambda p: hashlib.sha256(p.read_bytes()).hexdigest()
base = '37ec7f4f7c3c2b8518dc170bcf332635fdeea0c5'
# This branch may add only its private diagnostic helper/workflow and plan note.
changed = subprocess.check_output(['git', 'diff', '--name-only', base, 'HEAD'], text=True).splitlines()
assert set(changed) <= {__file__.replace(str(root) + '/', ''), 'tool/wamp_7763_cpu_investigation.py', '.github/workflows/wamp-7763-cpu-investigation.yml', 'docs/exec-plans/2026-11-19-wamp-mutation-diagnostics.md'}, changed
hardware = subprocess.check_output(['lscpu'], text=True)
(out / 'hardware.txt').write_text(hardware)
assert 'AMD EPYC 7763' in hardware, 'Hardware must be admitted before any measurement'
lib = Path(os.environ['CONNECTANUM_NATIVE_LIB']).resolve()
driver = root / 'native/bench/target/release/http_stream'
worker_dir = out / 'fixed-worker'
with (out / 'worker-build.log').open('w') as log:
    subprocess.run(['dart', 'build', 'cli', '--target', 'bin/wamp_client_worker.dart', '--output', str(worker_dir)], cwd=root / 'packages/connectanum_bench', stdout=log, stderr=subprocess.STDOUT, check=True)
worker = worker_dir / 'bundle/bin/wamp_client_worker'
scenario = root / 'native/bench/scenarios/wamp_websocket_fragmentation_throughput.toml'
policy = root / 'native/bench/artifact_gate/wamp_websocket_fragmentation_throughput.json'
inputs = [lib, driver, scenario, policy, root / 'native/transport/Cargo.lock', *[p for p in worker_dir.rglob('*') if p.is_file()]]
source_paths = subprocess.check_output(['git', 'ls-files', 'packages', 'native', 'bin', 'tool'], text=True).splitlines()
source = {p: sha(root / p) for p in source_paths if (root / p).is_file()}
frozen = {str(p.relative_to(root)) if p.is_relative_to(root) else str(p): sha(p) for p in inputs}
receipt = {'diagnosticOnly': True, 'qualification': False, 'baseSource': base, 'actualCommit': subprocess.check_output(['git', 'rev-parse', 'HEAD'], text=True).strip(), 'frozenInputs': frozen, 'trackedSourceSha256': source, 'rounds': []}
(out / 'receipt.json').write_text(json.dumps(receipt, indent=2) + '\n')
for label, sampled in [('plain', False), ('gprofng', True)]:
    folder = out / label
    folder.mkdir()
    command = [str(driver), '--native-lib', str(lib), '--scenario', str(scenario), '--results', str(folder / 'bench_results.jsonl'), '--artifact-dir', str(folder), '--router-worker-counts', '1', '--native-runtime-thread-counts', '1', '--workload-timeout-ms', '300000', '--wamp-worker-executable', str(worker)]
    experiment = out / 'cpu.er'
    if sampled:
        command = ['gprofng', 'collect', 'app', '-p', '5', '-h', 'off', '-F', 'on', '-a', 'off', '-o', str(experiment), *command]
    else:
        command = ['/usr/bin/time', '-v', '-o', str(out / 'plain-time.txt'), *command]
    started = time.monotonic()
    with (out / (label + '.log')).open('w') as log:
        result = subprocess.run(command, cwd=root, stdout=log, stderr=subprocess.STDOUT)
    record = {'label': label, 'command': command, 'exitCode': result.returncode, 'elapsedSeconds': time.monotonic() - started}
    if result.returncode == 0:
        with (out / (label + '-gate.log')).open('w') as log:
            gate = subprocess.run(['bin/check-bench-artifacts', '--summary', str(folder / 'bench_results.summary.json'), '--policy', str(policy)], cwd=root, stdout=log, stderr=subprocess.STDOUT)
        record['gateExitCode'] = gate.returncode
    receipt['rounds'].append(record)
    (out / 'receipt.json').write_text(json.dumps(receipt, indent=2) + '\n')
    if sampled and experiment.exists():
        for suffix, report in [('flat', '-functions'), ('calltree', '-calltree')]:
            with (out / (suffix + '.txt')).open('w') as log:
                subprocess.run(['gprofng', 'display', 'text', '-limit', '800', report, str(experiment)], stdout=log, stderr=subprocess.STDOUT, check=True)
assert frozen == {str(p.relative_to(root)) if p.is_relative_to(root) else str(p): sha(p) for p in inputs}
assert source == {p: sha(root / p) for p in source_paths if (root / p).is_file()}
receipt['inputsUnchanged'] = True
(out / 'receipt.json').write_text(json.dumps(receipt, indent=2) + '\n')
print(json.dumps({'diagnosticOnly': True, 'rounds': receipt['rounds'], 'inputsUnchanged': True}), flush=True)
assert all(r['exitCode'] == 0 for r in receipt['rounds']), 'workload execution failed'
# Retain a numerical failure as a failure, even for this private investigation.
assert all(r.get('gateExitCode') == 0 for r in receipt['rounds']), 'original numeric/counter gate failed'
