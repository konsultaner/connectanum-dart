"""Private same-library ABBA for router ownership; original workloads and gates."""
import hashlib,json,os,statistics,subprocess,threading,time
from pathlib import Path

root=Path.cwd();out=root/'out/router-owned-matched';out.mkdir(parents=True,exist_ok=True)
assert not (out/'receipt.json').exists(), 'each comparison requires fresh output'
base=root/'out/router-owned-baseline-source';ref='6e7f8dae947c686edb563a1ba742e34d29b3b9db'
subprocess.run(['git','worktree','add','--detach',str(base),ref],check=True)
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
env=os.environ.copy()
lib=root/'native/transport/target/ffi-test/release/libct_ffi.so';expected_lib=sha(lib)
env['CONNECTANUM_NATIVE_LIB']=str(lib)
for path in ['pubspec.lock','native/transport/Cargo.lock']:
 (base/path).write_bytes((root/path).read_bytes())
with (out/'baseline-bootstrap.log').open('w') as log:
 subprocess.run(['dart','pub','get'],cwd=base,env=env,stdout=log,stderr=subprocess.STDOUT,check=True)
assert sha(base/'pubspec.lock')==sha(root/'pubspec.lock')
trees={'baseline':base,'candidate':root}
allowed={'packages/connectanum_router/lib/src/native/runtime.dart','packages/connectanum_router/lib/src/native/ffi_bindings.dart'}
changed=set()
names=subprocess.check_output(['git','ls-files','-z'],text=True).split('\0')
for name in names:
 if not name or not (name.startswith('packages/') and name.endswith('.dart') or name.startswith('native/') or name.startswith('bin/')):continue
 p=root/name
 if p.is_file() and sha(p)!=sha(base/name):changed.add(name)
assert changed==allowed,changed
workers={};snapshots={}
for version,tree in [('baseline',base)]:
 folder=out/(version+'-worker')
 with (out/(version+'-worker-build.log')).open('w') as log:
  subprocess.run(['dart','build','cli','--target','bin/wamp_client_worker.dart','--output',str(folder)],cwd=tree/'packages/connectanum_bench',env=env,stdout=log,stderr=subprocess.STDOUT,check=True)
 workers[version]=folder/'bundle/bin/wamp_client_worker';assert workers[version].is_file()
 files=list(folder.rglob('libdartaotwamp_client_worker.so'));assert len(files)==1
 snapshots[version]=sha(files[0])
# Hold the original AOT client executable constant while changing server code.
# Full candidate qualification below rebuilds its own canonical AOT worker.
workers['candidate']=workers['baseline']
snapshots['candidate']=snapshots['baseline']
bench=root/'native/bench/target/release/http_stream'
scenario=root/'native/bench/scenarios/wamp_websocket_fragmentation_throughput.toml'
config=root/'native/bench/bench_router.json'
inputs=[lib,bench,scenario,config]
for tree in trees.values():
 inputs.extend(tree/n for n in subprocess.check_output(['git','ls-files','-z'],cwd=tree,text=True).split('\0') if n and (tree/n).is_file())
 inputs.extend(tree/n for n in ['pubspec.lock','native/transport/Cargo.lock','.dart_tool/package_config.json'])
inputs.extend(p for p in (out/'baseline-worker').rglob('*') if p.is_file())
frozen={str(p):sha(p) for p in inputs};(out/'frozen-inputs.json').write_text(json.dumps(frozen,indent=2)+'\n')
rows=[]
for index,version in enumerate(['baseline','candidate','candidate','baseline']):
 folder=out/f'{index}-{version}';folder.mkdir();observed={};sample_errors=[];done=threading.Event()
 command=[str(bench),'--native-lib',str(lib),'--router-config',str(config),'--wamp-worker-executable',str(workers[version]),'--scenario',str(scenario),'--results',str(folder/'results.jsonl'),'--artifact-dir',str(folder),'--router-worker-counts','1','--native-runtime-thread-counts','1','--workload-timeout-ms','300000']
 def sample(pid):
  while not done.is_set():
   try:
    parents={int(p):int(pp) for p,pp in (s.split() for s in subprocess.check_output(['ps','-e','-o','pid=,ppid='],text=True).splitlines())};children={pid};again=True
    while again:
     extra={p for p,pp in parents.items() if pp in children}-children;again=bool(extra);children.update(extra)
    for child in children:
     try:lines=Path(f'/proc/{child}/maps').read_text().splitlines()
     except (FileNotFoundError,PermissionError,ProcessLookupError):continue
     for line in lines:
      if 'libct_ffi' not in line:continue
      path=Path(line.split(maxsplit=5)[-1]);key=f'{child}:{path}'
      if key not in observed:observed[key]={'pid':child,'path':str(path),'sha256':sha(path)}
   except Exception as error:sample_errors.append(str(error))
   done.wait(.25)
 started=time.monotonic()
 with (out/f'{index}-{version}.log').open('w') as log:
  process=subprocess.Popen(command,cwd=trees[version],env=env,stdout=log,stderr=subprocess.STDOUT);thread=threading.Thread(target=sample,args=(process.pid,));thread.start()
  try:code=process.wait()
  finally:done.set();thread.join()
 assert code==0,code
 assert not sample_errors,sample_errors
 assert len({x['pid'] for x in observed.values()})>=2,observed
 assert all(x['sha256']==expected_lib for x in observed.values()),observed
 with (folder/'gate.log').open('w') as log:
  gate=subprocess.run(['bin/check-bench-artifacts','--summary',str(folder/'results.summary.json'),'--policy','native/bench/artifact_gate/wamp_websocket_fragmentation_throughput.json'],cwd=root,stdout=log,stderr=subprocess.STDOUT)
 summary=json.loads((folder/'results.summary.json').read_text());assert len(summary['workloads'])==24
 rows.append({'index':index,'version':version,'sourceRoot':str(trees[version]),'gateExitCode':gate.returncode,'seconds':time.monotonic()-started,'observedNativeLibraries':list(observed.values()),'workloads':summary['workloads']})
 assert frozen=={str(p):sha(p) for p in inputs}
 medians={workload:{variant:{metric:statistics.median(next(w for w in row['workloads'] if w['workload']==workload)[metric] for row in rows if row['version']==variant) for metric in ['throughput_mbps','lifecycle_throughput_mbps']} for variant in trees if any(row['version']==variant for row in rows)} for workload in [w['workload'] for w in summary['workloads']]}
 receipt={'qualified':False,'scope':'Same-host server-source ABBA all24 original workloads and explicit policies; frozen server source tree per version, same native library and driver, one original-source frozen canonical AOT client used in every round; actual descendant native-library maps verified. Canonical full117 independently rebuilds the candidate worker.','baselineCommit':ref,'candidateCommit':subprocess.check_output(['git','rev-parse','HEAD'],text=True).strip(),'clientSourceCommit':ref,'frozen':True,'sameNativeLibrarySha256':expected_lib,'sameAotSnapshotSha256':snapshots['baseline'],'changedDartSources':sorted(changed),'results':rows,'medians':medians}
 (out/'receipt.json').write_text(json.dumps(receipt,indent=2)+'\n')
 print(json.dumps({'index':index,'version':version,'gateExitCode':gate.returncode,'nativeProcesses':len({x['pid'] for x in observed.values()}),'tlsPubsubLife':{w['workload']:w['lifecycle_throughput_mbps'] for w in summary['workloads'] if 'tls_pubsub' in w['workload']}}),flush=True)
