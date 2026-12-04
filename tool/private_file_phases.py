"""PRIVATE fixed same-host SDK/direct-read ABBA; no canonical qualification."""
import hashlib,json,os,shutil,subprocess,tomllib
from pathlib import Path
root=Path.cwd();out=root/'out/direct-read';out.mkdir(parents=True,exist_ok=True)
base='fcd2cf0c04beccd035a5bf10d0f06e3bbb33d5a4'
paths=[Path('packages/connectanum_client/lib/src/transport/socket/socket_transport.dart'),Path('packages/connectanum_client/lib/src/transport/websocket/websocket_transport_io.dart')]
candidate={str(p):(root/p).read_bytes() for p in paths}
baseline={str(p):subprocess.check_output(['git','show',base+':'+str(p)]) for p in paths}
assert all(candidate[str(p)]!=baseline[str(p)] for p in paths)
runner=root/'packages/connectanum_bench/lib/src/wamp_workload_runner.dart';runner_backup=runner.read_bytes();runner_original=subprocess.check_output(['git','show',base+':'+str(runner.relative_to(root))])
source=(root/'native/bench/scenarios/wamp_file_transfer_throughput.toml').read_text();blocks=source.split('[[workloads]]');names=['rawsocket_file_json_64m_dart_buffered','websocket_file_json_64m_dart_buffered'];chosen={tomllib.loads('[[workloads]]'+b)['workloads'][0]['name']:b for b in blocks[1:]};assert set(names)<=chosen.keys()
subprocess.run(['bash','-c','source bin/common.sh; build_native_ffi_test_release'],check=True)
native=(root/'native/transport/target/ffi-test/release/libct_ffi.so').resolve();assert native.is_file()
subprocess.run(['cargo','build','--release','--manifest-path','native/bench/Cargo.toml','--bin','http_stream'],check=True);driver=root/'native/bench/target/release/http_stream'
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
env={**os.environ,'CONNECTANUM_NATIVE_LIB':str(native)}
receipt=dict(diagnosticOnly=True,canonicalQualification=False,sourceCommit=subprocess.check_output(['git','rev-parse','HEAD'],text=True).strip(),baselineCommit=base,order=['baseline','candidate','candidate','baseline'],nativeSha256=sha(native),cargoLockSha256=sha(root/'native/transport/Cargo.lock'),runnerSameBothVariantsSha256=hashlib.sha256(runner_original).hexdigest(),baselineSourceHashes={p:hashlib.sha256(b).hexdigest() for p,b in baseline.items()},candidateSourceHashes={p:hashlib.sha256(b).hexdigest() for p,b in candidate.items()},adapterSourceSha256=sha(root/'packages/connectanum_client/lib/src/transport/direct_read_socket_io.dart'),programs={},phases=[])
def save(): (out/'receipt.json').write_text(json.dumps(receipt,indent=2)+'\n')
def apply(files):
 for name,data in files.items():(root/name).write_bytes(data)
 runner.write_bytes(runner_original)
try:
 programs={}
 for variant,files in [('baseline',baseline),('candidate',candidate)]:
  apply(files);program_dir=out/'programs'/variant;program_dir.parent.mkdir(exist_ok=True)
  with (out/(variant+'-build.log')).open('w') as log:subprocess.run(['dart','build','cli','--target','bin/wamp_client_worker.dart','--output',str(program_dir)],cwd=root/'packages/connectanum_bench',env=env,stdout=log,stderr=subprocess.STDOUT,check=True)
  programs[variant]=program_dir/'bundle/bin/wamp_client_worker';assert programs[variant].is_file();receipt['programs'][variant]={str(p.relative_to(program_dir)):sha(p) for p in program_dir.rglob('*') if p.is_file()};save()
 bundle_hash=lambda variant: hashlib.sha256(json.dumps({str(p.relative_to(out/'programs'/variant)):sha(p) for p in (out/'programs'/variant).rglob('*') if p.is_file()},sort_keys=True,separators=(',',':')).encode()).hexdigest()
 receipt['programBundleSha256']={variant:bundle_hash(variant) for variant in programs};save()
 assert receipt['programBundleSha256']['baseline']!=receipt['programBundleSha256']['candidate'],'Expected actual distinct frozen AOT program bundles'
 for name in names:
  case=out/name;case.mkdir();scenario=case/'exact-original-case.toml';scenario.write_text(blocks[0]+'[[workloads]]'+chosen[name]);assert tomllib.loads(scenario.read_text())['workloads']==[w for w in tomllib.loads(source)['workloads'] if w['name']==name]
  for index,variant in enumerate(receipt['order']):
   files=baseline if variant=='baseline' else candidate;apply(files);phase=case/f'{index}-{variant}';phase.mkdir()
   command=[str(driver),'--native-lib',str(native),'--scenario',str(scenario),'--results',str(phase/'bench_results.jsonl'),'--artifact-dir',str(phase),'--router-worker-counts','1','--native-runtime-thread-counts','1','--workload-timeout-ms','300000','--wamp-worker-executable',str(programs[variant])]
   with (phase/'run.log').open('w') as log:p=subprocess.run(command,stdout=log,stderr=subprocess.STDOUT,env=env)
   assert all((root/n).read_bytes()==b for n,b in files.items());assert runner.read_bytes()==runner_original
   assert bundle_hash(variant)==receipt['programBundleSha256'][variant],'Frozen launcher and AOT library must both remain unchanged'
   receipt['phases'].append(dict(workload=name,variant=variant,index=index,exitCode=p.returncode,command=command,actualWorkerSha256=sha(programs[variant]),actualWorkerBundleSha256=bundle_hash(variant),nativeSha256=sha(native),originalCountsAndFlushAndCleanup=True));save();assert p.returncode==0,(name,index,p.returncode)
 assert len(receipt['phases'])==8
 assert receipt['nativeSha256']==sha(native)
 shutil.copy2(root/'native/transport/Cargo.lock',out/'actual-native-Cargo.lock')
 for name,cmd in [('dart',['dart','--version']),('rustc',['rustc','--version','--verbose']),('cargo',['cargo','--version'])]:
  p=subprocess.run(cmd,capture_output=True,text=True,check=True);(out/(name+'-version.txt')).write_text(p.stdout+p.stderr)
finally:
 apply(candidate);runner.write_bytes(runner_backup)
