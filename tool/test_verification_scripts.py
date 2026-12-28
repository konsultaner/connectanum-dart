#!/usr/bin/env python3
"""Regression checks for repository verification scripts."""

from __future__ import annotations

import json
import os
import re
import shutil
import subprocess
import tempfile
import textwrap
import unittest
from pathlib import Path


REPO_ROOT = Path(__file__).resolve().parents[1]
BOOTSTRAP = REPO_ROOT / "bin" / "bootstrap"
COMMON = REPO_ROOT / "bin" / "common.sh"
CONNECTANUM_ROUTER = REPO_ROOT / "bin" / "connectanum-router"
CONNECTANUM_ROUTER_ALIAS = REPO_ROOT / "bin" / "connectanum_router"
CONNECTANUM_ROUTER_PACKAGE_BIN = (
    REPO_ROOT / "packages" / "connectanum_router" / "bin" / "connectanum_router.dart"
)
CONNECTANUM_ROUTER_PACKAGE_PUBSPEC = (
    REPO_ROOT / "packages" / "connectanum_router" / "pubspec.yaml"
)
CONNECTANUM_ROUTER_PACKAGE_LIB = (
    REPO_ROOT / "packages" / "connectanum_router" / "lib"
)
CONNECTANUM_ROUTER_SETTINGS = (
    CONNECTANUM_ROUTER_PACKAGE_LIB / "src" / "router" / "config" / "router_settings.dart"
)
CONNECTANUM_BENCH_PACKAGE_BIN = (
    REPO_ROOT / "packages" / "connectanum_bench" / "bin" / "router_bench.dart"
)
CONNECTANUM_BENCH_SERVICE_BIN = (
    REPO_ROOT
    / "packages"
    / "connectanum_bench"
    / "bin"
    / "bench_router_service.dart"
)
CONNECTANUM_BENCH_WORKER_BIN = (
    REPO_ROOT
    / "packages"
    / "connectanum_bench"
    / "bin"
    / "wamp_client_worker.dart"
)
CONNECTANUM_BENCH_PACKAGE_PUBSPEC = (
    REPO_ROOT / "packages" / "connectanum_bench" / "pubspec.yaml"
)
PACKAGE_NATIVE_ARTIFACT = REPO_ROOT / "bin" / "package-native-artifact"
TEST_ALL = REPO_ROOT / "bin" / "test-all"
TEST_FAST = REPO_ROOT / "bin" / "test-fast"
TEST_WAMP_APP = REPO_ROOT / "bin" / "test-wamp-app"
VERIFY = REPO_ROOT / "bin" / "verify"


class VerificationScriptsTest(unittest.TestCase):
    def run_vm_coverage_probe(self, failed_suite: str = ''):
        source = (REPO_ROOT / 'bin/test-coverage').read_text()
        commands = 'run_package_coverage() {' + source.split(
            'run_package_coverage() {', 1
        )[1].split('\nreport_on=()', 1)[0]
        with tempfile.TemporaryDirectory(prefix='VM coverage launcher ') as temp:
            root = Path(temp)
            fake = root / 'dart'
            fake.write_text('#!/usr/bin/env python3\n' + textwrap.dedent('''\
                import json, os, sys
                args = sys.argv[1:]
                with open(os.environ['TASK_COVERAGE_LOG'], 'a') as output:
                    output.write(json.dumps({'args': args, 'cwd': os.getcwd(),
                        'forward': os.environ.get('CONNECTANUM_FORWARD_NATIVE_PUBLISH')}) + '\\n')
                suite = os.environ['TASK_FAILED_SUITE']
                sys.exit(73 if suite and suite in args else 0)
                '''))
            fake.chmod(0o755)
            log = root / 'commands.jsonl'
            environment = dict(os.environ, PATH=str(root) + os.pathsep + os.environ['PATH'],
                               TASK_COVERAGE_LOG=str(log), TASK_FAILED_SUITE=failed_suite,
                               TASK_COVERAGE_ROOT=str(root), TASK_REPO_ROOT=str(REPO_ROOT))
            result = subprocess.run(['bash', '-c', 'set -euo pipefail\n'
                + 'ROOT_DIR="$TASK_REPO_ROOT"\ncoverage_root="$TASK_COVERAGE_ROOT"\n'
                + commands], env=environment, text=True, capture_output=True, timeout=20)
            rows = [json.loads(line) for line in log.read_text().splitlines()] if log.exists() else []
            return result, rows

    def test_vm_coverage_retains_complete_flatbuffers_and_copy_metrics_suites(self):
        result, rows = self.run_vm_coverage_probe()
        self.assertEqual(result.returncode, 0, result.stderr)
        reports = []
        for package, suite, label in (
            ('connectanum_client', 'dart_transport_copy_metrics_test.dart', 'copy_metrics'),
            ('connectanum_client', 'transport/flatbuffers_transport_profile_vm_test.dart', 'flatbuffers_profile'),
            ('connectanum_client', 'transport/native/native_owned_segments_test.dart', 'owned_segments'),
            ('connectanum_client', 'transport/native/flatbuffers_profile_test.dart', 'flatbuffers_native_profile'),
            ('connectanum_client', 'transport/native/flatbuffers_websocket_network_test.dart', 'flatbuffers_websocket'),
            ('connectanum_client', 'transport/native/native_flatbuffer_frame_test.dart', 'flatbuffers_frames'),
            ('connectanum_router', 'router_flatbuffers_native_test.dart', 'flatbuffers_native'),
            ('connectanum_router', 'router_flatbuffers_session_ppt_test.dart', 'flatbuffers_ppt'),
        ):
            with self.subTest(suite=suite):
                matches = [row for row in rows if f'test/{suite}' in row['args']
                           and (package != 'connectanum_router' or row['forward'] == '1')]
                self.assertEqual(len(matches), 1)
                row = matches[0]
                self.assertEqual(row['cwd'], str(REPO_ROOT / 'packages' / package))
                for option in ('--name', '--tags', '--exclude-tags'):
                    self.assertFalse(any(arg == option or arg.startswith(option + '=') for arg in row['args']))
                report = next(arg for arg in row['args'] if arg.startswith('--coverage='))
                self.assertTrue(report.endswith(f'/raw/{package}_{label}'))
                reports.append(report)
        self.assertEqual(len(set(reports)), len(reports))

    def test_vm_coverage_propagates_added_suite_failures(self):
        for suite in ('transport/native/native_owned_segments_test.dart',
                      'router_flatbuffers_session_ppt_test.dart'):
            with self.subTest(suite=suite):
                result, rows = self.run_vm_coverage_probe(f'test/{suite}')
                self.assertEqual(result.returncode, 73)
                self.assertIn(f'test/{suite}', rows[-1]['args'])

    def run_router_coverage_probe(self, *, script: str | None = None,
                                 shared_exit: int = 0, isolated_exit: int = 0):
        source = script or (REPO_ROOT / "bin/test-coverage").read_text()
        package_function = "run_package_coverage() {" + source.split(
            "run_package_coverage() {", 1
        )[1].split("\n}", 1)[0] + "\n}"
        marker = "run_package_coverage \\\n  connectanum_router \\\n"
        commands = marker + source.split(marker, 1)[1].split(
            "printf 'Collecting zero-copy Dart VM coverage", 1
        )[0]
        with tempfile.TemporaryDirectory(prefix="router coverage process ") as temp:
            root = Path(temp)
            fake = root / "dart"
            fake.write_text("#!/usr/bin/env python3\n" + textwrap.dedent("""\
                import json, os, sys
                args = sys.argv[1:]
                with open(os.environ['TASK_COVERAGE_LOG'], 'a') as output:
                    output.write(json.dumps({'pid': os.getpid(), 'args': args,
                                             'cwd': os.getcwd()}) + '\\n')
                if 'test/remote_auth_integration_test.dart' in args:
                    sys.exit(int(os.environ['TASK_ISOLATED_EXIT']))
                if '--exclude-tags' not in args or 'remote_auth_integration' not in args[args.index('--exclude-tags') + 1]:
                    sys.exit(79)
                sys.exit(int(os.environ['TASK_SHARED_EXIT']))
                """))
            fake.chmod(0o755)
            log = root / "commands.jsonl"
            environment = dict(os.environ, PATH=str(root) + os.pathsep + os.environ['PATH'],
                               TASK_COVERAGE_LOG=str(log), TASK_SHARED_EXIT=str(shared_exit),
                               TASK_ISOLATED_EXIT=str(isolated_exit), TASK_COVERAGE_ROOT=str(root))
            result = subprocess.run(["bash", "-c", 'set -euo pipefail\n'
                + 'ROOT_DIR="$TASK_REPO_ROOT"\ncoverage_root="$TASK_COVERAGE_ROOT"\n'
                + package_function + '\n' + commands],
                env=dict(environment, TASK_REPO_ROOT=str(REPO_ROOT)),
                text=True, capture_output=True, timeout=20)
            rows = [json.loads(line) for line in log.read_text().splitlines()] if log.exists() else []
            return result, rows

    def test_router_coverage_isolates_runtime_owner_and_retains_both_raw_reports(self):
        result, rows = self.run_router_coverage_probe()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(len(rows), 2)
        self.assertNotEqual(rows[0]['pid'], rows[1]['pid'])
        self.assertIn('test', rows[0]['args'])
        self.assertIn('zero_copy_publish || remote_auth_integration', rows[0]['args'])
        self.assertIn('test/remote_auth_integration_test.dart', rows[1]['args'])
        self.assertNotIn('--name', rows[1]['args'])
        self.assertNotIn('--exclude-tags', rows[1]['args'])
        reports = [next(arg for arg in row['args'] if arg.startswith('--coverage=')) for row in rows]
        self.assertTrue(reports[0].endswith('/raw/connectanum_router'))
        self.assertTrue(reports[1].endswith('/raw/connectanum_router_remote_auth'))
        self.assertEqual([row['cwd'] for row in rows], [str(REPO_ROOT / 'packages/connectanum_router')] * 2)

    def test_router_coverage_does_not_hide_shared_or_isolated_failure(self):
        for shared, isolated, calls in ((71, 0, 1), (0, 72, 2)):
            with self.subTest(shared=shared, isolated=isolated):
                result, rows = self.run_router_coverage_probe(shared_exit=shared, isolated_exit=isolated)
                self.assertEqual(result.returncode, shared or isolated)
                self.assertEqual(len(rows), calls)

    def run_fast_client_runtime_probe(self, *, explicit: bool, supported: bool = True,
                                      build_exit: int = 0) -> subprocess.CompletedProcess:
        function = "run_client_fast_tests() {" + TEST_FAST.read_text().split(
            "run_client_fast_tests() {", 1
        )[1].split("run_bench_vm_tests() {", 1)[0]
        script = f'''
set -euo pipefail
source "{COMMON}"
native_runtime_supported() {{ return {0 if supported else 1}; }}
ensure_rust_env() {{ return 0; }}
ensure_native_lib_env() {{ export CONNECTANUM_NATIVE_LIB="production-library"; }}
build_native_ffi_test_release() {{
  printf 'ffi-test-build\\n'
  if [[ {build_exit} -ne 0 ]]; then return {build_exit}; fi
  export CONNECTANUM_NATIVE_LIB="oracle-library"
}}
dart() {{
  if [[ "$*" == *native_owned_buffer_test.dart* ]]; then
    printf 'owner-oracles=%s\\n' "${{CONNECTANUM_NATIVE_LIB:-unset}}"
    [[ "${{CONNECTANUM_NATIVE_LIB:-}}" == "oracle-library" ]] || return 79
  fi
}}
{function}
run_client_fast_tests
'''
        environment = dict(os.environ)
        environment.pop("CONNECTANUM_NATIVE_LIB", None)
        if explicit:
            environment["CONNECTANUM_NATIVE_LIB"] = "production-library"
        return subprocess.run(["bash", "-c", script], cwd=REPO_ROOT, env=environment,
                              text=True, capture_output=True, timeout=30)

    @unittest.skipIf(os.name == "nt", "The verification launcher requires Bash")
    def test_fast_owner_oracles_prepare_test_library_after_production_package(self):
        for explicit in (False, True):
            with self.subTest(explicit=explicit):
                result = self.run_fast_client_runtime_probe(explicit=explicit)
                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                self.assertEqual(result.stdout.count("ffi-test-build"), 1, result.stdout)
                self.assertIn("owner-oracles=oracle-library", result.stdout)

    @unittest.skipIf(os.name == "nt", "The verification launcher requires Bash")
    def test_fast_test_library_build_failure_is_not_a_native_skip(self):
        result = self.run_fast_client_runtime_probe(explicit=True, build_exit=37)
        self.assertEqual(result.returncode, 37, result.stdout + result.stderr)
        self.assertNotIn("owner-oracles=", result.stdout)

    @unittest.skipIf(os.name == "nt", "The verification launcher requires Bash")
    def test_fast_unsupported_platform_keeps_native_skip(self):
        result = self.run_fast_client_runtime_probe(explicit=True, supported=False)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertNotIn("ffi-test-build", result.stdout)
        self.assertNotIn("owner-oracles=", result.stdout)

    def test_session_key_selection_regressions_run_in_vm_browser_and_coverage(self):
        filename = "session_e2ee_key_selection_test.dart"
        for path in (TEST_FAST, TEST_ALL):
            with self.subTest(script=path.name, runtime="vm"):
                self.assertIn(f"dart test packages/connectanum_client/test/{filename}", path.read_text())
        for path in (TEST_ALL, REPO_ROOT / "bin/test-browser-coverage"):
            with self.subTest(script=path.name, runtime="browser"):
                self.assert_client_browser_suites_selected(path.read_text())
                client = path.read_text().split("cd packages/connectanum_client", 1)[1]
                self.assertIn(f"test/{filename}", client)
        coverage = (REPO_ROOT / "bin/test-coverage").read_text()
        self.assertIn(
            f"run_package_coverage connectanum_client connectanum_client_e2ee_key_selection test/{filename}",
            coverage,
        )

    def test_portable_file_suites_run_in_vm_and_browser_gates(self):
        for name in ('metadata', 'digest'):
            filename = f'file_transfer_{name}_test.dart'
            for path in (TEST_FAST, TEST_ALL):
                self.assertIn(f'dart test packages/connectanum_client/test/{filename}', path.read_text())
            for path in (TEST_ALL, REPO_ROOT / 'bin/test-browser-coverage',
                         REPO_ROOT / 'bin/test-coverage'):
                self.assertIn(f'test/{filename}', path.read_text())

    def test_consumer_boundary_regressions_run_in_both_gates(self):
        command = 'python3 tool/test_mcp_consumer_package_boundary.py'
        for path in (TEST_FAST, TEST_ALL):
            with self.subTest(script=path.name):
                script = path.read_text().replace('\"$ROOT_DIR/bin/test-tooling\"', (REPO_ROOT / 'bin/test-tooling').read_text())
                self.assertEqual(script.splitlines().count(command), 1)
                self.assertLess(script.index(command), script.index('\nrun_mcp_client_package_smoke'))

    @unittest.skipIf(os.name == "nt", "The native collector launcher is a POSIX shell script")
    @unittest.skipUnless(shutil.which('cargo'), "The lockfile fixture requires Cargo")
    def test_native_mutation_launcher_pins_lock_before_snapshot(self):
        cases = [(launcher, case) for launcher in
                 ('collect-native-mutations', 'collect-native-mutation-campaign')
                 for case in ('fresh-checkout', 'existing-lock', 'generation-fails')]
        for launcher, case in cases:
            with self.subTest(launcher=launcher, case=case), tempfile.TemporaryDirectory() as temporary:
                root = Path(temporary)
                scripts = root / 'bin'
                scripts.mkdir()
                transport = root / 'native/transport'
                transport.mkdir(parents=True)
                (transport / 'src').mkdir()
                (transport / 'src/lib.rs').write_text('pub fn fixture() {}\n')
                (transport / 'Cargo.toml').write_text(
                    '[package]\nname="lock_fixture"\nversion="0.0.0"\n'
                    'edition="2021"\n[workspace]\n')
                lock = transport / 'Cargo.lock'
                if case == 'existing-lock':
                    lock.write_text('preserve exact lock contents\n')
                shutil.copy2(REPO_ROOT / 'bin' / launcher, scripts)
                (scripts / 'common.sh').write_text('''ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd_repo_root() { cd "$ROOT_DIR"; }
ensure_rust_env() { :; }
''')
                commands = {
                    'test-native-mutation-tools': '#!/usr/bin/env bash\nprintf "tools\\n" >> "$TRACE"\n',
                    'cargo': '''#!/usr/bin/env bash
set -eu
printf '%s\\n' "$1" >> "$TRACE"
if [[ "$1" == generate-lockfile ]]; then
  [[ "$2" == --manifest-path && "$3" == native/transport/Cargo.toml ]]
  [[ "$CASE" != generation-fails ]] || exit 7
  "$REAL_CARGO" "$@" --offline
fi
''',
                    'python3': '''#!/usr/bin/env bash
set -eu
printf 'snapshot\\n' >> "$TRACE"
test -s native/transport/Cargo.lock
[[ "$1" == "$COLLECTOR" ]]
''',
                }
                for name, body in commands.items():
                    command = scripts / name
                    command.write_text(body)
                    command.chmod(0o755)
                trace = root / 'trace'
                result = subprocess.run(
                    ['bash', str(scripts / launcher), '--target', 'core-all'],
                    cwd=root, env={**os.environ, 'PATH': f'{scripts}:{os.environ["PATH"]}',
                                   'TRACE': str(trace), 'CASE': case,
                                   'COLLECTOR': ('tool/run_native_mutation_campaign.py'
                                                 if launcher.endswith('-campaign') else
                                                 'tool/run_native_mutations.py'),
                                   'REAL_CARGO': shutil.which('cargo')},
                    capture_output=True, text=True, timeout=10)
                if case == 'generation-fails':
                    self.assertEqual(result.returncode, 7, result.stdout + result.stderr)
                    self.assertNotIn('snapshot', trace.read_text())
                    self.assertFalse(lock.exists())
                else:
                    self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                    events = trace.read_text().splitlines()
                    self.assertEqual(events.count('generate-lockfile'), int(case == 'fresh-checkout'))
                    self.assertEqual(events[-1], 'snapshot')
                    if case == 'existing-lock':
                        self.assertEqual(lock.read_text(), 'preserve exact lock contents\n')
                    else:
                        self.assertIn('name = "lock_fixture"', lock.read_text())
                        metadata = subprocess.run(
                            [shutil.which('cargo'), 'metadata', '--locked', '--offline',
                             '--format-version', '1', '--no-deps', '--manifest-path',
                             str(transport / 'Cargo.toml')], capture_output=True, text=True, timeout=10)
                        self.assertEqual(metadata.returncode, 0, metadata.stderr)

    def test_wamp_app_budget_preserves_all_runtime_and_coverage_checks(self):
        workflow = (REPO_ROOT / '.github/workflows/dart.yml').read_text()
        job = workflow.split('\n  wamp-app:', 1)[1].split('\n  verify:', 1)[0]
        # Cold hosted runs exceed 20 minutes even with bounded control fixtures.
        budget = int(re.search(r'timeout-minutes: (\d+)', job).group(1))
        self.assertGreaterEqual(budget, 45)
        self.assertIn('run: bin/test-wamp-app', job)
        self.assertEqual(job.count('run: bin/test-app-shared-coverage'), 2)
        self.assertIn('CONNECTANUM_APP_SHARED_COVERAGE_RUNTIME: chrome', job)
        self.assertNotIn('continue-on-error: true', job)

    def test_mutation_job_budgets_allow_complete_campaigns(self):
        workflow = (REPO_ROOT / '.github/workflows/dart.yml').read_text()
        job = workflow.split('\n  mutation-gates:', 1)[1].split('\n  mcp-shards:', 1)[0]
        self.assertIn('fail-fast: false', job)
        budgets = {name: int(minutes) for name, minutes in re.findall(
            r'- group: ([\w-]+)\n            timeout_minutes: (\d+)', job)}
        minimum = {'router-remote-wamp-vm': 45, 'router-config-loader-vm': 45,
            'router-remote-authenticator-vm': 45, 'router-http-auth-vm': 45,
            'core-lazy-web': 90, 'core-metadata-web': 90, 'core-pem-pkcs8-web': 90,
            'core-base64-web': 45, 'client-meta-cache-web': 45,
            'client-message-binding-vm': 90, 'router-message-binding-vm': 90}
        for target, minutes in minimum.items():
            self.assertGreaterEqual(budgets[target], minutes)
        for prefix, target, count, label in (
                ('mcp', 'mcp-library', 10, 'MCP'),
                ('binding', 'router-message-binding-vm', 3, 'Router Binding')):
            with self.subTest(target=target):
                shards = workflow.split(f'\n  {prefix}-shards:', 1)[1].split(
                    f'\n  {prefix}-mutations:', 1)[0]
                gate = workflow.split(f'\n  {prefix}-mutations:', 1)[1].split('\n\n', 1)[0]
                self.assertIn(f'shard: {list(range(count))}', shards)
                self.assertIn(f'name: {label} Mutation Shard ' + '${{ matrix.shard }}', shards)
                self.assertIn('fail-fast: false', shards)
                self.assertIn('timeout-minutes: 90', shards)
                self.assertIn(f'bin/test-mutations --target {target} --shard-index "${{{{ matrix.shard }}}}"', shards)
                self.assertIn(f'needs: {prefix}-shards', gate)
                self.assertIn(f'needs.{prefix}-shards.result', gate)
                self.assertIn('test "$SHARD_RESULT" = success', gate)
                self.assertIn(f'pattern: mutations-{prefix}-shard-*', gate)
                self.assertIn(f'name: mutations-{prefix}-shard-${{{{ matrix.shard }}}}', shards)
                self.assertIn(f'tool/merge_dart_mutation_shards.py --input out/{prefix}-shards', gate)
                for block in (shards, gate):
                    self.assertIn(f'--shard-count {count}', block)
                    self.assertIn('if-no-files-found: error', block)
                    self.assertNotIn('--threshold', block)
                    self.assertNotIn('continue-on-error', block)

    def assert_mutation_targets(self, targets):
        groups = json.loads((REPO_ROOT / 'tool/ci_mutation_groups.json').read_text())
        workflow = (REPO_ROOT / '.github/workflows/dart.yml').read_text()
        job = workflow.split('\n  mutation-gates:', 1)[1].split('\n  mcp-shards:', 1)[0]
        for target in targets:
            selected = [name for name, members in groups.items() if target in members]
            self.assertEqual(len(selected), 1)
            name = selected[0]
            block = job.split(f'- group: {name}\n', 1)[1].split('\n          - group:', 1)[0]
            self.assertIn(f'chrome: {str(target.endswith("-web")).lower()}', block)
            self.assertIn(f"'{name} Mutation Gate'", (REPO_ROOT / 'bin/audit-github-deployment-chain').read_text())
        self.assertIn('python3 tool/run_ci_mutations.py --group "${{ matrix.group }}" --output out/mutations', job)
        self.assertNotIn('--threshold', job)
        self.assertIn('if: always()', job)
        self.assertIn('path: out/mutations', job)
        self.assertIn('if-no-files-found: error', job)

    def test_key_file_mutation_gates_cover_vm_and_browser_with_artifacts(self):
        self.assert_mutation_targets(['core-pem-pkcs8-vm', 'core-pem-pkcs8-web'])

    def test_scram_request_mutation_gates_cover_vm_and_browser(self):
        self.assert_mutation_targets(['core-scram-request-vm', 'core-scram-request-web'])

    def test_base64_mutation_gates_cover_vm_and_browser(self):
        self.assert_mutation_targets(['core-base64-vm', 'core-base64-web'])

    def test_http_mutation_gate_is_required_with_complete_artifacts(self):
        self.assert_mutation_targets(['bench-http-auth-vm'])

    def test_meta_cache_mutation_gates_cover_vm_and_browser(self):
        self.assert_mutation_targets(['client-meta-cache-vm', 'client-meta-cache-web'])

    def test_wamp_diagnostics_collect_all_results_without_masking_failures(self):
        names = [
            'wamp_client_impl_throughput', 'wamp_payload_mode_throughput',
            'wamp_mixed_serializer_throughput',
            'wamp_websocket_fragmentation_throughput',
            'wamp_file_transfer_throughput',
            'wamp_large_rawsocket_frames_throughput',
            'wamp_file_transfer_heavy', 'wamp_large_rawsocket_frames_heavy',
        ]
        cases = [
            ('success', '', '', '0'),
            ('first gate', '', names[0], '0'),
            ('fragmentation gate', '', names[3], '0'),
            ('last gate', '', names[-1], '0'),
            ('workload', names[0], '', '0'),
            ('multiple failures', names[1], names[3], '0'),
            ('hardware unavailable', '', '', '1'),
        ]
        for label, failed_workload, failed_gate, hardware_failure in cases:
            with self.subTest(case=label), tempfile.TemporaryDirectory() as temporary:
                root = Path(temporary).resolve()
                scripts = root / 'bin'
                scripts.mkdir()
                for name in ('common.sh', 'wamp-profile-diagnostics'):
                    shutil.copy2(REPO_ROOT / 'bin' / name, scripts / name)
                with (scripts / 'common.sh').open('a') as common:
                    common.write('\nbuild_native_ffi_test_release() { export CONNECTANUM_NATIVE_LIB="$ROOT_DIR/fake-library"; }\n')
                for directory in ('scenarios', 'artifact_gate'):
                    shutil.copytree(REPO_ROOT / 'native/bench' / directory,
                                    root / 'native/bench' / directory)
                commands = {
                    'cargo': '''#!/usr/bin/env bash
set -eu
if [[ "$1" == -V ]]; then printf 'cargo test\\n'; exit 0; fi
scenario=''
while [[ $# -gt 0 ]]; do
  if [[ "$1" == --scenario ]]; then scenario="$2"; shift; fi
  shift
done
name="${scenario##*/}"
name="${name%.toml}"
printf 'workload:%s\\n' "$name" >> "$TRACE"
[[ "$name" != "$FAILED_WORKLOAD" ]] || exit 7
''',
                    'check-bench-artifacts': '''#!/usr/bin/env bash
set -eu
summary="$2"
directory="${summary%/*}"
name="${directory##*/}"
printf 'gate:%s\\n' "$name" >> "$TRACE"
[[ "$name" != "$FAILED_GATE" ]] || exit 9
''',
                    'dart': '#!/usr/bin/env bash\nprintf "Dart test\\n"\n',
                    'rustc': '#!/usr/bin/env bash\nprintf "rustc test\\n"\n',
                    'lscpu': '''#!/usr/bin/env bash
[[ "$HARDWARE_FAILURE" == 0 ]] || exit 8
printf 'Model name: fixture CPU\\nCPU(s): 4\\n'
''',
                }
                for name, source in commands.items():
                    executable = scripts / name
                    executable.write_text(source)
                    executable.chmod(0o755)
                trace = root / 'trace'
                output = root / 'results with spaces'
                result = subprocess.run(
                    ['bash', str(scripts / 'wamp-profile-diagnostics'),
                     '--out-dir', str(output)], cwd=root,
                    env=dict(os.environ, PATH=str(scripts) + os.pathsep + os.environ['PATH'],
                             TRACE=str(trace), FAILED_WORKLOAD=failed_workload,
                             FAILED_GATE=failed_gate, HARDWARE_FAILURE=hardware_failure),
                    capture_output=True, text=True, timeout=30,
                )
                lines = trace.read_text().splitlines()
                self.assertEqual([line for line in lines if line.startswith('workload:')],
                                 ['workload:' + name for name in names], result.stdout + result.stderr)
                self.assertEqual([line for line in lines if line.startswith('gate:')],
                                 ['gate:' + name for name in names if name != failed_workload])
                self.assertEqual(result.returncode, 1 if failed_workload or failed_gate else 0,
                                 result.stdout + result.stderr)
                rows = (output / 'diagnostics-summary.tsv').read_text().splitlines()
                self.assertEqual(rows[0], 'scenario\tworkload_exit\tgate_exit\tstatus')
                expected = []
                for name in names:
                    if name == failed_workload:
                        expected.append(f'{name}\t7\tnot_run\tworkload_failed')
                    elif name == failed_gate:
                        expected.append(f'{name}\t0\t9\tgate_failed')
                    else:
                        expected.append(f'{name}\t0\t0\tpassed')
                self.assertEqual(rows[1:], expected)
                hardware = (output / 'hardware-info.txt').read_text()
                self.assertIn('unavailable' if hardware_failure == '1' else 'fixture CPU', hardware)

    def test_browser_mutation_entrypoint_retains_and_hashes_all_original_suites(self):
        targets = json.loads((REPO_ROOT / 'tool/mutation_targets.json').read_text())
        target = targets['core-lazy-web']
        self.assertEqual(target['sources'], targets['core-lazy-vm']['sources'])
        self.assertEqual(target['supportFiles'], targets['core-lazy-vm']['supportFiles'])
        self.assertEqual(target['tests'], [
            'packages/connectanum_core/test/support/lazy_payload_mutation_suite.dart'])
        entrypoint = (REPO_ROOT / target['tests'][0]).read_text()
        vm_entrypoint = (REPO_ROOT / targets['core-lazy-vm']['tests'][0]).read_text()
        for filename, alias, group in [
            ('message_payload_contract_test.dart', 'payload_contract', 'payload contract'),
            ('message_lazy_payload_regression_test.dart', 'lazy_payload', 'lazy payload'),
            ('message_invocation_test.dart', 'invocation', 'invocation'),
            ('message_result_test.dart', 'result', 'result'),
        ]:
            self.assertIn(f"import '../{filename}' as {alias};", entrypoint)
            self.assertIn(f"group('{group}', {alias}.main);", entrypoint)
            self.assertIn(f"import '../{filename}' as {alias};", vm_entrypoint)
            self.assertIn(f"group('{group}', {alias}.main);", vm_entrypoint)
            self.assertIn(f'packages/connectanum_core/test/{filename}', target['supportFiles'])

    def test_bench_http_mutations_include_complete_handler_and_test_inventory(self):
        targets = json.loads((REPO_ROOT / 'tool/mutation_targets.json').read_text())
        target = targets['bench-http-stream-vm']
        root = REPO_ROOT / 'packages/connectanum_bench'
        entrypoint = root / 'test/support/http_stream_mutation_suite.dart'
        self.assertEqual(target['sources'], [
            'packages/connectanum_bench/lib/src/http_stream_handler.dart'])
        self.assertEqual(target['testRoot'], 'packages/connectanum_bench')
        self.assertEqual(target['tests'], [entrypoint.relative_to(REPO_ROOT).as_posix()])
        expected = set((root / 'test').glob('http_stream*_test.dart'))
        self.assertEqual(set(target['supportFiles']), {
            path.relative_to(REPO_ROOT).as_posix() for path in expected})
        source = entrypoint.read_text()
        imports = re.findall(r"import\s+'([^']+)'\s+as\s+(\w+);", source)
        self.assertEqual({(entrypoint.parent / path).resolve() for path, _ in imports}, expected)
        for path, alias in imports:
            self.assertRegex(source, rf"group\('[^']+', {alias}\.main\)")

    def test_bench_workload_mutations_hash_wire_suites_and_tls_fixtures(self):
        targets = json.loads((REPO_ROOT / 'tool/mutation_targets.json').read_text())
        target = targets['bench-wamp-workload-vm']
        self.assertTrue(target['requiresNativeLibrary'])
        root = REPO_ROOT / 'packages/connectanum_bench'
        entrypoint = root / 'test/support/wamp_workload_mutation_suite.dart'
        self.assertEqual(target['sources'], [
            'packages/connectanum_bench/lib/src/wamp_workload_runner.dart',
            'packages/connectanum_bench/lib/src/bench_payload/codec.dart'])
        self.assertEqual(target['testRoot'], 'packages/connectanum_bench')
        self.assertEqual(target['tests'], [entrypoint.relative_to(REPO_ROOT).as_posix()])
        expected = {root / 'test' / name for name in [
            'bench_payload_codec_test.dart', 'wamp_flatbuffers_scenario_test.dart',
            'wamp_workload_runner_test.dart', 'wamp_session_wire_regression_test.dart',
            'wamp_workload_failure_regression_test.dart',
            'wamp_workload_timing_test.dart',
            'wamp_workload_diagnostics_regression_test.dart',
            'wamp_scenario_copy_test.dart',
            'wamp_file_workload_integrity_test.dart',
            'wamp_file_workload_scheduling_test.dart',
            'wamp_file_registration_deadline_test.dart',
            'wamp_file_cleanup_failure_test.dart',
            'wamp_session_factory_test.dart', 'wamp_transport_targets_test.dart',
            'wamp_sample_test.dart', 'wamp_factory_regression_test.dart',
            'wamp_sample_boundaries_test.dart', 'wamp_scenario_boundaries_test.dart',
            'wamp_event_buffer_regression_test.dart', 'wamp_pubsub_failure_regression_test.dart',
            'wamp_transport_targets_boundaries_test.dart',
            'wamp_transport_targets_ranking_test.dart',
        ]}
        fixtures = {
            'native/bench/bench_tls.crt', 'native/bench/bench_tls.key',
            'packages/connectanum_bench/test/support/native_library.dart',
            'packages/connectanum_bench/lib/src/bench_payload/generated/workload_payload_connectanum.bench_generated.dart',
            'schemas/bench_payload/workload_payload.fbs',
        }
        self.assertEqual(set(target['supportFiles']), fixtures | {
            path.relative_to(REPO_ROOT).as_posix() for path in expected})
        source = entrypoint.read_text()
        imports = re.findall(r"import\s+'([^']+)'\s+as\s+(\w+);", source)
        self.assertEqual({(entrypoint.parent / path).resolve() for path, _ in imports}, expected)
        for path, alias in imports:
            self.assertRegex(source, rf"group\('[^']+', {alias}\.main\)")

    def test_bench_runner_mutations_include_native_integration_entrypoint(self):
        targets = json.loads((REPO_ROOT / 'tool/mutation_targets.json').read_text())
        target = targets['bench-runner-vm']
        root = REPO_ROOT / 'packages/connectanum_bench'
        entrypoint = root / 'test/support/benchmark_runner_mutation_suite.dart'
        self.assertEqual(target['sources'], [
            'packages/connectanum_bench/lib/src/benchmark_runner.dart'])
        self.assertEqual(set(target['tests']), {
            entrypoint.relative_to(REPO_ROOT).as_posix(),
            'packages/connectanum_bench/test/benchmark_runner_build_test.dart',
            'packages/connectanum_bench/test/benchmark_runner_accounting_test.dart',
        })
        self.assertEqual(target['testRoot'], 'packages/connectanum_bench')
        self.assertTrue(target['requiresNativeLibrary'])
        self.assertEqual(target['testTimeoutSeconds'], 10)
        self.assertEqual(set(target['supportFiles']), {
            'packages/connectanum_bench/test/wamp_transport_integration_test.dart',
            'packages/connectanum_bench/test/support/native_reply_callee.dart',
            'packages/connectanum_bench/test/support/benchmark_build_probe.dart',
            'packages/connectanum_bench/test/support/benchmark_child_coverage.dart',
            'packages/connectanum_bench/test/support/collect_benchmark_child_coverage.dart',
        })
        source = entrypoint.read_text()
        self.assertIn("import '../wamp_transport_integration_test.dart' as integration;", source)
        self.assertIn('integration.benchmarkRunnerRegressionTests()', source)
        self.assertNotIn('integration.main()', source)

    def test_bench_auth_and_targets_mutate_whole_sources_with_all_regressions(self):
        targets = json.loads((REPO_ROOT / 'tool/mutation_targets.json').read_text())
        root = REPO_ROOT / 'packages/connectanum_bench'
        for name, stem in [('bench-http-auth-vm', 'http_auth_bench_harness'),
                           ('bench-transport-targets-vm', 'wamp_transport_targets')]:
            with self.subTest(target=name):
                target = targets[name]
                self.assertEqual(target['sources'], [
                    f'packages/connectanum_bench/lib/src/{stem}.dart'])
                self.assertEqual(target['testRoot'], 'packages/connectanum_bench')
                self.assertEqual(set(target['tests']), {
                    path.relative_to(REPO_ROOT).as_posix()
                    for path in (root / 'test').glob(f'{stem}*_test.dart')})
                self.assertNotIn('sourceRegions', target)
                self.assertFalse(target.get('requiresNativeLibrary', False))

    def test_bench_worker_mutations_cover_complete_process_lifecycle(self):
        targets = json.loads((REPO_ROOT / 'tool/mutation_targets.json').read_text())
        target = targets['bench-worker-vm']
        self.assertEqual(target['sources'], [
            'packages/connectanum_bench/lib/src/native_wamp_worker.dart'])
        self.assertEqual(set(target['tests']), {
            'packages/connectanum_bench/test/native_wamp_worker_test.dart',
            'packages/connectanum_bench/test/native_wamp_worker_lifecycle_test.dart',
        })
        self.assertEqual(target['testRoot'], 'packages/connectanum_bench')
        self.assertEqual(target['testTimeoutSeconds'], 10)
        self.assertFalse(target.get('requiresNativeLibrary', False))

    def test_serializer_mutation_wrappers_preserve_complete_runtime_inventory(self):
        targets = json.loads((REPO_ROOT / 'tool/mutation_targets.json').read_text())
        root = REPO_ROOT / 'packages/connectanum_core/test'
        common = root / 'support/serializer_mutation_suite.dart'
        browser = root / 'support/serializer_web_mutation_suite.dart'
        original_files = set((root / 'serializer').rglob('*.dart')) | {
            root / 'serializer_challenge_welcome_test.dart',
            root / 'message_lazy_payload_regression_test.dart',
        }
        for runtime, entrypoint in [('vm', common), ('web', browser)]:
            for codec in ('cbor', 'msgpack'):
                target = targets[f'core-{codec}-serializer-{runtime}']
                with self.subTest(runtime=runtime, codec=codec):
                    self.assertEqual(target['tests'], [entrypoint.relative_to(REPO_ROOT).as_posix()])
                    expected_support = original_files | ({common} if runtime == 'web' else set())
                    self.assertEqual(set(target['supportFiles']),
                                     {path.relative_to(REPO_ROOT).as_posix() for path in expected_support})
        shared_source, browser_source = common.read_text(), browser.read_text()
        imports = re.findall(r"import\s+'([^']+)'\s+as\s+(\w+);", shared_source)
        actual = {(common.parent / path).resolve() for path, alias in imports}
        browser_only = root / 'serializer/msgpack/codec_fallback_web_test.dart'
        expected = {path for path in original_files if path.name.endswith('_test.dart')} - {browser_only}
        self.assertEqual(actual, expected)
        for path, alias in imports:
            self.assertRegex(shared_source, rf"group\('[^']+', {alias}\.main\)")
        self.assertIn("@TestOn('js')", browser_source)
        self.assertIn("import 'serializer_mutation_suite.dart' as serializers;", browser_source)
        self.assertIn("import '../serializer/msgpack/codec_fallback_web_test.dart' as fallback;", browser_source)
        self.assertIn('serializers.main();', browser_source)
        self.assertIn("group('msgpack JS fallback', fallback.main);", browser_source)

    @unittest.skipIf(os.name == 'nt', 'The application coverage launcher requires Bash')
    def test_app_shared_coverage_launcher_reports_and_fails_closed(self):
        scenarios = [(runtime, stage, expected) for runtime in ('vm', 'chrome')
                     for stage, expected in [('success', 0), ('resolve', 7), ('test', 8),
                                             ('format', 9), ('floor', 1)]]
        scenarios += [('', 'success', 0), ('chrome', 'no_chrome', 1), ('wasm', 'unsupported', 2)]
        for runtime, stage, expected in scenarios:
            with self.subTest(runtime=runtime, stage=stage), tempfile.TemporaryDirectory() as temporary:
                root = Path(temporary).resolve()
                scripts, tooling = root / 'bin', root / 'tool'
                scripts.mkdir()
                tooling.mkdir()
                (root / 'examples/wamp_app/shared').mkdir(parents=True)
                for name in ('test-app-shared-coverage', 'common.sh'):
                    shutil.copy2(REPO_ROOT / 'bin' / name, scripts / name)
                with (scripts / 'common.sh').open('a') as common:
                    common.write('\nensure_chrome_env() { [[ "$STAGE" != no_chrome ]]; }\n')
                shutil.copy2(REPO_ROOT / 'tool/check_coverage.py', tooling / 'check_coverage.py')
                source = 'examples/wamp_app/shared/lib/api.dart'
                (tooling / 'coverage_app_shared_policy.json').write_text(json.dumps({
                    'target': 98, 'sourceScope': 'application',
                    'packages': {'shared': 98}, 'requiredSources': [source],
                }))
                dart = scripts / 'dart'
                dart.write_text('''#!/usr/bin/env bash
set -eu
printf '%s:%s\\n' "$PWD" "$*" >> "$TRACE"
if [[ "$1" == test ]]; then
  [[ "$STAGE" != test ]] || exit 8
elif [[ "$2" == get ]]; then
  [[ "$STAGE" != resolve ]] || exit 7
else
  [[ "$STAGE" != format ]] || exit 9
  output=''
  for arg in "$@"; do
    case "$arg" in --out=*) output="${arg#--out=}";; esac
  done
  hits=1
  [[ "$STAGE" != floor ]] || hits=0
  printf 'SF:examples/wamp_app/shared/lib/api.dart\\nDA:1,%s\\nend_of_record\\n' "$hits" > "$output"
fi
''')
                dart.chmod(0o755)
                output = root / 'reports with spaces'
                trace = root / 'trace'
                env = dict(os.environ, PATH=str(scripts) + os.pathsep + os.environ['PATH'],
                           STAGE=stage, TRACE=str(trace),
                           CONNECTANUM_APP_SHARED_COVERAGE_RUNTIME=runtime,
                           CONNECTANUM_APP_SHARED_COVERAGE_DIR='reports with spaces')
                command = ['bash', str(scripts / 'test-app-shared-coverage')]
                result = subprocess.run(command, cwd=root, env=env, capture_output=True, text=True, timeout=30)
                self.assertEqual(result.returncode, expected, result.stdout + result.stderr)
                if stage in ('no_chrome', 'unsupported'):
                    self.assertFalse(trace.exists())
                    self.assertFalse(output.exists())
                    self.assertIn('Chrome is required' if stage == 'no_chrome' else 'Unsupported', result.stderr)
                    continue
                calls = trace.read_text().splitlines()
                self.assertTrue(calls[0].endswith('/examples/wamp_app/shared:pub get'))
                self.assertEqual(len(calls), {'resolve': 1, 'test': 2}.get(stage, 3))
                if stage in ('success', 'floor'):
                    report = json.loads((output / 'summary.json').read_text())
                    self.assertEqual(report['sourceScope'], 'application')
                    self.assertEqual(report['measurement'], f"Dart {runtime or 'vm'} executable lines in LCOV")
                    self.assertEqual(report['packages']['shared']['covered'], int(stage == 'success'))
                    self.assertEqual(bool(report['findings']), stage == 'floor')
                    self.assertIn('--package=' + str(root / 'examples/wamp_app/shared'), calls[-1])
                    self.assertIn('--report-on=examples/wamp_app/shared/lib', calls[-1])
                    self.assertEqual('--check-ignore' in calls[-1], runtime != 'chrome')
                else:
                    self.assertFalse((output / 'summary.json').exists())
                if stage != 'resolve':
                    self.assertEqual('--platform=vm' in calls[1], runtime != 'chrome')
                    self.assertEqual('--platform=chrome' in calls[1], runtime == 'chrome')
                    self.assertEqual('--compiler=dart2js' in calls[1], runtime == 'chrome')
                    self.assertEqual('--concurrency=1' in calls[1], runtime == 'chrome')
                again = subprocess.run(command, cwd=root, env=env, capture_output=True, text=True, timeout=30)
                self.assertEqual(again.returncode, 2)
                self.assertEqual(trace.read_text().splitlines(), calls)

    @unittest.skipIf(os.name == "nt", "The fake Cargo executable uses a POSIX shell")
    def test_router_native_fixture_uses_cargo_freshness_after_build(self) -> None:
        helper = REPO_ROOT / "packages/connectanum_router/test/support/native_lib.dart"
        dart = shutil.which("dart")
        self.assertIsNotNone(dart)
        for legacy in (False, True):
            for outcome in ("success", "failure", "missing"):
                with self.subTest(legacy=legacy, outcome=outcome), tempfile.TemporaryDirectory() as tmp:
                    root = Path(tmp).resolve()
                    source = root / "native/transport/ct_core/src/test_only.rs"
                    source.parent.mkdir(parents=True)
                    source.write_text("// A test-only change need not relink the release library.\n")
                    target = "legacy-message-handles-test" if legacy else "ffi-test"
                    filename = "libct_ffi.dylib" if os.uname().sysname == "Darwin" else "libct_ffi.so"
                    artifact = root / f"native/transport/target/{target}/release/{filename}"
                    artifact.parent.mkdir(parents=True)
                    if outcome != "missing":
                        artifact.write_bytes(b"fixture: path resolution only")
                        os.utime(artifact, (1700000000, 1700000000))
                    os.utime(source, (1700000100, 1700000100))
                    cargo = root / "cargo"
                    marker = root / "cargo-called"
                    cargo.write_text(
                        '#!/bin/sh\nprintf "%s\\n" "$@" > "$CARGO_CALL_MARKER"\n'
                        + ("exit 17\n" if outcome == "failure" else "exit 0\n")
                    )
                    cargo.chmod(0o755)
                    resolver = "resolveOrBuildLegacyMessageHandleNativeLib" if legacy else "resolveOrBuildNativeLib"
                    probe = root / "probe.dart"
                    probe.write_text(
                        f"import '{helper.as_uri()}';\n"
                        f"void main() {{ print({resolver}()); }}\n"
                    )
                    env = dict(os.environ, PATH=tmp + os.pathsep + os.environ["PATH"],
                               CARGO_CALL_MARKER=str(marker))
                    env.pop("CONNECTANUM_NATIVE_LIB", None)
                    result = subprocess.run(
                        [dart, str(probe)], cwd=root, env=env, text=True,
                        stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=30,
                    )
                    self.assertEqual(result.returncode, 0, result.stderr)
                    self.assertTrue(marker.exists(), result.stderr)
                    self.assertIn("ffi-test", marker.read_text())
                    self.assertEqual(
                        result.stdout.strip(),
                        str(artifact) if outcome == "success" else "null",
                        result.stderr,
                    )
                    if outcome == "failure":
                        self.assertIn("exit 17", result.stderr)

    def test_native_coverage_keeps_raw_evidence_and_pins_scopes_before_collection(self):
        for script in [TEST_FAST, TEST_ALL]:
            self.assertIn('"$ROOT_DIR/bin/test-native-coverage-tools"', script.read_text())
        script = (REPO_ROOT / "bin/test-native-coverage").read_text()
        self.assertLess(script.index("native_coverage.py snapshot"), script.index("cargo llvm-cov"))
        self.assertLess(script.index("cargo llvm-cov"), script.index("native_coverage.py filter"))
        self.assertIn('--output-path "$coverage_root/lcov.info"', script)
        self.assertIn('--output "$coverage_root/production.info"', script)
        self.assertIn('CONNECTANUM_TEST_LLVM_COVERAGE=1', script)
        tool_gate = (REPO_ROOT / "bin/test-native-coverage-tools").read_text()
        self.assertIn('--target-dir "$ROOT_DIR/out/rust-coverage-scope-target"', tool_gate)
        self.assertNotIn('native/transport/Cargo.toml', tool_gate)
        self.assertIn('python3 tool/test_native_ffi_coverage.py', tool_gate)
        self.assertIn('python3 tool/test_native_scope_inputs.py', tool_gate)

    def test_native_bench_coverage_keeps_its_workspace_and_counters_separate(self):
        path = REPO_ROOT / "bin/test-native-bench-coverage"
        self.assertTrue(os.access(path, os.X_OK))
        script = path.read_text()
        self.assertIn('CONNECTANUM_TEST_LLVM_COVERAGE=1', script)
        self.assertIn('if [[ -e "$coverage_root" ]]', script)
        self.assertIn('CARGO_TARGET_DIR="$coverage_root/target"', script)
        self.assertIn('CARGO_LLVM_COV_TARGET_DIR="$coverage_root/target"', script)
        self.assertIn('--manifest-path native/bench/Cargo.toml --workspace --locked', script)
        self.assertLess(script.index('native_coverage.py snapshot --workspace bench'),
                        script.index('cargo llvm-cov'))
        self.assertLess(script.index('cargo llvm-cov'),
                        script.index('native_coverage.py filter --workspace bench'))
        self.assertIn('--output-path "$coverage_root/lcov.info"', script)
        self.assertIn('--output "$coverage_root/production.info"', script)
        gate = (REPO_ROOT / 'bin/test-native-coverage-tools').read_text()
        self.assertIn('python3 tool/test_native_entrypoints.py', gate)
        self.assertIn('python3 tool/test_native_ffi_suite_inventory.py', gate)

    def test_native_ffi_coverage_uses_real_dart_instrumentation_fixture(self):
        script = (REPO_ROOT / "bin/test-native-ffi-coverage").read_text()
        self.assertIn('CONNECTANUM_TEST_LLVM_COVERAGE=1', script)
        self.assertIn('"$ROOT_DIR/bin/test-native-coverage-tools"', script)
        self.assertIn('python3 tool/native_ffi_coverage.py', script)
        self.assertNotIn('build_native_ffi_test_release', script)
        self.assertNotIn('ensure_native_client_test_runtime', script)

    def test_client_hooks_run_in_regression_and_coverage_gates(self) -> None:
        for script in [TEST_FAST, TEST_ALL]:
            with self.subTest(script=script.name):
                self.assertIn(
                    "dart test packages/connectanum_client/test/hook",
                    [line.strip() for line in script.read_text().splitlines()],
                )
        self.assertIn(
            "run_package_coverage connectanum_client connectanum_client_hooks test/hook",
            (REPO_ROOT / "bin/test-coverage").read_text().splitlines(),
        )
        coverage = (REPO_ROOT / "bin/test-coverage").read_text()
        self.assertIn('--scope packaging', coverage)
        self.assertIn('--policy tool/coverage_packaging_policy.json', coverage)
        workflow = (REPO_ROOT / '.github/workflows/dart.yml').read_text()
        for artifact in ('packaging-lcov.info', 'packaging-summary.json'):
            self.assertIn(artifact, coverage)
            self.assertIn('out/coverage/' + artifact, workflow)

    def test_bench_coverage_includes_real_child_reports_without_weakening_build_test(self):
        coverage = (REPO_ROOT / 'bin/test-coverage').read_text()
        self.assertIn(
            'CONNECTANUM_TEST_CHILD_COVERAGE_DIR="$coverage_root/raw/connectanum_bench_children"',
            coverage)
        self.assertIn('--in="$coverage_root/raw"', coverage)
        test = (REPO_ROOT / 'packages/connectanum_bench/test/benchmark_runner_build_test.dart').read_text()
        self.assertIn("Platform.environment['CONNECTANUM_TEST_CHILD_COVERAGE_DIR']", test)
        self.assertIn("'--enable-vm-service=0/127.0.0.1'", test)
        self.assertIn("'--pause-isolates-on-exit'", test)
        self.assertIn('probeFinished.future.timeout(const Duration(seconds: 2))', test)
        self.assertIn('exit.timeout(const Duration(seconds: 2))', test)
        self.assertIn('text == expectedOutput', test)
        helper = (REPO_ROOT / 'packages/connectanum_bench/test/support/benchmark_child_coverage.dart').read_text()
        self.assertIn('collect_benchmark_child_coverage.dart', helper)
        self.assertNotIn("'global'", helper)
        self.assertIn('coverage: ^1.15.1', (REPO_ROOT / 'packages/connectanum_bench/pubspec.yaml').read_text())

    def test_hosted_regression_jobs_run_real_llvm_fixture(self) -> None:
        workflow = (REPO_ROOT / '.github/workflows/dart.yml').read_text()
        job = workflow.split('\n  native-verification:', 1)[1].split('\n  consumers:', 1)[0]
        self.assertIn("native-tools: 'true'", job)
        self.assertIn("CONNECTANUM_TEST_LLVM_COVERAGE: '1'", job)
        self.assertIn('run: bin/test-all --ci-lane native', job)
        action = (REPO_ROOT / '.github/actions/setup-ci/action.yml').read_text()
        self.assertIn('cargo install cargo-llvm-cov --locked --version 0.9.1', action)
        self.assertIn('components: rustfmt, clippy, llvm-tools-preview', action)

    def test_hosted_regression_jobs_run_real_native_mutation_fixture(self) -> None:
        workflow = (REPO_ROOT / '.github/workflows/dart.yml').read_text()
        job = workflow.split('\n  native-verification:', 1)[1].split('\n  consumers:', 1)[0]
        self.assertIn("native-tools: 'true'", job)
        self.assertIn("CONNECTANUM_TEST_LLVM_COVERAGE: '1'", job)
        self.assertIn('run: bin/test-all --ci-lane native', job)
        action = (REPO_ROOT / '.github/actions/setup-ci/action.yml').read_text()
        self.assertIn('cargo install cargo-mutants --locked --version 27.1.0', action)
        self.assertIn('components: rustfmt, clippy, llvm-tools-preview', action)

    def test_native_diagnostics_audits_instead_of_trusting_cargo_caught_count(self) -> None:
        workflow = (REPO_ROOT / ".github/workflows/mutation-diagnostics.yml").read_text()
        native_job = workflow.split("\n  rust:\n", 1)[1]
        self.assertIn("bin/collect-native-mutations --output out/mutations", native_job)
        self.assertNotIn("bin/test-native-mutations", native_job)
        self.assertIn("os: [ubuntu-latest, macos-latest]", native_job)
        self.assertIn("if: always()", native_job)

    def test_native_diagnostics_runs_each_complete_target_on_each_platform(self) -> None:
        workflow = (REPO_ROOT / ".github/workflows/mutation-diagnostics.yml").read_text()
        native_job = workflow.split("\n  rust:\n", 1)[1]
        self.assertIn("os: [ubuntu-latest, macos-latest]", native_job)
        self.assertIn("target: [core-rawsocket, core-wamp]", native_job)
        self.assertIn("runs-on: ${{ matrix.os }}", native_job)
        self.assertIn("name: Native ${{ matrix.target }} / ${{ matrix.os }}", native_job)
        self.assertIn('bin/collect-native-mutations --output out/mutations --target "${{ matrix.target }}"', native_job)
        self.assertIn("fail-fast: false", native_job)
        self.assertIn("if: always()", native_job)
        self.assertIn("name: mutations-${{ matrix.target }}-${{ matrix.os }}", native_job)
        self.assertIn("path: out/mutations", native_job)
        self.assertIn("if-no-files-found: error", native_job)
        for bypass in ["continue-on-error:", "--regex", "--exclude-re", "--shard", "|| true"]:
            self.assertNotIn(bypass, native_job)

    def test_mutation_workflow_edits_run_before_default_branch_merge(self) -> None:
        workflow = (REPO_ROOT / ".github/workflows/mutation-diagnostics.yml").read_text()
        events = workflow.split("\non:\n", 1)[1].split("\npermissions:\n", 1)[0]
        self.assertEqual(events.strip(), "\n".join([
            "workflow_dispatch:",
            "  push:",
            "    branches: ['**']",
            "    paths:",
            "      - '.github/workflows/mutation-diagnostics.yml'",
        ]))
        jobs = workflow.split("\njobs:\n", 1)[1]
        self.assertNotIn("github.event_name", jobs)
        self.assertEqual(jobs.count("if: always()"), 2)
        self.assertEqual(jobs.count("if-no-files-found: error"), 2)
        self.assertNotIn("continue-on-error:", jobs)
        self.assertNotIn("|| true", jobs)

    def test_client_resource_restart_runs_in_both_gates(self) -> None:
        command = (
            "dart test packages/connectanum_client/test/transport/native/"
            "resource_restart_test.dart --concurrency=1"
        )
        for script in [TEST_FAST, TEST_ALL]:
            with self.subTest(script=script.name):
                self.assertIn(
                    command,
                    [line.strip() for line in script.read_text().splitlines()],
                )

    def test_client_native_file_regressions_are_measured_and_verified(self) -> None:
        relative_test = 'test/transport/native/runtime_file_segment_test.dart'
        for script in [TEST_FAST, TEST_ALL]:
            with self.subTest(script=script.name):
                self.assertIn(
                    f'dart test packages/connectanum_client/{relative_test}',
                    [line.strip() for line in script.read_text().splitlines()],
                )
        self.assertIn(
            'run_package_coverage connectanum_client '
            f'connectanum_client_native_files {relative_test}',
            (REPO_ROOT / 'bin/test-coverage').read_text().splitlines(),
        )

    def test_client_message_abi_negotiation_runs_in_both_gates(self) -> None:
        command = (
            "dart test packages/connectanum_client/test/transport/native/"
            "message_handle_abi_test.dart"
        )
        for script in [TEST_FAST, TEST_ALL]:
            with self.subTest(script=script.name):
                self.assertIn(
                    command,
                    [line.strip() for line in script.read_text().splitlines()],
                )

    def test_full_verify_runs_native_benchmark_regressions(self) -> None:
        self.assertIn(
            "cargo_with_retry test --manifest-path native/bench/Cargo.toml",
            TEST_ALL.read_text(),
        )

    def test_full_verify_runs_complete_native_test_hook_suite(self) -> None:
        script = TEST_ALL.read_text()
        command = script.split("--features ffi-test", 1)[1].splitlines()[:2]
        self.assertNotIn("router_metrics_snapshot_", "\n".join(command))
        self.assertIn("-- --test-threads=1", "\n".join(command))

    def test_coverage_isolates_pub_download_auth_from_codecov_oidc(self) -> None:
        workflow = (REPO_ROOT / ".github/workflows/dart.yml").read_text()
        coverage = workflow.split("\n  verification:\n", 1)[1]
        cleanup = "dart pub token remove https://pub.dev"

        self.assertIn(cleanup, coverage)
        self.assertLess(
            coverage.index("uses: ./.github/actions/setup-ci"), coverage.index(cleanup)
        )
        self.assertLess(coverage.index(cleanup), coverage.index("run: bin/bootstrap"))
        self.assertLess(
            coverage.index(cleanup),
            coverage.index("run: dart pub global activate coverage"),
        )
        self.assertIn("id-token: write", coverage)
        self.assertIn("uses: codecov/codecov-action@", coverage)
        self.assertIn("use_oidc: true", coverage)
        self.assertIn("fail_ci_if_error: true", coverage)
        self.assertIn("if-no-files-found: error", coverage)

    def test_coverage_pub_token_cleanup_preserves_other_registries(self) -> None:
        workflow = (REPO_ROOT / ".github/workflows/dart.yml").read_text()
        coverage = workflow.split("\n  verification:\n", 1)[1]
        marker = "      - name: Use anonymous pub.dev downloads\n"
        self.assertIn(marker, coverage)
        step = coverage.split(marker, 1)[1].split("\n      - ", 1)[0]
        command = textwrap.dedent(step.split("        run: |\n", 1)[1])

        with tempfile.TemporaryDirectory() as tmp_dir:
            env = dict(
                os.environ,
                PUB_CACHE=tmp_dir,
                HOME=tmp_dir,
                APPDATA=tmp_dir,
                XDG_CONFIG_HOME=tmp_dir,
                CONNECTANUM_TEST_PUB_TOKEN="not-a-real-token",
                DART_SUPPRESS_ANALYTICS="true",
            )
            env.pop("_PUB_TEST_CONFIG_DIR", None)

            def run_dart(*args: str) -> str:
                result = subprocess.run(
                    ["dart", *args],
                    env=env,
                    cwd=REPO_ROOT,
                    stdout=subprocess.PIPE,
                    stderr=subprocess.STDOUT,
                    text=True,
                    check=False,
                    timeout=30,
                )
                self.assertEqual(result.returncode, 0, result.stdout)
                return result.stdout

            def cleanup() -> None:
                result = subprocess.run(
                    ["bash", "-euo", "pipefail", "-c", command],
                    env=env,
                    cwd=REPO_ROOT,
                    stdout=subprocess.PIPE,
                    stderr=subprocess.STDOUT,
                    text=True,
                    check=False,
                    timeout=30,
                )
                self.assertEqual(result.returncode, 0, result.stdout)

            # Refuse token writes unless Dart confirms an isolated config path.
            self.assertIn(tmp_dir, run_dart("pub", "token", "add", "--help"))
            for host in ("https://pub.dev", "https://packages.example.test"):
                run_dart(
                    "pub", "token", "add", host,
                    "--env-var", "CONNECTANUM_TEST_PUB_TOKEN",
                )
                self.assertEqual(
                    len(list(Path(tmp_dir).rglob("pub-tokens.json"))), 1
                )
            self.assertIn("https://pub.dev", run_dart("pub", "token", "list"))
            cleanup()
            remaining = run_dart("pub", "token", "list")
            self.assertNotIn("https://pub.dev", remaining)
            self.assertIn("https://packages.example.test", remaining)
            cleanup()
            self.assertEqual(remaining, run_dart("pub", "token", "list"))

    def test_coverage_pub_token_cleanup_drains_output_and_fails_closed(self) -> None:
        workflow = (REPO_ROOT / ".github/workflows/dart.yml").read_text()
        coverage = workflow.split("\n  verification:\n", 1)[1]
        step = coverage.split(
            "      - name: Use anonymous pub.dev downloads\n", 1
        )[1].split("\n      - ", 1)[0]
        command = textwrap.dedent(step.split("        run: |\n", 1)[1])
        for status in (0, 17):
            with self.subTest(list_exit_status=status), tempfile.TemporaryDirectory() as tmp:
                dart = Path(tmp) / "dart"
                removed = Path(tmp) / "removed"
                dart.write_text(textwrap.dedent("""\
                    #!/usr/bin/env python3
                    import os
                    import signal
                    import sys
                    from pathlib import Path
                    if sys.argv[1:] == ['pub', 'token', 'list']:
                        signal.signal(signal.SIGPIPE, signal.SIG_DFL)
                        sys.stdout.write('https://pub.dev\\n')
                        sys.stdout.flush()
                        # Exceed pipe capacity after the matching first line.
                        sys.stdout.write('https://packages.example.test\\n' * 10000)
                        sys.stdout.flush()
                        sys.exit(int(os.environ['LIST_STATUS']))
                    if sys.argv[1:] == ['pub', 'token', 'remove', 'https://pub.dev']:
                        Path(os.environ['REMOVED_MARKER']).touch()
                    else:
                        sys.exit(2)
                    """))
                dart.chmod(0o755)
                result = subprocess.run(
                    ["bash", "-euo", "pipefail", "-c", command],
                    cwd=REPO_ROOT,
                    env=dict(os.environ, PATH=tmp + os.pathsep + os.environ["PATH"],
                             LIST_STATUS=str(status), REMOVED_MARKER=str(removed)),
                    text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                    check=False, timeout=30,
                )
                self.assertEqual(result.returncode, status, result.stdout)
                self.assertEqual(removed.exists(), status == 0, result.stdout)

    def test_core_shell_scripts_are_bash_syntax_clean(self) -> None:
        for script_path in [
            BOOTSTRAP,
            COMMON,
            CONNECTANUM_ROUTER,
            CONNECTANUM_ROUTER_ALIAS,
            PACKAGE_NATIVE_ARTIFACT,
            TEST_ALL,
            TEST_FAST,
            TEST_WAMP_APP,
            VERIFY,
        ]:
            with self.subTest(script=script_path.relative_to(REPO_ROOT)):
                result = subprocess.run(
                    ["bash", "-n", str(script_path)],
                    cwd=REPO_ROOT,
                    stdout=subprocess.PIPE,
                    stderr=subprocess.STDOUT,
                    text=True,
                    check=False,
                )

                self.assertEqual(result.returncode, 0, result.stdout)

    def test_retry_command_retries_once_then_succeeds(self) -> None:
        with tempfile.TemporaryDirectory() as tmp_dir:
            attempts_path = Path(tmp_dir) / "attempts.txt"
            script = textwrap.dedent(
                f"""
                set -euo pipefail
                source "{COMMON}"

                sleep() {{
                  :
                }}

                flaky_command() {{
                  local attempts
                  attempts=0
                  if [[ -f "$1" ]]; then
                    attempts="$(cat "$1")"
                  fi
                  attempts=$((attempts + 1))
                  printf '%s' "$attempts" >"$1"
                  [[ "$attempts" -ge 2 ]]
                }}

                retry_command "test command" 3 5 flaky_command "{attempts_path}"
                [[ "$(cat "{attempts_path}")" == "2" ]]
                """
            )

            result = subprocess.run(
                ["bash", "-c", script],
                cwd=REPO_ROOT,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                check=False,
            )

            self.assertEqual(result.returncode, 0, result.stdout)

    def test_ensure_chrome_env_exposes_canonical_launcher(self) -> None:
        with tempfile.TemporaryDirectory() as tmp_dir:
            tmp_path = Path(tmp_dir)
            fake_chrome = tmp_path / "chrome-under-test"
            fake_chrome.write_text(
                "#!/usr/bin/env bash\nprintf 'fake chrome: %s\\n' \"$*\"\n",
                encoding="utf-8",
            )
            fake_chrome.chmod(0o755)
            launcher_dir = tmp_path / "launchers"
            script = textwrap.dedent(
                f"""
                set -euo pipefail
                source "{COMMON}"

                export CHROME_EXECUTABLE="{fake_chrome}"
                export CONNECTANUM_CHROME_LAUNCHER_DIR="{launcher_dir}"
                export CI=true
                ensure_chrome_env
                [[ "$(command -v connectanum-chrome)" == \
                  "{launcher_dir}/connectanum-chrome" ]]
                [[ "$CHROME_EXECUTABLE" == \
                  "{launcher_dir}/connectanum-chrome" ]]
                [[ "$(connectanum-chrome --probe)" == \
                  "fake chrome: --no-sandbox --probe" ]]

                export CI=false
                [[ "$(connectanum-chrome --probe)" == "fake chrome: --probe" ]]
                ensure_chrome_env
                [[ "$CONNECTANUM_CHROME_BINARY" == "{fake_chrome}" ]]
                """
            )

            result = subprocess.run(
                ["bash", "-c", script],
                cwd=REPO_ROOT,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                check=False,
            )

            self.assertEqual(result.returncode, 0, result.stdout)

    @unittest.skipIf(os.name == "nt", "The mutation launcher requires Bash")
    def test_mutation_launcher_prepares_browser_without_requiring_it_for_vm(self) -> None:
        for system, ci, browser, native in [
            ("Linux", "true", True, False),
            ("Linux", "false", True, False),
            ("Darwin", "true", True, False),
            ("Darwin", "false", True, False),
            ("Linux", "true", False, False),
            ("Linux", "true", False, True),
        ]:
            with self.subTest(system=system, ci=ci, browser=browser, native=native), tempfile.TemporaryDirectory() as tmp:
                root = Path(tmp).resolve()
                scripts = root / "bin"
                scripts.mkdir()
                launcher = scripts / "test-mutations"
                shutil.copy2(REPO_ROOT / "bin/test-mutations", launcher)
                (scripts / "common.sh").write_text(
                    f'source "{COMMON}"\nROOT_DIR="{root}"\n'
                    'dart_workspace_bootstrap() { :; }\n'
                    'build_native_ffi_test_release() { printf "native-build\\n"; }\n'
                    + ('' if browser else 'chrome_binary() { return 1; }\n')
                )
                chrome = scripts / "chrome with spaces"
                chrome.write_text('#!/usr/bin/env bash\nprintf "chrome=%s\\n" "$@"\n')
                chrome.chmod(0o755)
                uname = scripts / "uname"
                uname.write_text(f'#!/bin/sh\nprintf "%s\\n" "{system}"\n')
                uname.chmod(0o755)
                runner = scripts / "python3"
                runner.write_text(
                    '#!/usr/bin/env bash\nprintf "runner=%s\\n" "$@"\n'
                    'if [[ -n "${CHROME_EXECUTABLE:-}" ]]; then\n'
                    '  "$CHROME_EXECUTABLE" --probe\nfi\n'
                )
                runner.chmod(0o755)
                env = dict(os.environ, PATH=str(scripts) + os.pathsep + os.environ["PATH"], CI=ci)
                for key in ("CONNECTANUM_CHROME_BINARY", "CHROME_EXECUTABLE",
                            "CONNECTANUM_CHROME_LAUNCHER_DIR", "CONNECTANUM_MUTATIONS_NATIVE"):
                    env.pop(key, None)
                if browser:
                    env["CHROME_EXECUTABLE"] = str(chrome)
                if native:
                    env["CONNECTANUM_MUTATIONS_NATIVE"] = "1"
                args = ["--target", "core-lazy-web" if browser else "core-lazy-vm",
                        "--output", "reports with spaces"]
                result = subprocess.run(
                    ["bash", str(launcher), *args], cwd=root, env=env,
                    text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=30,
                )
                self.assertEqual(result.returncode, 0, result.stderr)
                expected = [f"runner={arg}" for arg in ["tool/run_dart_mutations.py", *args]]
                if native:
                    expected.insert(0, "native-build")
                if browser:
                    if system == "Linux" and ci == "true":
                        expected.append("chrome=--no-sandbox")
                    expected.append("chrome=--probe")
                self.assertEqual(result.stdout.splitlines(), expected, result.stderr)

    @unittest.skipIf(os.name == "nt", "The mutation launcher requires Bash")
    def test_mutation_launcher_fails_closed_when_browser_setup_fails(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp).resolve()
            scripts = root / "bin"
            scripts.mkdir()
            launcher = scripts / "test-mutations"
            shutil.copy2(REPO_ROOT / "bin/test-mutations", launcher)
            (scripts / "common.sh").write_text(
                f'source "{COMMON}"\nROOT_DIR="{root}"\n'
                'dart_workspace_bootstrap() { :; }\n'
                'chrome_binary() { printf "/fixture/chrome\\n"; }\n'
                'ensure_chrome_env() { return 23; }\n'
            )
            runner = scripts / "python3"
            runner.write_text('#!/bin/sh\nprintf "runner must not start\\n"\n')
            runner.chmod(0o755)
            result = subprocess.run(
                ["bash", str(launcher), "--target", "core-lazy-web", "--output", "unused"],
                cwd=root, env=dict(os.environ, PATH=str(scripts) + os.pathsep + os.environ["PATH"]),
                text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=30,
            )
            self.assertEqual(result.returncode, 23, result.stderr)
            self.assertEqual(result.stdout, "")

    def test_dart_pub_with_retry_bounds_and_retries_stalled_commands(self) -> None:
        with tempfile.TemporaryDirectory() as tmp_dir:
            attempts_path = Path(tmp_dir) / "attempts.txt"
            script = textwrap.dedent(
                f"""
                set -euo pipefail
                source "{COMMON}"

                export CONNECTANUM_DART_PUB_ATTEMPT_TIMEOUT_SECONDS=1
                export CONNECTANUM_DART_PUB_RETRY_ATTEMPTS=2
                export CONNECTANUM_DART_PUB_RETRY_DELAY_SECONDS=0
                if dart_pub_with_retry "test pub command" \
                  bash -c '
                    attempts=0
                    if [[ -f "$1" ]]; then
                      attempts="$(cat "$1")"
                    fi
                    attempts=$((attempts + 1))
                    printf "%s" "$attempts" >"$1"
                    exec sleep 30
                  ' _ "{attempts_path}"; then
                  exit 1
                else
                  status=$?
                fi
                [[ "$status" == "124" ]]
                [[ "$(cat "{attempts_path}")" == "2" ]]
                """
            )

            result = subprocess.run(
                ["bash", "-c", script],
                cwd=REPO_ROOT,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                check=False,
                timeout=8,
            )

            self.assertEqual(result.returncode, 0, result.stdout)

    def test_cargo_sensitive_scripts_use_retry_helper(self) -> None:
        common_script = COMMON.read_text(encoding="utf-8")
        bootstrap_script = BOOTSTRAP.read_text(encoding="utf-8")
        package_script = PACKAGE_NATIVE_ARTIFACT.read_text(encoding="utf-8")
        test_all_script = TEST_ALL.read_text(encoding="utf-8")

        self.assertIn("cargo_with_retry metadata", common_script)
        self.assertIn("cargo_with_retry build", common_script)
        self.assertIn("cargo_workspace_check", bootstrap_script)
        self.assertIn("cargo_with_retry build", package_script)
        self.assertIn("cargo_with_retry test --manifest-path", test_all_script)

    def test_root_verification_scripts_cover_compatibility_facade(self) -> None:
        for script_path in [TEST_FAST, TEST_ALL]:
            with self.subTest(script=script_path.relative_to(REPO_ROOT)):
                script = script_path.read_text(encoding="utf-8")

                self.assertIn("dart test packages/connectanum/test", script)

    def test_wamp_app_owns_its_formatting_boundary(self) -> None:
        verify_script = VERIFY.read_text(encoding="utf-8")
        self.assertIn('"$ROOT_DIR/bin/check-format"', verify_script)
        verify_script = (REPO_ROOT / "bin/check-format").read_text()
        wamp_app_script = TEST_WAMP_APP.read_text(encoding="utf-8")

        self.assertIn(
            "':(exclude)examples/wamp_app/**'",
            verify_script,
        )
        self.assertIn(
            "git ls-files --cached --others --exclude-standard",
            verify_script,
        )
        self.assertEqual(
            wamp_app_script.count(
                "dart format --output=none --set-exit-if-changed ."
            ),
            2,
        )
        self.assertEqual(
            wamp_app_script.count(
                "dart format --output=none --set-exit-if-changed benchmark lib test"
            ),
            1,
        )

    def test_wamp_app_browser_tests_are_serial_and_bounded(self) -> None:
        script = TEST_WAMP_APP.read_text(encoding="utf-8")

        self.assertIn("CONNECTANUM_WAMP_APP_BROWSER_TEST_ATTEMPTS", script)
        self.assertIn(
            "CONNECTANUM_WAMP_APP_BROWSER_TEST_ATTEMPT_TIMEOUT_SECONDS",
            script,
        )
        self.assertIn("run_command_with_timeout", script)
        self.assertIn('for test_file in "${browser_tests[@]}"', script)
        self.assertNotIn("--concurrency=1", script)

    def test_wamp_app_chrome_driver_is_scoped_to_hosted_linux_wasm(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            scripts = root / 'bin'
            scripts.mkdir()
            for package in ('client', 'server', 'shared'):
                (root / 'examples/wamp_app' / package).mkdir(parents=True)
            shutil.copy2(TEST_WAMP_APP, scripts / 'test-wamp-app')
            (scripts / 'common.sh').write_text(
                f'source "{COMMON}"\nROOT_DIR="{root}"\n'
                'dart_workspace_bootstrap() { :; }\n'
                'run_command_with_timeout() { shift 2; "$@"; }\n')
            commands = {
                'uname': 'echo "$SYSTEM"',
                'dart': 'exit 0',
                'chrome with spaces': 'printf "%s\\n" "$*"',
                'flutter': '''
if [[ "$*" == *"--platform chrome"* ]]; then
  if [[ "$*" == *--wasm* ]]; then
    "$CHROME_EXECUTABLE" webrtc-wasm
  else
    "$CHROME_EXECUTABLE" javascript
  fi
fi''',
                'python3': '''
if [[ "$1" == */probe_flutter_wasm.py ]]; then
  "$CHROME_EXECUTABLE" probe
elif [[ "$CONNECTANUM_FLUTTER_MUTATION_TEST_PLATFORM" == chrome ]]; then
  "$CHROME_EXECUTABLE" "$CONNECTANUM_FLUTTER_MUTATION_TEST_COMPILER"
fi''',
            }
            for name, body in commands.items():
                command = scripts / name
                command.write_text('#!/usr/bin/env bash\nset -eu\n' + body + '\n')
                command.chmod(0o755)
            for system, ci, actions, runner, enabled in (
                ('Linux', 'true', 'true', 'github-hosted', True),
                ('Linux', 'true', 'true', 'self-hosted', False),
                ('Linux', 'true', 'false', '', False),
                ('Linux', 'false', 'false', '', False),
                ('Darwin', 'true', 'true', 'github-hosted', False),
            ):
                with self.subTest(system=system, ci=ci, runner=runner):
                    result = subprocess.run(
                        ['bash', str(scripts / 'test-wamp-app')], cwd=root,
                        env={'PATH': f'{scripts}:/usr/bin:/bin', 'HOME': tmp,
                             'SYSTEM': system, 'CI': ci, 'GITHUB_ACTIONS': actions,
                             'RUNNER_ENVIRONMENT': runner, 'CONNECTANUM_WASM_DIAGNOSTICS': '1',
                             'CHROME_EXECUTABLE': str(scripts / 'chrome with spaces')},
                        capture_output=True, text=True, timeout=15)
                    self.assertEqual(result.returncode, 0, result.stderr)
                    base = '--no-sandbox ' if ci == 'true' and system == 'Linux' else ''
                    wasm = base + ('--use-gl=angle --use-angle=swiftshader ' if enabled else '')
                    self.assertEqual(result.stdout.splitlines(), [base + 'javascript'] * 11 + [
                        wasm + 'probe', wasm + 'webrtc-wasm', base + 'dartdevc', wasm + 'dart2wasm'])

    def test_wamp_app_runs_call_media_in_both_browser_compilers(self) -> None:
        cases = ('success', 'js-fails', 'wasm-fails', 'wasm-timeout',
                 'mutation-vm-fails', 'mutation-js-fails', 'mutation-wasm-fails')
        for case in cases:
            with self.subTest(case=case), tempfile.TemporaryDirectory() as temporary:
                root = Path(temporary)
                scripts = root / 'bin'
                scripts.mkdir()
                for package in ('client', 'server', 'shared'):
                    (root / 'examples/wamp_app' / package).mkdir(parents=True)
                shutil.copy2(TEST_WAMP_APP, scripts / 'test-wamp-app')
                (scripts / 'common.sh').write_text('''
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd_repo_root() { cd "$ROOT_DIR"; }
dart_workspace_bootstrap() { printf 'bootstrap\\n' >> "$TRACE"; }
ensure_chrome_env() { return 0; }
run_command_with_timeout() {
  printf 'bound:%s:%s\\n' "$1" "$2" >> "$TRACE"
  shift 2
  "$@"
}
''')
                (scripts / 'dart').write_text('#!/usr/bin/env bash\nexit 0\n')
                (scripts / 'python3').write_text('''#!/usr/bin/env bash
set -eu
[[ "$CONNECTANUM_RUN_FLUTTER_MUTATION_TESTS" == 1 ]]
printf 'mutation:%s:%s\\n' "${CONNECTANUM_FLUTTER_MUTATION_TEST_PLATFORM:-vm}" "${CONNECTANUM_FLUTTER_MUTATION_TEST_COMPILER:-default}" >> "$TRACE"
[[ "$CASE" != mutation-vm-fails || "$CONNECTANUM_FLUTTER_MUTATION_TEST_PLATFORM" != vm ]] || exit 9
[[ "$CASE" != mutation-js-fails || "$CONNECTANUM_FLUTTER_MUTATION_TEST_COMPILER" != dartdevc ]] || exit 9
[[ "$CASE" != mutation-wasm-fails || "$CONNECTANUM_FLUTTER_MUTATION_TEST_COMPILER" != dart2wasm ]] || exit 9
''')
                flutter = scripts / 'flutter'
                flutter.write_text('''#!/usr/bin/env bash
set -eu
printf '%s\\n' "$*" >> "$TRACE"
if [[ "$*" == *test/flutter_webrtc_browser_test.dart* ]]; then
  if [[ "$*" == *--wasm* ]]; then
    [[ "$CASE" != wasm-fails ]] || exit 7
    if [[ "$CASE" == wasm-timeout && ! -f "$ONCE" ]]; then
      touch "$ONCE"
      exit 124
    fi
  else
    [[ "$CASE" != js-fails ]] || exit 8
  fi
fi
''')
                for command in ('dart', 'flutter', 'python3'):
                    (scripts / command).chmod(0o755)
                trace = root / 'trace'
                result = subprocess.run(
                    ['bash', str(scripts / 'test-wamp-app')], cwd=root,
                    env={**os.environ, 'PATH': f'{scripts}:/usr/bin:/bin',
                         'TRACE': str(trace), 'CASE': case,
                         'ONCE': str(root / 'once'),
                         'CONNECTANUM_WAMP_APP_BROWSER_TEST_ATTEMPTS': '2',
                         'CONNECTANUM_WAMP_APP_BROWSER_TEST_ATTEMPT_TIMEOUT_SECONDS': '30'},
                    capture_output=True, text=True, timeout=15, check=False,
                )
                self.assertEqual(result.returncode,
                                 {'js-fails': 8, 'wasm-fails': 7,
                                  'mutation-vm-fails': 9, 'mutation-js-fails': 9,
                                  'mutation-wasm-fails': 9}.get(case, 0),
                                 result.stdout + result.stderr)
                calls = trace.read_text().splitlines()
                self.assertEqual(calls.count('bootstrap'), 1)
                mutation_calls = [line for line in calls if line.startswith('mutation:')]
                self.assertEqual(mutation_calls,
                                 ['mutation:vm:vm', 'mutation:chrome:dartdevc', 'mutation:chrome:dart2wasm']
                                 if case in ('success', 'wasm-timeout', 'mutation-wasm-fails')
                                 else ['mutation:vm:vm', 'mutation:chrome:dartdevc']
                                 if case == 'mutation-js-fails' else ['mutation:vm:vm'])
                media = [line for line in calls
                         if line.startswith('test --platform chrome')
                         and 'test/flutter_webrtc_browser_test.dart' in line]
                self.assertEqual(len(media), {'js-fails': 1, 'wasm-timeout': 3,
                                             'mutation-vm-fails': 0}.get(case, 2))
                if media:
                    self.assertNotIn('--wasm', media[0])
                for call in media[1:]:
                    self.assertIn('--wasm', call)
                self.assertEqual('build web --release' in calls,
                                 case in ('success', 'wasm-timeout'))
                bounds = [line for line in calls
                          if line.startswith('bound:')
                          and 'test/flutter_webrtc_browser_test.dart' in line]
                self.assertEqual(len(bounds), len(media))
                self.assertTrue(all(line.endswith(':30') for line in bounds))

    def test_connectanum_router_wrapper_delegates_help_without_native_build(
        self,
    ) -> None:
        with tempfile.TemporaryDirectory() as tmp_dir:
            fake_dart = Path(tmp_dir) / "dart"
            fake_dart.write_text(
                "#!/usr/bin/env bash\nprintf 'dart %s\\n' \"$*\"\n",
                encoding="utf-8",
            )
            fake_dart.chmod(0o755)

            result = subprocess.run(
                [str(CONNECTANUM_ROUTER), "--help"],
                cwd=REPO_ROOT,
                env={"PATH": f"{tmp_dir}:/usr/bin:/bin"},
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                check=False,
            )

            self.assertEqual(result.returncode, 0, result.stdout)
            self.assertEqual(
                result.stdout.strip(),
                "dart run connectanum_router --help",
            )

    def test_connectanum_router_wrapper_appends_resolved_native_lib(self) -> None:
        with tempfile.TemporaryDirectory() as tmp_dir:
            fake_dart = Path(tmp_dir) / "dart"
            fake_dart.write_text(
                "#!/usr/bin/env bash\nprintf 'dart %s\\n' \"$*\"\n",
                encoding="utf-8",
            )
            fake_dart.chmod(0o755)

            result = subprocess.run(
                [str(CONNECTANUM_ROUTER), "--config", "/tmp/router.yaml"],
                cwd=REPO_ROOT,
                env={
                    "CONNECTANUM_NATIVE_LIB": "/tmp/libct_ffi.so",
                    "PATH": f"{tmp_dir}:/usr/bin:/bin",
                },
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                check=False,
            )

            self.assertEqual(result.returncode, 0, result.stdout)
            self.assertEqual(
                result.stdout.strip(),
                "dart run connectanum_router --config /tmp/router.yaml --native-lib /tmp/libct_ffi.so",
            )

    def test_connectanum_router_wrapper_preserves_explicit_native_lib(self) -> None:
        with tempfile.TemporaryDirectory() as tmp_dir:
            fake_dart = Path(tmp_dir) / "dart"
            fake_dart.write_text(
                "#!/usr/bin/env bash\nprintf 'dart %s\\n' \"$*\"\n",
                encoding="utf-8",
            )
            fake_dart.chmod(0o755)

            result = subprocess.run(
                [
                    str(CONNECTANUM_ROUTER),
                    "--config",
                    "/tmp/router.yaml",
                    "--native-lib=/custom/libct_ffi.so",
                ],
                cwd=REPO_ROOT,
                env={"PATH": f"{tmp_dir}:/usr/bin:/bin"},
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                check=False,
            )

            self.assertEqual(result.returncode, 0, result.stdout)
            self.assertEqual(
                result.stdout.strip(),
                "dart run connectanum_router --config /tmp/router.yaml --native-lib=/custom/libct_ffi.so",
            )

    def test_connectanum_router_wrapper_uses_release_runtime_helper(self) -> None:
        wrapper_script = CONNECTANUM_ROUTER.read_text(encoding="utf-8")
        common_script = COMMON.read_text(encoding="utf-8")

        self.assertIn("ensure_native_release_runtime", wrapper_script)
        self.assertIn("build_native_release()", common_script)
        self.assertIn(
            "cargo_with_retry build --manifest-path native/transport/Cargo.toml -p ct_ffi --release",
            common_script,
        )

    def test_connectanum_router_alias_delegates_to_checkout_wrapper(self) -> None:
        alias_script = CONNECTANUM_ROUTER_ALIAS.read_text(encoding="utf-8")

        self.assertIn('exec "$(dirname "$0")/connectanum-router" "$@"', alias_script)

        with tempfile.TemporaryDirectory() as tmp_dir:
            fake_dart = Path(tmp_dir) / "dart"
            fake_dart.write_text(
                "#!/usr/bin/env bash\nprintf 'dart %s\\n' \"$*\"\n",
                encoding="utf-8",
            )
            fake_dart.chmod(0o755)

            result = subprocess.run(
                [str(CONNECTANUM_ROUTER_ALIAS), "--help"],
                cwd=REPO_ROOT,
                env={"PATH": f"{tmp_dir}:/usr/bin:/bin"},
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                check=False,
            )

            self.assertEqual(result.returncode, 0, result.stdout)
            self.assertEqual(
                result.stdout.strip(),
                "dart run connectanum_router --help",
            )

    def test_connectanum_router_package_exposes_pub_executable(self) -> None:
        pubspec = CONNECTANUM_ROUTER_PACKAGE_PUBSPEC.read_text(encoding="utf-8")
        bin_entry = CONNECTANUM_ROUTER_PACKAGE_BIN.read_text(encoding="utf-8")

        self.assertIn("\nname: connectanum_router\n", f"\n{pubspec}")
        self.assertIn("\nexecutables:\n  connectanum_router:\n", f"\n{pubspec}")
        self.assertIn("Future<void> main(List<String> args)", bin_entry)
        self.assertIn("RouterConfigLoaderIo.fromFile", bin_entry)
        self.assertIn(
            "Usage: connectanum_router --config <path>",
            bin_entry,
        )
        self.assertNotIn(
            "Usage: dart run connectanum_router --config <path>",
            bin_entry,
        )

    def test_router_openmetrics_uses_router_native_routes(self) -> None:
        bin_entry = CONNECTANUM_ROUTER_PACKAGE_BIN.read_text(encoding="utf-8")
        settings = CONNECTANUM_ROUTER_SETTINGS.read_text(encoding="utf-8")
        production_sources = [
            CONNECTANUM_ROUTER_PACKAGE_BIN,
            *CONNECTANUM_ROUTER_PACKAGE_LIB.rglob("*.dart"),
        ]

        for source_path in production_sources:
            with self.subTest(source=source_path.relative_to(REPO_ROOT)):
                source = source_path.read_text(encoding="utf-8")
                self.assertNotIn(
                    "HttpServer.bind",
                    source,
                    "Router package production sources must not serve "
                    "OpenMetrics/health through a sidecar Dart HttpServer.",
                )

        self.assertIn("withOpenMetricsHttpRoutes()", bin_entry)
        self.assertIn("extension RouterSettingsOpenMetricsHttp", settings)
        self.assertIn("HttpRouteActionType.internalCall", settings)
        self.assertIn("connectanum.metrics.healthz", settings)
        self.assertIn("connectanum.metrics.openmetrics", settings)
        self.assertIn("connectanum_open_metrics_listener", settings)

    def test_connectanum_bench_package_exposes_router_bench_executable(self) -> None:
        pubspec = CONNECTANUM_BENCH_PACKAGE_PUBSPEC.read_text(encoding="utf-8")
        bin_entry = CONNECTANUM_BENCH_PACKAGE_BIN.read_text(encoding="utf-8")

        self.assertIn("\nname: connectanum_bench\n", f"\n{pubspec}")
        self.assertIn("\nexecutables:\n  router_bench:\n", f"\n{pubspec}")
        self.assertIn("  bench_router_service:\n", pubspec)
        self.assertIn("  wamp_client_worker:\n", pubspec)
        self.assertIn("Future<void> main(List<String> arguments)", bin_entry)
        self.assertIn("buildArgParser()", bin_entry)
        self.assertIn("BenchmarkRunner(", bin_entry)
        self.assertIn(
            "../tool/bench_main.dart",
            CONNECTANUM_BENCH_SERVICE_BIN.read_text(encoding="utf-8"),
        )
        self.assertIn(
            "../tool/wamp_client_main.dart",
            CONNECTANUM_BENCH_WORKER_BIN.read_text(encoding="utf-8"),
        )

    def test_common_suppresses_dart_analytics_by_default(self) -> None:
        script = textwrap.dedent(
            f"""
            set -euo pipefail
            unset DART_SUPPRESS_ANALYTICS
            source "{COMMON}"
            [[ "$DART_SUPPRESS_ANALYTICS" == "true" ]]
            """
        )

        result = subprocess.run(
            ["bash", "-c", script],
            cwd=REPO_ROOT,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            check=False,
        )

        self.assertEqual(result.returncode, 0, result.stdout)

    def test_browser_websocket_smoke_retries_without_retry_annotations(
        self,
    ) -> None:
        script = TEST_ALL.read_text(encoding="utf-8")
        common_script = COMMON.read_text(encoding="utf-8")

        self.assertIn("run_client_browser_websocket_test()", script)
        self.assertIn('CONNECTANUM_BROWSER_TEST_ATTEMPTS:-2', script)
        self.assertIn(
            "CONNECTANUM_BROWSER_TEST_ATTEMPT_TIMEOUT_SECONDS:-420",
            script,
        )
        self.assertIn("run_browser_websocket_test_attempt()", script)
        self.assertIn(
            'run_command_with_timeout \\\n        "Browser WebSocket smoke"',
            script,
        )
        self.assertIn(
            "%s exceeded %ss; terminating stalled command.",
            common_script,
        )
        self.assertIn('args+=(--reporter=expanded)', script)
        self.assertIn(
            "the final attempt keeps the default reporter",
            script,
        )
        self.assertIn(
            'if run_browser_websocket_test_attempt "$attempt_timeout_seconds" '
            'dart test "${args[@]}"; then',
            script,
        )
        self.assertIn('return "$status"', script)

    def assert_core_browser_test_selected(self, relative_path: str, script: str) -> None:
        core = script.split("cd packages/connectanum_core", 1)[1]
        core = re.split(r"\n\s*\)", core, maxsplit=1)[0].replace("\\\n", " ")
        # Selecting the whole test tree prevents future suites from being omitted.
        self.assertRegex(core, r"\bdart\s+test\s+test\s+-p\s+chrome\b")
        self.assertNotRegex(core, r"--(?:name|plain-name|tags|exclude-tags)\b")
        self.assertTrue((REPO_ROOT / "packages/connectanum_core" / relative_path).exists())

    def test_browser_suite_includes_portable_conformance_and_worker_boundaries(self) -> None:
        for name in ("test-all", "test-browser-coverage"):
            script = (REPO_ROOT / "bin" / name).read_text()
            for relative_path in (
                "test/conformance/wamp_singlemessage_conformance_test.dart",
                "test/conformance/msgpack_reference_test.dart",
                "test/authentication/scram_authentication_test.dart",
                "test/authentication/scram_worker_boundary_test.dart",
                "test/authentication/scram_web_contract_test.dart",
            ):
                with self.subTest(script=name, test=relative_path):
                    self.assert_core_browser_test_selected(relative_path, script)
            with self.assertRaises(AssertionError):
                self.assert_core_browser_test_selected(
                    "test/conformance", script.replace("dart test test ", "dart test test/serializer "),
                )
            with self.assertRaises(AssertionError):
                self.assert_core_browser_test_selected(
                    "test/conformance", script.replace("-p chrome", "-p chrome --name selected"),
                )

    def test_canonical_commands_reject_stale_conformance_fixtures(self) -> None:
        for name in ("test-fast", "test-all", "test-browser-coverage"):
            with self.subTest(script=name):
                script = (REPO_ROOT / "bin" / name).read_text().replace('"$ROOT_DIR/bin/test-tooling"', (REPO_ROOT / "bin/test-tooling").read_text())
                self.assertIn("python3 tool/build_conformance_fixtures.py --check", script)
        for path in (TEST_FAST, TEST_ALL):
            self.assertIn("python3 tool/test_build_conformance_fixtures.py", path.read_text().replace('"$ROOT_DIR/bin/test-tooling"', (REPO_ROOT / "bin/test-tooling").read_text()))

    def test_vm_commands_include_the_complete_meta_cache_suite(self) -> None:
        command = 'dart test packages/connectanum_client/test/meta_state_cache_test.dart'

        def assert_selected(script: str, function: str) -> None:
            body = script.split(f'{function}() {{', 1)[1].split('\n}', 1)[0]
            self.assertRegex(body, rf'(?m)^  {re.escape(command)}$')

        for path, function in ((TEST_FAST, 'run_client_fast_tests'),
                               (TEST_ALL, 'run_client_vm_tests')):
            with self.subTest(script=path.name):
                script = path.read_text()
                assert_selected(script, function)
                with self.assertRaises(AssertionError):
                    assert_selected(script.replace(command, '# omitted Meta suite'), function)
                with self.assertRaises(AssertionError):
                    assert_selected(script.replace(command, command + ' --name selected'), function)

    def test_vm_commands_include_the_complete_session_e2ee_profile_suite(self):
        command = 'dart test packages/connectanum_client/test/session_e2ee_profile_test.dart'
        for path, function in ((TEST_FAST, 'run_client_fast_tests'),
                               (TEST_ALL, 'run_client_vm_tests')):
            with self.subTest(script=path.name):
                body = path.read_text().split(f'{function}() {{', 1)[1].split('\n}', 1)[0]
                pattern = rf'(?m)^  {re.escape(command)}$'
                self.assertRegex(body, pattern)
                for replacement in ('# omitted suite', command + ' --name selected'):
                    with self.assertRaises(AssertionError):
                        self.assertRegex(body.replace(command, replacement), pattern)

    def test_full_verify_runs_core_browser_security_tests(self) -> None:
        script = TEST_ALL.read_text(encoding="utf-8")

        self.assertIn("run_core_browser_tests()", script)
        self.assert_core_browser_test_selected(
            "test/authentication/scram_key_derivation_web_test.dart",
            script,
        )
        self.assert_core_browser_test_selected(
            "test/serializer",
            script,
        )
        self.assertIn('"Core browser tests"', script)
        self.assertIn(
            "run_core_browser_tests\n  run_client_browser_websocket_test",
            script,
        )

    def test_vm_commands_include_complete_reply_and_progressive_file_suites(self):
        for suite in ('session_lazy_reply_test.dart', 'session_flatbuffers_ppt_test.dart',
                      'session_progressive_file_test.dart',
                      'session_progressive_call_test.dart',
                      'session_goodbye_test.dart'):
            command = f'dart test packages/connectanum_client/test/{suite}'
            for path, function in ((TEST_FAST, 'run_client_fast_tests'),
                                   (TEST_ALL, 'run_client_vm_tests')):
                with self.subTest(script=path.name, suite=suite):
                    body = path.read_text().split(f'{function}() {{', 1)[1].split('\n}', 1)[0]
                    pattern = rf'(?m)^  {re.escape(command)}$'
                    self.assertRegex(body, pattern)
                    for replacement in ('# omitted suite', command + ' --name selected'):
                        with self.assertRaises(AssertionError):
                            self.assertRegex(body.replace(command, replacement), pattern)

    def test_vm_coverage_includes_complete_session_profile_and_reply_suites(self):
        script = (REPO_ROOT / 'bin' / 'test-coverage').read_text()
        for label, suite in (
            ('e2ee_profile', 'session_e2ee_profile_test.dart'),
            ('lazy_reply', 'session_lazy_reply_test.dart'),
            ('flatbuffers_ppt', 'session_flatbuffers_ppt_test.dart'),
            ('progressive_file', 'session_progressive_file_test.dart'),
            ('progressive_call', 'session_progressive_call_test.dart'),
            ('goodbye', 'session_goodbye_test.dart'),
        ):
            with self.subTest(suite=suite):
                command = (f'run_package_coverage connectanum_client '
                           f'connectanum_client_{label} test/{suite}')
                pattern = rf'(?m)^{re.escape(command)}$'
                self.assertRegex(script, pattern)
                for replacement in ('# omitted suite', command + ' --name selected'):
                    with self.assertRaises(AssertionError):
                        self.assertRegex(script.replace(command, replacement), pattern)

    def test_session_mutation_targets_retain_complete_source_and_suites(self):
        targets = json.loads((REPO_ROOT / 'tool' / 'mutation_targets.json').read_text())
        for name in ('client-session-vm', 'client-session-web'):
            with self.subTest(target=name):
                target = targets[name]
                self.assertEqual(target['sources'], [
                    'packages/connectanum_client/lib/src/protocol/session.dart',
                ])
                for suite in ('client_test.dart', 'meta_state_cache_test.dart',
                              'session_e2ee_profile_test.dart', 'session_lazy_reply_test.dart',
                              'session_progressive_call_test.dart',
                              'session_progressive_file_test.dart', 'session_goodbye_test.dart'):
                    self.assertIn(f'packages/connectanum_client/test/{suite}', target['tests'])
                for helper in ('native_runtime_support.dart', 'native_runtime_support_io.dart',
                               'native_runtime_support_stub.dart'):
                    self.assertIn(f'packages/connectanum_client/test/test_support/{helper}',
                                  target['supportFiles'])
                self.assertIn('packages/connectanum_core/lib/src/message/invocation.dart',
                              target['supportFiles'])
        self.assertTrue(targets['client-session-vm']['requiresNativeLibrary'])
        self.assertIn('packages/connectanum_client/test/client_on_transport_io_events_test.dart',
                      targets['client-session-vm']['tests'])
        native_suite = 'packages/connectanum_client/test/transport/native/e2ee_provider_test.dart'
        self.assertIn(native_suite, targets['client-session-vm']['tests'])
        self.assertNotIn(native_suite, targets['client-session-web']['tests'])
        self.assertEqual(targets['client-session-web']['platform'], 'chrome')
        self.assertEqual(targets['client-session-web']['testRoot'], 'packages/connectanum_client')

    def test_native_resolver_regression_remains_in_vm_verification_and_coverage(self):
        suite = 'packages/connectanum_client/test/transport/native/e2ee_provider_test.dart'
        command = f'dart test {suite}'
        for path in (TEST_FAST, TEST_ALL):
            with self.subTest(script=path.name):
                script = path.read_text()
                pattern = rf'(?m)^\s*{re.escape(command)}$'
                self.assertRegex(script, pattern)
                for replacement in ('# omitted native suite', command + ' --name selected'):
                    with self.assertRaises(AssertionError):
                        self.assertRegex(script.replace(command, replacement), pattern)
        coverage = (REPO_ROOT / 'bin/test-coverage').read_text()
        self.assertIn('test/transport/native/e2ee_provider_test.dart', coverage)
        native = (REPO_ROOT / suite).read_text()
        portable = (REPO_ROOT / 'packages/connectanum_client/test/client_test.dart').read_text()
        name = 'publishLazyPayload supports a native session E2EE provider resolver'
        self.assertIn(name, native)
        self.assertNotIn(name, portable)
        self.assertNotIn('nativeClientRuntimeSkipReason', portable)

    def test_browser_verification_and_coverage_include_e2ee_regressions(self) -> None:
        for path in (TEST_ALL, REPO_ROOT / "bin" / "test-browser-coverage"):
            with self.subTest(script=path.name):
                script = path.read_text(encoding="utf-8")
                self.assert_core_browser_test_selected("test/message_e2ee_payload_test.dart", script)
                self.assert_core_browser_test_selected("test/message_e2ee_regression_test.dart", script)
                self.assert_core_browser_test_selected("test/message_lazy_payload_regression_test.dart", script)
                self.assert_core_browser_test_selected("test/message_invocation_test.dart", script)
                self.assert_core_browser_test_selected("test/message_result_test.dart", script)

    def test_browser_verification_and_coverage_include_completion_boundaries(self) -> None:
        for path in (TEST_ALL, REPO_ROOT / "bin" / "test-browser-coverage"):
            with self.subTest(script=path.name):
                script = path.read_text(encoding="utf-8")
                self.assert_core_browser_test_selected("test/mcp_completion_test.dart", script)
                self.assert_core_browser_test_selected("test/mcp_completion_regression_test.dart", script)

    def test_browser_verification_and_coverage_include_mcp_form_boundaries(self) -> None:
        for name in ("test-all", "test-browser-coverage"):
            with self.subTest(script=name):
                script = (REPO_ROOT / "bin" / name).read_text(encoding="utf-8")
                self.assertIn("test/mcp/form_elicitation_regression_test.dart", script)
                self.assertIn("cd packages/connectanum_client", script)
        coverage = (REPO_ROOT / "bin" / "test-browser-coverage").read_text(encoding="utf-8")
        self.assertIn('--report-on=packages/connectanum_client/lib', coverage)
        self.assertIn('--coverage="$coverage_root/raw/client"', coverage)

    def assert_client_browser_suites_selected(self, script: str) -> None:
        client = script.split("cd packages/connectanum_client", 1)[1]
        for relative_path in (
            "test/client_test.dart",
            "test/meta_state_cache_test.dart",
            "test/session_e2ee_profile_test.dart",
            "test/session_e2ee_key_selection_test.dart",
            "test/session_lazy_reply_test.dart",
            "test/session_flatbuffers_ppt_test.dart",
            "test/session_progressive_file_test.dart",
            "test/session_progressive_call_test.dart",
            "test/session_goodbye_test.dart",
            "test/transport/native/message_binding_test.dart",
            "test/transport/local",
            "test/transport/websocket/websocket_transport_web_test.dart",
            "test/mcp/form_elicitation_regression_test.dart",
        ):
            self.assertIn(relative_path, client)
            self.assertTrue((REPO_ROOT / "packages/connectanum_client" / relative_path).exists())
        self.assertNotRegex(client, r"--(?:name|plain-name|tags|exclude-tags)\b")

    def test_browser_commands_retain_client_session_meta_socket_and_form_suites(self):
        for name in ("test-all", "test-browser-coverage"):
            with self.subTest(script=name):
                script = (REPO_ROOT / "bin" / name).read_text()
                self.assert_client_browser_suites_selected(script)
                for relative_path in (
                    "test/client_test.dart",
                    "test/meta_state_cache_test.dart",
                    "test/session_e2ee_profile_test.dart",
                    "test/session_e2ee_key_selection_test.dart",
                    "test/session_lazy_reply_test.dart",
                    "test/session_flatbuffers_ppt_test.dart",
                    "test/session_progressive_file_test.dart",
                    "test/session_progressive_call_test.dart",
                    "test/session_goodbye_test.dart",
                    "test/transport/native/message_binding_test.dart",
                    "test/transport/local",
                    "test/transport/websocket/websocket_transport_web_test.dart",
                    "test/mcp/form_elicitation_regression_test.dart",
                ):
                    with self.assertRaises(AssertionError):
                        self.assert_client_browser_suites_selected(script.replace(relative_path, ""))
                with self.assertRaises(AssertionError):
                    self.assert_client_browser_suites_selected(script + " --name selected")

    def test_browser_verification_and_coverage_include_key_file_boundaries(self) -> None:
        for path in (TEST_ALL, REPO_ROOT / "bin" / "test-browser-coverage"):
            with self.subTest(script=path.name):
                script = path.read_text(encoding="utf-8")
                self.assert_core_browser_test_selected("test/authentication/cryptosign_authentication_test.dart", script)
                self.assert_core_browser_test_selected("test/authentication/cryptosign/key_file_boundaries_test.dart", script)

    def test_browser_verification_and_coverage_include_registration_lifecycle(self) -> None:
        for path in (TEST_ALL, REPO_ROOT / "bin" / "test-browser-coverage"):
            with self.subTest(script=path.name):
                script = path.read_text(encoding="utf-8")
                self.assert_core_browser_test_selected("test/message_registered_regression_test.dart", script)

    def test_browser_verification_and_coverage_include_handshake_metadata(self) -> None:
        for name in ("test-all", "test-browser-coverage"):
            with self.subTest(script=name):
                script = (REPO_ROOT / "bin" / name).read_text(encoding="utf-8")
                self.assert_core_browser_test_selected("test/serializer_challenge_welcome_test.dart", script)
                self.assert_core_browser_test_selected("test/details_feature_announcement_test.dart", script)

    def test_browser_verification_and_coverage_include_lazy_metadata(self) -> None:
        for name in ("test-all", "test-browser-coverage"):
            with self.subTest(script=name):
                script = (REPO_ROOT / "bin" / name).read_text(encoding="utf-8")
                self.assert_core_browser_test_selected("test/custom_fields_test.dart", script)
                self.assert_core_browser_test_selected("test/custom_fields_regression_test.dart", script)
                self.assert_core_browser_test_selected("test/message_details_regression_test.dart", script)

    def test_browser_verification_and_coverage_include_subscription_lifecycle(self) -> None:
        for name in ("test-all", "test-browser-coverage"):
            with self.subTest(script=name):
                script = (REPO_ROOT / "bin" / name).read_text(encoding="utf-8")
                self.assert_core_browser_test_selected("test/message_subscribed_test.dart", script)
                self.assert_core_browser_test_selected("test/message_subscribed_regression_test.dart", script)

    def test_browser_verification_and_coverage_include_ppt_transcoding(self) -> None:
        for name in ("test-all", "test-browser-coverage"):
            with self.subTest(script=name):
                script = (REPO_ROOT / "bin" / name).read_text(encoding="utf-8")
                self.assert_core_browser_test_selected("test/message_invocation_transcoding_test.dart", script)
                self.assert_core_browser_test_selected("test/message_invocation_regression_test.dart", script)
                self.assert_core_browser_test_selected("test/message_invocation_response_lifecycle_test.dart", script)

    def test_timeout_helper_does_not_leave_success_watchdog_alive(self) -> None:
        script = textwrap.dedent(
            f"""
            set -euo pipefail
            source "{COMMON}"
            run_command_with_timeout "quick command" 5 bash -c 'printf done'
            """
        )

        result = subprocess.run(
            ["bash", "-c", script],
            cwd=REPO_ROOT,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            check=False,
            timeout=3,
        )

        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertEqual(result.stdout, "done")


if __name__ == "__main__":
    unittest.main()
