"""Private same-host startup comparison; every baseline retains original45s."""
import hashlib,json,os,subprocess,time
from pathlib import Path
root=Path.cwd();out=root/'out/mcp-baseline-matched';out.mkdir(parents=True,exist_ok=True)
support=root/'packages/connectanum_router/test/support/router_example.dart'
original=support.read_text();candidate=original.replace("        'run',\n        'packages/connectanum_router/example/router_hosted_mcp.dart',", "        '--disable-dart-dev',\n        'packages/connectanum_router/example/router_hosted_mcp.dart',")
assert candidate!=original
library=Path(os.environ['CONNECTANUM_NATIVE_LIB'])
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
frozen={str(root/n):sha(root/n) for n in subprocess.check_output(['git','ls-files','-z'],text=True).split('\0') if n and (root/n).is_file() and root/n!=support}
frozen[str(library)]=sha(library)
rows=[]
try:
 for i,version in enumerate(['dart-run','direct-source','direct-source','dart-run']):
  support.write_text(original if version=='dart-run' else candidate)
  started=time.monotonic();folder=out/f'{i}-{version}'
  with (out/f'{i}-{version}.log').open('w') as log:
   p=subprocess.run(['bin/test-mutations','--target','mcp','--baseline-only','--output',str(folder)],stdout=log,stderr=subprocess.STDOUT)
  report=json.loads((folder/'mutation-report.json').read_text());target=report['targets'].get('mcp',{})
  row={'index':i,'invocation':version,'exitCode':p.returncode,'elapsedSeconds':time.monotonic()-started,'commandDeadline':report['executionTimeoutSeconds'],'sourceHashes':target.get('sourceHashes'),'testHashes':target.get('testHashes'),'supportHashes':target.get('supportHashes'),'baseline':target.get('baseline'),'restoredBaseline':target.get('restoredBaseline')}
  for name in ['mcp-baseline.log','mcp-restored-baseline.log']:
   if not (folder/name).is_file():continue
   lines=(folder/name).read_text().splitlines();events=[]
   for line in lines:
    try:event=json.loads(line)
    except ValueError:continue
    events.append(event)
   row[name]={'sha256':sha(folder/name),'lastMachineMilliseconds':max((e.get('time',0) for e in events),default=0),'success':any(e.get('type')=='done' and e.get('success') for e in events),'traces':[s for s in lines if s.startswith('MCP_STARTUP_TRACE')]}
  assert all(sha(Path(n))==h for n,h in frozen.items())
  assert support.read_text()==(original if version=='dart-run' else candidate)
  rows.append(row)
  receipt={'qualified':False,'scope':'Same-host ABBA clean and restored unmutated MCP baselines; original test command, scope, concurrency2, 45s execution deadline, public example OS process and all selfsmokes. Source compilation remains inside the deadline. Native prebuilt library identical. Not mutation qualification.','nativeLibrarySha256':sha(library),'rows':rows}
  (out/'receipt.json').write_text(json.dumps(receipt,indent=2)+'\n')
  print(json.dumps({k:v for k,v in row.items() if k not in ['sourceHashes','testHashes','supportHashes']}),flush=True)
finally:
 support.write_text(original)
