"""Private matched probe; no thresholds or canonical workloads modified."""
import hashlib,json,os,subprocess,tomllib
from pathlib import Path
root=Path.cwd();assert root == Path(subprocess.check_output(['git','rev-parse','--show-toplevel'],text=True).strip());out=root/'out/ascii-probe'
p=root/'packages/connectanum_client/lib/src/transport/websocket/canonical_json_byte_frames_io.dart'
candidate=p.read_bytes()
baseline=subprocess.check_output(['git','show','c2d558b2192ac53977c5dba34f340c5be7b8fee1:'+str(p.relative_to(root))])
scenario=(root/'native/bench/scenarios/wamp_file_transfer_throughput.toml').read_text()
blocks=scenario.split('[[workloads]]')
selected=[b for b in blocks[1:] if 'name = "websocket_file_json_64m_dart_buffered"' in b]
assert len(selected)==1
probe=out/'exact-original-case.toml';probe.write_text(blocks[0]+'[[workloads]]'+selected[0])
original=tomllib.loads(scenario);subset=tomllib.loads(probe.read_text())
assert subset['workloads']==[w for w in original['workloads'] if w['name']=='websocket_file_json_64m_dart_buffered']
# Canonical helper builds native release ffi-test and driver with the same stable toolchain.
subprocess.run(['bash','-c','source bin/common.sh; build_native_ffi_test_release'],check=True)
native=(root/'native/transport/target/ffi-test/release/libct_ffi.so').resolve();assert native.is_file()
subprocess.run(['cargo','build','--release','--manifest-path','native/bench/Cargo.toml','--bin','http_stream'],check=True)
driver=root/'native/bench/target/release/http_stream';assert driver.is_file()
receipt={'candidateSourceSha256':hashlib.sha256(candidate).hexdigest(),'baselineSourceSha256':hashlib.sha256(baseline).hexdigest(),'nativeSha256':hashlib.sha256(native.read_bytes()).hexdigest(),'phases':[]}
try:
 for index,variant in enumerate(['baseline','candidate','candidate','baseline']):
  p.write_bytes(baseline if variant=='baseline' else candidate)
  phase=out/f'{index}-{variant}';phase.mkdir()
  command=[str(driver),'--native-lib',str(native),'--scenario',str(probe),'--results',str(phase/'bench_results.jsonl'),'--artifact-dir',str(phase),'--router-worker-counts','1','--native-runtime-thread-counts','1','--workload-timeout-ms','300000']
  with (phase/'run.log').open('w') as log:
   result=subprocess.run(command,stdout=log,stderr=subprocess.STDOUT)
  receipt['phases'].append({'variant':variant,'exitCode':result.returncode,'sourceSha256':hashlib.sha256(p.read_bytes()).hexdigest(),'command':command})
  (out/'receipt.json').write_text(json.dumps(receipt,indent=2))
  assert result.returncode==0,(variant,result.returncode)
finally:
 p.write_bytes(candidate)
assert p.read_bytes()==candidate
