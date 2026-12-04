"""PRIVATE instrumented diagnostics; never qualify performance from this run."""
import json,os,subprocess,tomllib
from pathlib import Path
root=Path.cwd();out=root/'out/stages'
subprocess.run(['bash','-c','source bin/common.sh; build_native_ffi_test_release'],check=True)
native=(root/'native/transport/target/ffi-test/release/libct_ffi.so').resolve();assert native.is_file()
subprocess.run(['cargo','build','--release','--manifest-path','native/bench/Cargo.toml','--bin','http_stream'],check=True)
driver=root/'native/bench/target/release/http_stream'
cli=out/'cli-envelope';subprocess.run(['dart','build','cli','--target','tool/private_ws_envelope_probe.dart','--output',str(cli.resolve())],cwd=root/'packages/connectanum_bench',check=True)
with (out/'cli-envelope.jsonl').open('w') as log:subprocess.run([str(cli/'bundle/bin/private_ws_envelope_probe'),str(native)],stdout=log,check=True)
names={'websocket_file_json_64m_dart_buffered','websocket_tls_pubsub_json_4m_native_contiguous','websocket_tls_pubsub_cbor_4m_native_contiguous'}
workloads=[]
for file in ['wamp_file_transfer_throughput','wamp_websocket_fragmentation_throughput']:
 source=(root/f'native/bench/scenarios/{file}.toml').read_text();blocks=source.split('[[workloads]]')
 for b in blocks[1:]:
  obj=tomllib.loads('[[workloads]]'+b)['workloads'][0]
  if obj['name'] in names:workloads.append((obj,b))
assert {w['name'] for w,b in workloads}==names
candidates=[]
for base in sorted(Path('/usr/lib').glob('linux-tools*')):
 for path in base.rglob('perf'):
  if path.is_file():
   with path.open('rb') as binary:
    if binary.read(4)==b'\x7fELF':candidates.append(path.resolve())
(out/'perf-binary-candidates.json').write_text(json.dumps(list(map(str,candidates)),indent=2))
perf=next(iter(candidates),None)
if perf:
 with (out/'perf-availability.log').open('w') as log:
  available=subprocess.run([str(perf),'stat','-e','cpu-clock','--','true'],stdout=log,stderr=subprocess.STDOUT).returncode==0
 if not available:perf=None
for obj,block in workloads:
 phase=out/obj['name'];phase.mkdir();scenario=phase/'original-case.toml';scenario.write_text('name = "private_original_case"\n[[workloads]]'+block)
 assert tomllib.loads(scenario.read_text())['workloads']==[obj]
 command=[str(driver),'--native-lib',str(native),'--scenario',str(scenario),'--results',str(phase/'bench_results.jsonl'),'--artifact-dir',str(phase),'--router-worker-counts','1','--native-runtime-thread-counts','1','--workload-timeout-ms','300000']
 if perf:command=[str(perf),'record','-e','cpu-clock','-F','199','--call-graph','dwarf','-o',str(phase/'perf.data'),'--',*command]
 with (phase/'run.log').open('w') as log:
  result=subprocess.run(command,stdout=log,stderr=subprocess.STDOUT)
 (phase/'receipt.json').write_text(json.dumps(dict(diagnosticOnly=True,sourceCommit=subprocess.check_output(['git','rev-parse','HEAD'],text=True).strip(),command=command,exitCode=result.returncode,countsAndWorkloadUnchanged=True,cpuProfileRecorded=perf is not None),indent=2))
 assert result.returncode==0,(obj['name'],result.returncode)
 if perf:
  with (phase/'perf-report.txt').open('w') as log:subprocess.run([str(perf),'report','--stdio','--no-children','--sort','dso,symbol','--percent-limit','0.5','-i',str(phase/'perf.data')],stdout=log,stderr=subprocess.STDOUT,check=True)
