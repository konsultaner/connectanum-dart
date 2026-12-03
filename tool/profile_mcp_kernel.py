#!/usr/bin/env python3
"""Private same-runner baseline experiment; not a production CI replacement."""
import collections, hashlib, json, os, pathlib, re, subprocess, sys, time

root = pathlib.Path.cwd()
out = root / 'out/mcp-kernel-profile'
out.mkdir(parents=True, exist_ok=False)
baseline = os.environ.get('BASELINE_REF', '')
assert re.fullmatch('[0-9a-f]{40}', baseline)
before = pathlib.Path(os.environ['RUNNER_TEMP']) / 'mcp-source-baseline'
subprocess.run(['git', 'worktree', 'add', '--detach', str(before), baseline], check=True)
library = root / 'out/shared-native/libct_ffi.so'
manifest = json.loads((library.parent / 'manifest.json').read_text())
sha = lambda p: hashlib.sha256(p.read_bytes()).hexdigest()
assert sha(library) == manifest['librarySha256'] == 'a790d64699e5b912dee4bc5b43dc787ab78d4d0917d2cc972aebcf2940b4f848'
assert manifest['cargoLockSha256'] == '5371dede4aa23ae3a6962d9319f777b35ba10aabaa0c540afe54e9a82e6f3541'
graphs = []
for repo in [before, root]:
    for name, digest in manifest['sourceHashes'].items():
        assert sha(repo / name) == digest, name
    (repo / 'native/transport/Cargo.lock').write_bytes((library.parent / 'Cargo.lock').read_bytes())
    subprocess.run(['dart', 'pub', 'get'], cwd=repo, check=True)
    deps = json.loads(subprocess.check_output(['dart', 'pub', 'deps', '--json'], cwd=repo))
    graphs.append(sorted((p['name'], p['version'], p['source']) for p in deps['packages']))
assert graphs[0] == graphs[1]
(out / 'resolved-package-graph.json').write_text(json.dumps(graphs[0], indent=2))

def snapshot(repo):
    names = subprocess.check_output(['git', 'ls-files', '-z'], cwd=repo).decode().split('\0')
    names += ['pubspec.lock', 'native/transport/Cargo.lock']
    return {n: sha(repo / n) for n in names if n and (repo / n).is_file()}

records = []
env = os.environ.copy()
env['CONNECTANUM_NATIVE_LIB'] = str(library)
for index, (mode, repo) in enumerate([('source', before), ('kernel', root), ('kernel', root), ('source', before)]):
    initial = snapshot(repo)
    target = out / f'{index}-{mode}'
    started = time.monotonic()
    with (out / f'{index}-{mode}.log').open('w') as log:
        result = subprocess.run([sys.executable, 'tool/run_dart_mutations.py', '--target', 'mcp', '--baseline-only', '--output', str(target)], cwd=repo, env=env, stdout=log, stderr=subprocess.STDOUT, timeout=180)
    report = json.loads((target / 'mutation-report.json').read_text())
    t = report['targets']['mcp']
    assert report['executionTimeoutSeconds'] == 45 and report['gate']['threshold'] == 95
    assert t['generated'] == t['selected'] == len(t['inventory']) == 2263
    assert snapshot(repo) == initial
    assert sha(library) == manifest['librarySha256']
    record = dict(index=index, mode=mode, commit=report['commit'], exitCode=result.returncode, elapsedSeconds=time.monotonic()-started, baseline=t['baseline'], restored=t.get('restoredBaseline'), generated=t['generated'], frozenInputs=True, librarySha256=sha(library))
    records.append(record)
    (out / 'receipt.json').write_text(json.dumps(dict(records=records, sameResolvedPackageGraph=True, original45sDeadline=True, original95Threshold=True, sourceMutationInventoryUnchanged=True), indent=2)+'\n')
    print(json.dumps(record), flush=True)
    if mode == 'kernel':
        assert result.returncode == 0 and t['baseline'] == t['restoredBaseline'] == 'survived'

# Inspect every complete candidate baseline's reporter; do not infer success
# from a partial report or a process that omitted test completion.
for record in records:
    if record['mode'] != 'kernel':
        continue
    for suffix in ['baseline', 'restored-baseline']:
        path = out / f"{record['index']}-kernel" / f'mcp-{suffix}.log'
        events = [json.loads(line) for line in path.read_text().splitlines() if line.startswith('{')]
        done = [x for x in events if x.get('type') == 'done']
        assert done and all(x['success'] for x in done)
