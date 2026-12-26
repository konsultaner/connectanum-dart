#!/usr/bin/env python3
"""Compare downloaded, successful CI runs for an orchestration-only change."""
import argparse
import collections
import hashlib
import json
from pathlib import Path
import re
import subprocess

import check_coverage
import merge_dart_mutation_shards as merger
import run_dart_mutations as runner


LCOV = {
    'dart-vm-coverage/lcov.info': 'library',
    'dart-vm-coverage/packaging-lcov.info': 'packaging',
    'core-browser-coverage/lcov.info': 'library',
    'app-shared-vm-coverage/lcov.info': 'application',
    'app-shared-chrome-coverage/lcov.info': 'application',
}


def compare_lines(before, after, scope):
    def lines(path):
        return {(name, number): hits > 0
                for name, entries in check_coverage.read_lcov([path], scope).items()
                for number, hits in entries.items()}
    original, candidate = lines(before), lines(after)
    if not original or original.keys() != candidate.keys():
        raise ValueError(f'{after}: empty or different measured line inventory')
    return [f'{after}: lost {name}:{number}' for (name, number), hit in original.items()
            if hit and not candidate[name, number]]


def checked_outcomes(name, target):
    rows = target['outcomes']
    outcomes = {row['id']: row for row in rows}
    if (len(outcomes) != len(rows) or len(rows) != target['selected']
            or any(row['status'] not in ('killed', 'survived', 'compileError')
                   or not row['mutationInputUnchanged'] for row in rows)
            or target['baseline'] != 'survived' or target['restoredBaseline'] != 'survived'
            or target['baselineExitCode'] != 0 or target['restoredBaselineExitCode'] != 0
            or not target['gatePassed'] or not runner.passes_assertion_gate(runner.summarize(rows), 95)):
        raise ValueError(f'{name}: incomplete, duplicate or unsuccessful mutation outcomes')
    return outcomes


def executed_cases(directory, outcome):
    """Reaudit the raw reporter stream, retaining duplicate names and per-case assertions."""
    filename = outcome['log']
    if not filename or Path(filename).name != filename:
        raise ValueError('Unsafe log path')
    raw = (directory / filename).read_bytes()
    if hashlib.sha256(raw).hexdigest() != outcome['logSha256']:
        raise ValueError(f'{filename}: wrong raw evidence digest')
    log = raw.decode()
    last = log.rsplit('\n{"type": "connectanumTestCommand"', 1)[-1]
    if (runner.classify(outcome['exitCode'], last) != outcome['status']
            or runner.kill_evidence(outcome['status'], log) != outcome.get('killEvidence')):
        raise ValueError(f'{filename}: incompatible raw test evidence')
    cases = collections.Counter()
    suites, tests = {}, {}
    version = None
    for event in runner.machine_events(log):
        kind = event.get('type')
        if kind == 'start':
            version = (event['runnerVersion'], event['protocolVersion'])
            suites.clear()
            tests.clear()
        elif kind == 'suite':
            suite = event['suite']
            suites[suite['id']] = (suite['path'], suite['platform'])
        elif kind == 'testStart':
            test = event['test']
            tests[test['id']] = (version, *suites[test['suiteID']], test['name'])
        elif kind == 'testDone' and not event.get('hidden'):
            cases[tests[event['testID']], 'completed', bool(event.get('skipped'))] += 1
        elif kind == 'error' and event.get('isFailure') is True:
            cases[tests[event['testID']], 'assertion', False] += 1
    if not cases or not version:
        raise ValueError(f'{filename}: no completed test evidence')
    return cases


def compare_target(name, before, after, directories=None):
    for target in (before, after):
        if not all(target.get(key) for key in ('sources', 'tests', 'sourceHashes', 'testHashes',
                                               'resolvedTests', 'testCommands', 'platform', 'testRunner')):
            raise ValueError(f'{name}: missing source or test fingerprints')
    if any(before.get(field) != after.get(field) for field in merger.TARGET_PROVENANCE):
        raise ValueError(f'{name}: source, test, command or mutation scope changed')
    original = checked_outcomes(name, before)
    candidate = checked_outcomes(name, after)
    if original.keys() != candidate.keys():
        raise ValueError(f'{name}: mutation IDs changed')
    losses = []
    for identifier, old in original.items():
        new = candidate[identifier]
        if directories:
            lost = executed_cases(directories[0], old) - executed_cases(directories[1], new)
            if lost:
                losses.append(f'{name}/{identifier}: lost completed cases or assertions: {lost}')
        if (new['mutatedSourceSha256'] != old['mutatedSourceSha256']
                or new.get('equivalence') != old.get('equivalence')
                or (new['status'] == 'compileError') != (old['status'] == 'compileError')):
            raise ValueError(f'{name}/{identifier}: changed mutation or viable denominator')
        if old['status'] == 'killed' and new['status'] != 'killed':
            losses.append(f'{name}/{identifier}: lost kill')
        elif (old.get('killEvidence', {}).get('cause') in ('assertion', 'mixed')
              and new.get('killEvidence', {}).get('cause') not in ('assertion', 'mixed')):
            losses.append(f'{name}/{identifier}: lost assertion kill')
    return losses


def read_report(path, targets, commit):
    report = json.loads(path.read_text(), object_pairs_hook=runner.unique_json_object)
    if (report['commit'] != commit or report['scope'] != targets
            or set(report['targets']) != set(targets) or not report['complete']
            or report['baselineOnly'] or report['gate'] != {
                'metric': 'adjustedAssertionScoreLowerBound', 'threshold': 95, 'passed': True}):
        raise ValueError(f'{path}: wrong commit, targets, completion or gate')
    return report


def runner_hashes(before, after):
    if not all(re.fullmatch('[a-f0-9]{40}', sha) for sha in (before, after)):
        raise ValueError('Runner comparisons require full Git commit IDs')
    changed = subprocess.check_output([
        'git', 'diff', '--name-only', before, after, '--', 'packages', 'examples', 'native',
        'pubspec.yaml', 'dart_test.yaml', 'tool/dart_mutations.dart', 'tool/mutation_targets.json',
        'tool/mutation_equivalents.json', 'tool/ci_mutation_groups.json', 'tool/coverage*policy.json',
        'bin/test-coverage', 'bin/test-browser-coverage', 'bin/test-app-shared-coverage',
    ], cwd=runner.ROOT)
    if changed:
        raise ValueError('Tested inputs changed: ' + changed.decode(errors='replace'))
    return tuple(hashlib.sha256(subprocess.check_output(
        ['git', 'show', sha + ':tool/run_dart_mutations.py'], cwd=runner.ROOT)).hexdigest()
        for sha in (before, after))


def matching_provenance(before, after, hashes):
    recorded = before['runnerSha256'], after['runnerSha256']
    if hashes is None:
        if recorded[0] != recorded[1]:
            return False
    elif recorded != hashes:
        return False
    return all(before[key] == after[key] for key in merger.PROVENANCE
               if key not in ('commit', 'runnerSha256'))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--verify-runner-change', action='store_true',
                        help='Pin each runner to its Git revision and check identical test inputs')
    for side in ('before', 'after'):
        parser.add_argument('--' + side, type=Path, required=True)
        parser.add_argument('--' + side + '-sha', required=True)
    args = parser.parse_args()
    if args.before.resolve() == args.after.resolve() or args.before_sha == args.after_sha:
        parser.error('Supply two different artifact directories and commits')
    hashes = runner_hashes(args.before_sha, args.after_sha) if args.verify_runner_change else None
    groups = json.loads((runner.ROOT / 'tool/ci_mutation_groups.json').read_text())
    groups['mcp-aggregate'] = ['mcp-library']
    losses = []
    for filename, scope in LCOV.items():
        losses.extend(compare_lines(args.before / filename, args.after / filename, scope))
    for group, names in groups.items():
        path = Path('mutations-' + group) / 'mutation-report.json'
        before = read_report(args.before / path, names, args.before_sha)
        after = read_report(args.after / path, names, args.after_sha)
        if not matching_provenance(before, after, hashes):
            raise ValueError(f'{path}: changed mutation runner, configuration or deadline')
        for name in names:
            directories = (args.before / path.parent, args.after / path.parent) if hashes else None
            losses.extend(compare_target(name, before['targets'][name], after['targets'][name], directories))
    if losses:
        raise SystemExit('\n'.join(losses))
    print(f'No lost covered lines or mutation kills: {len(LCOV)} LCOV reports, '
          f'{sum(map(len, groups.values()))} mutation targets.')


if __name__ == '__main__':
    main()
