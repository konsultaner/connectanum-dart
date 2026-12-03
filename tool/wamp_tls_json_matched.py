"""Unqualified ABBA comparison; original source-mode worker and full scenario."""
import hashlib,json,os,statistics,subprocess,time
from pathlib import Path
root=Path.cwd();out=root/'out/tls-json-matched';out.mkdir(parents=True,exist_ok=True)
base=root/'out/tls-json-baseline-source';baseline_ref='3a29e2fea65d2a0127347078c7a762beea84796a'
subprocess.run(['git','worktree','add','--detach',str(base),baseline_ref],check=True)
(base/'native/transport/Cargo.lock').write_bytes((root/'native/transport/Cargo.lock').read_bytes())
env=os.environ.copy()
for key in ['CONNECTANUM_NATIVE_LIB','CONNECTANUM_CI_NATIVE_DIR']:
 env.pop(key,None)
with (out/'baseline-build.log').open('w') as log:
 subprocess.run(['bash','-c','source bin/common.sh\nbuild_native_ffi_test_release'],cwd=base,env=env,stdout=log,stderr=subprocess.STDOUT,check=True)
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
libs={'baseline':base/'native/transport/target/ffi-test/release/libct_ffi.so','candidate':root/'native/transport/target/ffi-test/release/libct_ffi.so'}
assert sha(root/'native/transport/Cargo.lock')==sha(base/'native/transport/Cargo.lock')
for p in root.glob('packages/**/*.dart'):
 if '/.dart_tool/' not in str(p) and '/build/' not in str(p):
  q=base/p.relative_to(root)
  assert q.is_file() and sha(p)==sha(q),str(p)
bench=root/'native/bench/target/release/http_stream';scenario=root/'native/bench/scenarios/wamp_websocket_fragmentation_throughput.toml'
inputs=list(libs.values())+[bench,scenario,root/'native/bench/bench_router.json',root/'pubspec.lock',root/'native/transport/Cargo.lock',base/'native/transport/Cargo.lock']
for tree in [root,base]:
 names=subprocess.check_output(['git','ls-files','-z'],cwd=tree).decode().split('\0')
 inputs.extend(tree/n for n in names if n and (n.endswith('.dart') or n.endswith('.rs') or n.endswith('Cargo.toml') or n.startswith('native/bench/scenarios/') or n.startswith('native/bench/artifact_gate/')))
frozen={str(p):sha(p) for p in inputs};(out/'frozen-inputs.json').write_text(json.dumps(frozen,indent=2)+'\n')
results=[]
for i,name in enumerate(['baseline','candidate','candidate','baseline']):
 folder=out/f'{i}-{name}';folder.mkdir()
 command=[str(bench),'--native-lib',str(libs[name]),'--scenario',str(scenario),'--results',str(folder/'results.jsonl'),'--artifact-dir',str(folder),'--router-worker-counts','1','--native-runtime-thread-counts','1','--workload-timeout-ms','300000']
 run_env=os.environ.copy();run_env['CONNECTANUM_NATIVE_LIB']=str(libs[name])
 started=time.monotonic()
 with (out/f'{i}-{name}.log').open('w') as log:
  subprocess.run(command,cwd=root,env=run_env,stdout=log,stderr=subprocess.STDOUT,check=True)
 with (folder/'gate.log').open('w') as log:
  gate=subprocess.run(['bin/check-bench-artifacts','--summary',str(folder/'results.summary.json'),'--policy','native/bench/artifact_gate/wamp_websocket_fragmentation_throughput.json'],cwd=root,stdout=log,stderr=subprocess.STDOUT)
 summary=json.loads((folder/'results.summary.json').read_text());assert len(summary['workloads'])==24
 row={'index':i,'version':name,'elapsedSeconds':time.monotonic()-started,'gateExitCode':gate.returncode,'workloads':summary['workloads']};results.append(row)
 assert frozen=={str(p):sha(p) for p in inputs}
 print(json.dumps({'index':i,'version':name,'gateExitCode':gate.returncode,'lifeMbps':{w['workload']:w['lifecycle_throughput_mbps'] for w in summary['workloads'] if 'tls_pubsub_json' in w['workload']}}),flush=True)
comparison={}
for workload in [w['workload'] for w in results[0]['workloads']]:
 values={name:{metric:statistics.median(next(w for w in r['workloads'] if w['workload']==workload)[metric] for r in results if r['version']==name) for metric in ['throughput_mbps','lifecycle_throughput_mbps']} for name in libs}
 comparison[workload]=values
receipt={'qualified':False,'scope':'Same-host ABBA, all 24 original fragmentation workloads, default source-mode Dart worker, explicit original throughput and counter policy. Full original diagnostics are a separate step.','baselineCommit':baseline_ref,'candidateCommit':subprocess.check_output(['git','rev-parse','HEAD'],text=True).strip(),'nativeLibraries':{k:{'path':str(v),'sha256':sha(v)} for k,v in libs.items()},'frozen':True,'sameTransportDependencyLock':True,'sameDartSources':True,'results':results,'medians':comparison}
(out/'receipt.json').write_text(json.dumps(receipt,indent=2)+'\n')
