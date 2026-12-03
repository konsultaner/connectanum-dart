"""Private ABBA on frozen default AOT bundles; not throughput qualification."""
import hashlib,json,os,statistics,subprocess,threading,time
from pathlib import Path
root=Path.cwd();out=root/'out/reader-buffer-matched';out.mkdir(parents=True,exist_ok=True)
base=root/'out/reader-buffer-baseline-source';ref='455351b85e7b771d1ec5fb7ca1ecd7c3eb7d24d2'
subprocess.run(['git','worktree','add','--detach',str(base),ref],check=True)
(base/'native/transport/Cargo.lock').write_bytes((root/'native/transport/Cargo.lock').read_bytes())
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
env=os.environ.copy()
for key in ['CONNECTANUM_NATIVE_LIB','CONNECTANUM_CI_NATIVE_DIR']:env.pop(key,None)
with (out/'baseline-build.log').open('w') as log:
 subprocess.run(['bash','-c','source bin/common.sh\nbuild_native_ffi_test_release'],cwd=base,env=env,stdout=log,stderr=subprocess.STDOUT,check=True)
libs={'baseline':base/'native/transport/target/ffi-test/release/libct_ffi.so','candidate':root/'native/transport/target/ffi-test/release/libct_ffi.so'}
assert sha(root/'native/transport/Cargo.lock')==sha(base/'native/transport/Cargo.lock')
for p in root.glob('packages/**/*.dart'):
 if '/.dart_tool/' not in str(p) and '/build/' not in str(p):assert sha(p)==sha(base/p.relative_to(root)),str(p)
workers={}
for name,lib in libs.items():
 folder=out/(name+'-worker');runenv=env.copy();runenv['CONNECTANUM_NATIVE_LIB']=str(lib)
 with (out/(name+'-worker-build.log')).open('w') as log:
  subprocess.run(['dart','build','cli','--target','bin/wamp_client_worker.dart','--output',str(folder)],cwd=root/'packages/connectanum_bench',env=runenv,stdout=log,stderr=subprocess.STDOUT,check=True)
 workers[name]=folder/'bundle/bin/wamp_client_worker';assert workers[name].is_file()
bench=root/'native/bench/target/release/http_stream';scenario=root/'native/bench/scenarios/wamp_websocket_fragmentation_throughput.toml'
inputs=list(libs.values())+[bench,scenario,root/'native/bench/bench_router.json',root/'pubspec.lock',root/'native/transport/Cargo.lock',base/'native/transport/Cargo.lock']
for folder in [out/'baseline-worker',out/'candidate-worker']:inputs.extend(p for p in folder.rglob('*') if p.is_file())
for tree in [root,base]:
 inputs.extend(tree/n for n in subprocess.check_output(['git','ls-files','-z'],cwd=tree,text=True).split('\0') if n and (n.endswith('.dart') or n.endswith('.rs') or n.endswith('Cargo.toml') or n.startswith('native/bench/scenarios/') or n.startswith('native/bench/artifact_gate/')))
frozen={str(p):sha(p) for p in inputs};(out/'frozen-inputs.json').write_text(json.dumps(frozen,indent=2)+'\n')
rows=[];library_digests={}
for i,name in enumerate(['baseline','candidate','candidate','baseline']):
 folder=out/f'{i}-{name}';folder.mkdir();runenv=env.copy();runenv['CONNECTANUM_NATIVE_LIB']=str(libs[name]);expected=sha(libs[name]);observed={};sample_errors=[];done=threading.Event()
 command=[str(bench),'--native-lib',str(libs[name]),'--wamp-worker-executable',str(workers[name]),'--scenario',str(scenario),'--results',str(folder/'results.jsonl'),'--artifact-dir',str(folder),'--router-worker-counts','1','--native-runtime-thread-counts','1','--workload-timeout-ms','300000']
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
      if key not in observed:
       digest=library_digests.setdefault(str(path),None)
       if digest is None:digest=library_digests[str(path)]=sha(path)
       observed[key]={'pid':child,'path':str(path),'sha256':digest}
   except Exception as error:sample_errors.append(str(error))
   done.wait(.25)
 started=time.monotonic()
 with (out/f'{i}-{name}.log').open('w') as log:
  process=subprocess.Popen(command,cwd=root,env=runenv,stdout=log,stderr=subprocess.STDOUT);thread=threading.Thread(target=sample,args=(process.pid,));thread.start()
  try:code=process.wait()
  finally:done.set();thread.join()
 assert code==0,code
 assert not sample_errors,sample_errors
 assert len({x['pid'] for x in observed.values()})>=2,observed
 assert all(x['sha256']==expected for x in observed.values()),observed
 with (folder/'gate.log').open('w') as log:gate=subprocess.run(['bin/check-bench-artifacts','--summary',str(folder/'results.summary.json'),'--policy','native/bench/artifact_gate/wamp_websocket_fragmentation_throughput.json'],stdout=log,stderr=subprocess.STDOUT)
 summary=json.loads((folder/'results.summary.json').read_text());assert len(summary['workloads'])==24
 rows.append({'index':i,'version':name,'gateExitCode':gate.returncode,'seconds':time.monotonic()-started,'observedNativeLibraries':list(observed.values()),'workloads':summary['workloads']})
 assert frozen=={str(p):sha(p) for p in inputs}
 medians={workload:{variant:{metric:statistics.median(next(w for w in row['workloads'] if w['workload']==workload)[metric] for row in rows if row['version']==variant) for metric in ['throughput_mbps','lifecycle_throughput_mbps']} for variant in libs if any(row['version']==variant for row in rows)} for workload in [w['workload'] for w in summary['workloads']]}
 receipt={'qualified':False,'scope':'Same-host ABBA all24 unchanged workloads, original explicit policies, frozen default AOT build per version, actual descendant native-library maps verified. Compilation outside profiling/comparison only; complete canonical117 qualification remains separate.','baselineCommit':ref,'candidateCommit':subprocess.check_output(['git','rev-parse','HEAD'],text=True).strip(),'frozen':True,'sameTransportDependencyLock':True,'sameDartSources':True,'results':rows,'medians':medians}
 (out/'receipt.json').write_text(json.dumps(receipt,indent=2)+'\n')
 print(json.dumps({'index':i,'version':name,'gateExitCode':gate.returncode,'observedNativeProcesses':len({x['pid'] for x in observed.values()}),'tlsPubsubLife':{w['workload']:w['lifecycle_throughput_mbps'] for w in summary['workloads'] if 'tls_pubsub' in w['workload']}}),flush=True)
