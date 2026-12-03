import datetime,hashlib,json,os,subprocess,sys
from pathlib import Path
root=Path.cwd();out=root/'out/native-json-coverage';out.mkdir(parents=True,exist_ok=False)
run=lambda *args:subprocess.check_output(['git',*args],cwd=root,text=True).strip()
def snapshot():
 names=set(subprocess.check_output(['git','ls-files','-z','--cached','--others','--exclude-standard'],cwd=root).decode().split('\0'))-{''}
 names.update(n for n in ['pubspec.lock','native/transport/Cargo.lock','native/bench/Cargo.lock'] if (root/n).is_file())
 return {n:hashlib.sha256((root/n).read_bytes()).hexdigest() for n in sorted(names) if (root/n).is_file()}
assert not run('status','--porcelain');ref=run('rev-parse','HEAD');before=snapshot()
r={'head':ref,'startedAtUtc':datetime.datetime.now(datetime.timezone.utc).isoformat(),'inputHashes':before,'stages':[]};receipt=out/'receipt.json';receipt.write_text(json.dumps(r,indent=2)+'\n')
for name,cmd,var,directory in [('cargo','bin/test-native-coverage','CONNECTANUM_NATIVE_COVERAGE_DIR','cargo'),('ffi','bin/test-native-ffi-coverage','CONNECTANUM_NATIVE_FFI_COVERAGE_DIR','ffi')]:
 env=os.environ.copy();env[var]=str(out/directory)
 for k in ['CONNECTANUM_NATIVE_LIB','CONNECTANUM_CI_NATIVE_DIR']:env.pop(k,None)
 print(json.dumps({'stage':name,'startedAtUtc':datetime.datetime.now(datetime.timezone.utc).isoformat()}),flush=True)
 with (out/(name+'.log')).open('w') as f:p=subprocess.run([cmd],cwd=root,env=env,stdout=f,stderr=subprocess.STDOUT)
 row={'stage':name,'exitCode':p.returncode,'completedAtUtc':datetime.datetime.now(datetime.timezone.utc).isoformat()};r['stages'].append(row);receipt.write_text(json.dumps(r,indent=2)+'\n');print(json.dumps(row),flush=True)
 if p.returncode:break
after=snapshot();r.update(completedAtUtc=datetime.datetime.now(datetime.timezone.utc).isoformat(),changedFiles=[n for n in sorted(set(before)|set(after)) if before.get(n)!=after.get(n)],sourceFrozen=before==after,headUnchanged=run('rev-parse','HEAD')==ref,cleanAfter=not run('status','--porcelain'))
r['passed']=len(r['stages'])==2 and all(s['exitCode']==0 for s in r['stages']) and r['sourceFrozen'] and r['headUnchanged'] and r['cleanAfter'];receipt.write_text(json.dumps(r,indent=2)+'\n');print(json.dumps({k:v for k,v in r.items() if k!='inputHashes'}),flush=True);sys.exit(0 if r['passed'] else 1)
