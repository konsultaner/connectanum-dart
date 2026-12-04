"""PRIVATE software CPU samples; retain original AOT path/counts; never qualify."""
import hashlib,json,shutil,subprocess,tomllib
from pathlib import Path
root=Path.cwd();out=root/'out/tls-pubsub-cpu';out.mkdir(parents=True)
native=root/'native/transport/target/ffi-test/release/libct_ffi.so';driver=root/'native/bench/target/release/http_stream';worker_dir=out/'worker'
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
subprocess.run(['dart','build','cli','--target','bin/wamp_client_worker.dart','--output',str(worker_dir)],cwd=root/'packages/connectanum_bench',check=True)
worker=worker_dir/'bundle/bin/wamp_client_worker'
source=(root/'native/bench/scenarios/wamp_websocket_fragmentation_throughput.toml').read_text();blocks=source.split('[[workloads]]')
names=['websocket_tls_pubsub_'+codec+'_4m_native_'+form for codec in ['json','cbor'] for form in ['contiguous','fragmented_4k']]
selected=[b for b in blocks[1:] if tomllib.loads('[[workloads]]'+b)['workloads'][0]['name'] in names]
scenario=out/'exact-original-cases.toml';scenario.write_text(blocks[0]+''.join('[[workloads]]'+b for b in selected));assert tomllib.loads(scenario.read_text())['workloads']==[w for w in tomllib.loads(source)['workloads'] if w['name'] in names]
inputs=[native,driver,worker,worker_dir/'bundle/lib/libdartaotwamp_client_worker.so',scenario,root/'native/transport/Cargo.lock',root/'packages/connectanum_bench/lib/src/wamp_workload_runner.dart'];frozen={str(p.relative_to(root)):sha(p) for p in inputs}
shutil.copy2(root/'native/transport/Cargo.lock',out/'actual-native-Cargo.lock')
for name,cmd in [('rustc',['rustc','--version','--verbose']),('cargo',['cargo','--version']),('dart',['dart','--version']),('gprofng',['gprofng','--version'])]:
 p=subprocess.run(cmd,capture_output=True,text=True,check=True);(out/(name+'-version.txt')).write_text(p.stdout+p.stderr)
experiment=out/'software-clock.er';command=['gprofng','collect','app','-p','1','-h','off','-F','on','-a','on','-o',str(experiment),str(driver),'--native-lib',str(native),'--scenario',str(scenario),'--results',str(out/'results.jsonl'),'--artifact-dir',str(out),'--router-worker-counts','1','--native-runtime-thread-counts','1','--workload-timeout-ms','300000','--wamp-worker-executable',str(worker)]
with (out/'run.log').open('w') as log:p=subprocess.run(command,stdout=log,stderr=subprocess.STDOUT)
receipt=dict(diagnosticOnly=True,canonicalQualification=False,symbolsOnlyInstrumentationChange=True,libcSha256=sha(Path('/usr/lib/x86_64-linux-gnu/libc.so.6')),command=command,exitCode=p.returncode,frozenInputs=frozen,sourceCommit=subprocess.check_output(['git','rev-parse','HEAD'],text=True).strip());(out/'receipt.json').write_text(json.dumps(receipt,indent=2))
assert p.returncode==0
for suffix,report in [('flat','-functions'),('callgraph','-calltree')]:
 with (out/(suffix+'.txt')).open('w') as log:subprocess.run(['gprofng','display','text','-limit','400',report,str(experiment)],stdout=log,stderr=subprocess.STDOUT,check=True)
assert frozen=={str(p.relative_to(root)):sha(p) for p in inputs}
shutil.copy2(native,out/'actual-native-libct_ffi.so')
sdk=Path(shutil.which('dart')).resolve().parent
for name in ['dart','dartvm','dartaotruntime']:
 p=sdk/name
 if p.is_file():shutil.copy2(p,out/('actual-sdk-'+name))
