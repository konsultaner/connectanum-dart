"""Private matched prototype; all original workload counts stay unchanged."""
import hashlib,json,subprocess,tomllib
from pathlib import Path
root=Path.cwd();out=root/'out/file-prefetch'
paths=['packages/connectanum_client/lib/src/file/file_transfer.dart','packages/connectanum_client/lib/src/file/file_transfer_io.dart']
candidate={p:(root/p).read_bytes() for p in paths}
baseline={p:subprocess.check_output(['git','show','0eb2533f:'+p]) for p in paths}
sha=lambda b:hashlib.sha256(b).hexdigest()
source=(root/'native/bench/scenarios/wamp_file_transfer_throughput.toml').read_text();blocks=source.split('[[workloads]]')
selected=[b for b in blocks[1:] if 'name = "websocket_file_json_64m_dart_buffered"' in b];assert len(selected)==1
scenario=out/'exact-original-case.toml';scenario.write_text(blocks[0]+'[[workloads]]'+selected[0])
assert tomllib.loads(scenario.read_text())['workloads']==[w for w in tomllib.loads(source)['workloads'] if w['name']=='websocket_file_json_64m_dart_buffered']
subprocess.run(['bash','-c','source bin/common.sh; build_native_ffi_test_release'],check=True)
native=(root/'native/transport/target/ffi-test/release/libct_ffi.so').resolve();assert native.is_file()
subprocess.run(['cargo','build','--release','--manifest-path','native/bench/Cargo.toml','--bin','http_stream'],check=True)
driver=root/'native/bench/target/release/http_stream'
receipt=dict(diagnosticOnly=True,sourceCommit=subprocess.check_output(['git','rev-parse','HEAD'],text=True).strip(),baselineCommit='0eb2533f',baselineHashes={p:sha(b) for p,b in baseline.items()},candidateHashes={p:sha(b) for p,b in candidate.items()},nativeSha256=sha(native.read_bytes()),workloadAndCountsUnchanged=True,phases=[])
try:
 for index,variant in enumerate(['baseline','candidate','candidate','baseline']):
  chosen=baseline if variant=='baseline' else candidate
  for p,b in chosen.items():(root/p).write_bytes(b)
  phase=out/f'{index}-{variant}';phase.mkdir()
  command=[str(driver),'--native-lib',str(native),'--scenario',str(scenario),'--results',str(phase/'bench_results.jsonl'),'--artifact-dir',str(phase),'--router-worker-counts','1','--native-runtime-thread-counts','1','--workload-timeout-ms','300000']
  with (phase/'run.log').open('w') as log:result=subprocess.run(command,stdout=log,stderr=subprocess.STDOUT)
  record=dict(variant=variant,exitCode=result.returncode,sourceHashes={p:sha((root/p).read_bytes()) for p in paths},command=command)
  assert all((root/p).read_bytes()==b for p,b in chosen.items())
  receipt['phases'].append(record);(out/'receipt.json').write_text(json.dumps(receipt,indent=2))
  assert result.returncode==0,record
finally:
 for p,b in candidate.items():(root/p).write_bytes(b)
assert all((root/p).read_bytes()==b for p,b in candidate.items())
