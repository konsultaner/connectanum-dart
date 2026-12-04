"""PRIVATE matched ownership diagnostic; original cases/counts, no qualification."""
import hashlib,json,subprocess,tomllib
from pathlib import Path
root=Path.cwd();out=root/'out/foreign-event';out.mkdir(parents=True,exist_ok=True)
path=root/'packages/connectanum_bench/lib/src/wamp_workload_runner.dart'
candidate=path.read_bytes();baseline_commit='2c1ad6bd20c0a91d6cbd702ada3ff07ce9aee1e7'
baseline=subprocess.check_output(['git','show',baseline_commit+':'+str(path.relative_to(root))])
# The production baseline is exactly the published repair program, not a modified case.
assert baseline==subprocess.check_output(['git','show','b1ef578e04ad8492a6ad9330e9f00e4a4fb61cfd:'+str(path.relative_to(root))])
assert candidate!=baseline
names=['websocket_pubsub_json_4m_native_fragmented_4k','websocket_tls_pubsub_json_4m_native_contiguous','websocket_tls_pubsub_json_4m_native_fragmented_4k','websocket_tls_pubsub_msgpack_4m_native_fragmented_4k','websocket_tls_pubsub_cbor_4m_native_contiguous','websocket_tls_pubsub_cbor_4m_native_fragmented_4k']
source=(root/'native/bench/scenarios/wamp_websocket_fragmentation_throughput.toml').read_text();blocks=source.split('[[workloads]]')
selected={tomllib.loads('[[workloads]]'+b)['workloads'][0]['name']:b for b in blocks[1:]}
assert set(names)<=selected.keys()
subprocess.run(['bash','-c','source bin/common.sh; build_native_ffi_test_release'],check=True)
native=(root/'native/transport/target/ffi-test/release/libct_ffi.so').resolve();assert native.is_file()
subprocess.run(['cargo','build','--release','--manifest-path','native/bench/Cargo.toml','--bin','http_stream'],check=True)
driver=root/'native/bench/target/release/http_stream';sha=lambda b:hashlib.sha256(b).hexdigest()
receipt=dict(diagnosticOnly=True,sourceCommit=subprocess.check_output(['git','rev-parse','HEAD'],text=True).strip(),baselineCommit=baseline_commit,candidateSourceSha256=sha(candidate),baselineSourceSha256=sha(baseline),nativeSha256=sha(native.read_bytes()),phases=[])
try:
 for name in names:
  case=out/name;case.mkdir();scenario=case/'exact-original-case.toml';scenario.write_text(blocks[0]+'[[workloads]]'+selected[name])
  obj=tomllib.loads(scenario.read_text())['workloads'];assert obj==[w for w in tomllib.loads(source)['workloads'] if w['name']==name]
  for index,variant in enumerate(['baseline','candidate','candidate','baseline']):
   chosen=baseline if variant=='baseline' else candidate;path.write_bytes(chosen)
   phase=case/f'{index}-{variant}';phase.mkdir()
   command=[str(driver),'--native-lib',str(native),'--scenario',str(scenario),'--results',str(phase/'bench_results.jsonl'),'--artifact-dir',str(phase),'--router-worker-counts','1','--native-runtime-thread-counts','1','--workload-timeout-ms','300000']
   with (phase/'run.log').open('w') as log:result=subprocess.run(command,stdout=log,stderr=subprocess.STDOUT)
   assert path.read_bytes()==chosen
   receipt['phases'].append(dict(workload=name,variant=variant,exitCode=result.returncode,countsUnchanged=True,sourceSha256=sha(chosen),command=command))
   (out/'receipt.json').write_text(json.dumps(receipt,indent=2))
   assert result.returncode==0,(name,index,result.returncode)
finally:
 path.write_bytes(candidate)
assert path.read_bytes()==candidate
