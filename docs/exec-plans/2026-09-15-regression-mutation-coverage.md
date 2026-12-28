# Regression And Mutation Coverage

Status: active; full437 preflight is terminal and a fresh campaign is pending
Started: 2026-09-15
Baseline: `8248ad62` (PR #92 merged into master as `f3323e48`)

On 2026-11-09 the operator approved a fixed-size 64-GiB APFS disk image on the
existing external drive for an isolated clean worktree, scratch and evidence;
no reformatting or deletion is authorized. The image passed full-allocation,
mount, APFS and volume checks. Full437 then failed canonical verification at
the format check because the fresh worktree lacked Dart package resolution.
Its output is terminal preflight-only, with no inventory, controls, collection
or score. Keep original resource limits, tests, operators, deadlines, batching
and independent 95% gates. The optional host-headroom guard remains a separate
proposal. Stop if external I/O makes unchanged control timing unreliable.

Operational continuation for this approved storage path:

1. The completed image is at
   `/Volumes/Storage/Codex/connectanum-native-mutation-20261109/campaign.dmg`.
   Its apparent and allocated sizes were both 68,719,476,736 bytes (64 GiB).
   It is mounted with owners enabled at `/Volumes/ConnectanumMutation`, backed
   by that exact image, and passed `diskutil verifyVolume`. Recheck this identity,
   external free space and mount health before a fresh attempt; fail closed on
   any mismatch.
2. Full437's clean detached worktree, private `TMPDIR`, terminal preflight log
   and status remain inside the image. Its canonical `bin/verify` exited 1
   during formatting: the checkout lacked `.dart_tool/package_config.json`, so
   `package:lints/recommended.yaml` could not resolve. `dart format` used
   `--output=none`; the tracked worktree is clean. Preserve all full437 files
   unchanged, and never count it toward either mutation gate.
3. Commit the updated state/plan and advance the clean detached worktree to
   that exact fingerprint without touching ignored full437 evidence. Before a
   new preflight, resolve workspace Dart dependencies there using the canonical
   bootstrap path while holding the exclusive machine lease. Confirm package
   resolution, clean tracked files and disk admission. Keep all scratch,
   preflight and new evidence on the image; leave prior outputs and
   unrelated external-drive work untouched. Do not automatically relaunch after
   full437's terminal failure.
4. Recheck exact machine-lock holders and native/inference/build users. When
   admissible, use a fresh output and the existing exclusive-lease preflight
   orchestrator, preserving its fail-closed cleanup and original `bin/verify`.
   Require matching inventories, default/lean controls and pilot timing before
   either complete Core/FFI run. The image solves disk admission, not CPU/I/O
   contention; stop on failed controls or original deadlines.

## Objective

The operator's next priority is near-complete regression testing and strong
mutation testing. Target at least 98% executable-line coverage per shipped
component/runtime and 95% killed viable mutations. Investigate every surviving
security-critical mutation. These targets are not current achievements.

The operator's explicit 2026-10-02 request authorizes beta.6 publication before
completion of the full mutation campaign. The 2026-10-03 request also authorizes
beta.7 publication of the router isolation/shutdown fixes. Apart from those release requests, this
plan takes priority over the incomplete component security audit. Preserve its
evidence and resume it after this work;
PR #92 merged on 2026-09-15; publication is outside this coverage goal.

## Baseline And Scope

Hosted CI `34951191887` reports 33,515/40,031 Dart VM lines (83.72%).

| Package | Covered / measured lines | Coverage |
| --- | --- | --- |
| connectanum_core | 6,354 / 7,211 | 88.12% |
| connectanum_client | 7,638 / 9,234 | 82.72% |
| connectanum_router | 15,836 / 19,268 | 82.19% |
| connectanum_mcp | 1,480 / 1,613 | 91.75% |
| connectanum_auth_server | 421 / 455 | 92.53% |
| connectanum_bench | 1,786 / 2,250 | 79.38% |

The compatibility facade is exports only. The VM report does not measure Rust,
browser-only implementations, package hooks/executables, or standalone consumer
applications. Report these scopes separately; never treat missing data as 100%.
There is no existing mutation-testing gate.

## Work And Completion Gates

### CI Wall Time Without Evidence Loss (2026-12-26)

Target: a complete first-attempt `dart.yml` run under 120 seconds, with all
covered lines, mutation outcomes, assertions and performance gates preserved.
The GitHub run [47479481196](https://github.com/konsultaner/connectanum-dart/actions/runs/47479481196)
is a sizing reference only, not a baseline for this checkout: different SHA
and extra MQTT and arm64 jobs. Elapsed time was 4,026 s. Excluding MQTT and
the extra arm64 build leaves 45,159 runner-seconds across 36 jobs, peaking at
20 concurrent jobs. Even perfect packing of that work at 20 slots takes
at least 2,258 s. Scheduling alone cannot meet the objective at that throughput.
Mutation jobs accounted for 38,396 runner-seconds. Router binding started
500 s after the shared build ended and ran for 3,445 s. The workflow now
allows the non-native groups to start independently, listing longer groups
first without assuming that GitHub guarantees scheduling priority.

- [x] Isolate Rust/native, VM coverage and consumer runs; preserve the full
  local command and verify the hosted union against the serial CI inventory.
- [x] Remove the native-build wait for non-native mutation jobs. Partition
  router binding and MCP using existing isolated runner and independent
  complete-inventory merge. Keep all 34 original grouped/standalone targets.
- [x] Require all 45 jobs in the deployment audit and add a strict elapsed
  time check independent of test deadlines. Keep both protected names.
- [x] Add `tool/compare_ci_evidence.py` and negative controls for absent
  reports, changed inputs and equal totals hiding lost lines or assertion
  kills. See `docs/github_deployment_chain.md` for the two-run procedure.
- [x] Local `bin/verify` passed; the earlier 90-second Cargo fixture timeout
  did not recur. Four platform/opt-in Python skips, 20 native-only browser
  skips, no browser retries, three existing vendored Rustls warnings.
  Rechecked all 20 CI execution contracts after the final comparison
  changes. YAML expansion matches the 45 audited names, and all 21 mutation
  group timeouts and browser choices match the original workflow.
- [ ] Measure clean hosted runs for the original and updated commits on this
  branch. Compare raw VM, packaging, browser and app coverage plus complete
  mutation inventories, equivalent justifications, assertion kills and
  survivors by target and ID. Do not equate floor compliance with no loss.
  Record queue time, critical path and runner usage before further scaling.
  Do not replace full runs with cached results or narrow the test scope.

### Mutation Runner Timing (2026-12-26)

- [x] Dispatch the original revision `77b1c4ca` without changes (run
  51932878056). Linux denied access to a pre-existing runner process.
  Exclude only protected processes demonstrably older than the command
  owner. Fail on unresolved inspection. Do not ignore infrastructure errors.
- [x] Measure the inspection-only revision `46e1feb3` (run 51933519300).
  Fast Checks took 244 s; browser coverage took 921 s. Two real native
  parallel fixtures failed without retained inspection details; collect
  sanitized diagnostics. The Flutter WASM WebRTC fixture stalled before
  its first test in both 120 s attempts. No deadlines were extended.
- [x] Alternate normal vs JIT package:test CLI in a private local snapshot
  with identical test arguments and physical source edits. Three Base64 VM
  mutants took 3.422 vs 2.468 s, three Chrome mutants 9.153 vs 7.955 s,
  three router binding compile errors 3.033 vs 2.164 s. Matching outcomes,
  test multisets and kill evidence; these tiny samples exclude 6.374 s
  training and controls and do not estimate CI or mutation scores.
  Both router clean runs retained all 1,892 cases.
- [x] Measure run 51933519300 through termination (10:17:17 to 11:05:59
  UTC, 2,922 s, failed). Count the MCP aggregate once, not its shards.
  Complete target reports contain 6,060 VM and 1,284 Chrome outcomes;
  summed mutation wall time was 23,607.22 and 8,637.79 s respectively.
  At the observed peak of 20 jobs, unchanged work would need at least
  1,612 s even ignoring controls, setup, all other jobs and waiting.
  This is a throughput estimate, not a limit on future implementations.
- [ ] Resolve failures of 51936243342 (`cc49340c`). All six Chrome
  training logs report a missing file named `compile`; the VM-first local
  probe did not exercise Chrome-first training. Linux resource detector
  tests assume UID 501 (six failures reproduced with UID 1001). WampApp
  WASM stalled twice after compilation, before the first case, despite a
  local pass. GuardMalloc was cancelled without an assigned runner after
  1,656 s (hosted macOS arm64 capacity). No retry or relaxed gates.
- [x] Partial comparison only: for auth-server, core-contracts-vm,
  core-utils-vm, installers, router-authorization and router-http-auth-vm
  the two revisions' complete reports cover 13 targets and 1,737 outcomes.
  The raw-log comparison found no lost cases, assertion failures or kills.
  Summed per-mutant time fell from about 3,431 to 2,427 s (29.3%); this
  excludes controls, launcher training and queue time. Not a parity audit.
- [ ] Resolve the additional `core-e2ee-vm` comparison failure for
  `06055f2a313168b1f584` (byte validation at line 862). Both reports
  record a kill and 167 test starts, but the read-once encrypted list case
  failed its assertion only in 51933519300. The case uses fresh random
  bytes; a fixed boundary case killed this mutant in both logs. Retain the
  per-case comparison and all original tests; this is not a parity pass.
- [x] Reproduce Chrome-first training failure using a real compiler CLI
  child in the VM fixture. Direct Dart app-JIT training exposes the CLI
  instead of `dartvm`; the same regression now passes. On macOS, compare
  `core-base64-web` diagnostic shard 0/90 from scratch with each launcher:
  three identical IDs, source hashes, case/failed-assertion multisets and
  kill evidence. Two kills, one survivor, no shard score. Execution alone
  was 13.127 vs 10.844 s; elapsed including training and controls was
  33.03 vs 41.83 s. Both methods still require fresh full runs.
- [x] Reproduce all six resource fixture failures with UID 1001 and verify
  all ten detector cases with both UID 501 and 1001, including a foreign
  owner. No change to resource policy or process inspection.
- [x] Audit failed run 51936243342 (2,424 s, 34 successful, ten failed,
  one cancelled). Across the 25 VM target reports 6,060 IDs retained
  their statuses, with 23,607.221 vs 18,609.535 summed seconds. Browser
  Core LCOV matched 12,841 hit lines out of 13,688 in 93 files. Missing
  inventories and the assertion mismatch above preclude a parity claim.
- [x] Reproduce job 160576768804 with a fresh locked ffi-test build using
  http 1.6.0. The existing HTTP/3 wrapper test failed at line 70 with -4.
  Supply the already UTF-8-validated value as bytes to the request builder;
  leave name handling and validation intact. After rebuilding, the same
  test passed, including bad names and CRLF rejection. Apply identically
  to both comparison revisions. Logs under
  `/tmp/connectanum-mutation-speed.tAzaeoLA/`: `h3-before-build.log`,
  `h3-after-build.log`.
- [x] Resolve the fresh-lock HTTP/2 blocker (see Server Accounting And
  Mutation Reports below). `verify-repair1.log` (SHA-256
  `0ce76f94e23cdf875d8b08e8d70578ef282e679cb41c642522846a1db6257f77`)
  ended after 195.06 s in ct_core, with two protection failures. In
  `ci-probe-and-h2-1.log`, 25 CI contracts, three WampApp script checks
  and Rust formatting passed, then the same two of five HTTP/2 checks
  failed with h2 0.4.21. Its [server builder documentation](https://docs.rs/h2/0.4.21/h2/server/struct.Builder.html#method.data_frame_budget)
  distinguishes the per-stream empty frame allowance from the configurable
  memory budget. Do not change the existing production-builder tests, the
  transport windows or the dependency to evade the failures.
- [x] Check the actual hosted Flutter browser. Local Chromium 149 returned
  WebGL=2 WasmGC=1 on a loopback page using a private profile; the first
  dump-dom approach timed out locally. The diagnostic emits only fixed
  statuses and does not replace the real WebRTC tests or change deadlines.
  For the hosted result and driver checks see Hosted Flutter below.
- [ ] Audit first-attempt wall time from dispatch through aggregation;
  compare two successful runs with `--verify-runner-change`. Keep the
  original workflow reference and failed evidence. No paid runners or merge.

### Hosted Flutter (2026-12-28)

- [x] Inspect [52269895796](https://github.com/konsultaner/connectanum-dart/actions/runs/52269895796)
  on `00fa82d9`. Chrome for Testing 159.0.8154.112 passed the voice and
  video cases in JavaScript, then reported `WebGL=0 WasmGC=1`. Neither
  WASM attempt reached the first case in 120 s (exit 124). No application
  coverage or WASM mutation controls ran. Evidence under
  `/tmp/connectanum-mutation-speed.tAzaeoLA/`: `candidate-3/logs/161643997062.log`,
  SHA-256 `2314af6bd443e8c0891abfd4b5689cdd8866841717da3af18d8b93848ef3bfbb`.
  GitHub cancelled GuardMalloc after 1,138 s without assigning a runner
  (job 161643996930, macOS arm64 capacity). No ownership result.
- [x] Rust and Native Tooling passed on Linux: 250 Python tests including
  the resource fixtures and 1,420 Rust cases. Log `candidate-3/logs/161644851278.log`,
  SHA-256 `cb70350c500aeb8cb3de183868bc193170b035b19d1ce0b7441efa1d327c2d3b`.
  The two FFI suites took 226.55 and 235.81 s. Each had a 212 s gap before
  `disposing_receipt_does_not_cancel_borrowed_write_or_release_loan`
  completed; only the second ran serially. Investigate without reducing
  the 8 MiB payload, backpressure, protocols or ownership assertions.
  Core browser coverage matched 51933519300 and 51936243342 in both
  directions (93 files, 12,841/13,688 lines). Not a full parity result.
- [x] Pre-change `bin/test-fast` passed (887.62 s, four Python skips,
  existing AsyncFd warning). `hosted-before-webgl-fast1.log`, SHA-256
  `2f9a33fbd105c3aad35d615a34b5850b3d186147997fa345239857366f5e8a89`.
  [Flutter 3.47.1](https://github.com/flutter/flutter/blob/6655482ec06e547f90abf8ae7590466f4415978d/engine/src/flutter/lib/web_ui/flutter_js/src/loader.js#L89-L95)
  requires WebGL for Skwasm. Use Chromium's documented
  [OpenGL ES driver mode](https://chromium.googlesource.com/chromium/src/+/main/docs/gpu/swiftshader.md)
  only for the WASM probe, suite and dart2wasm controls on
  [GitHub-hosted](https://docs.github.com/en/actions/reference/workflows-and-actions/variables)
  Linux. No fallback flag, timeout change, browser downgrade or JS change.
  The launcher regression failed only for that environment before the fix
  (`webgl-scope-red1.log`). Both shell syntax checks and 11 focused tests
  passed afterwards (`webgl-scope-green1.log`). A separate local Chromium
  149 launcher with the same driver arguments reported WebGL 2 and WasmGC;
  real WASM voice and video WebRTC passed in 10.98 s on the first attempt.
- [x] Local Flutter WASM reporter integration passed in 163.48 s.
  Verified all six before/after controls and mutant log digests. Both
  assertion fixtures passed the gate; neither error-only case nor either
  timeout received assertion credit. Evidence: `webgl-webrtc-controls1.log`,
  SHA-256 `fef6d0b0069f269bfadcb9e704faba07d341ae16979b80633e0dd57ec582cf78`;
  `webgl-control1/chrome-dart2wasm/mutation-report.json`, SHA-256
  `2983fef124d01d06bc3d914325bf64fb23d9b8cbaee3f5ece0586e6a8615be90`.
  This is a negative-control suite, not a product mutation score.
- [x] Local `bin/verify` passed in 1,343.95 s (exit 0, `verify-webgl1.log`,
  SHA-256 `6b934f1b9f0ea4bfb24fb27d7ec0eeff73b57d92e144f96dcf91d3463e06166f`).
  1,419 Rust tests passed. Four Python skips, 4,751 Core and 2,829 client
  Chrome passes, 20 native-only skips, no browser retry. Existing Rustls
  and AsyncFd warnings. This does not run the hosted Flutter job.
- [x] [Run 52280373333](https://github.com/konsultaner/connectanum-dart/actions/runs/52280373333)
  on `0813a418`, attempt 1: WampApp passed in 1,178 s. Chrome for Testing
  159.0.8154.112 reported `WebGL=2 WasmGC=1`. Both voice and video WebRTC
  passed in JavaScript and WASM without retry. The release web build passed.
  Evidence: `candidate-4/logs/161678918286.log`, SHA-256
  `cee4afea4b796ced32937f8fac4d3f7e633844f0cfdcba3d8395531a5c4b254f`.
- [x] Verified the hosted log for 7 VM, 6 dartdevc and 6 dart2wasm
  reporter controls (87.490, 313.805 and 215.072 s respectively). Only
  the two assertion fixtures per platform cleared the assertion gate.
  Error-only, timeout and VM crash controls did not. These are control
  results, not mutation scores; the job did not upload individual Flutter
  fixture logs. Rebuilt both shared application summaries from LCOV.
  Each covers 11 files with 15 raw JSON inputs. VM: 1,537/1,540 lines;
  Chrome: 1,768/1,792. Both policies passed. No comparison to a green
  reference yet.

### Hosted Timing And Evidence (2026-12-28)

- [x] [CI 52280373333](https://github.com/konsultaner/connectanum-dart/actions/runs/52280373333)
  on `0813a418` completed green on attempt 1. All 45 required job names
  matched, no skipped jobs or steps. 10:56:44 to 12:07:26 UTC = 4,242 s
  including queues. At most 20 jobs ran concurrently, using 36,482
  runner-seconds (30,142 for mutation jobs). Even perfect packing at
  that peak would take over 1,824 s for this workload. Not a <120 s run.
  Matched 43 upload digests to the API and checked 45 job logs under
  `candidate-4/`, 955 native source hashes, library and lock, 11 live
  peer checks per transport and all 36 RawSocket PPT wire/body rows.
- [x] Critical path: shared ffi-test build finished at 10:58:12.
  Dart VM Coverage waited 1,151 s and ran 2,972 s. Full Verify waited
  another 22 s and ran for 9 s. The VM suite step took 2,930 s, with
  1,642 benchmark and 4,958 main router tests passing. The two report
  intervals were 634.29 and 633.64 s (`candidate-4/logs/161679657762.log`,
  SHA-256 `5d70958dca0cc46939448bf2116fc69d33cbee62f2bbd15493d2f431d7c476d5`).
  Rust and Native Tooling took 722 s, including 281/297 Linux FFI tests
  and the same two 212 s gaps as on `00fa82d9`.
- [x] Rebuilt all five coverage summaries with the original policies.
  The three common LCOV inventories and hit sets matched `00fa82d9`
  in both directions. The two app reports are documented above.
  Rechecked all 9,362 raw mutation log hashes including copies, independent
  inventories, clean controls and both shard merges. Across all 34 targets,
  6,060 VM and 1,284 Chrome statuses matched the previous run. No lost
  completed cases or assertions relative to that run. Summed mutant time:
  19,628.058 s VM, 7,792.941 s Chrome. Evidence: `candidate-4-diagnostic1.log`,
  SHA-256 `991c51c67f96165c4dacc35057f9585c53f0c35a021af95dce77a4ca43b2d4fc`.
  This is diagnostic only: the previous run failed, and the per-case
  difference from `46e1feb3` remains. Compare against a green reference.
- [x] Raw job logs had no GitHub error or warning annotations. The
  stricter deployment log patterns still matched 33 lines: six Node
  DEP0005 notices, two Python skip summaries, 20 native-only Chrome skips
  plus their group and summary, two HTTP resets around fault-injection
  cases and one curl reset in CLI smoke. Do not claim a clean log scan.
  [WampApp Artifacts 52280355603](https://github.com/konsultaner/connectanum-dart/actions/runs/52280355603)
  is separate: seven jobs passed, but the iOS job was cancelled without
  a runner (GitHub macOS arm64 capacity). Verified artifact 18042724303
  by archive hash and reproduced its 28 passing metrics across application,
  memory and disk transfers using the checked-in policy.
- [ ] Isolate the CLI effect using the same repaired inputs, required jobs,
  shard partitions and evidence checks, but the original plain `dart test`
  invocation for every mutant. This comparison does not isolate the earlier
  scheduling changes. Keep the failed historical runs and their raw data.
- [x] Prepare the plain-launcher reference. Pre-change `bin/test-fast`
  passed in 874.20 s (four Python skips, existing AsyncFd warning).
  `hosted-before-reference-fast1.log`, SHA-256
  `96e6c5819d13e53cd82c5e9ea2647c9f452a2d2068b1f73fa03a7b1609840885`.
  Parsed the YAML, expanded all 45 distinct audited job names and verified
  the workflow byte-for-byte against `0813a418` except for five removals
  of `--precompile-test-cli`. Both producers and mergers use ordinary
  mode. Baseline and restored logs remain mandatory. No deadline changes.
  26 CI, 108 mutation and 88 verification script tests passed; the Linux
  subreaper check was skipped on macOS. `reference-contracts1.log`, SHA-256
  `d6f51cd0e3b60af0d7adc3dcea331b20dbe6e0bfc1f0afb463bebfa10ba00c9b`.
- [x] Local `bin/verify` passed on the reference (exit 0, 1,344.65 s).
  1,419 Rust tests passed, including both FFI modes. Dart included
  1,642 benchmark and 4,958 main router tests. Chrome passed 4,751 Core
  and 2,829 client cases without retry. Four Python and 20 native-only
  Chrome skips. Existing Rustls and AsyncFd warnings and one curl reset
  during CLI smoke. `verify-reference1.log`, SHA-256
  `bc2dabc16b5a491450088c3c1514b639052e305be69e3724e1ffe304e76482b6`.
  This local result does not certify hosted timing or parity.
- [x] [Reference 52301275009](https://github.com/konsultaner/connectanum-dart/actions/runs/52301275009)
  on `b2d72faf`, attempt 1, failed (13:06:56 to 14:08:56 UTC = 3,720 s).
  All 45 required names matched, 43 succeeded. GitHub cancelled
  [GuardMalloc](https://github.com/konsultaner/connectanum-dart/actions/runs/52301275009/job/161748520936)
  after 1,532 s without assigning a macOS arm64 runner (no steps,
  runner ID 0, capacity annotations). Full Verify rejected exactly
  `native-memory: abandoned`. No retry or substitution. Under
  `reference-1/`, matched 44 assigned logs to 42 upload digests, 955
  native input hashes, library and lock, 11 peer checks per transport
  and 36 RawSocket PPT rows. The strict log scan still found 33 matches.
- [x] Peak 20 jobs; 38,916 assigned runner-seconds, 33,607 in mutation
  jobs. The critical `core-lazy-web` waited 698 s and ran 3,005 s; Full
  Verify waited 7 s and ran 8 s. VM coverage waited 1,217 s and ran
  1,958 s including report intervals of 399.76 and 396.28 s. WampApp
  passed both WebRTC modes and 19 reporter controls in a 1,114 s job.
  Linux FFI suites passed 281 and 297 tests in 225.14 and 234.11 s,
  again with two roughly 212 s intervals at the borrowed write case.
- [x] Checked 9,260 mutation log digests including copies, re-merged
  the 3 binding and 10 MCP shards, compared clean/restored controls
  and reclassified raw logs against `0813a418`. Same 34 targets, 7,344
  statuses, no lost completed cases or assertions. Plain vs snapshot
  summed mutant seconds: VM 23,584.218 vs 19,628.058, Chrome 8,075.359
  vs 7,792.941. Total fell 13.4%, with mixed results across targets:
  `core-lazy-web` 2,942.643 vs 1,571.854, `core-base64-web` 955.969 vs
  1,432.805. These totals exclude launcher preparation and queues.
  Diagnostic only: `reference-1-controls1.log`, SHA-256
  `6bad968fac48e81d83bd64b62aae6687728d584d66439bec18a68e176e64c380`.
- [x] Reproduced all five LCOV summaries. The measured line inventories
  matched. Packaging, Core browser and both app hit sets also matched.
  VM library had 44,848/47,751 handwritten lines (45,577/51,189 raw).
  In `router_boss.dart`, the unknown-listener endpoint fallback (892)
  had 0 vs 2 hits and the WebSocket poll exception (1298-1299) 1 vs 0
  each, plain vs snapshot. Source, VM tests and coverage jobs did not
  change. This does not establish a cause or justify offsetting lost
  lines against gains. No successful-run comparison was claimed.
- [x] Before adding regression cases, `bin/test-fast` passed in 987.24 s
  with four Python skips, the AsyncFd warning and a CLI smoke curl reset.
  `hosted-before-router-boss-fast1.log`, SHA-256
  `221d8b7aec1b1d14b0af2262fb79082ce125efbfba40877deacaa64bbbff2b28`.
- [x] Added two cases to `router_runtime_test.dart` without changing
  existing tests. Queue a measurement for an unknown listener and check
  its emitted ID, endpoint, protocol and count. Raise connectionNotFound
  only in the WebSocket poll after a handshake and check the reported
  error and worker removal in order. The shared error hook would instead
  have fired on the earlier generic poll.
- [x] Both cases passed in a fresh VM process, no skips or retries
  (`router-boss-focus1.log`). Raw JSON and LCOV both give 892:2, 1298:1,
  1299:1 in `router_boss.dart`. The first formatter invocation using the
  /tmp alias produced an empty file, retained but rejected. Reformatting
  the same raw corpus from the physical workspace root with the package
  library filter produced `boss-coverage1/lcov-root.info`, SHA-256
  `0a2846fdea8af8ed99c7abed63003b4b47eb8194572add13af10158e0cd87a70`.
- [x] Run each case separately. Raw VM counts and LCOV agree for all
  three lines: metrics only 2/0/0, WebSocket only 0/1/1. Neither run
  skipped or retried a case. Evidence: `router-boss-focus2.log`,
  `router-boss-focus3.log`, `boss-coverage2/lcov-root.info` (SHA-256
  `d7b2f8621cd9902efe50422eed6dd3a7d21dabeb392ece29d0deecacae95d269`)
  and `boss-coverage3/lcov-root.info` (SHA-256
  `3d55899278336b9080fba9f831934223472b9acd7b12253e2dcb5110a5ed8fe5`).
  Retain strict event order and single-poll assertions: the boss
  reports the error and removes the connection synchronously before
  notifying the worker. The fake consumes each queued input once.
  No production files or coverage policies changed.
- [x] Local `bin/verify` passed in 1,345.06 s (exit 0).
  Compared with `verify-reference1.log`, the main router suite passed
  4,960 instead of 4,958 tests. Other suite totals matched, including
  1,642 benchmark tests and 2,829 Chrome WASM tests. Four Python skips
  and 20 native-only browser skips were unchanged. No browser retry.
  Existing Rustls and AsyncFd warnings and the CLI smoke curl reset
  were also present in the previous run. `verify-router-boss1.log`,
  SHA-256 `dd353b7b4c1bd2e7809743fb0ea5d83579da9fef65082b58cd846f3ebae6cf4e`.
- [ ] Measure a fresh plain CLI reference and snapshot candidate with
  these same tests. Require two complete green runs before comparing
  coverage and launcher evidence.
- [x] Run 52280373333 GuardMalloc passed on macOS arm64 in 89 s.
  Five gate controls passed. Checked all 20 recorded log digests, the
  loader evidence in each of eight groups and 87 distinct successful
  cases. Matched 263 tracked input hashes and the resolved lock against
  the Linux ffi-test lock. Report under
  `candidate-4/native-ownership-guardmalloc/native-guardmalloc/report.json`,
  SHA-256 `3eb6daacb4cb2b81ff8a14f029bdb8f7b267b8eeab6727af5800e02d14dbdb11`.
- [x] Run 52269895796 ended red (09:50:50 to 10:46:02 UTC, 3,312 s).
  All 45 required names present, 42 passed. Full Verify rejected exactly
  WampApp and the unassigned memory job. Matched the 40 artifact upload
  digests to the API and checked the 44 assigned job logs. The 955 native
  source hashes, library and lock matched the manifest. Each live peer
  transport passed 11 checks; 36 RawSocket PPT rows matched wire and body.
- [x] Rebuilt the three available LCOV summaries from raw line inventories:
  VM library 44,847/47,751 handwritten lines (45,576/51,189 raw), packaging
  792/820, Core browser 12,326/12,805 handwritten (12,841/13,688 raw).
  Neither application LCOV report exists. Do not infer overall parity.
- [x] All 9,362 mutation log digests matched, including shard copies.
  Counting each target once, 6,060 VM and 1,284 Chrome statuses matched
  51933519300. Summed mutant seconds were 20,021.101 and 7,377.100
  respectively, down from 23,607.221 and 8,637.791. This is diagnostic:
  both runs failed, native inputs differ and the `core-e2ee-vm` assertion
  mismatch for `06055f2a313168b1f584` recurred.
- [x] Re-merged the ten MCP and three router binding shards against
  their independent inventories and matched the reports and controls.
  Reclassification and per-case comparison of all 34 targets found
  exactly the one missing assertion above, not a lost mutant kill.
  Diagnostic only: `candidate-3-diagnostic1.log`, SHA-256
  `7ed7bcd1077297773dc008f644d3acd1d83f95175abb378580057c1c9ff5dc3f`.
- [x] Peak 20 simultaneous jobs, 35,273 assigned runner-seconds. The
  critical `core-lazy-web` job waited 994 s and ran 2,305 s before Full
  Verify. Its 288 non-compile-error mutants spent 1,919.93 of 2,075.05 s
  up to the first successful suite load in the reporter. For MCP, the
  corresponding interval was only 501.76 of 8,240.65 s (839 mutants).
  Across all MCP suites, loading events account for 3,896.58 s and the
  expired-grant case alone for 888.13 s. On `router-remote-wamp-vm` the
  custom CA case took 828.39 s across 202 viable mutants. These are
  summed reporter intervals, not CI wall times (`candidate-3-stage-detail1.log`).
  VM coverage took 1,780 s in the suite step, including two intervals of
  339 and 334 s for reporting the same raw corpus under different scopes.
  Preserve the distinct policies, raw measurements and denominators.

### Server Accounting And Mutation Reports (2026-12-28)

- [x] Before the pin and log processing changes, `bin/test-fast` passed
  (1,043.41 s, four Python skips, existing AsyncFd warning). Evidence in
  `/tmp/connectanum-mutation-speed.tAzaeoLA/hosted-before-h2-fast.log`,
  SHA-256 `6c8ca8e937173b9a547597a549458203cf187cea892d8ef323e2e5115ecb92b2`.
- [x] Keep the compatibility behavior of [h2 #1014](https://github.com/hyperium/h2/pull/1014)
  as the default. Pin transport Core and FFI to the same
  [opt-in fork](https://github.com/konsultaner/h2/commit/2a1518c9c3f511add59b3b427da442290b31f99e)
  on upstream `39a3c7c3`, h2 0.4.21. Enable the option in the production
  server builder only. No change to clients, transport windows, thresholds,
  END_STREAM handling or the downstream tests.
- [x] Fork: cargo fmt, locked unit and doc tests (451 + 41 passed), locked
  integration suite (242 passed), unstable check, Clippy with warnings
  denied, benchmark build. Fourteen existing ignores in total. Evidence:
  `h2-verify1.log`, SHA-256
  `3ab5b3704a5913859b4a8bcbac8e23f74d35eb04064c893be36ea30ab36e9337`.
  Same dependency lock and unmodified default-mode bench, alternating
  execution order. Six pairs initially showed 3-4% slower medians. In 30
  further pairs, median current-thread, multi-thread and write-contention
  times were 316/458/431 ms upstream vs 318/464.5/430 ms fork; median
  throughput 2,372.1 vs 2,381.2 MiB/s (`h2-comparison1.log`,
  `h2-comparison2.log`). Not a strict-mode or CI performance certification.
- [x] Cargo tree and lock inspection confirmed a single h2 0.4.21 at
  `2a1518c9c3f511add59b3b427da442290b31f99e` for both consumers. Formatting,
  all five original HTTP/2 checks, 381 Core unit and three integration
  tests passed. Existing AsyncFd warning. CI execution: 26 tests passed;
  mutation tooling: 108 passed, one Linux-only subreaper skip on macOS.
  `ct-h2-1.log` SHA-256
  `5143a1bd4ca03d7286b36e158f3e4f49a92e2422a8283123b75c98f4f4ff31f8`.
- [x] Canonical `bin/verify` on the repaired candidate passed (exit 0,
  1,442.26 s, `verify-h2-1.log`, SHA-256
  `c534b693af561b5d17540e2144fbf4827020a5cad2a95d2e793b36d1b8b406e9`).
  1,419 Rust tests passed, including 381 Core unit and both FFI modes
  (282 and 298). Four Python skips. Dart included 1,642 benchmark tests,
  4,958 main router tests plus isolated suites, consumer smokes and
  4,751 Core / 2,829 client Chrome cases with 20 native-only skips and
  no browser retry. Warnings remain for vendored Rustls lifetimes, Tokio
  AsyncFd and deprecated Rustls APIs in the HTTP stream benchmark.
  This local run does not measure hosted coverage or mutation parity.
- [ ] Track [h2 #1042](https://github.com/hyperium/h2/issues/1042);
  follow the [contribution policy](https://hyper.rs/contrib/ai-policy/)
  for the issue, documentation and PR. Retire the pin only after parity.
- [x] Single-pass reporter decoding for the runner and shard merge:
  the initial merge regression found 52 decodes instead of 32 for 20
  outcomes and 12 controls (`ci-parse-red.log`). Four runner and five
  aggregation checks passed. Both code paths matched the recorded status
  and kill evidence for all 699 SHA-256-checked router-message-binding-vm
  logs from 51936243342 (529 killed, 156 compile errors, 14 survived).
  Alternating analysis order: 10.635 s for separate classification and
  evidence vs 6.360 s combined. This excludes execution and is not a new
  mutation score or an end-to-end measurement. `ci-parse1.log` SHA-256
  `6cdb8a6177a119aab29d05270e435e001c1320be221be6b71c0205d065d0f96d`.

### Dart 3.14 Toolchain Follow-up (2026-11-17)

- [x] Run the pre-change `bin/test-fast` on Dart 3.13.1 (exit 0; log
  `/tmp/connectanum-dart314-baseline-test-fast-20261117.log`).
- [x] Install the official macOS ARM64 Dart 3.14.0 SDK after checking its
  published SHA-256; align `.tool-versions`, all direct CI Dart setup steps,
  reusable package publishing inputs and the shared pub cache keys.
- [x] Preserve the 3.10.0 package SDK lower bounds; check Dart 3.14 formatting
  (695 files, zero changes). Update the existing CI SDK expectation.
- [x] Run the Dart 3.14 analyzer (exit 0, the same 30 informational diagnostics
  as the baseline); verify that a fresh login shell selects Dart 3.14.0.
- [x] Run canonical `bin/verify` under Dart 3.14.0 (exit 0). Rust/native,
  Dart VM, package/CLI consumers and Chromium/Dart2Wasm all pass. Browser
  counts are 4,751 core and 2,829 client cases, with 20 native-only client
  skips and no retries. No compatibility repair was needed.

Completed verification log: `/tmp/connectanum-dart314-verify-20261117.log`,
SHA-256 `65f2d7a323813bfeb300cb3334aa65bb6055675fe1512ec71bc4974950026373`.
The analyzer log is `/tmp/connectanum-dart314-analyze-20261117.log`.
All 16 changed CI YAML files parse, and the existing composite setup regression
passes with the updated SDK expectation. These are local results; hosted CI
for this toolchain update remains pending.

The package publishing jobs disable the [reusable workflow's optional Flutter
installation](https://github.com/dart-lang/setup-dart/blob/v1/.github/workflows/publish.yml)
so its SDK cannot replace the selected standalone Dart toolchain.
Local review findings were checked against the actual diff and official
setup-dart definitions: both benchmark jobs select 3.14.0, `use-flutter` belongs
only to the reusable publish workflow, and validation/publishing are separate
jobs that each need an SDK. No actionable review finding remains. Review output:
`/tmp/connectanum-dart314-pin-review-20261117.txt`.
This follow-up launches no mutation campaign. Existing failed campaign evidence
and the independent native gates remain unchanged.

### Work436 Router Example Preflight And Fresh Campaign

Full436 failed canonical preflight when the interactive router-hosted example
did not report readiness inside the unchanged 20-second lifecycle test
deadline. Its raw evidence is terminal, incomplete and unscored. No exact
native collection started. Interactive example startup now registers the API
and reports readiness without running the exhaustive self-smoke suite; the
`--smoke-and-exit` path retains all checks. The lifecycle regression rejects
self-smoke output during interactive startup. The public shell smoke compiles
the example before starting its unchanged endpoint-readiness clock, so cold
build hooks are setup work rather than endpoint latency. Focused lifecycle,
CLI and smoke checks and complete `bin/verify` pass on 2026-10-10. The final
verification log is `/tmp/connectanum-verify-aot-20261010.log`, SHA-256
`1eb1ba7079665621117dbd460200db618f580da7516ab709abd17411f4ce92e1`.

Use the committed implementation, regression test and state as the new
fingerprint. Before starting a fresh campaign, use only the existing guarded
project-cache reclamation path if necessary to satisfy the unchanged disk
policy; do not touch full436 or any prior raw evidence. Repeat canonical
preflight, exact inventories, controls, and both full Core/FFI gates with the
original operators, tests, deadlines, 32 batches, four workers/four Cargo jobs,
resource policy and independent 95% thresholds. No partial outcomes count.
No push or publication; the detailed actual measurement report remains open.

### Work433 Host-Reboot Recovery And Immutable Resume

Treat full433 as terminal partial evidence only. Its committed `22408f2c`
preflight passed canonical verification and froze exact 1,970-Core and 1,297-FFI
inventories. Both 31-candidate controls retained identical outcomes and 552
baseline tests. The exact Core campaign atomically retained 30 of 32 complete
batches before the host rebooted; batches 30/31 are partial, FFI never started
and no owner or lease holder remains. Preserve every raw artifact unchanged.
Neither the partial Core outcomes nor full433 establish a score or gate.

Reproduce the missing restart contract before changing the runner. Resume must
always target a fresh output and accept only manifest-recorded complete batches;
reaudit their source, tests, tools, compiler/build environment, resource policy,
inventories and raw outcomes. Explicitly record and rerun missing, partial and
unrecorded batches without crediting their retained outcomes. Reject pilots,
configuration drift, malformed/duplicate records, output aliasing and mixed
manual reuse before workers start. Keep the prior campaign byte-identical.
Checkpoint the coordinator manifest with an fsynced atomic replacement so a
process or host interruption preserves the preceding valid checkpoint.

Fail-first tests reproduce the absent resume API. Focused tests cover atomic
write/replace failure, metadata rejection and immutable reuse. A real Cargo
fixture reaudits two manifest-recorded batches, deliberately excludes two
unrecorded completed directories, reruns them in a fresh output and passes the
complete 8/8 gate. All 190 native mutation-tool tests pass. The new parser reads
the actual full433 evidence as exactly 30 reusable batches plus partial 30/31;
all 33 campaign/batch manifest hashes remain unchanged. The pre-change
`bin/test-fast` baseline and final `bin/verify` pass; the latter includes native,
Dart, integration and Chrome/Dart2Wasm suites.

The runner is part of the evidence fingerprint, so no old batch can certify the
new implementation. After final verification, commit implementation, tests and
state together and start full434 from a fresh matching snapshot. Repeat controls
and both exact full gates with unchanged 32 batches, four workers/four Cargo jobs,
operators, original tests, assertions, deadlines, disk reserve and 95% threshold.
No push or publication; the detailed actual measurement report remains open.

### Work432 Transient Rejected Companion Confirmation

Treat full432 as terminal partial evidence only. Its committed `41831b65`
preflight passed canonical verification and froze exact inventories of 1,970
Core and 1,297 FFI candidates. Default and lean controls independently audited
the same 31 outcomes and 552 baseline tests; lean kept the lower measured cache
footprint. The exact Core campaign retained 24 of 32 audited batches and stopped
incomplete after 20,544.48 seconds. FFI never started, so neither the partial
Core outcomes nor full432 establish a score or gate. Preserve all raw evidence.

Full432 failed when three worker samplers saw PID 82229 as an active
`ollama_companion.py tests` request in a single process-table snapshot. The
exclusive campaign lease remained intact and rejected that request's shared
lease; the contender exited immediately afterward. The independent process
guard therefore needs to distinguish that bounded startup/lease-rejection race
without accepting real overlap. Reproduce visible-then-gone snapshots before
changing behavior. After an initial candidate only, wait 750 ms and require the
same PID, parent, executable, script and role in a fresh successful snapshot.
State changes do not change identity. Do not delay ordinary empty snapshots.
Persistent matches still block; PID reuse, confirmation timeout and any
non-timeout process-table failure stay fail-closed and uncredited.

The fail-first race regression fails the prior one-snapshot implementation.
Focused resource coverage now has 37 passing tests, including no-delay empty
sampling, persistent/state-changing identity, disappearance, PID reuse,
initial and confirmation snapshot failures. All 182 native mutation-tool tests
pass, the pre-change `bin/test-fast` baseline passes and fresh exact-code
`bin/verify` passes, including native, Dart, integration and Chrome/Dart2Wasm
suites. Commit implementation/tests/plan state together, then use a new full433
directory and matching immutable snapshot. Regenerate both
exact inventories and repeat controls plus complete Core and FFI campaigns with
unchanged candidates, operators, original tests, assertions, deadlines, four
workers/four Cargo jobs, disk limits and independent 95% gates. The full432
launchd service is unloaded, exact owners are absent and the global lease is
free. Both gates and the detailed actual measurement report remain open; no
push or publication.

### Work430/431 Admission-Safe Project Cache Reclamation

Treat full430 as terminal, complete preflight evidence and a failed collection
attempt. Canonical `bin/verify` exited zero, all 1,898 tracked files remained
hash-identical, and the frozen inventories contain exactly 1,970 Core and 1,297
FFI candidates. The first default-Core pilot admission observed
14,686,707,712 available bytes against the unchanged 4-GiB reserve, four
2.5-GiB worker caches and 1-GiB pilot-evidence allowance, requiring
16,106,127,360 bytes. It therefore failed before starting any phase. Preserve
the snapshot, inventories, admission report and terminal failure unchanged; no
counts, score or gate exist.

Reproduce the missing-headroom case before cleanup. Reclaim only caches owned
by this project and proven unused: the exact gitignored
`native/bench/target`, plus the `target` child of user-owned Connectanum
FlatBuffers stage directories under the active temporary root that are at least
one hour old. Require a plain-path Cargo cache signature, no tracked content,
stable device/inode/owner/mode identity, and no command, open-file or cwd user.
Quarantine by atomic rename, recheck identity and users, restore on a failed
post-rename check, never follow internal symlinks, and preserve/hash every
tracked file and every non-cache stage entry. Reserve the proof exclusively and
write completed or failed evidence atomically. Never select prior mutation
evidence, arbitrary temp directories, source or unrelated build caches.

Fourteen focused cleanup regressions cover exact selection, no-op discovery,
tracked content, valid/missing/invalid Cargo tags, top-level and internal
symlinks, identity swaps, live users, proof collisions, tracked drift,
hard-link allocation accounting and allowlist boundaries. All 179 canonical
mutation-tool checks and all 41 full431 operational checks pass without a
competitor. The helper runs only after successful canonical verification and
native-debug cleanup, stores its preservation proof separately and keeps the
existing 13-GiB preflight floor plus unchanged 15-GiB pilot admission.

Full431 is a terminal, unscored preflight failure. Canonical verification
failed before snapshot, inventories or mutation collection when the WAMP-app
MCP-failure cleanup smoke took 15.316 seconds against its unchanged 15-second
assertion. Native-debug cleanup had safely reclaimed an observed 1,991,180,288
shared bytes with protected hashes unchanged. No supervisor, worker or resource
lease remains.

The smoke's test fixture needlessly copied the complete example twice and paid
the real five-second grace interval for its deliberately SIGTERM-resistant
router. Replace only those fixture costs: a logged `rsync` double creates the
two required workspace shapes, while a logged sleep double maps 100-ms polls to
10 ms and asserts exactly 50 polls. Keep the production launcher, 15-second
deadline, escalation path, MCP failure, reverse cleanup, secret/runtime-temp
and released-port assertions unchanged. The focused case passes in 4.978
seconds, the complete 15-test file in 47.393 seconds, and a fresh
concurrency-free `bin/test-fast` exits zero including real Cargo, live WAMP,
router, MCP and consumer smokes.

The fixture regression and plan state were committed together as `41831b65`.
Full432 then launched from that clean fingerprint with the required completed
cleanup proofs; its terminal partial outcome is recorded in Work432. Both gates
and the detailed actual runtime/resource report remain open; no push or
publication.

### Work429 TLS Regression Scheduling And Verified Cache Reclamation

Treat full427 and full428 as terminal preflight failures. Neither froze an
immutable snapshot, generated matching campaign manifests or started timed
mutation collection. Full427 eventually failed the WAMP-app smoke deadline at
15.696 seconds against the unchanged 15-second assertion. Full428 then failed
all three canonical Core retries because
`http1_tls_chunked_response_flushes_terminal_frame` exhausted its unchanged
five-second outer deadline.

Reproduce the TLS failure before changing the test. Keep the 64-byte duplex,
one-MiB body, accepted-byte checks, TLS `wants_write` checks, exact response
bytes, keep-alive reuse and outer deadline unchanged. Run the sender in a
`JoinSet` task while polling the receiver locally so suite contention does not
confine both halves to one cooperative task budget. Join and propagate sender
panics on either completion order; dropping the set aborts a sender left behind
by the outer timeout. The exact regression passes ten times and the complete
345-test Core suite passes five consecutive times. Temporarily removing the
terminal production flush makes the existing accepted-byte assertion fail,
then restoration returns the exact test to green. This is assertion evidence,
not timeout/crash credit, and production source remains unchanged.

The first post-fix canonical verification is incomplete: an exact
process-group disk watcher stopped only that verification after an unrelated
checkout began verification and shared available space crossed below the
unchanged four-GiB reserve. Do not count forced-stop Dart load errors as product
failures or pass evidence. Prove twelve old regression-coverage `target/`
directories are gitignored, unused and contain only removable build caches;
hash every retained file, symlink and mode outside each cache before and after
deletion. The completed proof at
`out/native-mutation-disk-cleanup429/historical-target-cleanup.json` records
unchanged protected hashes, 11,714,994,176 observed shared bytes reclaimed and
16,781,598,720 bytes available afterward. Raw logs, coverage, source snapshots
and mutation evidence remain intact.

Verify429 correctly retained failure evidence but falsely classified a
diagnostic observer as a competing build because build words appeared only in
the observer's `rg` pattern. Verify430 classifies the leading executable and
arguments instead; focused cases cover real and diagnostic shell payloads, and
the live census reports no competitor. Under one inherited exclusive lease,
fresh canonical `bin/verify` exits zero with all Cargo, Chrome and Dart2Wasm
suites. All 1,898 tracked hashes remain unchanged over 520 resource samples;
available space stays at least 12,474,425,344 bytes against the unchanged
four-GiB reserve. The final verification log SHA-256 is
`33767085c5843d760bab330f165330722d1769273e60ae105d9cd73febd06c1a`,
and no owner or lock holder remains.

Commit code and plan state together, then create a fresh full429
preflight/snapshot because the test fingerprint changed. Keep exact Core/FFI
inventories, original tests, assertions, operators, deadlines, four workers/
four Cargo jobs, reserve and independent 95% gates unchanged. Both complete
native gates and the detailed actual runtime report remain open; no
push/publication.

### Work426 Inherited Lease Descriptor Propagation

Full426 never reached snapshot freeze or timed collection. Its ignored output
directory contains helper templates only and has no launch marker, preflight
status, manifests or mutation outcomes. No full425/full426 supervisor,
coordinator, worker, Cargo-mutants or analyzer process remains. Do not treat the
directory as campaign evidence and do not reuse its name for a later run.

The exclusive preflight reproduced a nested-child lease failure in the real
SIGTERM campaign fixture: it inherited `CONNECTANUM_NATIVE_MUTATION_LEASE_FD`
without preserving that descriptor through `Popen`, so the nested campaign
correctly rejected a changed lease identity. Preserve fail-closed acquisition.
Forward an inherited descriptor only after validating the private lock
directory and exact descriptor/path device-inode, owner, mode and regular-file
identity. Missing markers forward no descriptors; malformed, closed, unrelated,
shared and released descriptors remain failures. Seventeen coordination tests
cover both the forwarding helper and actual acquisition path. Fresh
`bin/test-fast` and canonical `bin/verify` pass while launched beneath the same
exclusive lease, including real Cargo, Chrome and Dart2Wasm suites.

Commit code and plan state together. The commit changes the fingerprint, so use
a new full427 directory for one concurrency-free matching preflight, immutable
snapshot, regenerated exact inventories, profile controls and complete Core/FFI
campaigns. Keep four workers/four Cargo jobs, existing tests, assertions,
operators, deadlines, disk reserve and independent 95% gates unchanged. Full425
remains partial evidence; full426 has no campaign evidence; both gates and the
actual measurement report remain open. Do not push or publish.

### Work425 Process Census Timeout Recovery

Treat full425 as terminal partial evidence only. It froze exact inventories of
1,970 Core and 1,297 FFI candidates. Its fresh default and lean Core controls
both completed 16 batches and passed matching archived-tool audits: all 31
sampled mutation outcomes and 552 baseline tests match. Measured mutation time
was 869.77 seconds by default and 848.47 seconds lean; peak allocated worker
scratch fell from 2,044,968,960 to 428,662,784 bytes with no incremental cache.
This validates the lean profile for that frozen fingerprint, not either full
component gate.

The exact Core collection then stopped incomplete after 2,925.87 seconds. One
batch's 564th resource sample received `subprocess.TimeoutExpired` while reading
`ps -ww -axo pid=,ppid=,uid=,state=,args=` with the existing five-second
deadline. Three peers cancelled, later batches never started and FFI did not
start. Minimum sampled free space was 16,517,226,496 bytes, peak allocated cache
was 424,882,176 bytes, peak allocated scratch was 529,530,880 bytes, and no
competitor was observed. Preserve all raw evidence and never credit the partial
counts as a score. The exact launchd job is unloaded; supervisor, coordinator,
workers and lease owner are absent.

Reproduce the infrastructure defect before changing behavior. A transient
timeout with deliberately stale partial output now fails the old implementation
and passes only when the detector retries a whole fresh process table. Permit at
most three five-second attempts separated by 50 ms. Parse only a successful
snapshot. Persistent timeout, non-timeout process failure, detected competition,
resource-limit breach and cancellation remain strict uncredited failures. Also
assert that an ordinary successful sample performs one process read and no
sleep. The focused resource suite passes 32 tests; all mutation-tool suites pass
158 tests. A fresh concurrency-free `bin/verify` exits zero with Chrome and
Dart2Wasm coverage. Full425 cannot certify the changed fingerprint: create a
clean local commit, run a fresh matching preflight, freeze full426, regenerate
both exact inventories and rerun matching controls plus complete Core/FFI
campaigns. Both 95% gates and the detailed report remain open; do not push,
publish or weaken thresholds.

### Work424 Machine-Wide Mutation/Inference Lease

Treat full423 as terminal partial evidence only. It froze the exact 1,970-Core-
candidate inventory and selected 16 fresh pilot batches, but a same-user local
companion started during the pilot. Schema-three resource monitoring correctly
failed closed. Four batches completed, four retained cancellation/failure
evidence, and the remaining batches never started. No pilot comparison, full
component score or gate is valid. Preserve its 246 MB of raw evidence; exact
supervisor/coordinator/worker owners are gone.

Coordinate accidental future overlap with a private per-user machine-wide
advisory lease under `${CODEX_HOME:-~/.codex}/runlocks`. Local companions hold a
shared lease from their first action through inference and output. A native
campaign holds an exclusive lease before argument parsing; the full424
supervisor owns it across freeze, controls, complete Core/FFI runs and final
reaudits, and passes the same open descriptor only to campaign children. Verify
the user-owned 0700 directory, regular 0600 file, no symlinks, and descriptor/
path device-inode identity. Release on normal exit, failure and cancellation.
Keep the existing live-process detector as an independent fail-closed guard.

Fail-first coverage now proves shared coexistence, shared/exclusive exclusion,
normal/crash release, identity and permission drift rejection, inherited-FD
reuse, campaign-before-argument-parser acquisition and concurrent campaign
rejection. The external companion suite passes 28 tests. All seven tracked
mutation-tool suites pass 155 tests, including real Cargo fixtures. The fresh
full424 templates pass 36 operational checks covering supervisor acquisition
order, child FD/environment inheritance, real companion rejection before
parsing, and release after failure/cancellation. Local review findings about
closing the parent FD or losing the lock when a child exits are inapplicable:
the parent must intentionally retain the shared open-file description, and the
outer context releases it on every `BaseException` path. A changed tool
fingerprint passes fresh canonical `bin/verify`, including actual Chrome and
Dart2Wasm suites (log SHA-256
`6c2b1668d64183047c89dd7862048fd6da5b5ef7598f32e535fe8b0ca1cf9d62`).
A separate-worktree verify began after this verification was underway, so use
it as functional evidence only. Create a clean local commit, then obtain a new
concurrency-free matching preflight before freezing the snapshot and exact
inventories. Do not reuse full423 inputs or results. Full424 has not started;
both strict gates and the detailed measurement report remain open. No
push/publication.

### Work420 Resource Competition Guard And Ownership Retry

Promote native resource evidence to schema three. Observe active same-user
local companion requests with one bounded process census, retain only sanitized
PID/state/executable/script/role fields, and cooperatively cancel this campaign
without signalling or otherwise controlling the foreign process. Detection
failure, any observed competition, mixed batch schemas and forged successful
evidence fail closed. Keep historical schema-one/two reports auditable under
their archived tools; never reinterpret them as matching current evidence.

A real four-worker Core mini-campaign reproduces intermittent restored-baseline
rejection when macOS ownership inspection receives more than one transient
`KERN_PROCARGS2` `EIO` during process teardown. Read ownership afresh up to five
times with 10-ms spacing (40 ms total). Return only an actually observed exact
owner-token match. Non-`EIO` and persistent failures remain infrastructure
errors without score credit; identity-bound signalling, tests, assertions,
operators, deadlines and gates are unchanged. Fail-first and focused checks
pass: resource suite 29, combined mutation tooling 108, Dart runner 99 with one
platform skip, and a real eleven-candidate FFI probe killed by assertions across
four disjoint shards. Twenty consecutive real four-worker Core mini-campaigns
pass after the retry fix. Fresh canonical `bin/verify` exits zero, including
actual Chrome and Dart2Wasm suites. No mutation/Cargo owner remains.

The first full-campaign admission observes only 6.4 GiB available against the
unchanged eleven-GiB startup budget. Hash and preserve every non-generated file
in the old ignored WAMP-app smoke workspaces, prove no open-file/CWD user, then
remove only 168 reproducible Flutter caches (`client/build`, `client/.dart_tool`,
`client/android/.gradle`, and `client/ios/Pods`). All 19,738 retained source,
state and log hashes match after cleanup; no mutation result or raw evidence is
removed. Available space reaches 76 GiB. Freeze this verified state in a local-
only checkpoint, generate a fresh ignored supervisor and run exact complete Core
then FFI inventories with four workers/four Cargo jobs, the four-GiB reserve,
unchanged assertion gate and independent archived-tool reaudits. Do not overlap
timed work with verification, builds, benchmarks, cleanup or model inference.
Both 95% gates and the detailed actual report remain open; no push/publication.

### Work419 Iterative MessagePack Scanner And Assertion-Proven Diagnostics

A valid 100,000-level lazy MessagePack payload aborts the pre-change native test
process through recursive scanner exhaustion. Replace recursion with a pending
value count and reject any scanner iteration that consumes no bytes. Keep valid
wire behavior and raw lazy slices unchanged. Mixed nested siblings, all segment
boundaries, maximum-width truncated array/map/extension headers, and 100,000
nested arrays/maps provide behavioral oracles. Run the deep cases in a bounded
child with null output streams so large failure diagnostics cannot fill a pipe;
kill on timeout/status-inspection failure and retain those paths as uncredited
infrastructure failures rather than assertion kills.

Full ct_core (348 tests) and ct_ffi (204 tests) suites pass. Diagnostic 419b
retains seven kills, fourteen errors and one timeout and remains historical raw
evidence. Diagnostic 419c proves 23 kills before a final child-cleanup hardening;
do not use it for the changed fingerprint. Preserve reserve-failed 419d as an
incomplete, unscored run. Fresh 419e uses the matching lean environment and all
23 current mutations in `msgpack_skip_value`, `msgpack_skip_value_body`,
`skip_value_bytes` and `skip_ext`: all are assertion-killed, both original and
restored baselines pass 552 tests, and the complete background Core inventory is
1,970 candidates. Independent archived-tool reaudit reproduces the exact source,
tests, tools, compiler/build fingerprint, inventory, outcomes and resource
evidence. Collection takes 1,059.94s and restoration 45.27s. Across 223 samples,
scratch peaks at 493,903,872 bytes and available space remains at least
8,118,890,496 bytes; periodic-sampling/APFS/host-activity limitations remain.
No owners or cwd users survive. Fresh `bin/verify` passes, including actual
Chrome and Dart2Wasm suites. This is a selected diagnostic, not either full 95%
component gate or the requested full-campaign report. Preserve all raw evidence;
no push/publication or threshold change.

### Work416-418 External Assertion Provenance And Fixture Contracts

Fast416 passes before changes. Four added regressions and strengthened existing
polling, metadata, wire-fixture and lazy-export checks preserve the original
tests/deadlines. Fresh selected probes416/417 each retain five uncredited mixed
errors, 550 passing original/restored tests and the exact 1,963 production
candidates. Independent archived-tool/matching-environment audits reproduce
both reports; do not relabel their failures. Separate-checkout verification
overlaps probe417, preventing a controlled-performance timing claim.

Real compiled libtest evidence reproduces rejection of standard integration-test
assertions: these files were hash-pinned but omitted from the AST assertion map.
Separate external assertion evidence preserves the production denominator and
candidate scope. Only pinned, AST-proven test assertions qualify; missing/wrong
hashes, ordinary helper lines, unknown paths, panics, overlaps, unknown scopes,
wrong classifications and invalid lines remain errors. First Verify418 exposes
an intentionally invalid external `.rs` fixture; preserve its failure log and
retain non-Rust input fixtures as pinned but unclassified/uncreditable evidence.
Production AST parsing remains fail-closed. Focused tooling checks pass
(73 tests, one platform skip). Fresh probe418 and its independent archived-tool,
matching-environment reaudit retain three pure assertion kills and two uncredited
mixed errors. The production bounds panic and remaining unwraps/live deadlines
are not hidden or credited. All 550 original/restored tests and 1,963 production
identities remain. Exact owners are gone, no cwd users remain, and sampled scratch
stays within the unchanged cap/reserve (436,744,192-byte peak). Preserve old
416/417 evidence. Fresh Verify418b exits zero in
`/tmp/connectanum-native-assertion-verify418b.log`, including actual Chrome and
Dart2Wasm suites. All 1,896 tracked-file hashes captured before startup match
completion, before verification-only documentation updates; no tracked inputs
change during verification. Require fresh exact full campaigns: selected outcomes
and timings cannot certify full gates or a full runtime estimate. Full core/FFI
collection, both 95% gates and the actual report remain open. No push/publication.

### Work414/415 Native Wire And TLS Regression Oracles

Fast413 passes before adding seven native regressions. Exercise actual applied
TCP ALPN settings, explicit-token order and QUIC filtering, each TCP protocol's
fallback, HTTP delimiter/chunk boundaries and preserved buffered/socket tail
ordering, exact size/EOF/timeout error kinds, and literal WebSocket length/mask
headers. Preserve production behavior and every original test/operator/deadline.

Selected probe414 preserves six assertion kills, two survivors and one failure
whose custom assertion message does not satisfy the strict evidence format.
Keep it uncredited. Standard error-kind equality assertions generate genuine
assertion diagnostics, without changing classification/scoring. Fresh probe415
and independent archived-tool/matching-environment reaudit retain seven pure
assertion kills, two unwaived survivors and no errors/timeouts. Original/restored
baselines pass all 546 tests; all 539 original tests and the exact complete
1,963-candidate inventory remain intact. Preserve both ignored probe archives.
Exact owners and their cwd users are gone. Fresh Verify415 exits zero in
`/tmp/connectanum-native-wire-regression-verify415.log`, including actual Chrome
and Dart2Wasm suites. All 1,896 tracked-file hashes captured before startup match
completion, before verification-only documentation updates. No source/test/tool
edits occur during verification. Selected diagnostics and old full406 evidence
cannot certify current full gates. Next investigate retained high-fanout
transport/FFI test-helper failures, asserting returned behavioral contracts
without catching production panic, changing original tests/deadlines, or
crediting mixed failures. Complete core/FFI collection, both 95% gates and the
actual measurement report remain required. No push/publication or gate waiver.

### Work413 Control Reserve Failure And Survivor Follow-Up

Full412 stops before either full component: default control completes in
862.87s; lean control stops after 734.82s when batch 832 observes 4,134,055,936
free bytes, below the unchanged four-GiB reserve. Preserve all raw evidence.
Exact supervisor/coordinator are gone; all 32 owned scratch directories and
their command/deleted-or-aliased cwd users are absent. Pause only the terminal
heartbeat and keep the goal active. Fresh archived-tool/matching-environment
reaudit reproduces the default control (31 samples, 539 baseline tests) exactly.
Independent partial lean inspection retains 12 batches/24 outcomes: eight
assertion kills, three survivors, ten errors and three compile errors, without
full score, profile promotion or gate credit. Private scratch sampled below
454 MB per worker. Shared disk pressure and overlapping separate-checkout
verification are observed, not proof of sole cause or absence of missed peaks.

Strengthen genuine regression assertions using preserved survivor leads while
no timed campaign is alive. Reproduce before editing behavior, preserve original
scope/operators/tests/deadlines/gates and obtain fresh verification/evidence for
changed fingerprints. Improve admission/quiet-window readiness without deleting
raw evidence or weakening limits. Complete native collection, both 95% gates
and the actual measurement report remain required. No push/publication.

### Work412 Fresh Scratch-Aware Measurement

Verified implementation is local-only `36cb122d`. The ignored fresh supervisor
in `out/native-mutation-full412/` passes 31 operational checks, including strict
schema-two raw resource audits, temporary/combined scratch reporting, preserved
profile-outcome equivalence, six-GiB full raw-evidence admission and guarded
cache cleanup. Preserve original worker caps, reserve, tests, assertions,
inventories, operators, deadlines and score gates. Six unused generated caches
have matching protected hashes; native release/analyzer binaries and all raw
evidence remain intact. Shared disk deltas do not prove unique APFS recovery.

Exact supervisor PID `78932` starts matching fresh controls, then complete
core/FFI inventories (1,963/1,297 candidates), 32 fresh batches each, four workers
and four Cargo jobs per worker. Quiet heartbeat follows its exact live command.
Do not modify frozen tools/inputs/evidence, start duplicate workers or overlap
timing with own verification, builds, benchmarks, inference or cleanup.
Independently audit both full inventories and final audit bytes under matching
environments; verify owned cleanup and the detailed actual report before any
completion claim. Native collection and both strict gates remain open. No
push/publication; docs-only continuation bookkeeping remains uncommitted.

### Work411 Private Scratch And Ownership Inspection

Private `tmp` directories now own the native command's `TMPDIR`, `TMP` and
`TEMP` settings. Preserve parent environments and all original tests,
assertions, operators, inventories, deadlines, reserve and score gates.
Resource schema two records temporary and combined cache/tmp scratch peaks;
the original per-worker budget covers both. Reaudit raw samples, strict integer
counts and exact peaks; reject missing temporary observations and schema
downgrade while retaining matching historical schema-one audits.

Toy-campaign logs reproduce successful baselines rejected by macOS ownership
`EIO`. The [XNU process-argument reader](https://github.com/apple-oss-distributions/xnu/blob/main/bsd/kern/kern_sysctl.c)
returns that error for process-memory copying failures, not proof of exit.
Allow one immediate complete fresh read; clear each buffer and keep persistent
or other inspection failures uncredited. Identity-bound signalling is unchanged.
Fail-first regressions cover size/data reads, both ownership results, wiped
buffers, persistent failures and subsequently observed disappearance.

Clean Fast411b passes before the ownership/audit hardening; earlier Fast411
fails after an overbroad diagnostic capture exhausts disk. Only the accidental
duplicate is removed; originals, campaign archives and failure logs remain.
Four additional unused historical Android intermediate caches have unchanged
protected hashes. Do not equate allocation/deletion with unique APFS recovery.
Updated native-tool checks (132) and Dart-runner tests (98, one platform skip)
pass. Fresh `bin/verify` exits zero in
`/tmp/connectanum-native-private-temp-verify411.log`, including actual Chrome
and Dart2Wasm tests; all 1,055 pre-start implementation/config/test hashes match
at completion, with those inputs unchanged throughout verification.
Next: matching controls and complete core/FFI collection with temporary/scratch
metrics and sufficient raw-evidence headroom.
Historical collection cannot certify changed fingerprints. Gates remain open;
no push/publication or docs-only commit.

### Work410 Shared Test Payload Leakage

Full409 stops at the unchanged four-GiB reserve after 19,584.92s of core
collection; FFI never starts. Preserve the immutable failed run. Independent
archived-tool, matching-environment inspection reaudits 24 completed batches,
1,475 outcomes and all 539 original baseline tests: 469 assertion kills,
178 survivors, 513 errors, 80 timeouts and 235 compile errors. No full score
or gate claim is valid. Exact supervisor/coordinator commands are gone; command
and deleted/aliased cwd inspection finds no live campaign workers. Pause only
the terminal-run heartbeat, not the active goal.

Cancelled-batch private cache peaks stay below 454 MB, but file-transfer tests
write to shared OS temporary storage and remove payloads only after assertions.
A birth-time scan finds 407 matching payload files created during collection,
allocating about 1.83 GiB. This proves retained files, not exclusive ownership
or the cause of the entire host disk decrease. Never remove untagged shared
files. Reproduce leakage using fixture-only shared storage, then scope native
temporary-file environment variables to private workspaces. Preserve original
commands/tests/assertions/deadlines/operators/gates and raw evidence; verify
timeout/crash cleanup, concurrent isolation, and unrelated-file preservation.
Changed tools require fresh matching controls and exact full evidence.

### Work408 Stale Scratch Inputs And Identity-Bound Cleanup

Full407 stops incomplete after 6,571.84s of FFI collection: batch 13 cannot
verify its missing private Cargo config before restoration, active peers cancel,
and queued batches never start. Supervisor/coordinator are gone and the quiet
heartbeat is paused. One cancelled Cargo/test group escapes into a deleted cwd;
verify its exact identity before manual termination. Preserve all raw evidence.
Independent archived-tool audit under matching lean/compiler inputs reproduces
13 completed batches and 533 candidates: 285 assertion kills, 85 survivors,
129 errors, four timeouts and 30 compile errors. Do not assign a whole-component
score or call native collection complete; no failure or compile-error kill credit.

Host logs show macOS temp cleanup starts at 03:35:05, immediately before the
missing-input failure. Installed launchd settings use a three-day age cutoff;
copy2 preserves the config's August timestamps. This matches the vulnerability
addressed by [upstream copy-time hardening](https://github.com/sourcefrog/cargo-mutants/pull/613).
Individual unlinks are not recorded in the host log. Reproduce the vulnerability
with a fixture-only age-based reaper, then refresh only newly copied private
file timestamps. Preserve content/modes/hashes and every archived snapshot.
Do not change system cleanup jobs or silently regenerate a damaged snapshot.

Reproduce cross-group escapes on cancellation, timeout and normal exit. Use
per-command random inherited ownership, exact kernel-environment matching,
and identity-bound signals: Linux pidfds and macOS audit tokens captured before
ownership inspection. Test concurrent commands, an unrelated same-cwd process,
deleted/reparented cwd, token lookalikes in argv, PID reuse, inspection failure,
normal teardown and Linux zombies. Actual macOS kernel tests verify wrong PID
versions are rejected. Focused macOS regressions and ten isolated Linux process
tests pass; Fast408 passes. Fresh canonical verification exits zero in
`/tmp/connectanum-mutation-cleanup-verify408.log`, including 122 native mutation
tool checks, 95 Dart runner tests and actual Chrome/Dart2Wasm suites. All 943
recorded implementation hashes match at completion; changed files predate the
verification process and no production/test edits occur during verification.

Next: freeze the verified corrected tools, regenerate
exact inventories, obtain matching fresh default/lean controls, and finish
complete sequential core/FFI campaigns with independent audits and detailed
actual resource/runtime reporting. Do not reuse old tool fingerprints, lower
thresholds, alter original test/assertion/deadline scopes, push/publish, or stop
at another pilot/ETA. Strict passage and the overall coverage goal remain open.

Work409's fresh ignored measurement supervisor passes twenty operational checks.
In addition to exact fresh controls and sequential inventories, require canonical
deleted/aliased cwd cleanup and final independent matching reaudits of both full
components. Retain four workers/four Cargo jobs, all original tests/assertions/
deadlines/operators and strict gates. Historical diagnostic triage finds 548
mixed assertion/non-assertion error candidates; keep their zero kill credit and
use them to prioritize subsequent genuine regression improvements. Reclaim only
proven-unused generated caches with protected artifact/evidence hashes before
admission. Local-only checkpoint `18a84ccd` bundles the verified implementation,
regressions and verification bookkeeping; it is not pushed/published.
After live-user checks and preserved hashes, reclaim only native debug/test
targets and eight historical Android intermediate caches. Every other
historical source/artifact/evidence byte/mode and release/analyzer binary retains
its hash. Shared headroom reaches 16.7 GiB against unchanged fifteen-GiB default
admission; allocation/deletion totals are not uniquely freed APFS capacity.

Twenty-three separate operational checks pass. Fresh ignored full409 freezes
the clean verified checkpoint and regenerates all 1,963 core and 1,297 FFI
candidates. Supervisor PID 52432 and default-control coordinator PID 52572 are
confirmed alive with exact commands; control starts at 02:35:25 UTC. It obtains
matching fresh default/lean controls before automatically running complete
core then FFI, 32 fresh batches each, four workers/four Cargo jobs. Keep default
2.5-GiB/lean 0.75-GiB cache caps, four-GiB reserve, and all original tests,
assertions, deadlines, operators and strict gates. Lean debug-zero/incremental-
zero promotion requires independently matched outcomes/tests/provenance and
bounded measured cache. No old tool hashes, pilots or incomplete batches are
reused as full evidence. Final independent exact full reaudits and canonical
deleted/aliased cwd/process cleanup precede completion/reporting. The quiet
heartbeat follows this owner; no competing verification/benchmark/inference
or frozen/raw input edits. Leave post-checkpoint bookkeeping uncommitted. Full
collection, detailed actual reporting and strict passage remain pending;
the goal stays active. No measured full-runtime claim or push/publication.

### Work407 Complete Core And Audited FFI Continuation

Full406 completes core's exact 1,963-candidate inventory in 32 fresh batches,
25,862.88s collection wall, with all 539 workspace tests. Fresh independent
archived-tool audit exactly matches its original report and source/test/tool/
compiler/build provenance: 651 assertion kills, 225 survivors, 670 errors,
111 timeouts and 306 compile errors; score 39.29%, strict gate false. The owner
then refuses FFI admission at 6.07 GiB available against eight GiB required;
FFI never starts. Preserve full406 terminal status/raw evidence. Completed core
collection is not full native completion or a passing mutation/coverage gate.

Find and terminate only the verified historical full405 batch-six Cargo/test
group after cwd inspection proves ownership. Its workspace was deleted while
these two processes remained alive in a separate process group. Canonical cwd
inspection, including macOS path aliases, finds no remaining processes across
the 72 old owned workspaces. Add a tracked cancellation regression and genuine
cross-group cleanup fix after the frozen collection; manual cleanup does not
resolve that runner defect. Preserve cancellation/error evidence without kills.

Fast407 exits zero. Clean only verified-unused generated Cargo test targets and
this checkout's native benchmark debug profile; preserve release-library,
analyzers, release benchmark binaries and all raw coverage/mutation evidence by
checksum. APFS shared/cloned extents make deleted allocation an unreliable
headroom estimate: test-target cleanup restores about 0.75 GiB; benchmark debug
cleanup about 9.1 GiB. New admission observes 14.77 GiB against unchanged eight
GiB required, four workers, four-GiB reserve and 0.75-GiB per-worker cache cap.

Seventeen separate continuation regressions pass. Ignored full407 supervisor
PID 56915 is confirmed alive with its exact command. Reuse only the completed
immutable full406 core component after a fresh exact independent audit and
matching current/frozen inputs; do not reuse pilots or incomplete batches.
Collect all 1,297 FFI candidates in 32 fresh batches under the promoted lean
environment with four workers/four Cargo jobs and unchanged tests/assertions/
deadlines/operators/gates. Reaudit core again after complete FFI, check cwd as
well as command/path cleanup, and derive a combined actual timing report that
excludes preflight, controls, audits and the inter-component admission gap.
Keep the quiet monitor, raw artifacts and goal active. Full native measurement
and strict passage remain pending. No competing verification/benchmarks/model
inference, push/publication or docs-only commit.
Fresh core reaudit completes in 121.57s with an exact match. Full FFI starts at
23:46:04 UTC on 2026-10-05; coordinator PID 57315 and supervisor PID 56915 have
verified live commands. The quiet heartbeat follows full407. Finish its exact
collection/audits before tracked cancellation remediation or canonical
verification; all strict/overall completion gates remain open.

### Work406 Restoration Failure And Immediate Cancellation

Full405 stops incomplete after 4,326.58s; FFI never starts. Batch zero's restored
unmutated churn test fails on peer ApplicationClose code zero. The coordinator
records the failure without cancelling queued work. Cooperative supervisor
SIGTERM settles all owned processes; eight worker caches are gone and the
heartbeat paused. Preserve the snapshot and raw outcomes. Independent archived
inspection of three completed batches verifies 186 candidates and all 534
original tests: 66 assertion kills, 24 survivors, 52 errors, 15 timeouts and
29 compile errors. No whole-component score, strict gate or full runtime exists.
Sampled cache peak is 0.433 GiB and minimum available disk 4.199 GiB; cancelled
observers are retained as incomplete evidence, never successful completion.

Fast406 passes before changes. Reproduce queued-start and active-peer cancellation
failures with three fail-first coordinator tests, and the close mismatch with a
deterministically preclosed QUIC peer. Cancel inside the failing pool worker
before it can take another queued batch; reject unexpected exit types/codes and
preserve completed low-score batches without giving them gate credit. Share
typed HTTP/3 close handling between setup and acceptance. Do not parse text or
opt into h3's unstable backend feature to inspect its opaque remote variant.
Use public Quinn ApplicationClosed causes, reject h3-local errors and preserve
non-application transport faults. Unknown application codes are equivalent to
H3_NO_ERROR under [RFC 9114 section 8](https://www.rfc-editor.org/rfc/rfc9114.html#section-8);
the supported h3 backend's defined HTTP/3 errors and H3_DATAGRAM_ERROR remain
errors. All 14 focused HTTP/3 tests pass, including after actual request delivery.

The original churn test passes ten consecutive runs, with no failure retries
or changed deadlines. Fresh `bin/verify` exits 0 in
`/tmp/connectanum-mutation-fixes-verify406.log`: all 118 mutation-tool checks and
Chrome/Dart2Wasm suites pass, and all 943 recorded implementation hashes remain
unchanged. Fourteen fresh supervisor/report regressions pass, including rejection
of failed verification, changed exact inventories and abnormal exits hidden by
complete manifests. Keep their evidence separate from production mutation scores.

Before another measurement, freeze verified inputs and regenerate exact native inventories.
Native/tool changes invalidate all previous batch and profile-control reuse;
collect matching fresh default/lean controls before promoting the new build
environment. Then collect the complete current core and FFI inventories with
independent full audits and unchanged tests/deadlines/gates. Replacement
collection and strict passage are pending. No push/publication or
coverage-completion claim; bundle bookkeeping only with implementation.

Local-only implementation checkpoint `0e3c03ba` is clean and freshly verified.
Reclaim only its generated native debug cache after verification, preserving
release-library/analyzer checksums and all prior evidence. Shared free space
recovers by about ten GiB. Fresh ignored full406 freezes that checkpoint and
regenerates 1,963 core plus 1,297 FFI candidates. Confirm supervisor PID 41893
and default-control coordinator PID 42013 with exact commands. The quiet monitor
follows this owner. Fresh default and lean controls must complete and independently
match before automatic sequential full core/FFI collection, 32 batches each.
Keep four workers/four Cargo jobs, original tests/deadlines and four-GiB reserve;
default cache cap 2.5 GiB is above the prior 1.906-GiB measured peak, while lean
retains 0.75 GiB. Observed default admission is 16.35 GiB against fifteen GiB.
No control/batch reuse or fingerprint waivers. Profile equivalence, full native
runtime and strict gates remain unproven. Do not run competing verification,
benchmarks or model inference; leave post-checkpoint bookkeeping uncommitted.

Fresh default/lean controls finish and independently audit with identical 31
mutation identities/outcomes, all 539 workspace tests, native/tool hashes and
compiler identities under recorded build environments. Coordinator times are
850.19/815.48s; peak allocated private cache is 1.896/0.401 GiB (78.83% lower),
and lean incremental allocation is zero. Retain ten assertion kills, six
survivors, ten errors and five compile errors without full/gate credit. The
matching profile is promoted, and full core starts at 16:06:43 UTC. Exact
supervisor PID 41893 and full-core coordinator PID 8175 are live: 1,963 candidates,
32 fresh batches, then all 1,297 FFI candidates, no control reuse. All original
tests/deadlines/gates and four workers/four Cargo jobs remain unchanged. Keep
the quiet monitor, resource guards, immutable evidence and goal active. Full
collection/runtime and strict passage remain pending; bookkeeping uncommitted.

### Work405 Complete Bounded Native Collection

The completed disk404 lean pilot passes exact independent comparison of all
31 sampled identities/outcomes and 534 workspace tests under matching native/
tool/compiler provenance. Default/lean coordinator times are 943.42/919.67s;
allocated cache peaks are 1.906/0.422 GiB (77.9% lower), with no incremental
allocation. Nine assertion kills, six survivors, eleven errors, two timeouts and
three compile errors remain sample evidence, not passing strict gates. Cleanup
is verified. Shared-host free disk falls below the eleven-GiB full startup budget
after the pilot, stopping disk404 before any full worker. Preserve its evidence.

Based on the measured peak, tighten runtime cache cap to 0.75 GiB, retaining
four workers/four Cargo jobs, reserve four GiB and evidence allowance one GiB.
Fresh ignored `out/native-mutation-full405/` reaudits both immutable controls
in their exact recorded environments, matches archived reports/promotion proof
and checks cleanup. Twelve operational tests pass, including source/tool/
analyzer-drift rejection. Verified implementation and native/worker-tool bytes
are unchanged from fresh Work404 verification (114 tool tests and Chrome/
Dart2Wasm). Supervisor PID 51149 and coordinator PID 51742 are confirmed alive;
full core starts 13:27:35 UTC, all 1,959 candidates in 32 fresh batches, no pilot
reuse. Admission observes 8.20 GiB free against eight GiB required. Automatically
continue from completed core to all 1,297 FFI candidates in 32 fresh batches,
even when the core score fails; preserve and stop on incomplete infrastructure.
Independently reaudit both full inventories and validate the detailed raw-timing/
resource report before claiming actual full runtime or gate passage. The quiet
heartbeat follows full405. No competing verification/models/benchmarks, frozen
edits, push/publication, failure kill credit or coverage-completion claim. Keep
the goal active until actual acceptance passes and this bookkeeping uncommitted.

### Work404 Policy-Based Campaign Admission

The disk403b default pilot completes 16 fresh batches, 31 sampled mutations and
independent audit: 943.54s collection and 8.07s audit. Sampled outcomes retain
nine assertion kills, six survivors, eleven errors, two timeouts and three
compile errors without full-score credit. Its largest allocated private cache
is 1.906 GiB; minimum observed free disk is 5.433 GiB. Temporary workspaces and
owned processes are gone. The supervisor then stops at a fixed 13-GiB startup
check, before lean or full collection, despite successful cleanup. Preserve
all terminal artifacts and pause the old monitor.

Replace that heuristic in a fresh measurement supervisor with independently
tested filesystem-aware admission: reserve plus concurrent cache caps plus an
explicit evidence allowance on each affected filesystem. Keep runtime guards,
all tests/deadlines, original inventories and strict gates unchanged. Measure
lean builds with four workers and a stricter 1.5-GiB cache cap; no profile is
promoted before exact audited comparison and cache reduction. Reaudit the
immutable default control under matching current native/tool/compiler/build
provenance instead of repeating it solely for startup bookkeeping. This control
is not full-campaign batch reuse. On equivalent bounded lean results, collect
fresh complete 32-batch core and FFI inventories sequentially and independently
audit both. A completed low-score core must still proceed to FFI; incomplete
infrastructure must preserve evidence and stop. Full timings, strict passage
and overall coverage completion remain unproven. No push or publication.

Fast404 exits 0 in `/tmp/connectanum-mutation-admission-fast404.log`.
Eight canonical admission tests and eleven fresh operational checks pass,
including fail-first manifest-less child status. Parse/digest the immutable
control from the same bytes. Preserve cooperative coordinator cleanup rather
than blindly killing its leader before it settles separately owned workers.
Fresh ignored `out/native-mutation-disk404/` preflight/supervisor PID 12637 is
confirmed alive. It waits for authoritative fast exit evidence and runs fresh
`bin/verify` before the reference reaudit or any timed workers. It records the
actual filesystem budget, enforces the stricter 1.5-GiB runtime cache limit,
and only promotes matching bounded lean results before fresh sequential full
core/FFI collection. The existing quiet heartbeat follows this owner. Fresh
verification, profile equivalence, full collection and strict gates remain
pending; do not claim them from startup or a passing admission observation.
Checkpoint `7db092d2` is committed locally, not pushed. Fresh disk404
`bin/verify` exits 0 after 1,178.59s, including 114 mutation-tool checks and
Chrome/Dart2Wasm suites. Supervisor PID 12637 execs the timed runner and lean
coordinator PID 74295 is confirmed alive. Its frozen clean checkpoint matches
all 65 original native inputs; the immutable default control is independently
reaudited in 8.86s with an exact original-report match and verified cleanup.
Admission records 11.37 GiB free versus reserve/cache/evidence budget 11 GiB.
Four workers/four Cargo jobs retain runtime reserve 4 GiB and cache cap 1.5 GiB.
Continue quietly through matching lean audit and automatic fresh full core/FFI
collection. Full results and strict passage are not established. Keep this
post-checkpoint bookkeeping uncommitted until another implementation bundle.

### Work403 Bounded Mutation Resources

Fast403 passes before integration changes. Measure private target-cache logical
and allocated regular-file bytes, and incremental-cache bytes, independently of
shared-host free disk. Guard CLI runs with a four-GiB reserve and three-GiB
per-worker cache limit. These are sampled controls, not a claim that concurrent
writes cannot briefly overshoot. Fail closed on limit/sampling failure, settle
owned process groups before temporary cleanup, retain partial evidence and
never grant assertion credit or completion. Reaudit hashed resource telemetry
and matching policies before reuse or combination. Add final-sample, linked
parent, interrupted command, tamper and real guarded four-worker regressions.

Fourteen focused resource tests, collector regressions and a guarded eight-mutant
Cargo fixture pass; matched-policy reuse passes and changed-policy reuse fails.
Fresh `bin/verify` exits 0 in `/tmp/connectanum-mutation-disk-verify403.log`,
including 106 native mutation-tool checks and Chrome/Dart2Wasm core/client suites.
Seven operational supervisor/report checks pass. Freeze all native
inputs and current tools under ignored `out/native-mutation-disk403/`. Compare
default builds with `CARGO_PROFILE_TEST_DEBUG=0` plus `CARGO_INCREMENTAL=0` using
the same 31 sampled production candidates, four workers and four Cargo jobs.
Use 16/1,024 fresh timing batches for each profile to reduce default-cache
lifetime at roughly 13.3 GiB free; sampled positions match the prior 8/512 union.
Full inventories still use 32 fresh batches. Keep
all workspace tests, assertions, original deadlines and score gates. Promote
only with complete independently audited samples, identical source/tool/test/
outcome inventories, and measured cache reduction. Then run all 1,959 core and
1,297 FFI candidates sequentially in 32 fresh batches each; proceed from a
completed low-score core collection to FFI, but stop on incomplete infrastructure.
Preserve full402 and all previous evidence unchanged. Measure and independently
reaudit the complete runs before any actual full-runtime or strict-gate claim.
Native scope remains separate from Dart/browser/Flutter coverage.

Profile reference: [Cargo profiles](https://doc.rust-lang.org/cargo/reference/profiles.html)
documents the inherited test settings and separate debug-information,
debug-assertion, overflow and incremental controls. No assertion/overflow
setting, optimization level, candidate operator or test deadline is weakened.

Local-only implementation checkpoint: `78df290e`. Preserve disk403's failed
setup (wrong old-scope path, no mutation workers started). Corrected disk403b
uses full402's batch-0000 scope; eight operational checks pass. Its frozen source
matches all 65 original native input hashes. Supervisor PID 60389 and default
coordinator PID 61760 are confirmed alive, with four private production workers
and direct cache telemetry. Resume the existing quiet heartbeat against disk403b;
do not compete with timed work or mutate its snapshot/scripts/evidence. The
supervisor only starts full 32-batch core/FFI runs after complete equivalent
profile samples and measured cache reduction. No complete native collection,
new strict gate or full-runtime result is yet claimed. Keep post-checkpoint
docs-only bookkeeping uncommitted until the next implementation bundle.

### Work402 Full Native Measurement

The operator requests the actual full campaign with detailed measurements.
The detached supervisor in ignored `out/native-mutation-full402/` waits for
Fast402 (now exits 0 in `/tmp/connectanum-mutation-full-fast402.log`) and then
runs fresh `bin/verify` (exits 0 in the artifact's `verify.log`, 1,137.35s); failure prevents timed
mutation startup. Freeze `b3da3fbd` with the matching native lockfile/analyzer
and all 65 native input hashes. Collect core-all (1,959, default test debug)
then ffi-all (1,297, test debug disabled), with 32 fresh batches per component,
four workers and four Cargo jobs per worker. Do not reuse timing pilots or
remove tests, candidates, assertion requirements or deadlines. Completed
collection with a failed score must still proceed to the second component;
infrastructure-incomplete collection stops and retains partial evidence.

Ten operational supervisor/preflight checks pass. Retain raw build/test times,
baseline/restoration and setup costs, shard wall times and 30-second owned
process CPU/RSS/free-disk observations. Stop cleanly below a four-GiB disk
reserve. Compare actual full timings with the 12.23h conservative native
estimate only after exact full-inventory audits; preflight is separate.
The quiet thread heartbeat reports completion or meaningful failure, not
routine unchanged polls. The full attempt now stops on the disk reserve:
core runs 10:29:03-10:44:50 UTC (946.90s) before sampled free disk falls to
3.69 GiB. Cooperative cleanup completes; the original supervisor/coordinator
are gone. No complete batch or combined audit is produced, and FFI never
starts. All four initial workspace baselines pass; restored baselines are
absent. Seventy raw mutation outcomes retain summed build/test phase times of
336.96s/2,889.16s (89.6% testing), median 44.11s and p95 78.81s. These incomplete
parallel measurements grant no kill credit, score or new full-runtime estimate.
Resource sampling retains initial/minimum/final free disk of
12.85/3.69/16.74 GiB and peak summed RSS of 2.32 GiB, with shared-host and
sampling limitations. Preserve every interrupted artifact and stop the monitor
after reporting failure. Investigate bounded private build-cache disk growth
or sufficient scratch space before another full attempt; do not delete
unrelated data or relax tests/deadlines/gates/reserve. No complete full run,
new score or Dart/browser/Flutter ETA is claimed. Keep measurement bookkeeping
uncommitted until bundled with implementation.

### Work401 Production Mutation Timing

The operator requests measured optimization potential and the cost of a complete
campaign, not another synthetic-fixture extrapolation. Fast401 starts before
implementation. Historical native373 evidence spends about 89% of measured phase
time in tests. Preserve every workspace test, serial test threads, assertion
oracle, baseline and deadline. Add deterministic timing pilots that audit raw
production batches without setting campaign completion or producing a combined
mutation score. Record full inventory, sample/file coverage, compilation/test
costs, baseline/setup overhead and observed effective parallelism. Estimate full
native scope explicitly; do not represent estimates as completed campaigns or
statistical confidence intervals. Compare identical sampled mutations/outcomes
at four/eight workers and with lean debug information, retaining environment
pins. Recheck free disk before increasing private build-cache concurrency.
Production pilots now retain 31 core and 21 FFI mutations from inventories of
1,959 and 1,297, running identical 534-test workspace baselines. Matched core
default-debug/four-worker versus lean-debug/eight-worker elapsed times are
715.05s and 453.22s (1.58x), with identical outcomes. FFI lean-debug/four-worker
takes 470.31s, with all clean/restored baselines passing. Testing accounts for
92.2% of default core and 95.6% of FFI mutation phase time, not compilation.
At 32 full batches per component, estimated core is 4.92h with eight workers
or 8.16h with four; FFI is 4.07h with four. Sequential full-native estimates
are 8.99h for the fastest successful settings or 12.23h at four workers
throughout. Samples leave four core and two FFI production files unmeasured;
these are not statistical intervals, full-campaign completion, gate passes or
an estimate for the 73 configured Dart targets plus file/Flutter work.

Higher-concurrency core and FFI experiments fail unchanged TLS baselines;
opt-level 1 at sixteen workers also fails HTTP/3 owner cleanup. Retain their
negative evidence and keep the default at four workers. Do not relax deadlines,
assertions or overflow checks. FFI sharding first fails closed before mutations:
cargo-mutants 27.1.0 struct-field discovery bypasses regex filters. Conditional
native post-discovery round-robin sharding fixes this, using captured inventory
order and order-sensitive full/listed/executed audits even for a selected batch
without a field deletion. Non-field inventories retain identity-sorted selection.
The real Cargo fail-first regression now covers all eleven fixture candidates,
including both field deletions, with assertion kills and exact whole union.

Ninety collector/batch/coordinator/timing-tool tests pass. Review-driven valid
cached pilot rejection and projected-batch concurrency-cap failures are
reproduced before fixes; raw-duration tampering is rejected. Core timing reports
are reaudited with their archived pinned tools against unchanged native inputs;
FFI uses final tooling. Never combine their raw results as a current-tool score.
The [production timing report](../benchmarks/native-mutation-speed-2026-10-04.md)
records method, accepted/rejected experiments, sample outcomes and artifact hashes.
Fast401 and fresh `bin/verify` exit 0 in
`/tmp/connectanum-mutation-profile-fast401.log` and
`/tmp/connectanum-mutation-profile-verify401.log`. Verification includes native,
tooling, package/consumer, router and Chrome/Dart2Wasm core/client checks. Hosted
candidate evidence remains absent because this tooling branch is not pushed.
Existing coverage and remote-auth assertion gate work remains open.

### Work400 Native Mutation Speed

The operator's 2026-10-04 request prioritizes mutation-test acceleration. Do not
reduce candidate inventories, workspace tests, per-mutant deadlines, assertion
evidence requirements or the >=95% combined gate. The earlier 25.75h estimate
is an extrapolation from a partial native campaign, not a measured one-test-run
duration. Master CI `37134251410` completes with the existing remote-auth native
benchmark assertion gap as its only failing job; its MCP campaign passes.

Use Work384's deterministic disjoint batches in a bounded parallel coordinator.
Freeze one source snapshot, give each batch a private source/build directory,
cap worker and Cargo build concurrency, and audit the exact full inventory union
before writing a combined score. Reuse only independently reaudited completed
batches with matching source/test/tool/AST/compiler/build configuration and the
same full inventory/partition. Preserve old and interrupted evidence. Pin
compiler versions and hash build environment values instead of retaining secrets.
Expose reproducible elapsed/worker timing, not just theoretical speedup.

Fail-first interface tests require the new coordinator. Scheduler regressions
cover overlapping/bounded workers, identical whole inventory/test scope, serial
mode, corrupted/incomplete/duplicate reuse, source drift, failed workers,
unchanged test/deadline commands, failed gates and environment drift. Real Cargo
fixtures compare one/two/four workers and reuse; a SIGTERM subprocess must return
130 with incomplete evidence and no late owned test work. A review identifies
an inherited escaped stdout-owner cleanup risk: a fail-first probe takes 4.05s
despite cancellation at 0.3s. Bound post-kill pipe draining and classify unresolved
ownership as infrastructure failure, never a kill. Preserve raw interrupted logs.

The final current-snapshot controlled two-crate fixture completes the same eight
mutations and identical workspace tests in 19.92s serial / 11.96s two-worker /
7.48s four-worker (2.66x), with complete audited union and unchanged outcomes. This
does not establish a complete production campaign ETA or new mutation score.
All 43 native collector, 10 batch auditor, 25 coordinator and 79 verification-script
tests pass in the final `bin/verify`. Fast400 is launched before implementation
and exits 0 in `/tmp/connectanum-mutation-speed-fast400.log`. Final `bin/verify`
exits 0 in `/tmp/connectanum-mutation-speed-verify400.log`, including complete
router, remote-auth/zero-copy and Chrome/Dart2Wasm core/client tests and the
64-MiB SCRAM responsiveness regression. Qwen test planning and focused GLM
reviews run; the escaped stdout-owner finding is reproduced and fixed. Remaining
review leads are checked against source, tests and the
[Python subprocess contract](https://docs.python.org/3/library/subprocess.html#subprocess.Popen.communicate)
rather than adopted unverified: retrying `communicate()` after a timeout retains
output, which the cancellation regression checks. Completed collection is distinct from
a passing mutation gate. Dart/browser mutation targets remain serial; production
campaign timing and further build-reuse optimization remain next work. The
remote-auth assertion gap is retained; no threshold waiver, hosted candidate
result, goal completion or release is claimed. Bundle Work399's bookkeeping with
this code/config implementation, not a docs-only commit.

### Work399 Beta.7 Publication

Complete: the operator-authorized Work397/398 router fixes and synchronized
`3.0.0-beta.7` manifests, internal constraints, native crates and public MCP
metadata are published. Historical changelogs and the shared-engine limitation
are preserved. All seven packages are indexed under `dart.konsultaner.de`.
PR #106 merges as `3bac4cf5db3b4cd9d51636f8454e6672722007e2`, mirrored to GitLab.
The merge tree exactly matches reviewed/tested `e6bde5be`; the ordinary required
checks pass before sole-maintainer promotion and protection is not weakened.
Unrelated PRs/worktrees are excluded. Independent runtime contexts and the
coverage objective are not completed by this release.

Local fast/full verification and strict seven-package archives pass in
`/tmp/connectanum-beta7-fast399.log`, `/tmp/connectanum-beta7-verify399.log` and
`/tmp/connectanum-beta7-dry-run399-clean.log`. An earlier dirty-tree archive
warning is resolved by committing the code/config candidate, not by waiving it.
All 23 publishing-tool regressions pass; Qwen's focused release review finds no
concrete mismatch; GLM is independently unavailable. Full local verification
includes Chrome/WASM and 64-MiB SCRAM worker responsiveness. Candidate hosted CI
`37130381439` passes Fast Checks, Full Verify, consumer and coverage jobs;
hosted Full Verify uses JavaScript, not WASM. Exact-head package/native/image
previews `37130381453`, `37130381223`, `37130383330` and WAMP benchmarks
`37130429872` pass. The preview audit and protected-master preflight pass.

Native release `v3.0.0-beta.7` is published by `37134269625`: five platform
bundles, 30 assets and the exact master commit. Installer validation exits 0 in
`/tmp/connectanum-beta7-native-install399.log` before the first package tag is
pushed. All release/package tags are mirrored to GitLab. Dependency-ordered
trusted-publisher workflows pass, with each exact hosted version indexed before
its dependents are tagged:

| Package | Publish run |
| --- | --- |
| connectanum_core | `37135197865` |
| connectanum_client | `37135539743` |
| connectanum_mcp | `37135844611` |
| connectanum_router | `37136638299` |
| connectanum | `37137294469` |
| connectanum_auth_server | `37137817497` |
| connectanum_bench | `37137988651` |

Router image publication `37136846504` runs from the immutable native tag and
passes multi-architecture publication and live MCP smoke. Master package/image
previews `37134251432`/`37134271450` and WAMP benchmarks `37134251400` pass.
Strict post-publication protection/visibility/package/image/WAMP audit exits 0
in `/tmp/connectanum-beta7-post-publication-audit399.log`; this is not a whole-CI
or CI-log-clean claim. Actual native publication/install is checked separately.

A fresh isolated pub cache outside the workspace resolves all seven exact
hosted beta.7 versions, with no path dependencies or native overrides. Public
API analysis passes. Facade/WebSocket and RawSocket RPC/pub-sub, immutable
binding profiles, scoped TLS reload, direct JSON and initialized Streamable HTTP
MCP, sibling-disposal continuity and five shutdown subprocess variants all
pass in `/tmp/connectanum-beta7-hosted-consumer-smoke399.log`. Every process exits
naturally without `exit(0)`. Downloaded client/router native manifests identify
`3bac4cf5`. Public router CLI help also passes. This does not test the exact
unavailable consumer application's shutdown path or Windows signal behavior.

Master CI `37134251410` has passing Fast Checks, Full Verify, consumer and
coverage jobs, but its complete remote-auth native mutation gate is red.
Retained report `/tmp/connectanum-beta7-remote-auth-mutation-artifact399/mutation-report.json`
matches `3bac4cf5`, has baseline/restored-baseline exit 0 and an unchanged native
artifact. Its 35 selected candidates comprise 16 compile errors and 19 kills:
18 assertion kills and one test-error kill. Conventional score is 100%, but
the assertion lower bound is 94.736842% against the unchanged 95% gate. Candidate
`55697563aaa584cff9ed` changes `&&` to `||` at remote-auth harness line 148; its
integration test errors on rebinding an occupied port instead of asserting the
violated cleanup contract. Investigate and strengthen that assertion next;
do not grant equivalence or suppress the gate. The MCP campaign remains running
at handoff. Mutation completion is not claimed. Leave this post-publication
bookkeeping uncommitted until it can accompany implementation.

### Work398 Shutdown Ownership Regressions

Investigate the consumer's post-cleanup process hang rather than treating the
minimal Work397 exit test as a lifecycle guarantee. Fast398 is launched before
implementation and exits 0 in `/tmp/connectanum-shutdown-fast398.log`. The internal-startup
fail-first test times out waiting for natural exit after cleanup has completed;
VM service inspection finds 16 remaining internal-session isolates, with two
live ports on the inspected isolate. Retain that snapshot in
`/tmp/connectanum-shutdown-vm398.json` and the failure log in
`/tmp/connectanum-shutdown-repro398.log`. A second fail-first subprocess confirms
that a session cancellation failure skips cleanup of other sessions/workers;
its exit deadline fails in `/tmp/connectanum-shutdown-cleanup-repro398.log`.

Track accepted internal-session startup completion while the state store still
lives. Reject new starts and cancel unpublished late starts after disposal begins;
close all unpublished handshake/control/response ports and isolates on failure.
Await internal bootstrap before tearing down its owners. Share disposal's final
future among callers, permit binding-scoped reentrant owned cleanup, and attempt
remaining service/session/connection/boss cleanup before rethrowing the first
cleanup failure. Do not require a forced process exit to pass a regression.

The subprocess suite passes internal startup, later scheduling turns, metrics
bootstrap, failed owner cleanup, active WebSocket disconnection and shared-TMPDIR
process isolation in `/tmp/connectanum-shutdown-regressions398.log`. All 15
focused binding/session ownership tests pass in
`/tmp/connectanum-shutdown-ownership398.log`, covering concurrent completion,
new-session rejection, reentrant cancellation, cross-binding cleanup scope and
failed startup. A further fail-first file-cancellation test exposes self-waiting
when that callback re-enters disposal outside the cleanup context; move the
context around the entire disposal body. All 33 focused binding/session/file
ownership tests pass in `/tmp/connectanum-shutdown-ownership-final398.log`,
including that callback and exact repeated cleanup-failure identity.

The public router CLI's unused signal subscription survives `Future.any`; its
forced exit hid the leaked ownership. After removing forced exit, the subprocess
exit deadline fails in `/tmp/connectanum-cli-shutdown-repro398.log`. Explicitly
cancel all signal subscriptions and emit readiness only after installation.
The earlier readiness print permits a fast SIGHUP to terminate the process
before its handler exists; that failure is retained separately. The CLI also
must use binding-scoped TLS reload after Work397: the fail-first SIGHUP regression
gets zero reloads with the legacy global call, retained in
`/tmp/connectanum-cli-scoped-reload-repro398.log`. Correct the call without a
global fallback. Both SIGINT/SIGTERM natural-exit and scoped-reload variants pass;
the expanded process suite now has eight passing cases. Signal cases are POSIX
only; they do not establish Windows CLI evidence.

The initial full verify in `/tmp/connectanum-shutdown-verify398.log` exits 1
because seven older controlled-error tests expected repeated disposal to forget
the original failure. Retain all native/file release assertions and explicitly
assert the same expected error on repeated disposal/teardown. No broad catch,
deadline credit or discarded regression is introduced. Those focused tests pass.
Final `bin/verify` exits 0 in `/tmp/connectanum-shutdown-verify398-final.log`,
including the complete router suite, remote-auth integration, zero-copy publish
and Chrome/WASM core/client tests. Final focused formatting and analysis pass.
Qwen planning/review/triage ran; its proposed post-check publication race
contradicts the no-await publication block and the awaited startup accounting. GLM is
independently unreachable. Focused production/process analysis passes.
The exact consumer shutdown code is unavailable; do not claim its application
configuration was tested, independent runtime contexts completed, mutation
completion, a push or a new publication.

### Work397 Router Embedding Isolation

The operator authorizes work on the one-native-runtime/router embedding limit.
Keep this as a correctness/regression sub-milestone of the active coverage plan,
not a second active execution plan. Latest complete base-head CI `37062527790`
and package dry-run `37062527796` pass at `54eafc5f`; Work396's earlier cancelled
master campaign is no longer the latest branch evidence. Do not infer a mutation
score or completion without auditing the matching complete report.

Phase 1: isolate listener configuration and TLS reload while retaining one
shared engine/thread pool. Fast397 exits 0 before implementation in
`/tmp/connectanum-router-context-fast397.log`. The fail-first real-client test in
`/tmp/connectanum-router-isolation-repro397.log` rejects deferred router A's
WebSocket after router B installs RawSocket configuration. Both independently
use endpoint index zero and the same configured ephemeral address. This is a
production configuration leak, not a reason to remove the constructor guard.

Add pure native config validation, explicit-snapshot listener activation and
selected-listener TLS reload through additive lazy FFI symbols. Legacy global
reload excludes scoped listeners. Validate all IDs/mappings/TLS/QUIC material
before applying any changes. Snapshot replacement on the Dart binding occurs
only after native success. Older libraries retain legacy activation and scoped
operations fail closed when the new ABI is absent.

Focused native and Dart tests cover duplicate/unknown/closed IDs, a bad later
TLS identity leaving earlier listeners unchanged, valid reload/recovery,
unrelated legacy/scoped listeners, immutable snapshots and failure retention,
unsupported capabilities, argument limits, disposed/inactive bindings, real
WebSocket/RawSocket authentication with separate roles, sibling continuity after
disposal and router restart. Port-zero health/metrics listener regression passes.
The old-ABI capability test passes against the pre-change native binary, with
`nm` confirming both new exports absent. Focused analysis passes. Qwen test
planning/review ran; speculative race/unchecked-ID findings are contradicted by
synchronous isolate execution, explicit ID checks and the tested native lookup.
GLM's independently checked endpoint is unavailable. Initial verification exits
0 in `/tmp/connectanum-router-verify397.log`; the final candidate including the
subsequent process-lock fix also exits 0 in
`/tmp/connectanum-router-verify397-final.log`. The full run includes all new
router/process regressions, native integration, browser WASM and 64-MiB SCRAM
worker responsiveness. No new hosted evidence is claimed for this unpushed work.

Phase 2 remains open: independently owned runtime contexts (not simply removing
the singleton), lifecycle/reference ownership, callback and event-queue dispatch,
per-router native metrics, failure/partial-start cleanup and stress tests. The
process-wide engine/lock and constructor guard remain. Document the usable
shared-engine API and boundaries in `docs/router_embedding.md`; no claim of full
runtime isolation, mutation-goal completion or a newly published package.

The operator's subsequent beta.6 consumer report identifies a second defect:
the single temp-directory lock serializes unrelated OS processes, although
native state is process-local. The fail-first real-process regression times out
at second-process readiness while the first holds its runtime. Scope the lock to
PID, retain the native same-process startup guard, and close the lock handle on failed
acquisition. After the fix, two subprocesses sharing TMPDIR authenticate real
WAMP sessions on separate ephemeral ports and exit naturally, without `exit(0)`.
Evidence: `/tmp/connectanum-router-process-repro397.log` fails before the change;
`/tmp/connectanum-router-process397.log` passes afterward. This reproduces and
fixes the cross-process lock, not the reported application's shutdown hang.
The minimal properly awaited shutdown path exits normally; its configuration
and application-owned resources need investigation if that report persists.
Fresh full verification after this late lock-scope change passes before handoff.
An additional listener-only subprocess probe exits naturally even without
`runtime.dispose()`; do not attribute the reported hang to omission of that call
without reproducing the actual application path.
Local Dart SDK documentation confirms POSIX file locks are process-level and do
not exclude sibling isolates; the PID-scoped file is not claimed as a portable
isolate mutex. Independent runtime/callback ownership remains phase 2.

### Work396 Mutation Campaign Resumption

After beta.6 publication, master CI `37035848715` completes cancelled. MCP job
`110933736074` ran from 17:14:58 to 20:15:34 UTC and exceeded the configured
180-minute job budget. The retained artifact in
`/tmp/connectanum-master-beta6-mcp-mutations/mutation-report.json` matches master
`6661ee24`: 1,101 generated/selected, 999 executed, passing unmutated baseline,
no restored baseline, 742 detections (526 assertion-only, 216 mixed), 238 compile
failures, 19 unwaived survivors and no errors/timeouts. Partial score 97.503%
must not count as component completion. All 33 other hosted mutation gates and
ordinary verification jobs pass; the complete workflow is cancelled, not green.

Fail-first budget regression in `/tmp/connectanum-mutation-budget-repro.log`
rejects the old 180-minute override. Raise only the outer MCP-library budget to
240 minutes; the workflow regression suite passes afterward. Keep the complete
inventory, 95% assertion gate, per-mutant deadlines and artifact retention.

Add eight public MCP WAMP tool regressions with an independent literal event
oracle (64 UTF-8 bytes versus 60 UTF-16 code units). Test single-event admission
at limit minus-one/exact/plus-one, UTF-8 sizing, oversized-event rejection without
evicting valid data, oldest-event replacement, partial drain/refill byte
accounting, and queue-count eviction with spare byte capacity. Assert successful
known-valid callbacks/operations using the existing acceptance helpers; never
convert deadlines into assertion credit. Analysis and all eight tests pass on
VM, Chrome JavaScript and Chrome WASM. The initial workspace-root browser
invocations fail before loading any tests because relative package assets are
served at the wrong path. Retrying from `packages/connectanum_mcp` passes both
browser compilers with no source changes. Retain the failed startup logs and the
passing package-root logs in `/tmp/connectanum-mutation-buffer-package-js396.log`
and `/tmp/connectanum-mutation-buffer-package-wasm396.log`; Qwen triage corroborates
the invocation cause, not a production defect.

The initial drain-only probe remains at
`out/regression-coverage-2026-09-15/mcp396-byte-boundary-probe` (3 detections,
4 compile failures, 1 survivor). Its `>` to `>=` survivor is a poll-count clamp,
not event byte admission: when `limit == _events.length`, either branch returns
that same count. The final event-buffer probe at
`out/regression-coverage-2026-09-15/mcp396-event-buffer-final-probe` selects 22/450
WAMP API AST candidates and records 13 assertion-only kills, 8 compile failures,
the same unwaived clamp survivor, clean/restored baselines and no errors/timeouts.
The 92.857% gate correctly fails. Neither probe replaces the full component
campaign. No equivalence entry, production fix or score inflation is introduced.

Local test planning and Qwen review completed. The review's teardown warning is
contradicted by registration after successful handle assignment; the oracle uses
literal expected JSON rather than production `toJson`. Budget assertions do not
replace the runner's existing 95%/error/deadline regressions. GLM is unreachable.
Fast396 exits 0; workflow suite and focused analysis/tests pass. Full verify396
exits 0 in `/tmp/connectanum-verify396.log`, including native integration suites,
WASM browser suites and the 64-MiB SCRAM worker responsiveness test. Push this
implementation increment with merge/publication bookkeeping and obtain fresh
complete hosted mutation evidence before claiming CI repair. No package version
or production behavior change; coverage/mutation targets remain open.

### Beta.6 Publication Checkpoint

The operator explicitly authorized `3.0.0-beta.6` for all seven pub.dev packages,
including `connectanum`. Publication is complete from master `6661ee24`, without
source/version changes. Every exact version is indexed under the verified
`dart.konsultaner.de` publisher, with matching beta.6 internal dependency
constraints. All package tags and `v3.0.0-beta.6` are mirrored to GitLab.

| Package | Successful publication run |
| --- | --- |
| connectanum_core | [37056965276](https://github.com/konsultaner/connectanum-dart/actions/runs/37056965276) |
| connectanum_client | [37057218950](https://github.com/konsultaner/connectanum-dart/actions/runs/37057218950) |
| connectanum_mcp | [37057462999](https://github.com/konsultaner/connectanum-dart/actions/runs/37057462999) |
| connectanum_router | [37057806836](https://github.com/konsultaner/connectanum-dart/actions/runs/37057806836) |
| connectanum | [37058073107](https://github.com/konsultaner/connectanum-dart/actions/runs/37058073107) |
| connectanum_auth_server | [37058331064](https://github.com/konsultaner/connectanum-dart/actions/runs/37058331064) |
| connectanum_bench | [37058561816](https://github.com/konsultaner/connectanum-dart/actions/runs/37058561816) |

Native preview `37054347828` passes for all five platforms, including release
metadata. Actual publication `37056358196` passes and creates the
[native beta.6 prerelease](https://github.com/konsultaner/connectanum-dart/releases/tag/v3.0.0-beta.6)
with 30 assets. `bin/validate-native-release-install --tag v3.0.0-beta.6`
exits 0 for both installer helpers. Fresh `bin/verify` and strict all-package
archive checks exit 0. Strict deployment preflight with protection, workflow
visibility, package/native/image previews and WAMP benchmark gates exits 0.
Post-publication strict protection/visibility/package/image/benchmark audit
exits 0; the actual native release is verified separately, not mislabeled a
dry-run. Evidence: `/tmp/connectanum-beta6-publish-verify.log`,
`/tmp/connectanum-beta6-publish-dry-run.log`,
`/tmp/connectanum-beta6-publish-preflight-audit.log`,
`/tmp/connectanum-beta6-publish-final-audit.log` and
`/tmp/connectanum-beta6-native-install.log`.

Fresh-cache hosted consumer `/tmp/connectanum-beta6-hosted-consumer.mg7ODI`
resolves all seven exact beta.6 versions from pub.dev, with no path dependencies,
hook overrides or native-library overrides. Analysis and smoke exit 0: facade
and direct clients, released native router, configured anonymous role, denied
RPC, successful RPC/pub-sub, public MCP JSON-RPC API, and bounded cleanup.
Router and benchmark public CLI help exit 0. The downloaded native manifest
records `6661ee242991187d1fe1f620d388dde369faae5a`. Smoke evidence:
`/tmp/connectanum-beta6-hosted-consumer-smoke.log`. This tests public MCP protocol
access, not an independent hosted MCP endpoint; router-hosted MCP image smoke
is green in `37035967407`. Ordinary master CI jobs pass; `37035848715` remains
in progress for the extended mutation campaign, with no failed/timed-out jobs
observed. Publication does not complete the coverage goal. Release bookkeeping
stays uncommitted until bundled with implementation.

### Beta Merge Checkpoint

On 2026-10-02 the operator authorized the verified beta increment independently
of the unfinished full mutation-coverage target. PR #93 merged as `6661ee24`
on GitHub and was mirrored to GitLab. Git's prospective and actual merge trees
both equal the tested `f5a4b3ba` source tree. No new implementation was added by
the merge. Fresh `bin/test-fast` and `bin/verify` exit 0, including the local
WASM worker responsiveness test. Both ordinary hosted Fast Checks, Full Verify
and VM coverage jobs pass in runs `37026142919` and `37026148968`. Hosted full
verification uses JavaScript; local full verification covers WASM. Existing
exact-head package, native and image dry-runs plus WAMP benchmarks are green.

VM artifact `dart-vm-coverage` in run `37026142919` measures 40,395/42,994
library lines (93.955%), retaining 58 unmeasured sources. Per-package values:
auth server 100.000%, bench 99.359%, client 94.345%, core 94.448%, MCP 96.158%,
router 92.351%. Packaging measures 792/820 (96.585%), retaining 11 unmeasured
sources. None of this completes the 98% regression / 95% viable-mutation
objective or supplies usable WASM line coverage.

Post-merge master package dry-run `37035848544` passes; CI `37035848715`,
native dry-run `37035963625`, image dry-run `37035967407` and WAMP benchmarks
`37035848420` remain queued/running at handoff. The strict protection/visibility/
public-package audit passes; full-chain strict audit exits 1 because the new
CI/native/image/benchmark evidence is queued/running. Complete chain readiness
remains pending, not a completed failing ordinary test.
Branch protection was not changed; maintainer override bypassed only the
self-review/history restrictions after normal checks passed. No version bump,
tag or package publication. Start subsequent implementation on a fresh
`codex/` branch from master. This docs-only checkpoint is left uncommitted
for bundling with the next implementation commit.

Work395: Reproduce and fix consumer-reported package defects before resuming
percentage work. Fast395 passes. Fail-first evidence is retained in
`/tmp/connectanum-395-repro.log`: both canonical SCRAM configuration variants,
configured anonymous role, and port-zero metrics separation fail before fixes.
SCRAM method aliasing applies to configuration, not client-selected wire names;
exact configuration wins, explicit missing references are not rewritten, and
listener restrictions remain enforced. Anonymous identity/role/provider options
come only from server configuration; defaults and HELLO role-claim rejection
remain covered. New configured-listen FFI entry point is additive/lazy and
validates index plus address. Duplicate fixed endpoints stay invalid; duplicate
ephemeral endpoints retain independent protocol/routes and reload/reopen state.
The real HTTP/WebSocket test confirms health does not migrate to the WAMP port.
Remote SCRAM RPC passes across actual worker isolates with PBKDF2/Argon2id13
stored/server keys, final verifier checks, repeated login and wrong-password
rejection. Both logical routers share the existing process-wide runtime; no
independent-runtime redesign. Clarify isolate-local delegate registry scope.
Focused native/FFI and Dart suites pass; Qwen reviews completed, GLM unavailable.
Alias/index suggestions conflict with the explicit-reference guard, uint32
configuration-index bound and existing close-listener task aborts. Full
verify395 exits 0 in `/tmp/connectanum-verify395.log`, including JS/WASM and the
64-MiB SCRAM worker responsiveness regression. Hosted chain evidence is pending;
no new score or green hosted claim.

Protocol basis: [WAMP section 13.3](https://wamp-proto.org/wamp_latest_ietf.html)
specifies `wamp-scram` negotiation and a server verifier in WELCOME authextra.
Retain legacy `scram` configuration without changing password KDFs, proof bytes,
or public client authentication contracts.

Work394: Native393 collections combine at 9db9e608 with core9,227/10,063,
FFI5,444/5,798 and four unmeasured sources. Fast394 passes before edits.
Add 21 listener admission scenarios: seven disabled/malformed/truncated input
cases, three RawSocket rejection-frame cases, ten rejected-WebSocket cases
paired with HTTP fallback enabled/disabled, and one final valid upgrade.
Assert exact errors/wire bytes and preserved fallback method/target/body.
Retain client sockets until joined negotiation completes; bound the entire
exchange. The first fixture used extra HTTP bytes after a rejected four-byte
preamble and triggered a TCP reset; use the actual minimal admission input
instead of accepting unrelated IO errors. Admission and full protocol suites
pass. Local review completed; join waits for both futures and half-close is
intentional for truncated input. Full verify394 exits 0 in
`/tmp/connectanum-verify394-final.log`, including JS/WASM runtime suites;
no new percentage.

Work393: Native392 combined collection validates at 7202718b: core
9,185/10,063 and FFI 5,444/5,798 (+53 covered FFI production lines versus390),
with four unmeasured sources unchanged. Fast393 passes before changes.
Reproduce malformed WebSocket response status1010 accepted as success, then
require the delimiter after exact101. Four bounded joined TCP tests pass,
covering response rejection and valid request/response compatibility. Full
verify393 exits 0 in `/tmp/connectanum-verify393.log`, including JS/WASM runtime
suites; no refreshed score for the changed snapshot.

Protocol basis for Work393: [RFC6455 section4.1](https://datatracker.ietf.org/doc/html/rfc6455#section-4.1)
requires status101 for upgrade success. [RFC9112 section4](https://www.rfc-editor.org/rfc/rfc9112#section-4)
defines a three-digit status followed by a space even without a reason phrase.
The prior prefix check admitted1010/101xyz and omitted-delimiter forms. Keep
existing HTTP/1.0 response compatibility, case-insensitive headers, connection
token lists, and exact WAMP subprotocol negotiation; this fix changes no WAMP
message or authentication semantics. Regression evidence:
`/tmp/connectanum-393-repro.log` fails with `Ok(())` before the production fix;
`/tmp/connectanum-393-handshake.log` passes afterward.

Work392: Fast392 passes before changes. Add HTTP body FFI boundary/lifecycle
assertions: invalid handles and null outputs, exact inline slices, saturating
read lengths, unchanged outputs on errors, idempotent release, released-handle
error distinctions, zero-length read compatibility, streamed partial chunks,
queued data before EOF/error, finish propagation, independent handles, and
empty-body recovery. Pre-complete stream fixtures so over-consumption reaches
EOF/error instead of waiting for nonexistent producer data. All 62 selected FFI
tests pass. Local review completed; preserve intentional API-contract oracles.
Full verify392 exits 0 in `/tmp/connectanum-verify392.log`, including JS/WASM
runtime suites; no new measurement score claimed. Work391 is pushed as
bb406a83; strict hosted audit391 remains non-green with exact-head checks queued.

Work391: Native390 combined evidence validates at e908968c: core 9,185/10,063,
FFI 5,391/5,798, four unmeasured sources retained. Fast391 passes before edits.
Test every supported CBOR/MessagePack definite array and binary length width
with literal bytes, including valid nonminimal encodings, exact borrowed slice,
all truncated prefixes, extra bytes, wrong types, and oversized declarations.
CBOR array headers preserve existing prefix bytes and literal width boundaries;
64-bit-only cases are gated explicitly, not claimed as 32-bit evidence.
All 59 selected FFI tests pass. Local review completed; suggested pointer-check
removal would weaken the borrowing assertion and suggested MessagePack markers
were not binary encodings. Full verify391 exits 0 in
`/tmp/connectanum-verify391.log`, including JS/WASM runtime suites; no new score
claimed.

Work390: Fast390 passes. Preserve Work389's eight empty-body cases and add
small, inline-boundary-minus-one/exact/plus-one, and multi-chunk body variants
for 48 total cases. Each nonempty body embeds a valid request for an allowed
hidden route, padded to its exact declared Content-Length. Exact dispatch and
response order continue to require only public warmup/recovery, never hidden
or protected dispatch. All cases pass; this is regression protection, not a
reproduced production bug. Local review's hidden-dispatch concern is refuted by
the exact list assertion. Full verify390 exits 0 in
`/tmp/connectanum-verify390.log`, including JS/WASM runtime suites. Commit this
verified increment and refresh matching native coverage lanes; no new score
claimed until those collections validate.

Work389: Fast389 passes after Work388 pushed as 1dca34da. Add eight real TCP
HTTP/1 cases requiring TLS or mTLS, ordinary GET or CORS preflight, with or
without successful warmup. Require exact allowed dispatch history, ordered
200/403 responses, distinct TLS/mTLS rejection bodies, no bearer challenge,
and successful final public response on the same connection. Isolated registry
and joined bounded futures avoid global connection interference and detached
server tasks. Focused matrix passes; local review completed and speculative
deadlock/silent-timeout claims contradict select polling and explicit expect.
Full verify389 exits 0 in `/tmp/connectanum-verify389.log`, including JS/WASM
runtime suites; no score or production behavior change claimed. Commit the
verified matrix. Next regression candidate: rejected streamed bodies containing
request-like bytes must not dispatch those bytes, and valid followups must
remain recoverable. Source inspection is not evidence of a current defect.

Work388: Validated native387-combined at 38b5a48e: core 9,107/10,063,
FFI 5,391/5,798, retaining four unmeasured sources. Fast388 passes before edits.
Add four TLS tests asserting contextual configuration errors for missing and
malformed credentials, invalid DER keys/SNI names, unsupported or empty native
TLS setup, and unusable client-auth roots in required/optional modes. Assert
certificate requests, mandatory policy, nonempty root hints and rejection of
invalid supplied certificates in both modes. Valid configuration still builds.
All 12 filtered TLS/kTLS tests and full verify388 pass, including JS/WASM.
Use an explicit error-variant assertion rather than generic helper panics for
unexpected acceptance; focused tests and formatting pass again. Final-snapshot
verify388-final exits 0, including JS/WASM runtime suites. Local review completed; its ownership warning
contradicts the immutable-reference signature. No production behavior change,
exclusions, new percentage or mutation score. Commit the verified increment.

Work387: Fast387 passes. Correct prior timeout interpretation: isolated
`native387-websocket-timeout-probe` terminates in 5.07s with a generic bounded
connection failure, not an indefinite WebSocket hang or assertion kill.
Harden confirmed HTTP metadata handshake polling, replace fixed sleep with
connection readiness, keep its socket alive through metadata assertions, and
clean retained handles/runtime on unwind. Real TCP HTTP2 wrapper test checks
its own tracker queue plus peer bytes, avoiding unrelated global metric deltas.
Native workspace/all-targets passes 314 core and 195 FFI tests. Isolated full
workspace `native387-regression-probe` detects tracker suppression by assertion;
both parser cases complete with mixed failures, not clean kills. Reversed
header limits take 27.02s core + 83.67s FFI, explaining the old 90s campaign cap.
Raise whole-component test allowance to 180s without changing classification,
thresholds, inventory, or focused-target budgets. The command regression fails
before the change; mutation-tool suite then passes. Local review's duplicate
release concern contradicts the existing explicit idempotence contract, and
wait_for_connection already rejects nonpositive IDs. Full verify387 exits 0
including JS/WASM runtime suites. Commit and refresh native coverage against
the unchanged source/test snapshot before selecting the next gaps. No new
component-wide score claimed.

Work386: Fast386 passes. Cover standard/extended RawSocket length bytes, sentinel
maximum and invalid lengths/types with literal header expectations, plus real
0x010203 payload followed by a sentinel. Exercise continuation helper fallback
for empty/all-empty/single segments and surrounding empties, masked/unmasked,
text/binary; this is helper coverage, not a new public transport contract.
Assert HTTP prefix-plus-stream advertised length. Streaming FFI fixture uses
bounded polls/client IO and catch/unwind cleanup that releases handles, joins
the client and resumes the original failure. Synchronous FFI reads are not
claimed universally bounded. Full native workspace/all-targets passes after
fixing extern-C function-to-closure compile errors. Diagnostic isolated replay
`out/regression-coverage-2026-09-15/native386-survivor-probe` preserves passing
baseline and three outcomes: RawSocket middle-byte and continuation fallback
have assertion-only failures; body subtraction has mixed assertions and overflow/
timeout panics, so no clean-kill credit. FFI suite now terminates for this mutant.
No whole-component score. Local review completed; its claim that catch_unwind
skips following cleanup contradicts the explicit result handling. Full verify386
exits 0 including JS/WASM runtime suites. Additional `native386-parser-probe`
replays split-target and header-limit mutations with a passing baseline, but
both still time out: the streaming fixture terminates; split-target hangs in
`http_handshake_surfaced_via_ffi`, reversed header bounds hang later in
`websocket_handshake_surfaced_via_ffi`. No kill credit; retain logs and fix
these fixtures rather than declaring timeout hardening complete.
Prior10500eb7 is pushed both remotes;
strict hosted audit385 remains non-green on queued CI/dry-run, not failed jobs.

Work385 update: Fast385 and focused HTTP1 auth/RawSocket negotiation tests pass.
Bound HTTP client IO and RawSocket response/completion waits. Preserve generic
deadline failure diagnostics (not mutation assertion kills). On auth rejection,
inspect the application handshake before socket disposal and release an
unexpected handle, then shut down before assertions. Connection IDs alone are
not unauthorized application admission. Diagnostic isolated replay under
`out/regression-coverage-2026-09-15/native385-auth-probe3` has a passing baseline
and catches auth removal with `assertion failed: !admitted` in 3.01s; no whole
component claim. First two probes failed baseline setup and remain retained.
Local review completed; its shutdown-order objection contradicts the actual
ordering (shutdown status assertion is last; response bytes are owned).
Full verify385 exits 0 (`/tmp/connectanum-verify385.log`), including JS/WASM
runtime suites. Streaming-body and other timeout cases remain open. Hosted
checks on preceding 331b65d8 remain queued, not failed or verified green.

Work385: native384 batch00 completes at331b65d8 with restored baseline exit0
and pinned evidence validated. Report retains 61 outcomes: 24 assertion kills,
5 survivors, 22 errors, 5 compile failures, 5 timeouts. Strict 24/56=42.857%
is batch-only and evidenceClean=false; no complete-component claim or waivers.
Before collecting other batches, harden bounded network test exchanges and
failure cleanup. Timeout mutants include string-header transport auth removal,
HTTP body total-length subtraction, fake successful IoStream writes, empty
HTTP target parsing and reversed header-length bounds. Generic unwrap/custom
panic diagnostics remain uncredited; notably TLS reload already uses assert!
but its custom message lacks the classifier's standard assertion prefix.
Survivors identify missing successful-write tracker wrapper coverage, one
nonempty WebSocket segment among empty segments, standard RawSocket length
middle-byte coverage, a metrics equality candidate (not waived), and a kTLS
candidate requiring platform-specific investigation. Preserve batch00 raw
evidence; any changed test snapshot requires fresh subsequent campaigns.

Work384: implement optional zero-based `--batch INDEX COUNT` collection for
whole native components only, with deterministic disjoint selection and the
unchanged workspace test suite. Retain the full production inventory and each
batch's selected/executed inventory independently. `native_mutation_batches.py`
reaudits raw logs and restored baselines, checks current source/test/tool/AST
identity and exact whole inventory union, and only passes clean >=95% results.
Partial reports explicitly do not establish whole-component completion.
Batch timeout is four hours; rerun interrupted batches into fresh directories,
never overwrite raw evidence. Fast384 passes; native mutation-tool regressions
and ten new tests pass, including real two-crate Cargo collection/merge with
the identical workspace baseline in both batches. CLI tests enforce clean
>=95% scores and immutable output; audit tests reject newly added source files.
Full verify384 exits 0, including JS/WASM runtime suites. Local review finished; its alleged absent tool
pins, zero-denominator crash and uneven-partition issue are contradicted by
hash checks, Python short-circuiting and explicit regression tests.
Optional heavyweight GLM review could not connect to its local endpoint; no
heavyweight-review success is claimed. Commit verified tooling before starting
the immutable production batch snapshot. Preserve all interrupted older runs.
Work383 pushed as fb9aedce; fresh
Rust-only native383 is core 9,049/10,063 and FFI 5,175/5,798, not combined data.

Reproduction interface (use fresh output directories and identical snapshots):

```sh
bin/collect-native-mutations --target core-all --batch 0 32 --output out/native-batches-core/batch-00
python3 tool/native_mutation_batches.py --analyzer out/rust-coverage-scope-target/debug/connectanum-coverage-scope --output out/native-batches-core/combined.json out/native-batches-core/batch-*
```

Collect every index 0 through 31 serially before the second command can pass.
The same interface supports `ffi-all`. Keep interrupted attempts, but retry into
fresh directories and explicitly select the completed attempts for the audit;
never use a glob that includes duplicate indices. Production batches have not
yet been collected with this implementation.

Work383 follows validated native382-combined at cfbe049c: core 9,089/10,063
(90.321%), FFI 5,381/5,798 (92.808%), four unmeasured sources retained.
Fast383 runs before native tests. Add encrypted-file FFI negative/recovery
fixture using owned temporary files and keyring/session handles, verifying no
frames after rejected inputs and exact canonical CBOR plaintext after valid
transfers with both ciphers over JSON RawSocket/WebSocket. Never dereference
invalid pointers or reuse released resources. 32-bit usize overflow and the
earlier-validation-dominated cipher wildcard remain unclaimed. Fast383 exits 0;
all six focused fixtures pass in `/tmp/connectanum-383-focused.log`, including
exact EOF and one-byte-overrun checks for JSON. Full verify383 exits 0, including
JavaScript/WASM runtime suites, in `/tmp/connectanum-verify383.log`.
Local review completed; its claimed missing success assertion and non-atomic
temporary-file creation are contradicted by the source. Adopt its useful EOF
boundary suggestion; no allocator leak-freedom or new coverage claim is made.

Next address whole-native campaign resumability before launching another
unbounded run. native373-core-all retains 65 outcomes against its 1,939-mutant
filtered inventory; its log ends with disk exhaustion. Observed mean phase
duration 47.8s gives a rough 25.75h extrapolation, exceeding the collector's
24h limit, not a precise ETA. Require deterministic bounded batches, immutable
raw reports, source/test/tool and baseline identity, and a disjoint exact union
against the full inventory. Reject missing/duplicate/changed batches and do not
credit crashes/timeouts/infra errors. Local planning advice to overwrite shared
batch output is rejected; each batch must retain its own raw evidence.

Work382 full verify exits 0, including HTTP/3 wrapper and JS/WASM runtime tests.
Fresh native382 Rust coverage runs serialized after verification. Commit the
acknowledgement metadata tests; retain source/test hashes for matching FFI
collection before reporting coverage. The whole milestone remains incomplete.

Work382 follows validated native381 combined evidence at d2e163ce: core
9,087/10,063 (90.301%), FFI 5,363/5,798 (92.497%), with four unmeasured
sources retained. Work381 pushed to both remotes and PR93 updated; hosted audit
is not green while exact-head checks remain queued. Fast382 running. Add
acknowledgement metadata tests for four WAMP reply types across both transports,
three serializers and both handle widths. Assert full-width IDs, exact flags,
absent fields, raw bytes and invalid handles after release. Fast382 and six
expanded Rust fixtures pass; full verify382 runs serialized after them. No
new score yet. Test-planning output was truncated, not a completed review;
review leads were checked against the actual legacy signatures/getter contract.

Work381 full verification exits 0, including HTTP/3 wrapper and browser JS/WASM
runtime tests. Fresh native381 Rust coverage runs serialized after verification.
Commit the verified fragmented-send test increment; no new coverage/mutation
score or WASM line-coverage claim before matching evidence is validated.

Work381 starts after matching Work380 coverage completes and hashes validate.
Combined native380 evidence pins 0e5dcc80: core 9,089/10,063 (90.321%), FFI
5,325/5,798 (91.842%), retaining four unmeasured sources and the core decrease.
Work380 pushed to both remotes, PR93 updated; publish dry-run passed, CI queued.
Fast381 running. New fragmented-send fixture checks exact serialized bytes,
copied-buffer lifetime, transferred ownership, fragment boundaries and recovery
after rejected arguments across both transports and three serializers. Owned
buffers are never reused or freed after transfer. Fast381 and six expanded
native fixtures pass; full verify381 now runs serialized after those tests.
No new coverage or full-verification success claim yet. No allocator leak
detection is claimed by these byte/order regressions.

Work380 full verify exits 0, including the formerly failing HTTP/3 wrapper and
JavaScript/WASM runtime tests. Fresh Rust-only native380 coverage is running
after verification; preserve its unchanged source/test snapshot. Commit the
verified HTTP/3 acceptance-race fix and legacy forwarding regressions together.
No new coverage percentage, WASM coverage or native mutation completion claimed.

Work380 reproduces the secondary boss lifecycle bug before changing behavior:
a missing HTTP/3 connection during handle take escapes the loop, leaks the
acquired handshake and prevents accepting the next queued connection. Regression
red log is `/tmp/connectanum-380-boss-red.log`. Catch connectionNotFound around
handshake/handle acquisition, release handshake, clear activity and report the
failure; preserve propagation for other native errors. The regression and all
13 selected HTTP/3 router tests now pass, including disappearance before
handshake retrieval with no handle acquired. This is not proof that the original
native handshake timeout is fixed. Fast380 exits 0; full verify380 is now
running in `/tmp/connectanum-verify380.log`, serialized after the baseline.

Work379 full verification exited 1: HTTP/3 wrapper recovery request line 143
failed after a five-second handshake timeout. Server diagnostics also show an
unhandled connection-not-found in the boss's `takeHttp3Connection` call. Keep
the failure log and investigate both primary timeout and secondary lifecycle
error without increasing timeouts or masking failures. Isolated reproduction
with the ffi-test release library passes (one test, exit 0), which does not
clear the full-suite failure. The first isolated attempt used a non-test
artifact and failed its capability check; it is not timeout evidence.
Coverage collection remains pending. Seek a deterministic boss lifecycle
regression for a connection disappearing between polling and handle take.

Work379: Fast379 and six expanded real-connection fixtures pass. Legacy handles
come directly from the legacy receive API, not narrowed wide IDs. Verify full
forwarded invocation identity/procedure metadata, event publisher/topic,
progress flags, results and errors for RawSocket/WebSocket JSON/MessagePack/CBOR.
Keep existing wide-handle assertions. Source inspection confirms forwarding
borrows handles rather than consuming them. Full verify379 is running, pending
fresh coverage; do not attribute Work378 measurements to these new tests.
Work378 pushed as 43f5b665 to both remotes; PR93 comment records the evidence.
Strict hosted audit378 exited 1 for queued exact-head CI/publish dry-run.

Work378 matching native coverage completed: all 22 FFI collection steps exit 0.
Source/test inputs, AST scopes, library and raw profile hashes validate against
the unchanged writer-test snapshot. `native378-combined` retains raw lane
reports and combination provenance under `out/regression-coverage-2026-09-15`.
Combined core is 9,094/10,063 (90.371%); FFI is 5,219/5,798 (90.014%). Retain
one core and three FFI unmeasured sources; no native mutation completion claim.
Full verify378 passed. Commit the implementation/test increment with this
evidence, then extend real-connection legacy forwarding and fragmented sends.

Work378 full verify completed with exit 0, including JS/WASM runtime tests.
Matching nativeffi378 coverage is now running after native serialization;
validate input/source/library hashes before combining it with native378.
Next FFI coverage candidates: legacy invocation/event forwarding wrappers
and fragmented sends, tested over real connections alongside retained wide
handle assertions. No new combined coverage or mutation score yet.

Work378: Fast378 passes before changes. Six new bounded WebSocket writer
regressions check independent wire opcodes/masking, close ownership, deferred
failures, file subranges/Base64 padding, mask continuity across multiple reads,
and truncation/length-mismatch termination. All six and 310 serial core tests
pass. Rust-only `native378-current` passes: core 9,038/10,063 (89.814%), FFI
4,882/5,798 (84.201%), retaining all unmeasured sources. No refreshed combined
FFI or mutation result claimed. Full verify378 is running; preserve this
snapshot until terminal. Review's partial-emission concern contradicts deferred
resolution before output; file failure tests deliberately expect partial bytes.
Temporary-file paths are used by Drop; truncated complete-frame assertions are
intentional test failures. Prior Work377 is pushed as 881e17f2 to both remotes;
publish dry-run passed and CI remains queued, so hosted audit is not green.

Work377 auth campaign completed: 191/201 assertion-only kills (95.025%), five
mixed outcomes, five survivors, 111 compile failures; no waivers. Raw/adjusted
runner score remains 97.512%. Both baselines and all source/test hash checks
pass. Fresh VM coverage is 498/498 library/CLI lines (122 passing tests);
two remaining library files are exports only. Evidence summary and raw LCOV:
`out/auth377-component-coverage`; raw mutation report:
`out/regression-coverage-2026-09-15/auth377-component-mutations`.
Numerical targets are met for this scope. Full verify377 subsequently completed
with exit 0, including JS/WASM runtime tests, and the security-survivor review
is recorded below. No whole-milestone or WASM line-coverage completion claim.

Work377 security-survivor investigation (no exclusions or waivers):
the source/test hashes in the pinned auth377 report identify this review's
snapshot. `_release` has only two references: `_finish` when not busy and
`_run`'s finally when finished. `_finish` marks finished before cancellation
or external cleanup; subsequent finish calls return. Public AUTHENTICATE
requires challenge phase and checks it again after the reentrant clock.
HELLO rejects an occupied ID; only `_release` removes it.

| Survivor | Investigation |
| --- | --- |
| `8814d1f188ef52009319` (release guard false) | No second release entry found through public calls: busy finish defers to the active work finally; idle finish releases directly and later finish returns. Existing busy/idle cleanup tests reenter abort and close and assert one abort plus retained capacity until cleanup resolves. |
| `618741c6de1e7931c5de` (releasing assignment false) | Same call-site/state review; only the release-entry guard reads this flag. No observable public counterexample found, but retained as an unwaived survivor. |
| `7a5065590d06977015ce` (terminal-failure guard true) | Failure paths are unchanged. On successful authentication the absent failure's reason throws before onAbort is invoked, inside the cleanup catch, then reaches the same finally. This is not credited as an assertion kill; no credential disclosure or extra provider callback found. |
| `29c07708f9a2de03596e` (map identity guard true) | Only HELLO inserts and release removes. HELLO cannot replace the occupied ID during an awaited cleanup. Existing transaction-ID reuse test verifies refusal before cleanup and successful reuse afterward. No replacement-state deletion found. |
| `33646fef253d12eefb8d` (client-order guard true) | The sole caller supplies a fresh ordinary list from `_extractClientMethods`. Adding an empty list adds zero inner-loop iterations before the unchanged realm/anonymous orders. Existing preference tests include empty client/realm lists. No auth-method ordering bypass found. |

These findings do not remove mutants from the denominator or establish a
general proof for future source changes. GLM review was unavailable; the Qwen
counterexample search supplied no independent proof (it cited the guard under
mutation). The above assessment relies on direct references, state transitions
and the existing public regression assertions instead.

Work377: Fast377 and all 122 auth tests pass. Correct late-provider-error
fixture teardown ownership without removing the main-path late-error injection
or assertions. Full verify377 and whole-component auth377 mutations are live.
Three previously mixed mutants now fail by assertions only; preserve partial
results without claiming a completed score. Work376 is pushed as 599aac6d to
both remotes; publish dry-run passed, CI queued, strict audit not yet green.

Work376 full verification completed with exit 0 in
`/tmp/connectanum-verify376.log`, including browser JavaScript/WASM tests.
Mutation source/test hashes match the verified pending snapshot. Runtime tests
are not WASM line coverage. Bundle the auth CLI/lifecycle implementation now;
investigate the remaining cleanup ownership issue in a subsequent increment.

Work376 campaign result: complete, baseline/restored baseline exit 0, 312
generated, 111 compile failures, 201 viable; 177 assertion-only kills, 19 mixed
outcomes, five survivors. Raw/adjusted runner score 97.512%; conservative
assertion-only score 88.060%. No equivalence waivers or completion claim.
Preserve `auth376-component-mutations` under the existing evidence root.
Next investigate late-provider-error teardown ownership (15 credential errors)
and the remaining missing-realm/null/double-completion outcomes. Full verify376
completed against this source/test snapshot.

Work376: Fast376 passes after revalidating stopped campaigns and recovered disk
space (272 GiB). Native373 remains incomplete at 65 candidates, not running.
Auth375 completed: 156 assertion-only, 40 mixed, five survivors, 111 compile
failures. Add explicit reentry assertions and successful-close teardown checks
with guaranteed remaining cleanup and unchanged timeout behavior. All 122 auth
tests pass. Full verify376 and isolated native-disabled auth376 mutation
campaign are running; no new completed score or commit yet.

Work375 pending: A closed-service HELLO regression now asserts no clock/provider
access or pending state. All 122 auth tests pass. Fresh
`auth375-component-mutations` is live; the early `_closed` survivor is killed by
one assertion with zero test errors. Do not attribute the older campaign or
coverage snapshot to this new test. Remaining release and selection survivors
still need investigation; no waivers added. Full verification remains serialized
behind the native campaign.

Work374 pending: 19 auth CLI regressions pass after Fast373, with native builds
disabled. Cover argument handling, exact config paths, JSON/YAML realm output,
format/read failures and unexpected errors, preserving the explicit runtime-pending
placeholder. Analysis is clean; `out/auth374-cli-final-coverage` measures 33/33
CLI lines only. Add its 100% packaging file gate and expand auth-server mutation
scope with the entry point plus a focused CLI target. `auth374-cli-mutations`
completes nine candidates: three compile failures, six viable assertion kills,
100% raw/adjusted, no waivers/errors/timeouts; baseline/restored tests and input
hashes match. This is CLI-only evidence. Tooling tests pass (109, one skipped).
Full verification remains pending; do not commit until serialized verification.
Fresh full auth-server VM run passes 121 tests, measuring 465/465 library and
33/33 CLI lines in `out/auth374b-component-coverage/auth-component.info`.
Initial component attempts hit disk exhaustion; preserve the failures. Remove
only unused historical incremental compiler caches, preserving raw evidence and
binaries. `auth374b-component-mutations` completes 312 candidates: 111 compile
failures, 201 viable, six survivors, 155 assertion-only and 40 mixed
assertion/test-error kills. Runner score is 97.015% including mixed outcomes;
strict assertion-only detection is 77.114%, so do not claim clean completion.
Baseline/restored tests and source/test hashes match. Investigate mixed outcomes
and all survivors; the first closed-service guard needs clock/request-access
assertions in addition to the later failure response. Shared runner tooling is
pinned by live native373 and must remain unchanged. Native373 also contains
a disk-full failure for lib.rs:97:44; it remains infrastructure failure, not a
kill or a clean campaign. No completed component mutation claim yet.
Work373 b1dc47fe is pushed to both remotes and PR #93 updated. Whole-core
`native373-core-all` is live: successful baseline, 1,939 production mutants,
pinned native/tool inputs unchanged. No final score. Hosted CI 36478267011 and
publish dry-run 36478267032 remain queued; strict audit is not green.

Work373 locally verified: Fast373 passes. Add six bounded RawSocket writer tests with
independent wire-byte expectations, segmented/control/deferred ordering,
16/24/25 framing, invalid frame/header skipping plus valid sentinel, deferred
errors/mismatches, offset file subranges and literal Base64 padding vectors,
and truncated-file termination without suffix or later frames. All six and all
304 serial core tests pass. No production behavior change. Review allegations
of missing cleanup, unbounded receives and missing mismatch cases conflict with
the actual assertions. Fresh Rust-only `native373-current` passes: core
9,011/10,063 (89.546%), FFI 4,882/5,798 (84.201%), one core and three FFI
unmeasured sources. Full verification passes serially in
`/tmp/connectanum-verify373.log` (exit 0, including JS/WASM; no reported failures
or retries). Matching `nativeffi373-current` completes all 22 steps. Fresh AST
scopes, native inputs, all 758 FFI inputs and the library hash validate before
combination. `native373-combined`: core 9,067/10,063 (90.103%), FFI 5,219/5,798
(90.014%); retain original reports, pending-writer snapshot provenance and all
four unmeasured sources. No new mutation score. After validation and
commit, return to a complete native component campaign and investigate its
remaining survivors; module probes are not completion. Prior 40f2d1b8 is pushed to both
remotes and PR #93 is updated; CI 36473817639 and publish dry-run 36473817523
remain queued, so the strict hosted audit is not green.

Work372 locally verified: Five RawSocket reader regressions pass, plus the serial
298-test core suite, following Fast371. Test exact JSON WAMP delivery and
ping/pong bytes, missing/closed observers, invalid/oversized frames, delivery
channel closure, idle expiry and truncated input with bounded waits. Explicit
16/24/25 exponent cases now protect the classic/upgraded framing boundary.
Fresh `native372-current` Rust/native coverage completes: core 8,979/10,063
(89.228%), FFI 4,882/5,798 (84.201%); all 298 core and 195 FFI unit tests pass.
This is Rust-test-only evidence, not the older combined Dart-FFI measurement;
one core and three FFI sources remain unmeasured. No new mutation score.
Full verification passes in `/tmp/connectanum-verify372.log` (exit 0, including
JavaScript/WASM; no reported failures or Cargo retries). Matching Dart-to-native
coverage `nativeffi372-current` completes all 22 steps. Validate fresh AST scopes,
source/native hashes, all 758 FFI inputs and the instrumented library hash before
combining through the production filter. `native372-combined`: core 9,037/10,063
(89.804%), FFI 5,219/5,798 (90.014%); originals, hashes and all four unmeasured
sources remain available. Record the pending reader-test source snapshot in
provenance, not merely its older base commit. No new mutation score.
Do not attribute earlier component scores to these tests or overlap native users. No
production protocol changes. Idle reset under traffic and backpressure remain
follow-ups. Next address writer wire ordering, skip-versus-close behavior,
deferred preparation and file fallback. Local review's channel-type and truncated-idle concerns contradict
the inspected code; retain the useful boundary case. Increment 8ac07429 is
pushed to both remotes with PR #93 updated; strict audit remains non-green
because CI 36470893362 and publish dry-run 36470893448 are queued.

Work370/371 locally verified: Fast370 passes. Route-helper tests establish existing ASCII,
Unicode, root/empty path, repeated-separator and namespace behavior before
removing two identical-branch conditions. No inventory exclusions or waivers.
Use explicit comparison diagnostics for the custom-message config assertion;
assert metadata fixture HTTP settings before dereferencing. Keep the auditor
unchanged. Its real rustc fixture now also checks custom-comparison credit and
continued unwrap/custom-plain-assert/production-panic rejection. All 43 tooling
tests and 293 serial core tests pass. Fresh complete `native370-config-all`
finishes with 126 generated, 17 compile failures and 109/109 viable assertion
kills (100% raw/adjusted), zero survivors/errors/timeouts/waivers and evidenceClean
true. Baseline/restored 293-test inventories and input hashes match. Preserve
native369 results separately. Full verification exits 1 after the campaign:
`/tmp/connectanum-verify370.log` records a five-second HTTP/3 handshake timeout
in the wrapper's invalid-header case. An isolated debug rerun passes, not a
root-cause fix or a replacement for full verification. Work371 exposes captured
fixture server stderr for subsequent diagnostics while preserving all assertions
and deadlines. Fast371 passes (exit 0); full verification passes serially
with `CONNECTANUM_FFI_TEST_DEBUG=1` in `/tmp/connectanum-verify371.log`
(exit 0, including JavaScript/WASM; no reported failures or Cargo retries).
Both sides of the wrapper's nine successful handshakes and cleanup are visible;
the earlier timeout remains unresolved, not erased by this pass. Hosted checks
remain outstanding. Next add bounded RawSocket reader delivery, control-frame,
malformed-input and lifecycle regressions, then refresh component evidence.
This is configuration-module evidence, not whole-core coverage; full
milestone acceptance is still incomplete. No auditor relaxation was used.

Work369 locally verified: Fast369 passes. Reproduce HTTP3-only settings loss with
configuration assertions and real listeners holding UDP occupied at the TCP
port; both runtime variants fail before the fix. Preserve version-specific HTTP
settings without automatically enabling additional protocols; keep generic HTTP
expansion and TLS requirements. All 28 configuration tests, two real listener
handshakes and all 291 serial core tests pass after correction. The initial
configuration fixture's unsupported endpoint aliases were removed, not added
to the public API. Keep before/after logs under `/tmp/connectanum-native369-*`.
`native369-config-all` completes the configuration-file inventory: 104 assertion
kills, 17 compile failures, five error classifications and four survivors from
130 candidates (113 viable; 92.035% raw/adjusted; evidenceClean false). Both
291-test baselines and input hashes match. Survivors flip identical branch
bodies in `append_path_segments`/`sanitise_segment`; no waivers applied. Preserve
their evidence and rerun after any simplification. One new custom-message
`assert!` is conservatively misclassified by the auditor's assertion-prefix
regex; source-backed recognition needs separate regression evidence, and real
non-assertion failures must remain uncredited. Full verification passes serially
after the campaign (`/tmp/connectanum-verify369.log`, exit 0, including JS/WASM;
no failed tests or Cargo retries in this run). Hosted evidence remains outstanding.
Next address those redundant branches and source-backed custom-assertion
recognition, retaining actual errors and refreshing changed-snapshot evidence.
Local
architecture review supports the compatibility boundary; routine review's
deduplication/lifetime claims do not match the source. Older HTTP/3 handshake
timeouts remain a separate unresolved symptom. No release/version change.

Work368: Fast368 and all five HTTP/2 security tests pass. A production-builder
wire regression asserts independent SETTINGS values and the 64 MiB connection
receive window. Synchronize on server poll readiness before the PING barrier:
the initial fixture demonstrated that a PING ACK can precede flow-control
flushing. No production behavior changes. `native368-http2-probe` audits 17
candidates with 12 assertion kills and five errors (70.588% raw/adjusted), no
survivors/waivers, clean baseline/restoration and matching pinned inputs.
Keep evidenceClean false: three invalid-frame mutants panic in h2; two small
header-limit mutants mix the new assertion with other tests' non-assertion
failures. Full verification exits 0 (`/tmp/connectanum-verify368.log`) after a
built-in Rust retry: initial HTTP/3 current-thread listener startup fails with
UDP address already in use. The retry is not a fix. Next reproduce HTTP3-only
configuration dropping its explicit UDP port because HTTP settings are parsed
only for the Http protocol; preserve TLS/protocol boundaries when correcting
it. This is not proof of the older handshake-timeout cause. Focused companion
review completes; hosted verification remains outstanding. Whole-component
coverage/mutation acceptance remains incomplete.

Fresh `native367-current` Rust-test coverage at `c4869f52` passes: core
8,950/10,064 (88.931%), FFI 4,882/5,798 (84.201%), with one/three unmeasured
files retained. Separate `nativeffi367-current` collection completes with all
steps passing. Canonical scope equality, 758 collection input hashes and the
instrumented library hash are verified. The production filter combines only
these matching collections into `native367-combined`: core 9,008/10,064
(89.507%), FFI 5,219/5,798 (90.014%). Preserve both original collections,
combination input hashes and unmeasured files; no native363 data is mixed in.
Hosted audit remains
non-green because CI 36444072797 and publish dry-run 36444072775 are queued.

Work367 locally verified: `native366-core-all` confirms matching 479-test baseline
and mutant inventories. After 75 outcomes, deliberately stopped the exploratory run
to address surviving no-op metrics recording and flow-control assertions before
the next complete inventory, not due to an observation timeout. Retain raw
42 caught/25 missed/five timeout/three unviable labels without treating errors as
assertion kills. Restoration passes and incomplete audit rejects the run.
Fast367 passes. Five new native metric regressions assert precise phase totals,
inclusive slow-path buckets, reversed-time saturation, concurrent response counts
and full maximum-wait sample metadata on zero/equal/lower/u64-max input. All pass.
The private `native367-metrics-probe` audits 12/12 selected assertion detections,
without exclusions/errors, and matching passing baseline/restored inventories.
Pinned source/test/tool hashes are verified. This focused probe is not a
whole-component score. Full verification passes in
`/tmp/connectanum-verify367.log` (exit 0, including browser runtimes). The full
companion review hit its output limit; a complete tail-sample review confirms
expected replacement cases. Production behavior is unchanged. Refreshed native
coverage is recorded above; hosted verification is still outstanding.
The final whole-core 1,941-candidate scope is unchanged; interrupted whole-core
evidence has no campaign score.

Work366 locally verified: the interrupted `native365-core-all` campaign exposed
cargo-mutants 27.1.0 selecting 284 tests for its baseline but 479 workspace tests
for mutants/restoration. Restoration passed; strict audit rejected the incomplete
campaign, with no score claimed. A real two-crate cargo-mutants regression fails
for both core-all and ffi-all before correction. Forward `--workspace` using
`--cargo-arg` and disable cargo-mutants' separate workspace switch so both phases
receive workspace selection exactly once. All 43 tooling tests pass, including
baseline/mutant/restored inventory equality. Fast366 and full verification pass
(`/tmp/connectanum-verify366.log`, exit 0, including browser runtimes). The local
companion's workspace-selection concern is disproved by the real regression;
no timeout is weakened. Retain the interrupted evidence and use a fresh directory
for the next complete campaign. Strict inventory and assertion-only scoring
remain unchanged. Hosted verification is outstanding; no new score is claimed.

Work365 locally verified: Fast365 passes. Whole-component native collector commands
retain workspace unit/integration tests. Raw inventory is retained separately
from exact-name helper exclusions proven by containing AST spans and source
hashes. Partial overlaps fail closed; production bodies enclosing nested test
blocks remain candidates. Real filtered inventory matches 1,941 core and 1,271
FFI production candidates, with 4/140 explicitly recorded helper exclusions.
These are not equivalence waivers or mutation scores. Forty-two tool tests pass;
the real workspace baseline passes 479 tests and strict baseline classification.
Initial verify365 was deliberately cancelled (exit 143, original log retained)
after identifying missing `--no-fail-fast` on workspace commands. Two failing
command regressions reproduce the omission; a real two-crate failure fixture
proves that the corrected commands retain the later test binary and permit
strict assertion-backed classification. Corrected full verification passes in
`/tmp/connectanum-verify365-final.log` (exit 0, including browser runtimes).
Heavyweight companion review reached its output limit; do not cite it as
approval. Focused review and the real regressions remain the validation evidence.
Next audit hosted checks and execute the full native campaigns serially.
Full-component outer campaign deadline is 24 hours (module campaigns
remain four hours); per-test 90-second timeouts remain uncredited. Raw inventory,
partition, filtered inventory and actual executed inventory are hash/equality
checked, with restored baseline and existing assertion-only scoring unchanged.

Work364 locally verified: Fast364 passes. New HTTP/3 identity regression
executes seven rejection/recovery cases and passes in
`/tmp/connectanum-native364-focus.log`. Local review is complete; retain exact
error categories and the generated leaf-plus-CA chain assertions. Full verify
passes in `/tmp/connectanum-verify364.log` (exit 0, including browser runtimes,
normal settings). No refreshed coverage or mutation gain is attributed to
these tests; the earlier intermittent HTTP/3 timeout remains unresolved.
Unfiltered cargo-mutants inventory `native364-inventory` contains 3,356
candidates: core 1,945 and FFI 1,411, with scope snapshot and verified input
manifest. These are candidates, not viability/detection measurements. Existing
collector targets cover only four core modules; next expand complete native
transport/FFI inventory execution without weakening assertion classification,
source pinning or restored-baseline validation. Hosted evidence is outstanding.

VM363 at `a2e23f4d` passes collection and final manifest verification:
40,312/42,929 measured library lines, router 17,980/19,494, packaging
765/787. Retain 58 library and 12 packaging unmeasured sources plus missing
WASM instrumentation. Evidence is `vm363-current`. Native Rust-only collection
`native363-current` passes with unchanged inputs: ct_core 8,913/10,064 and
ct_ffi 4,882/5,798, retaining one and three unmeasured source files respectively.
Separate Dart-to-native collection `nativeffi363-current` passes with matching
input manifests and canonically identical scope JSON. Filtered union evidence
`native363-combined` validates against current source scopes and records core
8,972/10,064 (89.149%) and FFI 5,219/5,798 (90.014%). The combined manifest
passes; originals remain separate. Largest combined gaps are core lib.rs
(825 lines) and FFI ffi.rs (516 lines). Unmeasured sources remain visible.
Keep this bookkeeping uncommitted until bundled with implementation work.

Work362: Fast362 and five stream-boundary tests pass. Cover empty/mixed chunks,
read/openRead/native-open errors, prefix preservation, metadata, diagnostics,
cancellation and once-only resource cleanup. `file362-probe` remains 14/20
assertion-only detections, two survivors, four uncredited timeouts and nine
compile failures; baselines and final hashes pass, no waivers. Empty-chunk
guard removal remains indistinguishable at the test double's output because
the stream itself suppresses empty chunks. Do not claim a mutation gain or
change the double solely to manufacture one. Full verify362 fails (exit 1) on
the HTTP/3 wrapper's recovery request with a five-second handshake timeout
and native error -16. Isolate and investigate before committing this increment;
retain `/tmp/connectanum-verify362.log` as failed evidence.
An isolated debug run and ten serial repetitions pass. Work356 retained the
same timeout symptom before these changes; suite concurrency is 1. Root cause
remains unresolved. Full native-debug verify passes (exit 0, including browser
runtimes) in `/tmp/connectanum-verify362-debug.log`; the HTTP/3 wrapper's nine
handshakes take roughly 1-1.5 ms in this repeat. Keep the initial failure visible;
do not claim its cause is fixed. Hosted verification remains outstanding.

Work361: Fast361 passes. Preserved two failing public file-existence error
regressions before fixing construction/existence exception containment. Active
requests receive sanitized 500 responses; disposed requests never restart I/O.
Four final failure modes and 21 existing file cases pass. `file361-probe`
records 14/20 assertion-only detections (70% raw/adjusted), two survivors,
four uncredited timeouts and nine compile failures, with clean baselines and
matching source/test/support/native evidence. All three mutations of the new
pending-identity guard are assertion-detected. No waivers or broader score
claim. Full verify361 passes (exit 0, including browser runtimes); hosted
verification remains outstanding.

Work360: Fast360 and six empty/missing-file error-send/recovery regressions pass.
The selected `file360-runtime-probe` has 11/17 assertion-only detections,
two survivors, four uncredited timeouts and nine compile failures. Both
baselines pass, source/test/support hashes match and native artifact is
unchanged; no waivers. Retain the initial `file360-probe` baseline configuration
failure separately. Full verify360 passes (exit 0, including browser runtimes);
hosted verification remains outstanding. Investigate
the pending-identity guard and empty-chunk survivors without inventing private
states or converting timeouts into assertion credit.

VM360 at `3f5654cf` precedes these new tests: 40,302/42,927 library lines
(93.885%), router 17,970/19,492, core 6,855/7,258, packaging 765/787.
Collection and final input-manifest verification pass. Retain 58 unmeasured
library files, 12 unmeasured packaging files and missing WASM instrumentation.
Evidence: `out/regression-coverage-2026-09-15/vm360-current`. Hosted checks
for this commit remain queued; no whole-component mutation completion claim.

Work359: Fast359 and four focused native MCP metadata integration cases pass.
All four aliases cover danger normalization, malformed optional hints, explicit
annotation/schema/description precedence, published events, permission isolation
and re-registration refresh through direct and Streamable HTTP catalogs. Final
`metadata359-assertions-probe` has 34/37 assertion-backed detections (91.892%),
two unwaived first-guard survivors, one uncredited initialization-error-only
detection, ten excluded compile failures, clean baselines and matching hashes.
Preserve the initial 30/37 and intermediate 34/37 probes separately. Full
verify359 passes (exit 0, including browser runtimes); hosted evidence remains
outstanding. No whole-router score or completion claim.

Work358: Fast358 and 26 new MessagePack PPT VM cases pass. Cover rejection,
redacted diagnostics, optional-field shape compatibility and same-instance
recovery without changing production behavior. Final 26 cases pass JS/WASM;
initial verify358 caught missing wrapper/support inventory registration. All
four targets and the shared wrapper are now updated and the focused inventory
check passes. Full verify358-final passes (exit 0, including browser runtimes);
explicit final JS also passes. Hosted evidence remains outstanding. Final selected
`ppt358-final-probe`: 10 viable mutants, six assertion-only and four mixed
assertion/error detections, two excluded compile failures, clean baselines,
matching input hashes, no waivers. Preserve the initial 5/10 assertion-backed
probe separately; no whole-core mutation claim. Browser358 preceding these
tests measures core 7,443/7,706 and client 2,777/2,859 with unchanged input
manifest, 159 unmeasured library files and no WASM line instrumentation.

Work357: Fast357 and 38 focused ownership/progressive cases pass. Added
missing-handle no-send/recovery assertions and independent HTTP/WAMP completion
boundaries. Final selected `cleanup357-complete-probe`: 11/11 detections,
eight assertion-only and three mixed assertion/error outcomes, clean baseline
and restored baseline, matching source/test/support hashes, no equivalence
waivers. Earlier broad 6/11 with three timeouts and focused 7/11, 8/11 probes
are retained separately. Full verify357 passes (`/tmp/connectanum-verify357.log`,
exit 0, including browser runtimes); hosted evidence remains outstanding. Do not
claim whole-router mutation completion from this selected source range.

VM357 at `055d9dda`: collector exit 0 and final input manifest matches.
Libraries 40,286/42,927 (93.848%), router 17,956/19,492 (92.120%),
packaging 765/787 (97.205%). Retain 58 library and 12 packaging unmeasured
sources, and the missing WASM instrumentation. Evidence is `vm357-current`.
Use runtime applicability when prioritizing codec fallback gaps; do not waive
them solely because VM takes the delegated path. Hosted audit356 remains
non-green because CI and package publish dry-run are queued.

Work356 locally verified: Fast356 passed. Shipped HTTP/3 wrapper UTF-8 lengths fixed
after failing repro5. Large unknown-length body truncation reproduced both over
HTTP/3 and in six deterministic tests; streaming reads now drain to EOF rather
than stopping at the initial descriptor length. All 36 body lifecycle cases and
the latest HTTP/3 smoke pass. Retain the separate handshake timeout repeat and
initial truncated mutation baseline; neither is assertion-kill evidence.
Intermediate wrapper probe: 15/21 assertion detections, three errors, three
survivors, five compile failures; superseded source after EOF fix. Completed
`body356-replay-probe`: 45/80 assertion-backed detections (56.25% raw/adjusted),
33 survivors, two uncredited timeouts, clean baselines and matching hashes;
no waivers. Verify356 was stopped with exit 143 after failed truncation repetition.
The next full run failed on the benchmark drain test's obsolete two-read count.
It now requires the third EOF read and asserts finish before response emission;
four focused benchmark tests pass. Full verification passes in
`/tmp/connectanum-verify356-eof.log` (exit 0, including browser runtimes).
Hosted verification remains outstanding. No new whole-component scores claimed.

Work355: 11 HTTP auth JSON endpoint regressions pass, including empty/escaped
strings, all four JSON whitespace characters, mixed arrays, root/nested duplicate
selectors, no provider invocation on rejection and valid grant recovery.
Fast355 passes. `json355-root-probe` records 116/158 assertion detections
(73.418% raw/adjusted), 41 survivors and one uncredited timeout with clean
baseline/restored baseline and all 14 support parts hashed. No equivalence
waivers or whole-router refresh claim. Earlier probe outcomes are retained.
Full verify355 passes (`/tmp/connectanum-verify355.log`, exit 0, including
browser runtime tests). Final probe source/test/support hashes match.
VM354 collection finished successfully at `4a16f42f`; input manifest matches.
Measured libraries: 40,220/42,921 (93.707%); packaging: 765/787 (97.205%).
The 58 unmeasured library files and missing WASM instrumentation remain visible.
These measurements do not include Work355 tests. Hosted CI remains queued.

Work354: reproduced and fixed revocation returning success without invalidating
credentials when token_type_hint names the wrong known type. The JSON bridge
uses advisory lookup semantics, documented with RFC7009 section 2.1 without
claiming full OAuth endpoint compliance. Final valid pre-fix reproduction is
`/tmp/connectanum-revoke354-repro3.log` (14 pass, six assertion failures); earlier
logs retain fixture setup mistakes. New 20-case matrix and existing conflict
case pass in `/tmp/connectanum-revoke354-final-tests.log`. Fast354 passes.
Tests verify actual protected RPC denial, cached-session behavior, unrelated
grant isolation, idempotency, absent/unknown tokens and refresh-vs-access cascade.
`revoke354-pinned-probe` retains config/hashes/outcomes: 11/11 viable assertion-only
detections (100% raw/adjusted), four compile failures excluded, clean baselines.
The initial probe remains retained with three timeout outcomes and one survivor;
no error/timeout credit or equivalence waivers. The response assertions now
observe terminal handler diagnostics instead of timing out on absent responses.
Initial full verify354 failed its test-part inventory check. Added the new part
to supportFiles for binding, drain and HTTP-context targets; the inventory test
now passes. The pinned probe rerun hashes all 14 support files, unlike the
retained earlier unpinned final-probe. Full verify354 now passes (exit 0,
including browser runtime tests) in `/tmp/connectanum-verify354-final.log`.
No whole-router mutation or line coverage refresh or hosted-green claim yet.

Work353: attachment-preview export lifecycle regressions and fixes pass full
verify353 (exit 0, including browser runtime tests). Preserve failing reproductions in
`/tmp/connectanum-preview353-{repro2,write-error-repro,transition-repro}.log`.
The final client VM suite passes 410 tests; final browser JS/WASM runs each pass
five shared tests with seven native-only skips in
`/tmp/connectanum-preview353-complete-{js,wasm}.log`. Analyzer and fast353 pass.
Fresh `client353-final-current` retains raw/normalized LCOV, policy, summary and
verified source/test/config hashes: client 9,354/10,294 (90.868%), HomePage
1,355/1,578 (85.868%). Ten client files remain unmeasured; server/shared and WASM
coverage are not refreshed. Strict 98% gate fails. `preview353-probe` retains
the exact selected line-range config, individual outcomes and clean baselines:
10/10 viable assertion-backed detections, four compile failures excluded, no
survivors or error-only/timeout credit. No whole-component mutation claim.
Full repository verification is retained in `/tmp/connectanum-verify353.log`.
Hosted CI evidence remains outstanding; the previous pushed runs are queued.

Work352: fixed a reproduced HomePage attachment-capacity race. Two asynchronous
selections could stage nine files; capacity is now rechecked immediately before
the synchronous state update, rejecting the conflicting batch atomically. Nine
widget regressions pass on browser JS/WASM; full client VM suite passes 398
tests and analyzer passes. Fast352 and full verify352 pass (exit 0, including
browser runtime tests). Preserve
the failing reproduction in `/tmp/connectanum-picker352-repro.log` and runtime
logs `/tmp/connectanum-picker352-{js,wasm}.log`.

`client352-current` records fresh client VM coverage (9,293/10,281, 90.390%;
HomePage 1,300/1,571, 82.750%). Ten client sources remain unmeasured. Collection
used `flutter test --coverage --coverage-path <artifact>/lcov.info --reporter
expanded` from the client root, then normalized only the LCOV SF:lib/ prefix to
SF:examples/wamp_app/client/lib/. Retain raw LCOV, normalized LCOV and verified
source/test/config manifest. This is client-only, not refreshed server/shared or
WASM coverage. The 98% gate fails. Final picker probe (lines 136-175, widget_test,
Flutter runner, test name `attachment picker`) has 24/27 assertion-backed
detections (88.889% raw/adjusted), two unwaived survivors, one uncredited
test-error-only detection and two compile failures; clean baselines. Initial
probe is retained separately. Re-run the full app component campaign before any
whole-app mutation claim. Next larger UI gap: attachment download/preview/save
and buffer disposal; investigate pending-save/dialog-close ordering with a
failing public regression before changing behavior.

Work351 extends HTTP profile-auth regressions with authenticated publish denial,
no event delivery, repeat-denial identity isolation, sanitized responses, and
authorized RPC recovery on the same bearer session. Positive publish assertions
now correlate the acknowledgment, dispatch diagnostic and WAMP event IDs after
the initial probe exposed an acknowledgment mutant survivor. Fast351 passes;
`publish351-final-probe` has one viable assertion-only kill, two compile failures,
clean baseline/restored baseline, and 100% raw/adjusted targeted score. Initial
probe and incorrect-diagnostic test failure logs remain preserved separately.
Full verify351 passes with exit 0 (`/tmp/connectanum-verify351.log`), including
browser runtime tests; whole-component evidence remains unchanged.

Next coverage selection: revisit the standalone application client, not only
router micro-probes. The complete `application202-current/summary.json` reports
client 9,243/10,279 (89.92%), server 3,298/3,531 (93.40%) and shared 1,537/1,540
(99.81%), with 14 unmeasured sources. Its largest gap is home_page.dart at
1,250/1,569; the current file SHA-256 still matches that report's frozen manifest.
Application200's WebRTC gap is stale: Work201 added channel/browser regressions
and measured the adapter at 145/146 VM lines. Inspect existing widget fixtures
before adding tests; retain separate VM/JS/WASM and platform-plugin evidence.

Work350 adds diagnostic-only native mutation failure details, preserving strict
kill eligibility and scores, with 35 passing auditor tests. Historical Native334
replay distinguishes nine mixed errors from three with no assertion evidence.
Added larger/equal prefetched-body cases catch all four body-length mutants with
assertions in focused `body350-probe`; clean baseline/restored baseline, 100%
raw/adjusted. Full protocol results are not updated. Fast350 and verify350 pass
(exit 0, `/tmp/connectanum-verify350.log`), including browser runtime tests.
Evidence is under `out/regression-coverage-2026-09-15/`.

Work349 adds public-session metrics ownership/policy regressions: exact, prefix,
wildcard; five supported invocation policies; shared counts and disconnect
cleanup; meta-entry exclusion; exact JSON/OpenMetrics agreement. Fast349 and
focused tests pass. `metrics349-final-probe`: 7/8 assertion kills, one unwaived
empty-label-helper survivor, clean baselines, 87.5% raw/adjusted without error
credit. Full verify349 passes, including browser JS/WASM runtime tests; VM348
bookkeeping is bundled with this implementation. Whole-milestone gates remain
unmet.

VM348 at `6f2e03e2` passes: 40,203/42,927 library lines (93.654%), core
94.420%, router 91.694%; nine additional lines versus VM342 (MessagePack +3,
router MCP +6). Packaging is unchanged; 58 library and 12 packaging files remain
unmeasured. Evidence: `vm348-current` under `out/regression-coverage-2026-09-15/`,
log `/tmp/connectanum-coverage348.log`; verify347 matches. Router binding remains
the largest measured VM gap (321 lines). No whole-milestone completion is claimed.

Work347 adds MessagePack top-level framing/recovery regressions. Fast347 passes;
final focused mutation baseline and restored baseline pass. `wire347-final-probe`
retains 51 selected/42 viable, 38 assertion-backed detections, four unwaived
survivors, nine compile failures and no error-only kills (90.476% raw/adjusted).
Existing security-depth tests detect depth-check bypass mutants. Full verify347
passes, including browser JS/WASM runtime tests. Browser346 bookkeeping is
bundled with this implementation; whole-component acceptance remains unmet.

Browser346 refresh at `d90c70a6` passes: client 2,777/2,859 (97.132%),
core 7,437/7,706 (96.509%), combined 10,214/10,565 (96.678%). MessagePack
serializer gains two lines compared with Browser339; 159 library files remain
unmeasured and WASM is not measured. Evidence: `browser346-current` under
`out/regression-coverage-2026-09-15/`, log `/tmp/connectanum-browser346.log`.
Verify345 matches this source/test snapshot. Whole-milestone gates remain unmet.

Work345 closes the Work344 default-flag oracle gap with raw-SSE exact-ack tests
for omitted/false/true tool flags. Fast345, focused tests and verify345 pass.
`filter345-probe`: same 18 selected, 14 viable, all assertion-backed (seven
assertion-only/seven mixed), four compile failures, clean baselines, 100%
raw/adjusted targeted score, no error-only kills/waivers. Whole-router acceptance
remains incomplete.

Work344 covers nine malformed MCP listener filters over HTTP plus valid
resource-subscription recovery with capacity one. Fast344, focused cases and
verify344 pass. `filter344-complete-probe`: 18 selected/14 viable, 13
assertion-backed detections (seven assertion-only/six mixed), one error-only,
four compile failures and clean baselines; 92.857% raw/adjusted assertion score,
not conventional 100%. Omitted notification-flag default still needs a direct
assertion oracle. Initial failed baseline and earlier probes remain retained.

Work343 covers supported manual-poll batching, disabled limits and caller-owned
messages after binding disposal. Fast343, focused tests and verify343 pass.
`batch343-final-probe`: 8/10 assertion kills, two unwaived survivors, three
compile failures, clean baselines, 80% raw/adjusted. Direct native-handle polling
cannot be reached through normal VM startup because the boss starts first;
retain that gap rather than introducing a test-only bypass or exclusion.

VM342 at `3b229f6c` completes: 40,194/42,927 (93.633%), router 91.663%,
core 94.379%. Versus VM336, internal session gains 25 lines, worker session two,
MessagePack serializer one. Packaging unchanged; 58 library and 12 packaging
files remain unmeasured. Evidence: `vm342-current`; verify341 matches this
source/test snapshot. Continue largest genuine binding/native/MCP gaps; no
whole-milestone completion claim.

Work341 tests progressive external WebSocket results to internal callers across
JSON/MessagePack, with two active calls and exact identity, ordering, binary,
metadata and terminal-closure assertions. Fast341, focused cases and verify341
pass. `progress341-probe`: nine selected, six viable, four assertion kills,
two unwaived survivors, three compile failures, clean baselines and 66.667%
raw/adjusted. No whole-component completion or coverage refresh is inferred.

Work340 adds 22 binary PPT empty-fragment precedence cases and a valid-wire
assertion. Fast340, focused VM/JS and verify340 pass. Final MessagePack and CBOR
probes each score 6/7 assertion kills (85.714% raw/adjusted), with clean baselines
and one unwaived buffer-copy survivor. Initial error-only outcomes remain in
separate evidence directories; no errors are credited. No new component-wide
coverage or mutation score is inferred.

Browser339 at `2f680e1b` passes: JS client 97.132%, core 96.483%, combined
96.659%; unchanged scores, 159 unmeasured library files retained. MessagePack
serializer (95 lines) and client session (54) are largest measured gaps. Evidence:
`browser339-current`; verify338 matches. No WASM measurement credit.

Work338 covers lazy null/type-shape decoding and subsequent valid call recovery
for JSON, MessagePack and CBOR in nine regressions. Fast338, focused tests and
verify338 pass. `decode338-probe`: ten selected/six viable, six assertion kills,
four compile failures, clean baselines, 100% raw/adjusted targeted score. No
whole-component or updated line coverage claim is made.

Work337 adds 11 recipient-filter cases with explicit role permissions and
publication barriers; all new test parts are pinned in mutation support files.
Fast337, focused cases and final verify337 pass after correcting formatting and
inventory failures. `filter337-final-probe` retains 24 viable outcomes: 14
assertion kills, ten survivors, 58.333% raw/adjusted, clean baselines/no waivers.
The earlier probe remains retained; no whole-component score is inferred.

VM336 at `311155a6` completes successfully: 40,166/42,927 (93.568%) overall,
router 17,840/19,492 (91.525%), core 6,849/7,258 (94.365%). Internal-session
coverage increases 45 lines; net project gain is 46 versus VM329, including
small positive/negative changes elsewhere. Packaging unchanged; 58 library and
12 packaging sources remain unmeasured. Evidence: `vm336-current`; verify335
matches. Whole-project acceptance remains incomplete.

Work335 exercises internal-to-external publication over real JSON/MessagePack
WebSockets, asserting nested binary payloads, metadata, identities, consecutive
delivery and unsubscribe completion. Fast335, two focused tests and verify335
pass. Refresh measured VM coverage next; no inferred percentage or mutation
score improvement is claimed for these tests.

Native334 at `5eb434ac`: 156/169 viable assertion kills (92.308% raw/adjusted),
12 errors, one survivor, 18 compile failures; no waivers. Restored baseline
passes; strict audit correctly fails. Three response-write outcomes improve
versus native332. Evidence: `native334-protocol-mutations`; verify333 matches.
Follow up parsing/classification/arithmetic errors without granting crash credit.

Work333 adds accepted-byte assertions to both TLS responses and directly joins
the writer/reader futures, retaining exact-wire, flush and deadline checks.
Fast333, 14 focused response tests and verify333 pass. Production unchanged;
native332 remains older evidence until a fresh full campaign completes.

Native332 refresh at `a6e04bc5`: 187 generated, 169 viable, 153 assertion kills,
15 errors, one survivor, 18 compile failures; 90.533% raw/adjusted, no waivers.
Restored baseline passes; strict evidence audit fails as intended. Three header
mutants improve over native326; remaining HTTP writes, parsing, classification
and arithmetic error outcomes require follow-up without crash/timeout credit.
Evidence: `native332-protocol-mutations`; verify331 matches this snapshot.

Work331 verifies refresh expiry with a still-live access token, capacity recovery,
old-credential rejection and successful replacement access. Fast331, focused
regression and verify331 pass. Targeted `expiry331-probe` has four viable mutants,
two assertion kills and two survivors (50% raw/adjusted); no whole-component
score or runtime coverage increase is inferred. The acceptance gates remain open.

Work330 adds 18 synthetic HTTP auth success/refresh metadata cases covering
provider selection, details, verified identity, token rotation/expiry and disabled
refresh. Fast330 and verify330 pass. Final `provider330-expiry-probe` retains 13
selected/11 viable outcomes: five assertion kills, two timeouts, four survivors,
two compile failures, clean baselines, 45.455% raw/adjusted assertion score. The
disabled controls expose uncredited optional-field null-dereference timeouts;
earlier `provider330-probe` is retained but not substituted for final evidence.
Cleanup-guard survivors remain in the probe scope. No whole-binding score claimed.

VM329 refresh at `e126cc2d` completed with collector exit 0: 40,120/42,927
(93.461%) overall and 17,795/19,492 (91.294%) router; 25 additional measured
covered lines versus VM323, 22 in native runtime. Other packages/packaging
unchanged. Evidence: `vm329-current`; full verify328 covers the same snapshot.
Binding 324, native runtime 227 and MCP 212 remain largest router gaps; 58
unmeasured library files and 12 packaging entries remain in scope.

Work328 covers native hook artifact selection/recovery, timestamp precedence,
search depth and link exclusion with isolated filesystem fixtures. Windows link
creation is explicitly unverified. Fast328, focused tests and verify328 pass.
Final `loader328-boundary-probe`: 20 selected, 18 viable, 17 assertion kills,
one unwaived root-stop survivor, two compile failures; clean baselines, no waivers,
94.444% raw/adjusted targeted score, gate fails. Preserve earlier narrow/expanded
probe outcomes; no whole-component or updated line percentage is claimed.

Work327 checks complete HTTP/1 headers before body reads in the TLS oracle and
adds an open-producer short-header regression requiring the exact assertion.
Fast327, 14 focused response tests and full verify327 pass. No production changes,
timeout credit, relaxed deadline or mutation-classification changes. Native326
is retained as older evidence; no new mutation percentage is inferred.

Native326 full protocol refresh at `41ecf894` completed: 187 generated, 169 viable,
150 assertion kills, 18 errors, one survivor, 18 compile failures; 88.757%
raw/adjusted score, no waivers. Complete manifest and restored baseline exit 0;
audit correctly fails evidence cleanliness/95% gate. Evidence is retained in
`native326-protocol-mutations`; verify325 covers the same snapshot. Follow up
remaining HTTP write/read/classification error outcomes without granting crash
credit or weakening tests. The reason-phrase 200 arm survivor remains visible.

Work325 strengthens the valid WebSocket rejection success oracle. The initial
three-mutant probe has two assertion kills and one uncredited test error; the
asserted probe has three assertion kills, clean baselines, no waivers and 100%
raw/adjusted targeted assertion score. Both inventories/outcomes are retained in
`rejection325-probe` and `rejection325-asserted-probe`. Resumed full verify325
passes; this does not establish a whole-runtime mutation score.

Work324 tests native WebSocket rejection over real sockets, exact default/UTF-8
body bytes, invalid-status retry, consumed-handle rejection and subsequent
listener upgrade recovery. Fast324, focused regression and full verify324 pass.
No production change or new coverage/mutation percentage is inferred.

VM323 refresh at `43cd2b52` completed successfully: 40,095/42,927 library lines
(93.403%), router 17,770/19,492 (91.166%), other packages/packaging unchanged.
Evidence is `vm323-current` under the shared evidence directory; verify322 is
the full verification for the same code/test snapshot. Binding 324, native
runtime 249 and MCP 213 remain the largest measured router gaps. Keep the 58
library and 12 packaging unmeasured entries in scope. No cross-runtime credit.

Work322 extends static prompt coverage with seven invalid config cases, a valid
completion config, live matching/nonmatching completions and text-only result
description precedence. Fast322, focused tests and full verify322 pass.
`static322-probe` keeps lines 7258-7374 and the static-content test filter, adding
router_json_test.dart to the native integration test input: 25 selected, 21
viable, 20 assertion-only kills, one survivor, four compile errors, clean
baselines. Raw/adjusted targeted score 95.238%. Local-list growability survivor
is not waived. No whole-component score or line-coverage uplift is inferred.

Work321 covers configured static resource/prompt HTTP wire values and alias
precedence, including decoded binary bytes and argument/role/substitution output.
Fast321, focused integration and full verify321 pass. Prompt probe uses
router_mcp.dart lines 7258-7374 with native integration testName
`MCP configured static content`, isolateTestFiles false and native library set.
Final `static321-asserted-probe`: 25 selected, 21 viable, 16 assertion kills,
five survivors, four compile errors, clean baselines, 76.190% (gate fails).
Original probe is retained with test-error outcomes uncredited. Investigate
remaining validation/description survivors; do not infer whole-MCP coverage.

Work320 covers direct JSON meta registration/subscription lifecycle through a
live native router, across four isolated exact/prefix/wildcard patterns. Tests
assert policy lookup, metadata, successful and rejected matches, missing URI
validation and removal. Fast320, four focused tests and full verify320 pass.
`pattern320-probe` uses router_mcp.dart lines 7655-7700, native integration tests
with testName `MCP direct meta pattern`, isolateTestFiles false and native library
set: 30 selected/viable, 30 assertion-only kills, clean baselines. Full generated
inventory is 2,308; targeted 100% must not replace the missing whole-MCP score.

Work319 strengthens TLS wire assertions: check status line before waiting for
the fixed expected remainder. Open-producer regression requires the precise
status assertion, not timeout/EOF. Fast319, all 13 response tests and full
verify319 pass. Existing TLS deadlines and mutation classification are retained.
No native mutation remeasurement of this test edit yet.

Native318 full core-protocol campaign at `73a42462` completed with 187 generated,
169 viable, 149 assertion kills, 19 errors, one survivor and 18 compile errors:
raw/adjusted 88.166%, no waivers. Manifest complete, restored baseline exit 0,
collector exit 1/evidenceClean false. Evidence directory
`out/regression-coverage-2026-09-15/native318-protocol-mutations`; full verify317
matches its snapshot. Keep the remaining errors visible; this is protocol-only.

Work317 tests absent/empty auth selectors and positive identity preservation.
Missing method and explicit empty values fail with distinct structured client
errors before factory creation; omitted identity can be resolved by the provider.
Requested identity reaches the provider, but only verified identity enters the
grant. Fast317 and full verify317 pass. Reproduce final probe from router-binding-vm
with mutationLineRanges 4137-4140, testName `absent selector`, isolateTestFiles
false and native library set: `selectors317-complete-probe` has four assertion
kills, clean baselines. Earlier 3/4 evidence remains at `selectors317-probe`.
This is targeted evidence, not a new full binding score.

VM316 refreshes VM line coverage at `c32debab`: router 17,738/19,492 (91.001%),
other package and packaging scores unchanged. Collector exit 0; full verify315
covers the same code/test snapshot. Evidence `vm316-current` under the shared
coverage evidence directory; 58 library and 12 packaging entries still
unmeasured. Chain315 strict audit exits 1 with latest CI queued. Work315 pushed
to both remotes with PR #93 comment. No broad mutation uplift is inferred.

Work315 exercises the external JWT provider's route auth-method allowlist with
rejecting ticket and accepting JWT profiles, exact response/dispatch assertions
and exactly-once handshake ownership. Fast315, focused tests and full verify315
pass. Reproduce `method315-probe` from router-binding-vm with mutationLineRanges
5648-5651, testName `external JWT provider obeys`, isolateTestFiles false and the
native library set: eight selected, four assertion-only kills, four compile
errors, original/restored baselines exit 0. Full inventory and thresholds remain
unchanged; Binding312 remains the prior full result. No production change.

Work314 covers numeric proxy-option minimum equality, precedence, malformed
fallback, invalid-value admission and exact/oversize/recovered upstream bodies.
Fast314, focused test and full verify314 pass. `int314-probe` selects lines
136-160 with `testName: reverse proxy numeric aliases` from router-binding-vm
(isolateTestFiles false): four assertion kills, nine compile errors, clean
baselines. No whole-binding score uplift is claimed; production is unchanged.

Work313 addresses the boolean-parser survivor cluster with real reverse-proxy
path/body/count assertions for 20 alias/value cases. Fast313, focused test and
full verify313 pass. `bool313-probe` selects lines 105-134 of the unchanged
binding source with `testName: reverse proxy boolean aliases`: 20 assertion-only
kills, four compile errors, both baselines pass. Reproduce from router-binding-vm
config with this line range/name and isolateTestFiles false, native library set.
The full inventory is retained; this parser-only probe is not a replacement
component score. Binding312 remains prior-snapshot evidence.

Binding312 full campaign at `54f716a6` completed: 2,429 selected/generated,
1,822 viable, 657 survivors, 416 timeouts, 607 compile errors. Of 749 conventional
kills, 640 assertion-only plus 85 mixed are assertion-backed; 23 test-error-only
and one unknown are not credited. Raw/adjusted assertion score 39.791%, no waiver,
95% gate fails. Baseline/restored exits 0; native artifact unchanged; source/test
hashes verified. Full evidence is `binding312-mutations/mutation-report.json`
under `out/regression-coverage-2026-09-15`. This replaces reliance on narrow
probes for planning binding work. Security-critical survivors and timeout causes
need investigation; full verify310 passed for these unchanged inputs.

Work310: ownership tests await pre-guard result delivery, not the diagnostic
whose presence they assert. Fast310, focused tests and full verify310 pass.
Guard-only probe `owner310-guard` yields three assertion kills, no survivors;
original/restored tests pass. Not a binding/component-wide score. Reproduce by
copying `router-binding-vm` config into `router-http-owner-probe-vm`, setting
`testName` to `response cannot take ownership`, `mutationLineRanges` to
`[[2596,2596]]` for this source snapshot and `isolateTestFiles` false, then running
`tool/run_dart_mutations.py` with that config and `CONNECTANUM_NATIVE_LIB` set.
Report retains source/test hashes; re-resolve the guard line after source edits.
The erroneous first selection (`owner310-probe`) retains three compile errors
without credit. Broad target inventory is unchanged.

Work309: reproduced and fixed cross-request HTTP RPC response ownership. Reject
payload request IDs differing from the callback's owning request before lookup
or response dispatch. Final/progressive concurrent regressions assert no target
release/send, legitimate recovery and exact cleanup. Red-before-fix evidence:
`/tmp/connectanum-owner309-red.log`; Fast309, 34 focused ownership tests and
full verify309 passed. VM308 and Native306 are older snapshots; no score gain
is claimed for this production fix without remeasurement.

VM308 at `45a78de2`: collection exit 0, 40,058/42,923 measured library lines
(93.325%), router 17,733/19,488 (90.994%). Packaging unchanged at 765/787;
58 library and 12 packaging entries remain unmeasured. Evidence:
`out/regression-coverage-2026-09-15/vm308-current`, log
`/tmp/connectanum-coverage308.log`; full verify307 passed for these inputs.
Next largest measured gaps: binding 328, native runtime 249, router MCP 239.

Work307: exact header-only rejection assertions replace an unwrap-before-check
in the open-body framing test and extend its transfer-coding/version matrix.
Fast307, 29 framing tests and full verify307 pass; logs are
`/tmp/connectanum-{fast,framing,verify}307.log`. Deadline and production behavior
unchanged. Native306 is prior-snapshot evidence, not a score for this increment.

Native306 completed at `8471d8a4`: 147/169 assertion kills (86.982% raw/adjusted),
21 errors, one survivor and 18 compile errors from 187 generated candidates.
No waivers; complete manifest and restored baseline exit 0. Strict evidence is
still unclean. Evidence: `out/regression-coverage-2026-09-15/native306-protocol-mutations`.
The three targeted handshake errors are now assertion kills; remaining native
errors and broader component/runtime targets still require work.

Work305: preserve exact incomplete-prefix Protocol error and idle-peer Timeout
expectations using explicit assertion diagnostics, based on Native299 handshake
error logs. Fast305, 53 protocol tests and full verify305 pass; logs are
`/tmp/connectanum-{fast,native,verify}305.log`. Production crashes/timeouts are
still errors. Fresh complete native protocol measurement is the next evidence
step; the existing score must not be attributed to these assertions.

Work304: buffered HTTP send failures now have UnsupportedError/StateError
regressions for diagnostic identity, no false success, exactly-once cleanup and
subsequent request recovery. Fast304, two focused tests and full verify304 pass;
logs are `/tmp/connectanum-{fast,http,verify}304.log`. Existing VM302/mutation
scores predate this test increment; whole-scope gates remain unmet.

- [x] Establish reproducible per-file/package reports, explicit missing-source
  inventory, and regression floors. Keep the 98% target distinct from floors.
- [ ] Measure Rust with LLVM coverage and run cargo-mutants on native protocol,
  serializer, ownership, resource and transport paths.
- [x] Add Dart AST mutation generation and isolated execution with verified clean
  baselines, reproducible inventory, bounded children and machine-readable results.
  Compile errors, crashes and timeouts must not count as assertion kills.
- [ ] Close authorization/authentication/lifecycle gaps using independent expected
  outcomes, adversarial inputs, concurrency and cleanup assertions.
- [ ] Close protocol/serializer, session, RPC/pubsub/meta, MCP/HTTP, native FFI,
  configuration, packaging and benchmark-tool gaps.
- [ ] Add browser coverage and retain VM/browser results separately and merged.
- [ ] Measure and close standalone application regression/mutation gaps.
- [ ] Enforce measured floors in CI and publish mutation inventories/results.
- [ ] Reach the targets across the complete scope, with justified equivalent
  mutations individually recorded; no blanket exclusions or sample-wide claims.
- [ ] Run `bin/verify`, review the patch and inspect hosted evidence after push.

## Tooling Decisions

Use the Dart analyzer AST, already in the test dependency graph, for mutations.
The evaluated dart_mutant revision
`2ceb58eb1ba9e17598ffe042a07c8caa3ac7ba9e` counts all nonzero test exits as kills
and modifies shared source during parallel runs. Those behaviors cannot establish
the requested test quality. Use isolated workspace copies and classify Dart's
machine test events instead. See the upstream
[runner](https://github.com/Nimblesite/dart_mutant/blob/2ceb58eb1ba9e17598ffe042a07c8caa3ac7ba9e/src/runner/mod.rs).
Use [cargo-mutants](https://mutants.rs/) for Rust and retain its unviable, missed,
caught and timed-out outcomes separately.

## Verification Notes

### Work302 VM Refresh And Work303 Bootstrap Regressions

- VM302 at `44634f0b` completed successfully: libraries 40,029/42,923 (93.258%),
  router 17,704/19,488 (90.846%), packaging 765/787 (97.205%). Other package
  percentages unchanged from VM294. Retain 58 unmeasured library and 12
  packaging entries. Evidence `out/regression-coverage-2026-09-15/vm302-current`,
  log `/tmp/connectanum-coverage302.log`; verify301 passed for that snapshot.
- Work303 targets binding bootstrap failure branches: missing metrics service
  and missing internal metrics realm. Public readiness calls must repeatedly
  fail with the same error and original stack; diagnostics must occur once.
- Fast303, all seven metrics-service tests and full verify303 passed. Logs:
  `/tmp/connectanum-fast303.log`, `/tmp/connectanum-metrics303.log`,
  `/tmp/connectanum-verify303.log`. Local review found no concrete bug.
  Existing helper defaults preserved; no production change or new score claim.

### Work301 Native Forwarding Ownership And Failure Recovery

- Real RawSocket frames exercise PUBLISH/EVENT, CALL/INVOCATION, CALL/RESULT,
  YIELD/RESULT and invocation ERROR forwarding. Exact decoded wire values include
  request/subscription/publication IDs, identity, progress, arguments and kwargs.
- Retain each source handle, release original ownership, forward twice, release
  retained ownership and assert subsequent forwarding/retain rejection. Invalid
  nonpositive handles fail with invalidArgument; a final frame proves continued
  delivery and detects unexpected queued responses.
- Fast301, all 31 native-runtime tests and full verify301 pass. Logs:
  `/tmp/connectanum-fast301.log`, `/tmp/connectanum-runtime301.log`,
  `/tmp/connectanum-verify301.log`. Local review checked against polling/error
  contract and cleanup. Production unchanged; coverage refresh is still required.

### Work300 Unnumbered Rust Parser Diagnostic Classification

- Native299's `<` after cast mutant produced a rustc parser error without an
  E-number and was incorrectly classified as an error rather than compileError.
  Added a failing regression, then narrowly recognized the observed diagnostic
  only in build-only Failure(101) with a location in the mutated source span.
- Negative fixtures retain unknown source/line, missing location, warning,
  infrastructure/crash, missing mutant, test-phase and timeout fail-closed rules.
  No error is converted into an assertion kill.
- All 33 audit tests, Fast300 and full verify300 pass. Logs:
  `/tmp/connectanum-classifier300-red.log`, `/tmp/connectanum-classifier300.log`,
  `/tmp/connectanum-fast300.log`, `/tmp/connectanum-verify300.log`.
- Re-audit uses the unchanged Native299 source/test snapshot and preserved raw
  logs. Separate `native299-protocol-mutations/audited-results-work300.json`:
  144 kills / 169 viable = 85.207% raw/adjusted; 1 survivor, 24 errors,
  18 compile errors. Original report remains intact. This changes classification,
  not test effectiveness, and clean evidence / 95% completion remain unmet.

### Work299 Complete Native Protocol Remeasurement

- Full inventory at `49ac8824`: 187 generated, 170 viable, 144 assertion kills,
  1 survivor, 25 errors and 17 compile errors. Strict raw/adjusted 84.706%; no
  equivalent waivers. The 95% target and clean-evidence requirement remain unmet.
- Complete manifest, per-mutant outcomes/hashes and passing restored baseline:
  `out/regression-coverage-2026-09-15/native299-protocol-mutations`.
  Full verify298 passed for these inputs; runner exit 1 reflects unclean evidence.
- Default-body-limit and buffered equality survivors from Native296 are killed.
  The sole survivor removes the explicit 200 arm in `http_reason_phrase`; its
  fallback also returns `OK`. Keep visible until an individually hash-pinned
  equivalence justification is recorded. Production errors are not assertion kills.

### Work298 Default And Handshake HTTP Body Limits

- Exercise default streaming admission at literal lengths 4194303/4194304/4194305
  without deriving expected limits from the production constant. Assert request
  identity, empty prefix, remaining length and precise oversized-body rejection.
- TCP handshake cases cover configured limits zero/eight, equality, below and
  above; assert exact accepted body bytes and HTTP 413/version/detail on rejection.
  These target the default-limit and buffered equality survivors from Native296.
- Fast298, five focused HTTP tests, formatting and full verify298 passed; logs
  `/tmp/connectanum-fast298.log`, `/tmp/connectanum-limits298.log`,
  `/tmp/connectanum-verify298.log`. Local review was checked against bounded
  integer inputs and Rust RAII. No production changes or new score claimed.

### Work297 Valid Framing Assertion Diagnostics

- Assert `Ok(Some(_))` before extracting both requests in the valid
  Content-Length pipeline regression, keeping all target and body assertions.
  Mutation logs previously showed unchecked extraction obscuring test intent.
- Fast297, 29 focused framing tests, Rust formatting and full verify297 pass;
  logs `/tmp/connectanum-fast297.log`, `/tmp/connectanum-framing297.log` and
  `/tmp/connectanum-verify297.log`. No production or scoring-rule changes.
- Verified local debug/review advice against deliberately mutated inputs and
  assertion-before-extraction ordering. No newer mutation score is claimed.

### Work296 Complete Native Protocol Remeasurement

- Complete 187-mutant inventory at `9c4ca5d7`: 170 viable, 131 assertion kills,
  4 survivors, 35 errors, 17 compile errors. Raw/adjusted 77.059%, no equivalent
  waivers. Evidence remains unclean and below the 95% target.
- Complete manifest, individual logs/hashes and passing restored baseline in
  `out/regression-coverage-2026-09-15/native296-protocol-mutations`.
  Full verify295 passed for the unchanged inputs. Runner exit 1 reflects
  unclean evidence, not an interrupted campaign.
- Inspect remaining test-side unchecked extraction separately from genuine
  production panics and timeouts; neither is counted as an assertion kill.
  Content-Length validation mutation logs identify unchecked extraction in
  `valid_lengths_preserve_body_and_next_request` as a next regression target.

### Work295 Native HTTP Response Body Recovery

- Added exact-byte real-socket tests for binary, UTF-8, Latin-1, unknown encoding
  fallback, JSON/null, file and empty response bodies, with Content-Length and
  success-header assertions.
- Before each successful response, reject unsupported JSON objects, missing
  files and ASCII-unencodable text on the same handshake. Assert exception types
  and that failed-attempt headers do not appear in the successful wire response.
- Fast295, all 30 native-runtime tests and full verify295 passed; logs are
  `/tmp/connectanum-fast295.log`, `/tmp/connectanum-runtime295.log` and
  `/tmp/connectanum-verify295.log`. Production behavior and scoring unchanged.
- Local test/review advice was verified against implementation and test teardown;
  handshake retention is intentional and successful retry proves its usability.
  VM294 and existing mutation evidence remain prior-snapshot measurements.

### Work294 Current VM Coverage Measurement

- Ran `CONNECTANUM_COVERAGE_DIR=out/regression-coverage-2026-09-15/vm294-current
  bin/test-coverage` at `d7a2fd1e`; exit 0, log
  `/tmp/connectanum-coverage294.log`. Full verify293 passed for this snapshot.
- Measured libraries: 40,012/42,923 (93.218%); auth 100%, bench 99.359%,
  client 94.345%, core 94.351%, MCP 96.158%, router 90.758%.
- Separate packaging denominator: 765/787 (97.205%). The report retains
  58 unmeasured source entries; not all are executable or VM-applicable,
  and none are silently credited. Browser/WASM/native scopes remain separate.
- Largest measured gaps are router binding (359), router native runtime (264),
  and router MCP (239). Use this current report rather than VM255 to select
  subsequent production-line regressions. The overall 98% goal remains unmet.

### Work293 Native Error-Path Assertions

- Framing macro now explicitly asserts a Protocol rejection before extracting
  it; buffered flush failure directly asserts BrokenPipe instead of panicking
  on unexpected success. Existing detailed status expectations are retained.
- Native292 logs distinguish these assertion opportunities from real mutated
  production panics and TLS timeouts. Those remain errors; no scoring changes,
  increased deadlines, or blanket waivers were introduced.
- All 276 native core tests, formatting, Fast293 and full verify293 pass:
  `/tmp/connectanum-native293-tests.log`, `/tmp/connectanum-fast293.log`,
  `/tmp/connectanum-verify293.log`. Local review found no substantive defect.
- Native292's 76.471% predates this test-only change; no new score claimed.

### Work292 Complete HTTP Boundary Remeasurement

- Complete native protocol campaign at `b61fb3e4`: 187 generated, 170 viable,
  130 assertion kills, 4 survivors, 36 errors and 17 compile errors.
- Strict raw/adjusted score is 76.471%, up from 69.412%. No equivalent
  waivers; evidenceClean remains false. Errors are not assertion kills and
  the 95% objective remains unmet.
- Complete manifest and audited outcomes with baseline/restored hashes:
  `out/regression-coverage-2026-09-15/native292-protocol-mutations`.
  Full verify291 passed for these unchanged source/test inputs.

### Work291 HTTP Size Boundary Oracles

- Deterministic slice-backed readers cover headers below/at/above 64 KiB,
  both delimiter-present and incomplete-at-EOF, using split and single reads.
  Body limits cover 7/8/9 bytes around an 8-byte setting and preserve exact
  bytes plus the following pipelined request.
- Three focused HTTP tests, formatting, Fast291 and full verify291 pass; logs
  `/tmp/connectanum-native291-tests.log`, `/tmp/connectanum-fast291.log`, and
  `/tmp/connectanum-verify291.log`. Corrected the test-only absent-body phase
  expectation to empty Buffered after inspecting the existing return path.
- Local companion concerns checked against source. No production/scoring
  changes. Native289's earlier score must not be attributed to this snapshot.

### Work290 Native Rejection Wire Oracles

- Added exact independent 404 and 405 wire assertions, covering empty and
  multiple allowed methods and EOF. A no-op responder closes with empty bytes
  and fails a direct equality assertion; timeout/read failures remain errors.
- Focused test, Rust formatting, Fast290 and full verify290 pass. Evidence:
  `/tmp/connectanum-native290-tests.log`, `/tmp/connectanum-fast290.log`,
  `/tmp/connectanum-verify290.log`. Local companion advice was checked against
  actual fixture ownership and assertion diagnostics.
- No production or scoring changes. Native289's 69.412% is evidence for the
  prior snapshot; remeasurement is needed to attribute a score to this test.

### Work289 Complete Native Protocol Remeasurement

- Complete run manifest and strict audit: 187 generated, 170 viable, 118
  assertion kills, 16 survivors, 36 errors and 17 compile errors. No equivalent
  waivers; raw/adjusted score 69.412%, evidenceClean false. Errors are not kills.
- Evidence: `out/regression-coverage-2026-09-15/native289-protocol-mutations`.
  Both baseline log hashes and the complete individual outcomes are retained.
- This is the valid replacement for the incomplete disk-exhausted native284
  campaign. Source/test inputs were unchanged after verify287. Overall native
  coverage and the 95% mutation objective remain unfulfilled.

### Work288 Complete Registration Regression Remeasurement

- Complete state inventory at `ffa9ec2a`: 363 generated, 236 viable, 162
  assertion-backed kills (116 assertion-only, 46 mixed), 15 test-error-only
  failures, 42 survivors, 17 timeouts and 127 compile errors.
- Strict raw/adjusted score 68.644%; no equivalent waivers; both baselines
  pass. The 95% gate still fails. Evidence is retained in
  `out/regression-coverage-2026-09-15/state288-mutations/mutation-report.json`.
- Full verify287 already passed for this source/test snapshot. Native289 is
  running after safe debug-build cleanup restored about 49 GiB headroom;
  native284 remains incomplete and is not reused as a score.

### Work287 Shared Registration Meta Lifecycle

- Added an exact lifecycle oracle to the existing state suite: first callee
  emits created/registered, second only registered, removal keeps the remaining
  callee routable, final removal emits unregistered/deleted, and re-registration
  receives a new entry ID. Assert stable metadata and owner-specific details.
- All 105 state tests and targeted analysis pass. Fast287 and full verify287
  pass; logs are `/tmp/connectanum-fast287.log` and
  `/tmp/connectanum-verify287.log`. Local test/review advice was checked against
  source semantics and the test's exact event assertions and teardown.
- Complete mutation remeasurement is still required; do not attribute the
  earlier state286 score to this test snapshot.

### Native284 Disk Capacity Failure

- Follow-up: full `bin/verify` passed with exit 0 at
  `/tmp/connectanum-verify285.log`. After Rust processes exited, removed only
  the disposable native debug incremental cache, leaving approximately 15 GiB
  available. No source or campaign evidence was removed.
- The campaign ended with ENOSPC while writing `campaign.log`; its manifest
  remains incomplete and cargo-mutants retained 159 outcomes without an end
  timestamp. Do not calculate or publish a score from this partial inventory.
- Native processes have exited. Full verify285 started afterward; its result
  is still pending. Resolve disk capacity before rerunning native mutations.
- Retain the partial directory and `/tmp/connectanum-native284-mutations.log`
  as failure evidence. Earlier notes that native284 is active are historical.

### Work286 Complete State Remeasurement

- Complete inventory: 363 candidates, 236 viable, 160 assertion-backed kills
  (114 assertion-only and 46 mixed), 14 test-error-only failures, 45 survivors,
  17 timeouts and 127 compile errors. No equivalent waivers.
- Raw/adjusted strict assertion score: 67.797%, up from 66.525%. The 95% gate
  fails; runner exit 1 is the unmet threshold, not a baseline failure.
- Initial and restored baselines pass. Evidence:
  `out/regression-coverage-2026-09-15/state286-mutations/mutation-report.json`.
- Reproduce with `CONNECTANUM_SKIP_NATIVE_TESTS=1 python3
  tool/run_dart_mutations.py --target router-state-store-vm --output <fresh-dir>`.
- Work285's deadline-refresh assertions account for three additional kills;
  final full verification remains queued behind the live native284 campaign.

### Work285 Router-Owned Deadline Refresh

- Assert actual timeout refresh, not only touch's boolean return: subscribe
  before dispatch, await an earlier control timeout, touch the target, await a
  second control beyond the original deadline, assert target retention, then
  observe eventual target expiration and cleanup. No arbitrary sleeps.
- All 104 state tests pass (`/tmp/connectanum-state285-tests.log`), five focused
  repeats pass and analysis is clean. Local review found no concrete defect;
  scheduler latency remains a risk in this real-timer regression.
- Fast279 preceded this test-only sequence and verify283 passed before this new
  case. Full verification is queued after active native284; no updated score.

### Work283 Interrupted Campaign Recovery

- Replacement state283 completed: 363 generated / 236 viable, 111 assertion-only
  and 46 mixed assertion-backed kills, 14 test-error-only outcomes, 48 survivors,
  17 timeouts, 127 compile errors. Raw/adjusted assertion score 66.525%, both
  baselines pass, no equivalent waivers. The 95% gate remains unmet. Full
  `bin/verify` of the matching test snapshot passed with exit 0 at
  `/tmp/connectanum-verify283.log`; all 103 state tests and targeted analysis
  pass. Local review's speculative FIFO concerns were checked against the
  same command port and awaited metrics barrier. No timeout is counted as a kill.

- State282 lost its runner at 43/363 after interruption. Preserve incomplete
  evidence; no score. Start state283 in a fresh output directory because the
  runner has no resume support. No concurrent Dart campaign remained alive.
- Native280 lost its wrapper while cargo-mutants remained live under PID 76761
  with PPID 1. Do not duplicate or terminate it. Retained recovery script
  `out/regression-coverage-2026-09-15/recover_native280.py` waits for child exit,
  validates complete outcome inventory and original source/tool hashes, reruns
  the original restored-baseline command and validates exact test inventory.
  It writes a separate recovered audit, preserving the incomplete original
  manifest and unknown wrapper exit status. No result is claimed yet.
- Recovery failed closed: the orphan exited without a completed cargo-mutants
  record, so the strict audit refused it. Native280 remains incomplete with no
  score. After confirming no native process remained, full verification started
  at `/tmp/connectanum-verify283.log`; verify281 never started. A fresh complete
  native campaign is needed after verification.

### Work282 Capacity Assertion Ordering

- State281 completed: 363 generated / 236 viable, 106 assertion-only and
  46 mixed assertion-backed kills, 14 test-error-only outcomes, 48 survivors,
  22 timeouts, 127 compile errors. Raw/adjusted score 64.407%; both baselines
  pass, no waivers. The 95% gate remains unmet.
- Wrongly admitted debounces wait instead of returning rejection. Assert the
  rejection counter and active bound after a same-port metrics barrier before
  awaiting the already error-handled result. Preserve error-message assertions
  and genuine timeout classification; no runner change.
- All 103 state tests and targeted analysis pass. Full remeasurement runs at
  `out/regression-coverage-2026-09-15/state282-mutations`. Full verification
  remains queued behind native280; no new score is claimed.

### Work281 Retry Capacity Boundaries

- Six cases exercise capacities 1/2/3 in throttle and pending-debounce modes.
  Assert exact admission count, capacity error reason/counter, independent
  registration admission and caller-close slot recovery. Awaited metrics are
  command-order barriers; no debounce timer sleeps. Global capacity is not
  claimed by these cases.
- Fast279 preceded the batch; all 103 state tests pass at
  `/tmp/connectanum-state281-tests.log`, with clean targeted analysis. Complete
  remeasurement runs at `out/regression-coverage-2026-09-15/state281-mutations`.
  Native280 is active with unchanged inputs; full verification is queued after
  it. No updated mutation score is claimed.

### Work277 Native Audit And Work279 Diagnostics

- Native277 completed: 187 generated / 170 viable, 102 assertion kills,
  16 survivors, 52 errors, 17 compile errors. Raw/adjusted score 60.000%,
  no equivalent waivers, evidenceClean false. Full scope is unchanged.
- Work279 replaces custom-message boolean assertions with equality assertions
  of the identical predicates, preserving contextual messages and standard
  Rust assertion diagnostics. Add an explicit WebSocket variant assertion
  before destructuring. No production or classifier modifications.
- Fast279 and all 48 native protocol tests pass
  (`/tmp/connectanum-native279-tests.log`); full `bin/verify` passed with exit 0
  at `/tmp/connectanum-verify279.log`. Local review found no concrete semantic
  regression. No score gain is inferred from these tests.

### Work277 State Audit

- Complete full-scope state audit from `8579446e` at
  `out/regression-coverage-2026-09-15/state277-mutations`: 363 generated / 236
  viable, 109 assertion-only plus 45 mixed assertion-backed kills, 15
  test-error-only outcomes, 50 survivors, 17 timeouts and 127 compile errors.
  Both baselines pass; no equivalent waivers. Raw/adjusted assertion score
  improves from 63.559% to 65.254%, still below the unchanged 95% gate.
- Native277 ran against the same commit; its completed audit is recorded above.
  Retained triage `native-error-triage278.md`
  identifies custom panic and custom-message assert diagnostics to improve
  in a subsequent test batch without weakening mutation classification.

### Work276 Callee Close And Invocation Touch

- Add callee-close isolation assertions for records and active retry leases,
  preserving another callee's invocation. Add live no-timeout/forwarded touch
  success and post-completion/removal failure assertions using command replies
  as ordering barriers, not timer sleeps.
- Fast276, all 97 state tests (`/tmp/connectanum-state276-tests.log`), targeted
  analysis and diff checks pass. Full `bin/verify` passed with exit 0 at
  `/tmp/connectanum-verify276.log`. Local review's ordering concern was checked
  against same-port FIFO and awaited responses; no extra sleep is needed.
  No production changes or new mutation score.

### Work275 Native Header And Error Classification Assertions

- Add positive/negative header predicate cases for missing, incorrect, partial,
  empty and mixed-case values and comma-delimited complete tokens. Expand HTTP
  error classification assertions to all eight recognized 400 details and
  near-miss strings. No production behavior or scoring changes.
- `bin/test-fast` passes (`/tmp/connectanum-fast275.log`); 12 focused native
  protocol tests pass (`/tmp/connectanum-native275-tests.log`). Formatting uses
  workspace `cargo fmt --all`; the initial invocation without `--all` reported
  no targets and was corrected. Full `bin/verify` passed with exit 0 at
  `/tmp/connectanum-verify275.log`. Local review's substring-matching assumption
  was rejected after checking the exact-match implementation; empty headers
  are already tested. No updated mutation score is claimed.

### Work271/272/274 Full Verification

- Full `bin/verify` passed with exit 0 at `/tmp/connectanum-verify271.log`,
  including browser WASM suites. All 94 focused state tests and targeted
  analysis pass; Fast269 passed before the accumulated regression batch.
- This supersedes running/queued verification notes below. Passing WASM tests
  are not measured WASM coverage. State274 and native270 mutation gates remain
  below target; the overall milestone is incomplete.

### Work270 Completed Native Audit

- Complete protocol inventory from `21a3d20a` finished at
  `out/regression-coverage-2026-09-15/native270-protocol-mutations`:
  187 generated / 170 viable, 97 assertion kills, 21 survivors, 52 errors,
  17 compile errors, no equivalent waivers. Raw/adjusted score is 57.059%,
  versus 56.471% previously; evidenceClean remains false.
- The native runtime is released. Full verification of the accumulated Dart
  changes is running at `/tmp/connectanum-verify271.log`. Earlier notes saying
  queued refer to the campaign phase; do not start duplicate verification.

### Work274 Recipient Decoder Boundaries

- Six additional routing cases cover numeric-string IDs, duplicates, mixed
  invalid/null/double ID elements and null/empty identity elements. Expected
  recipient sets are independent of private decoder calls. In particular,
  double 2.0 is not parsed as integer 2.
- All 94 state tests pass (`/tmp/connectanum-state274-all.log`), targeted
  analysis and diff checks pass. Local review's speculative alias/precedence
  concerns were checked against the existing singular-key fallback and
  intersecting filters; no new protocol behavior is asserted.
- Full 363-candidate remeasurement completed at
  `out/regression-coverage-2026-09-15/state274-mutations`: 236 viable candidates,
  107 assertion-only / 43 mixed assertion-backed kills, 17 test-error-only
  outcomes, 52 survivors, 17 timeouts and 127 compile errors. Both baselines
  pass and no equivalents are waived. Strict raw/adjusted score remains
  63.559%; exit 1 correctly reports the failed 95% gate. The additional failure
  is a test error and does not improve the assertion score.
  Native270 is unchanged and still
  owns native-runtime verification; full verification is queued after it.

### Work272 Subscription Lifecycle And Routing

- Add 25 direct state cases for shared subscription metadata, ownership-safe
  unsubscribe, invalid-session recovery, resubscription recipient deduplication,
  detached routing details and recipient filter intersections/aliases, including
  absent identities and empty eligibility lists. This tests state behavior, not
  worker authorization or a new wire-protocol claim.
- All 88 state tests pass (`/tmp/connectanum-state272-all.log`) and targeted
  analysis is clean; local review found no concrete defect. Add the new suite
  to the complete store mutation target. The inventory contract fails before
  that config update and passes afterward; an earlier import-error invocation
  was corrected and is not regression evidence.
- Full source scope and strict scoring are unchanged. Complete remeasurement
  at `out/regression-coverage-2026-09-15/state272-mutations` with all four state
  suites yields 363 generated / 236 viable candidates: 107 assertion-only and
  43 mixed assertion-backed kills, 16 test-error-only outcomes, 53 survivors,
  17 timeouts and 127 compile errors. Raw/adjusted assertion score is 63.559%
  (previously 41.102%); no equivalent waivers. Both baselines pass. Exit 1 is
  the expected failed 95% assertion gate, not an incomplete campaign.
  Native270 inputs remain unchanged; full verification remains queued behind
  its exclusive native-runtime use.

### Work271 State Cancellation And Timeout Ownership

- Add nine cases: cancellation with/without acknowledgement retains/releases
  the throttle lease and permits retry after completion; forwarding requires
  exact true in metadata and stored state; a forwarded timeout remains pending
  when a later locally owned timer expires; closing one caller cancels only its
  pending debounce while another caller dispatches successfully.
- Metrics replies provide command-order barriers rather than arbitrary sleeps.
  Listeners are attached before dispatch and all asynchronous waits are bounded;
  a timeout remains a timeout, not an assertion kill. Review prompted removing
  unnecessary completion after killnowait. No production change.
- All 63 state tests pass (`/tmp/connectanum-state271-final.log`), with targeted
  analysis clean. Fast269 passed before this batch. Full verification is queued
  behind native270's exclusive native use; state267 predates these tests and no
  new mutation score is claimed.

### Work270 Protocol Remeasurement In Progress

- Complete native protocol audit from `21a3d20a` is running at
  `out/regression-coverage-2026-09-15/native270-protocol-mutations`. Retain its
  unchanged full source/test snapshot and strict classification; no duplicate
  native runtime user should start until the collector is terminal.

### Work269 Parser Result Assertions

- Native261 logs include expected-valid parser tests aborting through `expect`
  and secondary channel unwraps when a mutant rejects valid input. Return raw
  parser results from tasks and assert result/phase expectations in the test
  body, preserving method, target, body and pipelining checks. Timeout and opaque
  compressed-body tests likewise assert their exact expected outcomes before
  unwrapping; add the streaming request target assertion.
- This changes test assertions only, not production behavior or scoring rules.
  Fast269 and all 47 protocol tests pass (`/tmp/connectanum-native269-all.log`).
  Local debug/review advice was checked against source; no actionable defect.
  Full verification passed with exit 0, including browser WASM suites, at
  `/tmp/connectanum-verify269.log`. Native261 predates
  these tests, so no improved score is claimed until remeasurement completes.

### Work268 Native Handshake Assertions

- Add real TCP matrices for configured HTTP/2 ALPN fallback and 0-3 byte prefix
  EOF classification. Assert exact metadata, retained preface and explicit
  protocol-error message using assertion-backed checks; timeouts are hang guards.
- Fast268 passes. All seven `protocol::protocol_metadata_tests` pass, including
  both new tests (`/tmp/connectanum-native268-tests.log`). An initial incorrect
  filter selected zero tests and was corrected; that run is not test evidence.
- Local review's hypothesized EOF/ALPN mismatches were rejected after confirming
  the implementation explicitly maps UnexpectedEof and matches the exact `h2`
  token. No production behavior changed. Full verification passed with exit 0,
  including browser WASM suites, at `/tmp/connectanum-verify268.log`;
  native261 predates these tests and is not
  attributed to the new snapshot.

### Work262-267 Batch Verification

- Full `bin/verify` exited 0 (`/tmp/connectanum-verify262.log`), including native,
  tooling, Dart, consumer smoke and browser WASM suites. All 54 focused state
  tests pass and targeted analysis is clean. Pre-edit fast260 passed.
- State267 and native261 completed audits are retained below; neither establishes
  whole-component target completion. The last pushed HEAD's package publish dry
  run succeeded; its CI was queued at the last check. Check the new commit's
  hosted chain separately after push.

### Work261 Complete Protocol Remeasurement

- All 187 candidates processed; 170 viable, 96 assertion kills, 23 survivors,
  51 errors, 17 compile errors and no timeouts. Raw/adjusted score 56.471%, up
  from 27.647%, with no equivalent waivers. Restored baseline passes; evidence
  remains unclean because runtime errors are not assertion kills.
- Retained evidence:
  `out/regression-coverage-2026-09-15/native261-protocol-mutations`.
  Inputs match the tested native snapshot. The campaign is terminal; queued
  full verification of the pending batch passed at
  `/tmp/connectanum-verify262.log`. Do not infer whole-native coverage from this
  protocol-only score.

### Work267 Progressive Rejection State Regressions

- Complete remeasurement: unchanged 363 candidates, 105 survivors, 16 timeouts,
  127 compile errors, 115 failing-test outcomes (57 assertion-only, 40 mixed
  including assertions, 18 test-error-only). Raw/adjusted assertion score is
  97/236 (41.102%), up from 73/236 (30.932%), with no waivers. Clean/restored
  baselines pass; the 95% gate remains red. All 11 disclosure-condition/identity
  mutations and the two targeted progressive rejection guards have assertion-only
  kill evidence. This measures the focused state-store scope, not the router.
- Assert exact changed-procedure and closed-input rejection through the state
  API. Check preservation of the original procedure, options, registration,
  callee and open-input state after rejection; verify final-chunk acceptance,
  closed state, completion and a later independent call with no pending leak.
- All 54 state tests pass (`/tmp/connectanum-state267-all.log`), targeted
  analysis is clean and local companion review found no confirmed defect.
  Complete state-store mutation measurement is retained at
  `out/regression-coverage-2026-09-15/state267-mutations`, with unchanged full
  source scope, suites and 95% threshold. Source/test hashes match this batch.
- Native261 retains exclusive native-runtime use; full verification is already
  queued behind it. No native campaign inputs changed. Existing fast260 passed
  before this pending implementation batch; no duplicate native test run starts.

### Work266 Caller Disclosure State Regressions

- Add nine cases for caller/registration disclosure truth values, absent values,
  and string/integer values that must not enable disclosure. Assert all three
  identity fields in dispatch and stored invocation, frozen initiating options
  across progressive chunks, callee/registration pinning and completion cleanup.
- These tests postdate state263: no improved mutation score is claimed. All 53
  state tests and targeted analysis pass (`/tmp/connectanum-state266-final.log`).
  Local companion review found no confirmed defect; its suggested dispatch
  property does not exist and retry deduplication is not enabled in these cases.
  Whole-repository verification remains queued behind native261. Native campaign
  inputs are unchanged. Pre-edit fast260 and the focused pre-edit baseline pass.

### Work263 Complete State Store Audit

- Complete inventory: 363 candidates, 121 survivors, 16 timeouts, 127 compile
  errors; 99 failing-test outcomes comprise 41 assertion-only, 32 mixed with
  assertion evidence and 26 test-error-only outcomes. Assertion-backed raw and
  adjusted scores are 73/236 (30.932%), with no equivalent waivers. Clean and
  restored baselines pass; the 95% gate fails honestly.
- Evidence: `out/regression-coverage-2026-09-15/state263-mutations`. This measures
  the full store source against the focused state suites, not the entire router.
  Existing worker tests cover progressive-call rejection, but are outside this
  focused target; those survivors are not proof that the broader suite lacks
  such tests. Caller-disclosure survivors are prioritized for direct assertions.

### Work263 State Store Mutation Inventory

- Add `router-state-store-vm` for the complete `state/store.dart` candidate
  inventory, running all three pure-Dart state test files. An exact inventory
  contract rejects filtering/config drift and missing or duplicated suites;
  it failed before the target existed and passes afterward.
- All 89 runner tests pass with one skip. Isolated clean/restored baselines
  pass with 363 candidates at
  `out/regression-coverage-2026-09-15/state263-baseline`. Baseline-only evidence
  is not a score. The complete pure-Dart campaign finished at
  `out/regression-coverage-2026-09-15/state263-mutations`, with native builds
  disabled. This target is a state-store scope, not whole-router coverage.
- Native261 retains exclusive native-runtime use. Full verification remains
  queued after it; no new score or whole-milestone completion is claimed.

### Work262 State Rejection And Recovery

- Eleven pure-Dart cases verify exact malformed CALL timeout errors with and
  without retry deduplication, no pending invocation or retry lease after
  rejection, valid zero-timeout recovery using the same hash, and cleanup after
  completion. Registration cases cover unknown sessions, duplicate single
  registrations and conflicting shared invocation policies while preserving
  the original callee and successful subsequent dispatch.
- All 44 state tests pass (`/tmp/connectanum-state262-final.log`); targeted
  analysis is clean. These tests use no native runtime and do not alter the
  active native261 campaign's source/test snapshot. Full verification is
  pending until that campaign finishes. No package-wide score is claimed.
- Focused VM coverage at `out/regression-coverage-2026-09-15/state262-final`
  includes raw data, LCOV and tracked Dart source/test hashes. It exercises 15
  store lines listed as missed in VM255: 537-538, 562-564, 566, 726-732, 1042
  and 1045. This comparison is not a new whole-package coverage percentage.

### Work260 Protocol Campaign Time Budget

- Work259 timing evidence at
  `out/regression-coverage-2026-09-15/native259-timeout-diagnostic/mutants.out`
  replays seven previous timeouts and two controls. All nine complete; the
  seven former timeouts take 31-43s, exceeding the previous 30s limit, while
  the unmutated baseline takes 21s. This selected diagnostic is not a complete
  campaign or an assertion-backed mutation score.
- Allow 90s for protocol test runs so cumulative bounded network failures can
  finish with headroom; retain 30s for other targets and 180s build limits.
  Candidate/test scope and strict auditing are unchanged. The command contract
  regression fails before the change and all 32 collector tests pass afterward.
- Fast checks and full verification passed (`/tmp/connectanum-verify260.log`,
  including browser WASM tests). A fresh complete campaign is still required;
  prior timeout outcomes must not be retroactively credited as kills.

### Work261 HTTP Writer And Query Regressions

- Add bounded loopback assertions for exact owned-response status/header bytes
  and EOF across all current reason phrases, unknown-status fallback and both
  HTTP/1.0 and HTTP/1.1. This pins the existing low-level writer contract; it
  does not establish general HTTP conformance or high-level response policy.
- Add empty path/query, one-character query, multiple separators and encoded
  separator cases. Expected values are independent of implementation helpers.
- Deleting the explicit 200 reason arm appears equivalent to its fallback;
  no waiver is applied. All 270 native core tests pass, including both new
  matrices. Full verification passed, including browser WASM tests, at
  `/tmp/connectanum-verify260.log`. A fresh mutation audit remains required
  before attributing any score improvement to these tests.

### Work258 Protocol Metadata Regressions

- Complete Work257 protocol evidence retains all 187 candidates: 47 assertion
  kills, 73 survivors, 43 errors, seven timeouts, 17 compile errors. Raw/adjusted
  score 27.647% of 170 viable candidates, no waivers, evidence not clean;
  restored baseline passed. Evidence lives at
  `out/regression-coverage-2026-09-15/native257-protocol-mutations`.
- Three new Rust matrices cover HTTP body lengths and WebSocket upgrade/body
  boundaries, HTTP/2 metadata with live socket ownership after split, and
  HTTP/3 ALPN selection/absent settings. Socket operations are bounded; exact
  expected metadata and non-degenerate body lengths detect constant/arithmetic
  mutations. Fast checks, focused Rust tests and full verification pass,
  including browser WASM tests (`/tmp/connectanum-verify258.log`).
- The 27.647% score belongs to the earlier snapshot, not these new tests.

### Work257 Native Protocol Mutation Collection

- Added `core-protocol` to the private-snapshot collector, with complete
  `ct_core/src/protocol.rs` candidate selection and all core library tests.
  Command/CLI regressions reject the absent target before the implementation
  and pass afterward. No sampling, exclusion or assertion-auditor changes.
- All 32 collector tests, final fast checks and full verification pass,
  including browser WASM tests (`/tmp/connectanum-verify257.log`).
- Next measurement: `bin/collect-native-mutations --target core-protocol` with
  a fresh output directory. This expands measured scope beyond the three
  previously supported targets; no protocol mutation result exists yet.

### Work256 Progressive HTTP Stream Ownership

- New open/write fault regressions reproduce a stream leak on chunk-write
  failure before the fix (`/tmp/connectanum-progressive256-red.log`). The write
  catch detached the stream before `_completeHttpRequest` could close it.
- Retain the stream until existing cleanup. Both regressions pass, asserting
  diagnostics, request identity, handshake release, closure and a second request
  through the same registration. All 490 router runtime tests and analysis pass.
- Added the new part file to all relevant mutation support inventories after
  fast checks detected the omission. The inventory regression, final fast
  checks and full verification pass, including browser WASM tests
  (`/tmp/connectanum-verify256.log`). Prior coverage scores predate this change.

### Work255 Command Recovery And Refreshed VM Evidence

- Fresh pre-edit full VM collection completed at
  `out/regression-coverage-2026-09-15/vm255-current`: 93.118% library aggregate,
  90.538% router, 97.205% packaging. Missing runtime scopes remain explicit.
- Six command-port tests assert error replies and recovery, bare/null-reply
  failure isolation, unknown invocation completion/touch no-op replies, and
  snapshot known-version behavior before/after caching. Focused tests and
  analysis pass. Fast255 and full verification passed, including browser WASM
  tests (`/tmp/connectanum-verify255.log`).
- The completed Work254 configuration audit contains 107 assertion kills,
  four survivors, 17 compile errors, zero errors/timeouts: 96.396% raw/adjusted,
  no waivers, clean evidence and passing restored baseline. Collector exit 1
  retains survivor visibility. This is a configuration-only numerical target
  result, not completion of whole-native mutation scope. Post-campaign
  `bin/verify` passed before the Work255 edits.

### Work254 HTTP/3 Async Caller Regression

- Both current-thread and multithreaded Tokio callers reproduce the nested
  `block_on` panic with valid HTTP/3 configuration before the production fix
  (`/tmp/connectanum-http3-254-red.log`). Scoped `Handle::enter` around Quinn's
  synchronous constructor preserves the API and native reactor association.
- Both regressions now pass, preserve caller runtime context, and complete a
  real QUIC handshake after the caller runtime is dropped. Evidence:
  `/tmp/connectanum-http3-254-handshake.log`. Fast254 and full verification
  passed, including all 265 core tests and browser WASM suites.
- Remaining HTTP/2 setup and HTTP 405 custom-message assertions now assert
  expected outcomes without weakening audit classification. Full verification
  exit 0 is retained at `/tmp/connectanum-verify254.log`. The 88.288% audit belongs to
  the earlier native snapshot, not this change.

### Work253 State-Store Lifecycle Regressions

- Assert pending debounce rejection on disposal and final-registration removal,
  no late dispatch after removal, and active throttle cleanup before accepting
  the same transaction hash through a replacement registration.
- Check unrelated throttle state survives removal and a pending shared call
  still reaches the remaining callee. Four malformed invocation/match-policy
  cases assert exact ArgumentError details and subsequent valid dispatch.
  All 27 pure-Dart state tests and targeted analysis pass.
  Focused raw coverage and hashes at
  `out/regression-coverage-2026-09-15/state253-final-v2` exercise 23 lines listed
  uncovered in the earlier full report; no whole-package score is inferred.
  Metrics reply ports
  now close on bounded timeout as well as success. Full verification passed
  with exit 0 at `/tmp/connectanum-verify253.log`, including browser WASM tests,
  after Work252 completed; no updated
  package-wide coverage score is claimed.
- Diagnostic inspection of completed Work252 outcomes (not a final audit) finds
  remaining non-assertion failures in HTTP/2 negotiation configuration setup,
  HTTP response reads, and nested Tokio `block_on` in HTTP/3 listener creation.
  Reproduce HTTP/3 listener creation from an async caller with valid configuration
  before deciding whether a production change is warranted; preserve the live
  native source snapshot until the campaign and queued verification finish.
  Installed Quinn source confirms `Endpoint::server` is synchronous and obtains
  its runtime through `default_runtime()`. Do not follow the advisory suggestion
  to await it; investigate a scoped `Handle::enter` with a failing regression.

### Work252 Native Failure Diagnostics

- Complete configuration campaign at
  `out/regression-coverage-2026-09-15/native252-config-mutations`: 128 generated,
  98 assertion kills, nine errors, four survivors, zero timeouts, 17 compile
  errors. Raw/adjusted score 88.288% of 111 viable candidates, no equivalents,
  `evidenceClean: false`; restored baseline exit 0. This is a file-target result,
  not whole-component completion. Preserve the older 72.973% audit separately.
- Preserve configuration error diagnostics with expected/actual assertions;
  explicitly assert successful RawSocket connections and handshake/upgrade reads
  before consuming results. No production or auditor changes.
- Fast252 and all 263 native core tests pass. Full verification passed with exit 0
  at `/tmp/connectanum-verify252.log`, including browser WASM tests.
  Local review's diagnostic concern was addressed
  without reverting to unwrap panics. The complete Work252 audit above measures
  this native source/test snapshot.
- Hosted run 35804663746 at `3fdd5bd8` confirms both repaired timeout jobs:
  WampApp Consumer 107002649387 and client-meta-cache-web 107002650155 passed.
  Other jobs remain in progress; no complete green-chain claim.

### Work251 HTTP Fixture Failure Isolation

- Validate framing-test configuration before creating the spawned server so a
  failed setup assertion cannot cascade into client reset and JoinError panics.
  Explicit assertions now cover HTTP settings, handshake reads and negotiation
  results; the HTTP response closure diagnostic remains intact.
- Fast251 and all 263 native core tests pass. Full verification passed with
  exit 0 at `/tmp/connectanum-verify251.log`, including browser WASM tests.
  The 72.973% full audit remains the last
  completed campaign, not a score for these newer tests.

### Work250 Native Setup Assertions

- Completed full campaign at `out/regression-coverage-2026-09-15/native250-config-mutations`:
  128 generated, 81 assertion kills, 26 errors, four survivors, zero timeouts,
  17 compile errors. Raw/adjusted score 72.973% of 111 viable, no waivers,
  `evidenceClean: false`. Preserve the prior audit separately. Fast251 is running
  before the next error-path assertion improvements.
- Valid configuration application, stored endpoint presence, invalid exponent
  rejection, and expected HTTP route variants now have explicit assertions.
  Existing value assertions remain unchanged; production code and mutation
  classification are unchanged.
- Fast250 and all 263 native core library tests pass. Full verification passed
  with exit 0 at `/tmp/connectanum-verify250.log`, including browser WASM tests. A new complete campaign is still
  required before assigning an updated mutation score.

### Work249 Browser Meta-Cache Budget

- GitHub check 106958248680 explicitly reports exceeding 20 minutes. The
  complete retained 157-mutant artifact passes initial/restored baselines and
  its assertion gate: 93 detections, eight survivors, 56 compile errors, four
  recorded equivalents, 92.079% raw and 95.876% adjusted assertion score.
- Retain evidence under `out/regression-coverage-2026-09-15/hosted247-meta-cache-web`.
  The targeted 45-minute matrix override preserves per-mutant limits, full
  inventory and thresholds. Its regression failed before the fix and both
  budget regressions pass afterwards. Full verification passed;
  Fast249 passed after the native campaign completed.
- Bounded accepted-connection assertions and explicit listener creation
  assertions now pass all 263 native core tests. Helper controls cover identity,
  closed channels and live-but-idle channels. Both previous timeout mutants
  terminate and are caught under the unchanged 30-second limit in the isolated
  `native249-timeout-diagnostic-complete` diagnostic; this is not a full campaign
  score. The initial diagnostic lacked sibling TLS fixtures and failed its
  baseline build; corrected snapshot evidence retains both fixtures.
  Full `bin/verify` passed with exit 0 at `/tmp/connectanum-verify249.log`,
  including browser WASM tests. Hosted validation remains pending.
- Work248's complete 128-mutant rerun retains 58 assertion kills, 47 errors,
  four survivors, two timeouts and 17 compile errors: 52.252% of 111 viable,
  with no equivalence waivers and `evidenceClean: false`. Evidence is retained
  at `out/regression-coverage-2026-09-15/native248-config-mutations`.
  The accepted-connection wait and listener creation assertions are now improved.
  Next: assert the remaining integration setup results explicitly. All four survivors
  involve identical output branches and still require individual pinned review.

### Work248 Pending CI Budget Follow-Up

- Work247's WampApp reruns split: one passed, while job 106958247848 exhausted
  20 minutes despite passing JavaScript controls in 436 seconds. Preserve all
  checks and allow 45 minutes for cold builds plus VM/JS/WASM and coverage.
- The workflow preservation/budget regression fails against 20 minutes and
  passes with 45. Full local verification passed; hosted evidence is pending.
- The complete configuration campaign at
  `out/regression-coverage-2026-09-15/native247-config-mutations` restores its
  baseline but audits to 32 assertion kills, 58 errors, 19 survivors, two timeouts
  and 17 compile errors. Score: 28.829% of 111 viable candidates, no waivers,
  `evidenceClean: false`. Do not count the raw 90 caught outcomes as assertion kills.
- Fast248 passed. Added explicit setup/result assertions plus endpoint identity,
  auth-policy conversion, protocol enabling/aliases, route precedence/defaults
  and prefix-boundary regressions. All 24 focused configuration tests pass;
  full verification passed with exit 0 at `/tmp/connectanum-verify248.log`,
  including browser WASM tests.
- A fresh mutation campaign is still required for these tests. The sanitizer's
  three predicate survivors have identical underscore-producing branches;
  retain them without waivers until individually source-hash-pinned equivalence
  evidence is recorded. Do not relabel old errors or survivors as new kills.

### Work247 Native Boundaries And CI Control Deadlines

- Five new endpoint boundary regressions pass; the `core-config` mutation target
  retains the whole configuration-file inventory and runs all core library tests.
  Collector regressions pass 32 tests, but a real configuration campaign is pending.
- Fast247 and final-snapshot Verify247 pass. Fresh Rust-test-only coverage at
  `out/regression-coverage-2026-09-15/native247-current` measures core
  8836/10064 (87.798%) and FFI 4882/5798 (84.201%). Configuration improves from
  529/604 to 565/604 lines. Missing platform sources remain visible. A fresh
  Dart-FFI collection is still needed before combining native evidence.
- Hosted WampApp Consumer job 106939861738 hit its 20-minute deadline in the
  intentional Flutter mutation controls. Explicit two-second fixture timeouts
  avoid the five-minute widget default without changing production timeouts.
  Real VM/JavaScript/WASM control runs pass in 58/233/160 seconds and preserve
  zero assertion credit for errors/timeouts. Raw reports and fixture snapshots:
  `out/regression-coverage-2026-09-15/flutter247-{vm,js,wasm}`.
- Pending: combined native coverage, configuration mutation results,
  hosted CI confirmation. Whole-component and
  runtime acceptance gates remain open.

### Work240 Integration And Reentrant Shutdown

- Fast239 passes. Promote audited worker/file regressions; select portable file
  metadata/digest tests in VM/JS/WASM verification and coverage scripts, and pin
  supporting Dart parts in affected mutation configurations.
- Full MCP230 passes97.38% assertion-backed (817/839),22 survivors,zero timeouts,
  no waivers. Independent raw-event/input/source audits pass. File235 fails17.90%
  on older tests; newer selected results must not overwrite that complete report.
- Four failing cancellation callbacks reproduce self-awaiting session shutdown.
  A per-session cleanup zone permits reentrant close without releasing external
  waiters or bypassing another session. Eleven lifecycle regressions pass; three
  isolated faults are assertion-detected with no errors/deadlines.
- Fresh full verification and source-matched coverage/mutations are pending after
  integration. Keep the complete milestone open and do not merge or publish.

### Work241 Fresh VM Coverage And File Mutation Baseline

- Fast239 and the complete post-integration VM coverage run pass. The retained
  snapshot is `out/regression-coverage-2026-09-15/vm241-current` (ignored
  generated evidence). It measures39939/42923 lines overall (93.048%): auth
  server100%, bench99.359%, client94.334%, core94.351%, MCP96.158%, and
  router90.389%. Packaging measures765/787 (97.205%). The run still lists58
  unmeasured library sources and12 unmeasured packaging sources. Browser and
  WASM results remain separate runtime evidence; browser tests do not turn the
  VM report into a complete cross-runtime measurement.
- The complete file-transfer campaign is terminal and independently audited:
  389 generated, 324 viable, 248 killed,50 survived,65 compile errors,26
  timeouts, zero runner errors, and239 assertion-detected viable faults. Its
  assertion-backed lower bound is73.765%, so the file gate is RED. The changed
  233/234/236/237/238/239 inputs and current VM coverage must not reuse the old
  file235 or MCP230 scores.
- Preserve the current evidence and continue with targeted router/file lifecycle
  oracles, then rerun source-matched mutations. The whole98%/95% milestone is
  still open; do not merge or publish from this state.
- A subsequent `bin/verify` attempt was not a clean verification result: a
  pre-existing live native router process held the shared
  `connectanum_native_runtime.lock`, causing the serialized WAMP integration
  stage and dependent benchmark cases to fail or time out. The process was not
  owned by this task and was left running. Rerun `bin/verify` only after native
  runtime ownership is exclusive; do not classify this environment contention as
  a product regression.

### Work242/243 Fresh Runtime Evidence And File Mutation Edge Cases

- Fast242 completed with exit0 after the final file-transfer test additions. The
  fresh VM snapshot is `out/regression-coverage-2026-09-15/vm242-current`:
  39,942/42,923 executable library lines (93.055%). Package results are
  auth-server465/465, bench2324/2339, client8908/9443, core6848/7258,
  MCP3779/3930 and router17618/19488; packaging is765/787. The VM report has
  58 unmeasured library sources and12 unmeasured packaging sources.
- The source-matched Chrome/Dart2JS snapshot at
  `/tmp/connectanum-browser-coverage-20260922-final3` passes with10,212/10,565
  executable lines (96.659%): client2777/2859 and core7435/7706. This is
  separate browser evidence, not VM or WASM coverage; WASM still has no usable
  coverage entries.
- File edge3 is the complete source-matched six-source transfer campaign. It
  generated389 mutants, of which324 were viable;249 were conventionally killed,
  48 survived,65 failed compilation and27 timed out. The auditor records178
  assertion-only and62 mixed kills, with9 test-error classifications, so the
  assertion-backed lower bound is74.074%; the conventional score is76.852%.
  The report and audited report are retained under
  `out/regression-coverage-2026-09-15/file242-edge3-mutations`. The gate
  remains RED and no timeout, compile error or survivor is credited as a kill.
- New behavior tests cover empty native sources without opening a native
  segment, a receiver invocation racing with close, idempotent sink abort, and
  bounded native-segment test completion. The focused file-transfer suite passes
  91 tests. Router option-alias support adds four focused behavior tests for
  handler, reverse-proxy, file-directory and publish-topic aliases; these pass
  and are source-matched in the router mutation inventory.
- The next production-readiness slice was the router-binding drain campaign
  recorded below. The router remains the largest measured Dart gap at90.404%,
  and no whole98%/95% milestone, merge, publication or version claim is made
  until broader router survivors, Rust/native scope, standalone applications,
  and WASM evidence are addressed.
- The router-binding baseline-only inventory passes with2,431 generated
  mutations and is retained at
  `out/regression-coverage-2026-09-15/router-binding243-baseline`. A full
  serial campaign was started but stopped after12 mutants because each
  native-backed suite execution is expensive; the partial run is not evidence
  and must not be scored. Future router mutation work should use source or
  behavior slices that preserve complete input hashes rather than presenting a
  partial inventory as a gate.
- The controlled full `bin/verify` rerun completed with exit0 after the fresh
  coverage and test additions. This validates formatting, Rust/native tests,
  Dart VM tests, browser JS/WASM tests, consumer-package smoke tests, and the
  verification-tool tests; it does not change the failed quantitative coverage
  or mutation gates above.

### Work244 Source-Matched Router Drain Mutation Slice

- Add a transparent `mutationLineRanges` selector and explicit `testName`
  filtering to the Dart mutation runner. The runner still generates and hashes
  the complete source inventory, records the selected slice and test filter in
  the report, and rejects invalid or empty ranges. Runner tests pass88 tests.
- Add the `router-binding-drain-vm` target for the router binding drain region
  with the six focused `Router start drain` tests. The behavior suite passes six
  tests and asserts listener-stage events, metrics-only snapshots, repeat-drain
  cleanup, timeout counters, pre-activation no-op behavior, and zero-connection
  sentinels. The binding now exposes local `shutdownMetrics`, and the drain path
  awaits a concrete boss-stop future in both worker and non-worker modes.
- Final source-matched evidence is retained at
  `out/regression-coverage-2026-09-15/router-binding-drain-final-1790104081`:
  2,426 generated,35 selected,32 viable,27 assertion kills,3 compile errors,
  no timeouts or runner errors, and five individually justified equivalent
  mutations. The conventional score is84.375%; the equivalence-adjusted
  assertion score is100% and passes the95% slice gate. Native artifact identity
  and restored baseline exit0 are recorded; no compile error, timeout or
  conventional survivor is credited as an assertion kill.
- This is a production lifecycle slice, not whole-router evidence. The complete
  98%/95% milestone remains open pending broader router mutations, Rust/native
  mutation/coverage, standalone consumer applications and usable WASM coverage.
  The post-edit controlled `bin/verify` completed with explicit
  `VERIFY_EXIT=0`.

### Work245 Core Message Mutation Gate Recovery

- Hosted `core-registered-vm` and `core-subscribed-vm` failures were reproduced
  locally. The failure was in mutation-test teardown: when a mutant prevented
  the external single-subscription stream from being listened to, cleanup could
  wait forever on `StreamController.close()`. The regression test now tracks
  whether the synthetic source was listened to, attaches and cancels an
  unlistened source during teardown, and preserves the expected cancellation
  failure assertion.
- The focused stream-owner suite passes 13 tests. Complete local inventories
  now pass without timeouts: registered has 50 generated, 28 assertion kills and
  22 compile errors; subscribed has 26 generated, 19 assertion kills and 7
  compile errors. Both adjusted assertion and conventional viable scores are
  100%, above the 95% gate. Reports are retained at
  `out/regression-coverage-2026-09-15/core-message-final-work245`.
- `bin/test-fast` completed with explicit `TEST_FAST_EXIT=0` and final-snapshot
  `bin/verify` completed with explicit `VERIFY_EXIT=0`. This recovers two
  component mutation gates; the whole milestone remains open for broader Dart
  line coverage, Rust/native mutation and coverage, usable WASM coverage and
  standalone consumer application evidence.

### Isolated Work236/237 Metadata And Admission

- Preserve full230/MCP and235/file campaigns. Canonical frozen230 hashes still
  match verified inputs; no native test overlap or production changes.
- Metadata236 passes140 selected VM tests and52 each on JS/WASM;38/38 viable
  selected faults produce assertions, four compile failures remain excluded.
  Retain26 assertion-only and12 mixed outcomes, zero selected survivors/timeouts.
  Original15 survivors/19 timeouts and initial incomplete replay remain visible.
- Admission237 adds23 regressions for limits, malformed headers, allocation,
  concurrency and same-session recovery;163 selected VM tests pass.38 selected
  faults are assertion-only, two are compile errors; no selected survivors/timeouts.
  Preserve the initial two error-only failures and rerun after explicit success
  assertions. Independent source/input/raw-log audits pass for both candidates.
- Scoped file_transfer.dart VM measurement318/346 adds six lines over236; no new
  whole-package score. WASM tests pass but coverage entries remain empty. Latest
  Publish Dry Run passes;75 hosted checks remain queued. Candidates stay isolated
  pending final campaign evidence/promotion. Whole98%/95% goal remains open.

### Work230 Session Ownership And Fail-Fast MCP Oracles

- Fast229 passes before promoting isolated227/228 fixes: shared close completion,
  teardown through cancellation errors without waiting for paused application
  listeners, closed/unsendable call admission, and stale/failed cancellation.
  Original failures reproduce before changes;227 has13 assertion-only selected
  controls and228 has12. Full isolated router suite4404 passes; focused core102
  passes separately on VM, JavaScript and WASM. Those are tests, not WASM coverage.
- Seven public missing-meta-parameter cases detect an old survivor. Refine retry
  error observation without pending expectLater matchers: all five225 timeout
  controls now produce independent assertions and no timeout, retaining the
  stale-failure identity-guard detection. Full isolated MCP862, analysis and
  formatting pass. No timeout relabeling, threshold change or equivalent waiver.
- Fresh canonical VM230 coverage is39823/42914 (92.80%), router90.24%, core94.35%,
  MCP96.16%; packaging765/787 (97.20%). Both strict98 gates fail with59 library
  and12 packaging files unmeasured. Inputs match after collection and full
  verify230 passes, including Chrome JS/WASM tests; full pure MCP230 mutations are
  pending. Do not attribute225 mutation results to230 inputs.
- Work225 is pushed asf242e661 and PR93 updated. Native/router-image dry runs
  and WAMP profile benchmarks are dispatched;76 hosted checks remain queued and
  the strict audit fails. No merge, publication or version changes.

### Isolated Work231/233 Failure And Ownership Regressions

- Work231:94 worker tests pass. Nine new cases cover routing errors/recovery,
  internal/external opaque PPT forwarding, disclosure and failed ACK diagnostics.
  Seven selected faults fail explicit assertions with no test errors/timeouts;
  independent source/log/input audit passes. Covers27 prior worker VM misses.
- Work233:79 native file/portable tests pass and seven portable cases pass on
  both browser compilers. Six selected faults are independently assertion-audited.
  Portable digest is19/19 VM and23/23 JS; IO digest49/57, with eight misses retained.
  Tests cover34 prior VM misses. WASM emits no coverage entries, not100%.
- Both candidates remain isolated while canonical MCP230 mutations run. No
  package score or whole-component mutation claim is inferred. Initial fixture
  compile/decoder failures are retained as invalid test evidence, not bugs.
  Evidence: router231-evidence, client233-evidence. Fast234 passes on frozen230.
- Work234 adds16 receiver failure/recovery cases. Full40-test file suite passes
  separately with portable fallback and native hashing. Six selected faults are
  direct assertion detections with no errors/timeouts, independently audited.
  Covers eight prior file-transfer and three digest fallback VM misses. Evidence:
  client234-evidence. No new production defect is inferred from prototype errors.
- Full file235 campaign starts in a combined233/234 isolated snapshot: all six
  file-transfer sources,389 generated faults, unchanged95% threshold and no new
  waivers. Native use is reserved for that campaign; pure MCP230 remains active.
  Initial survivors/timeouts are not kills; no final score is claimed. Recovery:
  coverage184-probes/WORK235.md. Whole-component/runtime scope remains incomplete.

### Work225 Router Ownership And MCP Race Oracles

- Fast225 passes before promotion. Router220/221/223 fixes address native
  watcher cancellation/poll failures, partial-batch ownership, HTTP early exits,
  pre-handoff cleanup and shutdown error precedence. Final223 original replay
  fails24 assertions; intermediate222 fails one primary-error assertion. Ten
  final223 selected faults are assertion-only; all451 router runtime tests pass.
- Promote MCP224/226 tests with unchanged MCP production. Four original219
  timeout faults become explicit assertions; two new public retry-interleaving
  tests kill the formerly surviving cleanup-future identity guard by observing
  three unsubscribe calls instead of two. Full MCP855 and targeted analyzers
  pass. Selected controls are not whole-component mutation evidence.
- Fresh canonical VM225 collection and formatting finish:39760/42871 (92.74%),
  router90.13%; packaging765/787 (97.20%). Both strict98 gates fail, with59
  library and12 packaging sources unmeasured. Full bin/verify passes, including
  Chrome JavaScript/WASM, without overlapping native owners. Frozen input
  hashes match after verification. No measured WASM coverage is claimed.
  Full MCP225 mutations finish:811/839 viable mutants assertion-detected
  (96.66%),587 assertion-only and224 mixed,262 compile errors,23 unwaived
  survivors and5 timeouts. Independent raw-log audit and all recorded input
  hashes match, with passing clean/restored baselines. The gate remains RED
  because timeouts are not kills. Isolated retry-oracle improvements must earn
  fresh full-campaign evidence; do not attribute225 scores to newer tests.
- Work219 pushed d8aa4f35 with PR93 update and deployment dryrun dispatches.
  Strict hosted audit remains red/queued. Full98%/95% goal remains open.

### Work219 MCP Pending Revocation Verified, Mutation Gate Red

- After Fast219 passes, promote two public synchronous-revocation regressions
  and publish the shared cleanup future before calling external unsubscribe.
  Preserve revoked-handle/event confidentiality, error propagation and retry.
  Full isolated MCP suite853 passes. Five selected faults fail explicit
  assertions with clean/restored baselines and matching inputs, no test errors.
- Full MCP-library campaign completes:811/839 viable assertion detections
  (96.66%),262 compile errors,24 unwaived survivors,4 timeouts. Independent
  audit confirms587 assertion-only and224 mixed detections, no error-only
  credit, and all recorded source/test hashes match. The gate remains RED:
  timeouts are not kills. Isolated224 oracle changes convert all4 timeout
  cases to assertion failures with clean/restored baselines and853 tests
  passing. Promote these next, then run a fresh complete campaign.
- Full bin/verify passes, including Chrome WASM. VM collection and
  formatting pass:39690/42853 (92.62%), router89.85%; packaging765/787 (97.20%).
  Both strict98 gates fail;59 library and12 packaging sources remain unmeasured.
  Passing WASM tests are not measured WASM coverage. Postcollection hashes match.
  The campaign is terminal; canonical inputs can now advance. Do not reuse
  historical217 MCP scores on changed
  source/tests. Router220/221/223 follow-ups have isolated failing originals,
  selected assertion controls and451 passing runtime tests; promote next.
  Evidence: mcp219-evidence, mcp219-current-mutations, vm219-current and
  coverage184-probes/WORK219.md under the dated coverage directory.
- Work218 is committed/pushed88f38227; strict hosted deployment audit remains
  pending/queued. Full98%/95% goal remains open; no merge/publication/version change.

### Work218 Auth Admission And Callback Reentry

- After Fast218 passes, promote public clock/timer callback regressions and
  fixes for closed/cancelled admission, duplicate IDs/capacity, setup failures,
  deadline expiry and duplicate AUTHENTICATE consumption. Preserve each failing
  original and intermediate candidate; all102 canonical auth tests now pass.
- Fresh complete auth-library campaign:189/195 viable assertion-detected
  (96.92%),108 compile errors,6 unwaived survivors,0 waivers. Independent audit
  confirms149 assertion-only and40 mixed detections with no error-only credit.
  Clean/restored baselines and recorded input hashes match. Replace216b only in
  the new current-input catalog; preserve historical reports unchanged.
- Fresh JavaScript coverage: client2703/2785 (97.06%), core7424/7695 (96.48%),
  162 unmeasured sources; strict98 fails. WASM measurement is still separate
  missing evidence, regardless of passing runtime tests.
- Fresh VM collection and full bin/verify pass, including Chrome WASM; frozen
  input hashes match. VM39684/42850 (92.61%), router89.84%; the single router
  line difference is timing-dependent, not an auth gain. Packaging765/787
  (97.20%). Both strict98 gates fail, with59 library and12 packaging sources
  unmeasured. Evidence under auth218-evidence, auth218-current-mutations,
  browser218-current and vm218-current; recovery in coverage184-probes/WORK218.md.
- Isolated219 MCP callback regressions reproduce double unsubscribe on pending
  revocation; publishing the shared cleanup future before callback invocation
  passes853 tests. Five selected faults fail explicit assertions with passing
  clean/restored baselines. Next promote after Fast219 and run a fresh complete
  MCP campaign. No green deployment-chain or completed milestone claim.

### Work216+217 Auth Selection And Native Body Cleanup

- Reproduce abandoned streaming readers with unit assertions and an independent
  real HTTP/1 socket. Finish on cancellation/read failure; retain original
  consumer/read errors, normal finish-error visibility and explicit retry.
  Preserve zero-copy buffer ownership. All54 targeted native/body tests pass.
- Eight selected faults fail explicit assertions with clean/restored baselines.
  Three have mixed assertion/test-error outcomes, not error-only kill credit.
  Retain earlier fixture errors and incomplete controls without counting them.
- Fast216, fresh VM collection and full bin/verify pass, including Chrome WASM;
  frozen source/test/configuration hashes match. VM39673/42840 (92.61%),
  router89.83%; packaging765/787 (97.20%). Both strict98 checks still fail,
  with59 library and12 packaging sources unmeasured. Passing browser tests are
  not a new browser coverage measurement.
- A public optionsFor override mutating a retained initially-empty realm-method
  list now distinguishes the auth selection survivor. Full fresh auth-library
  campaign:183/189 assertion-detected (96.83%),105 compile errors,6 survivors,
  zero waivers. Clean/restored baselines and independent assertion audit pass.
- Audit the successful MCP-library job from cancelled run35650335790:
  812/836 assertion-detected (97.13%),262 compile errors,24 survivors,0 waivers.
  All34 audited scoped targets match current recorded inputs, replacing stale
  auth evidence with216b. Neither those targets nor the cancelled parent run
  prove whole-component/runtime mutation completion or a green CI chain.
- Evidence: auth216b-current-mutations, hosted217-mcp-library, vm217-current
  and router217-evidence under out/regression-coverage-2026-09-15. Next promote
  isolated218 auth admission reproductions and run a fresh complete campaign.
  Hosted current-head checks remain pending; full milestone is incomplete.

### Work215 Protected HTTP Stream Concurrency

- Reproduce protected HTTP/2 and HTTP/3 serialization with explicit concurrency
  assertions, retaining serial controls. Authenticate once before delegating
  independent protected requests to the existing bounded multiplex workers.
  Keep fresh connections and dependent login/refresh exchanges ordered; no retry.
- All 40 wire-level authentication tests pass, including derived/supplied bearer
  tokens, concurrent owners, exact rejection admission windows, actual/bounded
  concurrency, connection identity and independent sample/byte accounting.
  Fast215 and full bin/verify pass, including Chrome JavaScript/WASM; frozen
  inputs match. Fresh native benchmark coverage is 7013/7874 (89.07%).
- Eight selected faults fail explicit assertions with passing clean/restored
  baselines and matching scopes. Final controls-v3 use an isolated Cargo target,
  require fresh compilation and pin source/executable hashes. Preserve earlier
  shared-cache stale-binary and provisional runs without counting them as kills.
  These controls do not establish full-component mutation coverage. Evidence:
  native215-evidence and native215-bench-current in the dated coverage directory.
- Re-audit 33 completed hosted mutation targets from run35650335790: all have
  passing assertion gates and matching recorded target inputs. Preserve separate
  reclassified reports under hosted215-run35650335790/input-audits. Input matches
  do not cover unrecorded workspace files or missing runtimes. Latest-head hosted
  checks remain pending. Next land the proven auth selection survivor regression
  and run a fresh complete auth campaign; whole-goal acceptance remains unmet.

### Work214 HTTP Authentication Connection Policy

- Add34 wire-level regressions covering HTTP/1, HTTP/2 and HTTP/3 login,
  protected requests, supplied bearer tokens, rotating refresh tokens and
  malformed/rejected responses. Assert exact transcripts, physical connection
  identities, sample identities/byte counts and no authentication request replay.
  Bounded fixture workers are joined; initial compiler/provider fixture failures
  are retained separately and never counted as mutation kills.
- Original production passes20 controls and fails14 connection assertions.
  Reconnect between iterations only when reuse_connections=false, retaining
  challenge/proof affinity and session state; close the previous QUIC endpoint.
  The final34 tests, Fast214, native LLVM collection and full bin/verify pass,
  including Chrome JavaScript/WASM. Frozen inputs match after both collections
  and final verification. Local companion findings were independently checked.
- Fresh native benchmark coverage is6954/7813 (89.01%), up749 hit lines and16
  production lines without scope exclusions; HTTP entrypoint4185/4954. New child
  modules are AST-classified test-only and exports-only lib.rs remains visible.
  Evidence: native214-bench-current and native214-evidence under
  out/regression-coverage-2026-09-15. This is not a full mutation campaign or
  whole-goal completion. Hosted verification remains pending.
- Next investigate the protected-auth stream-limit bypass in shipped multiplexed
  scenarios. Keep login/refresh dependencies ordered and do not add automatic
  replay. Prepared isolated probes are not yet completed regression evidence.

### Work213 Worker And OAuth Buffer Ownership

- Reproduce three orphaned benchmark-child failures through real CLI entrypoints
  with an uncooperative child-owned listener. Kill/reap owned children on early
  errors, retaining normal HTTP/stdin STOP behavior. Reproduce an independent
  idle-socket fixture failure, then handle bounded concurrent blocking sockets
  and join every worker without suppressing malformed requests or panics.
- Four OAuth assertions demonstrate corruption when injected response streams
  reuse delivered buffers. Copy chunks after the existing size guard. All eight
  unchanged/reused, single/split, exchange/refresh cases and the full128-test
  fixture pass; all10 native CLI cases pass. Preserve original/restored evidence.
- Native LLVM coverage is6205/7797 (79.58%), with9 real guard lines added. VM is
  39656/42840 (92.57%); retain the two missed unchanged router cleanup lines.
  Packaging is765/787 (97.20%). Both strict98 gates fail;59 library and12
  packaging sources remain unmeasured. Other runtime evidence stays separate.
- Fresh auth-server library campaign:294 generated,105 compile errors,
  189 viable,182 assertion-detected,7 survived,0 waivers. Raw and adjusted
  assertion scores are96.30%;160 assertion-only and22 mixed assertion/error
  outcomes, with no error-only credit. Clean/restored baselines, source/test
  hashes and separate kill-evidence audit pass. Investigate all survivors;
  this target does not establish complete package/runtime mutation coverage.
- Fast213 and full bin/verify pass, including Chrome JavaScript/WASM. Frozen
  hashes match after native coverage, VM coverage and verify. VM LCOV formatting
  overlapped verify, but native runtime test users did not overlap. Evidence:
  lifecycle213-evidence, native213-bench-current, vm213-current and
  auth213-current-mutations under out/regression-coverage-2026-09-15.
  Hosted checks remain pending; no merge, publication or version changes.
  Next exercise native HTTP authentication workers through real loopback
  requests and investigate connection-reuse policy before changing behavior.

### Work210 HTTP Phase Summary Accounting

- Add11 behavioral tests using distinct input scales and independent expected
  values for the complete public summary schema. Cover missing/sparse/zero
  observations, per-metric populations, overflow, exact chunk boundaries,
  zero-size guards and rounded-index percentiles. Integer values compare
  exactly; fractional values use a four-epsilon relative rounding allowance.
- The394-line child module is AST-proven test-only. Fresh LLVM coverage gains
  554 production lines:6195/7788 (79.55%), up from5641/7788 (72.43%), with the
  same denominator. HTTP entrypoint3426/4929; other files unchanged. Preserve
  the visible0/0 facade instead of calling it100%.
- Seven selected faults cause5/7/1/7/4/6/6 assertion failures, with matching
  source scopes and passing clean/restored11-test baselines. Retain the earlier
  controls separately from the final stricter-oracle controls; neither is a
  whole-component mutation campaign. Raw evidence is in native210-evidence and
  native210-bench-current under out/regression-coverage-2026-09-15.
- Fast210, focused tests, LLVM collection and full bin/verify pass, including
  Chrome JavaScript/WASM. Frozen input hashes match after collection/verify.
  Hosted checks still need completion. The whole98%/95% goal remains open.
  Prepared isolated follow-ups investigate startup workers that ignore stdin
  EOF and an OAuth response-buffer ownership survivor; no new bug-fix or
  equivalence claim is made before executing those probes.

### Work208 Actual Native CLI And Frozen Inputs

- Add8 artifact-tool and6 controlled HTTP/stdio integration tests invoking real
  Cargo executables. Independent oracles cover payload totals, latency and
  throughput, JSON/Prometheus/Markdown output, policy bounds, malformed files,
  filesystem failures, worker/thread matrices, metrics failure, stop fallback,
  startup EOF/deadlines and failed workloads. Bound fixture traffic/processes
  and clean temporary files even if construction fails. These tests do not
  replace real-router smoke or benchmark evidence.
- Seven snapshot/copy regressions fail17 explicit assertions before the fix and
  pass afterward. Hash tests/support fixtures/scenarios and Cargo/toolchain/
  config ancestors through repo root, fail closed on symlink inputs, and copy
  all frozen inputs into native mutation sandboxes. Prove private config edits
  cannot alter originals. Production denominators are unchanged.
- Fast208, all14 CLI cases,32 mutation-tool tests, real LLVM fixtures, fresh
  native benchmark collection and full bin/verify pass, including Chrome/WASM.
  Frozen input hashes match. Native benchmark5641/7788 (72.43%) gains642 covered
  production lines over207: transformer8/8, gate82/84, HTTP2872/4929,
  artifacts2600/2685, report79/82. The0/0 lib facade remains visible. Raw reports,
  manifests, before/after failures and verification logs are in
  native208-bench-current and native208-evidence under
  out/regression-coverage-2026-09-15. No full-component mutation score is claimed.
- Strict hosted207 audit fails on pending evidence. Investigate queue backlog:
  cancel30 superseded queued ancestor runs for CI/package-dry-run/profile only,
  preserving newest heads and all active/release/image/app work. Six queued
  candidates have active jobs and are deliberately retained. Record every
  observed state and cancellation request. Current-head hosted proof is pending.
- Next close the measured phase-summary accounting gap and investigate child
  cleanup on early benchmark startup failures. External Rust integration-test
  assertions also need verified mutation-source classification before earning
  kill credit. Neither concern is declared fixed by208; full goal remains open.

### Work207 Deterministic Socket And Native Coverage

- Add24 controlled-stream RawSocket cases across JSON, MsgPack and CBOR, small
  and large binary payloads, and header/body split boundaries. Assert exact
  payloads, ordered delivery, no premature messages and once-only destruction;
  retain real TCP tests. All37 socket tests and strict analysis pass. The343
  socket mutations are inventoried only, not a completed campaign.
- Expand native FFI instrumentation by nine suites covering actual client and
  router native calls. Add real Rust-AST multi-entrypoint scope tests and a
  separate fresh-output benchmark-crate LLVM collector. Missing-source and
  unreachable-source guards remain intact; no denominator exclusions added.
- Fast207, tooling/collection gates and full bin/verify pass, including browser
  JavaScript/WASM and consumer smoke tests. Frozen worktree hashes match after
  collection and verification. VM39658/42840 (92.57%), packaging765/787 (97.20%);
  strict98 gates fail and59/12 sources remain unmeasured. Combined native
  unit193+FFI207 measures ct_core8866/10064 (88.10%), ct_ffi5205/5798 (89.77%).
  Source scopes and external integration-test hashes match before combining.
- Separate Rust benchmark coverage is4999/7788 (64.19%). Utility CLI mains have
  no hits and HTTP orchestration remains sparse. Next add actual executable
  integration and strengthen reusable snapshot input hashes for tests/fixtures/
  configuration. The full frozen worktree manifest protects current evidence.
- OAuth199 completes with419 generated,91 compile errors,328 viable,320
  assertion-detected and8 surviving mutations:97.56% raw/adjusted lower bound,
  no waivers. Clean/restored baselines pass. Later204 regressions detect three
  scope survivors but cannot retroactively change199's frozen score. Remaining
  survivors and whole-component mutation scope remain unfinished.
- Preserve raw logs and manifests under native207-evidence, vm207-current,
  native207-combined, native207-bench-current and client199-oauth-token-mutations
  in out/regression-coverage-2026-09-15. Hosted checks remain queued, not green.

### Work205+206 HTTP Authentication And Consumer Smoke

- Add41 initial/continuation HTTP-auth regressions covering provider exceptions,
  rejection cleanup, state replay, route/profile mismatches, expiry, lockout and
  asynchronous capacity races. Original provider exception tests fail eight
  explicit missing-response assertions. Abort failures previously suppressed
  responses/accounting or escaped background expiry cleanup. Contain cleanup
  errors, preserve at-most-once abort, and map provider exceptions to a generic
  unauthorized failure without retaining their details in public diagnostics.
- All379 router runtime tests and strict changed-scope analysis pass. Eleven
  selected fault controls fail assertions only, with matching input hashes and
  passing clean/restored67-test baselines. This is not a whole-component mutation
  score. Preserve the first incomplete control run: a malformed injected const
  expression fails compilation and is not credited as a kill.
- Verify205 fails on the real consumer smoke's uninitialized callback status.
  Authorization intentionally need not wait for the external launcher. Await
  separate HTTP-response completion and close the browser client in all paths.
  Seven controlled scenarios cover response ordering, early/late failures,
  response draining, wrong status and pre-launch failure. All24 boundary tests
  pass. Two gate-wiring regressions fail before adding this suite to fast/all.
- Fast206, fresh VM/packaging collection and full bin/verify206 pass, including
  Chrome/WASM and real standalone consumer smoke. Frozen inputs match after
  collection and verification. VM206 measures39639/42840 (92.53%), including
  router17434/19434 (89.71%) and binding3276/3704 (88.44%). Packaging remains
  765/787 (97.20%). Strict98 checks fail;59 library and12 packaging sources remain
  unmeasured. Do not hide14 lost hit lines in unchanged socket/worker sources by
  selecting205's higher sample; add deterministic path regressions next.
- Raw logs, controls, manifests and summaries are in router206-evidence,
  vm206-current and coverage184-probes/router-auth-controls206b under
  out/regression-coverage-2026-09-15. OAuth199 is still live and uses its original
  frozen tests. Hosted checks are queued, not verified green. Broader native
  collection and deterministic chunk-boundary tests are the next work; the full
  coverage/mutation milestone remains open.

### Work204 Flutter Mutation Evidence And Scope Survivors

- Two permanent computed-list OAuth regressions detect the three investigated
  scope-comparison survivors with two explicit assertions each; original and
  restored baselines pass. The oracle also permits safe copy-before-validation.
  No production OAuth change, equivalence waiver or199 campaign score adjustment.
- Add explicit Flutter execution with offline standalone resolution, --no-pub,
  SDK identity, application/assets/dependency hashes and exact VM/dartdevc/
  dart2wasm labels. Preserve the typed widget exception through Flutter's public
  reportTestException hook in an isolated, hashed test config; do not replace
  existing custom configs. Raw framework errors remain visible. Crashes and
  deadlines cannot earn assertion credit; overwritten mutations invalidate results.
- Real controls expose a crashed tester without an error event and a short-lived
  compiler teardown child. Fix classification and bounded natural cleanup;
  persistent children still invalidate results. VM, JavaScript and WASM controls
  pass, including widget deadlines; VM tester crashes also fail closed.
  The application gate now includes VM/JS/WASM controls with failure-propagation
  shell regressions. It bootstraps workspace analyzer inputs on clean checkouts.
- Inventory all66 client Dart sources, including generated localization:5534
  mutations. Baseline-only mode never claims a mutation score. Its first complete
  clean baseline passes, but the restored run catches a stochastic privacy test:
  ciphertext contains jpg by chance. Replace substring guessing with strict
  public envelope/key schemas and retain binary/attachment checks. The focused
  correction passes. Selected filename/MIME leakage controls each fail one
  explicit assertion with clean/restored baselines. The complete corrected client
  baseline-only run passes both baselines with unchanged application inputs.
- Fast204, full bin/test-wamp-app and bin/verify pass, including Chrome/WASM, with
  unchanged frozen source/test/config hashes. Raw logs and manifest are retained
  under flutter204-evidence, app204b-vm-baseline and app204b-gate-controls in
  out/regression-coverage-2026-09-15. Preserve the failed earlier baseline.
  No whole-runtime coverage or completed app mutation campaign is claimed.

### Work203 Router HTTP Response Integrity

- Fast203 passes. The corrected 53-case fixture fails seven explicit assertions
  on unchanged production code: six repeated-cookie cases and an empty-host
  proxy target. Preserve the earlier fixture-failure log separately; those
  setup/runtime errors are not assertion evidence.
- Preserve the first response header value in headers and remaining values in
  additionalHeaders. Filter hop-by-hop and Connection-nominated names before
  splitting; retain binary response bytes and status. This follows
  [RFC6265 section3](https://www.rfc-editor.org/rfc/rfc6265#section-3): combining
  Set-Cookie fields can change their meaning because commas also occur in cookie
  attributes. Reject an empty host even when Uri.hasAuthority is true.
- All 53 added tests and the complete 338-case runtime suite pass. Coverage
  includes native HTTP/1 cookie round trips at 200/401/500, synthetic reply fields,
  request path/query/body forwarding, route conditions and diagnostics, handler
  failure recovery, publish authentication and invalid proxy/FastCGI settings.
  Runtime fixtures release their handshake once and dispose the native singleton
  after shutdown. Mutation target support hashes include the new part file.
- Four selected faults cause 6/6/3/1 assertion failures, no test errors or
  timeouts. Original/restored 65-test baselines pass with identical inventories
  and matching input hashes. This is not a full component mutation score.
- Canonical VM/packaging collection and bin/verify exit0, including Chrome/WASM;
  manifest203 matches after both. VM coverage is 39616/42836 (92.48%), router
  17411/19430 (89.61%), router binding 3243/3700 (87.65%), client 8814/9438
  (93.39%). Packaging is 765/787 (97.20%). Strict98 checks exit1, retaining 59
  library and 12 packaging unmeasured sources. Evidence is vm203-current,
  router203-evidence and coverage184-probes/router-http-controls203 under
  out/regression-coverage-2026-09-15. Changed-scope strict analysis passes; a
  broader strict analysis still reports five preexisting info-level lints.
- OAuth199 remains live and unchanged. A public fromJson input whose ListBase
  changes between validation and copying disproves the preliminary equivalence
  hypothesis for da0b9573b3719fae47b6, dae2ab256c93334f654e and
  02ea68233498fb788f44. Source SHA256 is
  3b5ce0682ec6fb4da8ba8b3a68b02377878abad2cc8fc734ea89f99cce8c0f47.
  Original/restored probes reject the changed snapshot; each actual mutant
  accepts it. Keep them as raw survivors, without waiver or adjusted-score
  credit. Diagnostic evidence is coverage184-probes/oauth-scope-probe203.
  The next permanent regression should permit safe copy-once behavior or a
  redacted rejection, but never accept changed, unvalidated scopes.
- Whole-scope follow-ups remain mandatory: implement the Flutter client mutation
  runner and explicitly inventory non-Dart application production inputs. The
  application LCOV inventory currently covers Dart lib/bin only, not platform
  launchers, generated plugin registrants or the web service worker. Classify
  declarations and executable code individually, without blanket exclusions.
- Latest pushed 87029aef hosted checks remain queued. An older native run fails
  on Cosign bootstrap HTTP downloads before compilation; both referenced assets
  exist and now respond HTTP200, but the original HTTP failure cause is unknown.
  No green hosted-chain, merge, publication or version-change claim.

### Work202 Voice Recording Ownership

- Fast202 passes with unchanged canonical hashes. The final19-case widget
  fixture reproduces6 explicit assertions on original f61797de source, covering
  reentrant actions and late recording ownership/cancellation after unmount.
- Reject repeated recording actions while busy. Establish active session/timer
  ownership before observing completion, including synchronous completion;
  observe detached-session completion before cancellation. An isolated candidate
  failed a new SynchronousFuture regression and was corrected before promotion.
- All19 cases pass on VM, JavaScript and WASM. The complete widget fixture and
  strict analysis also pass. Source/test hashes match the promoted files.
- Six selected faults fail3/3/5/2/3/2 assertions. Baseline/restored suites pass,
  inventories and unchanged inputs match, and known Flutter diagnostic wrappers
  are tied to explicit TestFailure expected/actual records by test ID. These
  controls do not replace complete mutation campaigns or measured web coverage.
- Canonical389 app tests pass. Fresh combined VM coverage is client9243/10279
  (89.92%), server3298/3531 (93.40%), shared1537/1540 (99.81%), with14 unmeasured
  sources. Collection suites and input/dependency hashes pass; strict98 gate
  fails. The full app gate and root bin/verify both pass with exit0, including
  Chrome/WASM, with matching frozen manifest202. Raw logs and their evidence
  hashes are preserved in application202-current; OAuth199 is incomplete.
  Work201 is pushed as f61797de with locally passing full gates;
  exact-head hosted checks remain queued and strict audit201 exits1 for pending
  evidence. No merge, publication, version or branch-protection change.

### Work201 WebRTC Integration Regressions

- Fast201 passes. Expanded native-channel baseline fails four assertions without
  runtime errors: enabled microphone state for voice/video and peer disposal
  after a close failure. Fix web-only preview muting and independent peer disposal.
- All25 channel tests pass, including SDP/ICE fields, capture constraints, track
  toggles, speaker failure recovery, malformed candidate stream recovery, remote
  track selection, closed-session rejection and resource cleanup failures.
  Adapter VM coverage is145/146; the remaining line is web-only preview muting.
- Real browser peer connections with synthetic WebAudio/canvas sources pass
  voice/video negotiation, enabled capture with muted preview, remote track
  delivery and disposal in JavaScript and WASM. Device acquisition alone is
  replaced; do not claim actual device quality or measured browser line coverage.
- Four selected native faults fail2/12/2/1 assertions, with no runtime errors,
  passing original/restored baselines and unchanged test/hash inventories.
  These are controls, not a complete Flutter mutation campaign.
- Application gate now runs the browser regression in both compilers. Four
  failing-before shell fixtures prove absent execution/failure propagation;
  success, JS failure, WASM failure and timeout-only retry now pass.
- Canonical370 app tests pass; combined VM coverage is client9226/10277 (89.77%),
  server3298/3531 (93.40%), shared1537/1540 (99.81%), with14 unmeasured sources.
  Strict98 gate fails. The full application gate exposes Work200's native-only
  RTCVideoView getter assumption. Use the public widget/native or State/web
  renderer getter, retain binding/mirror assertions, and unmount/drain the web
  polling callback before disposing test renderers, including assertion failures.
  Corrected26-test browser suite passes. Do not skip browser coverage or count
  the failed first app gate as successful verification.
- Strict analysis/format pass. Refreshed application201c collection and the full
  application gate pass, with manifest201c matched between stages. Coverage
  values above are unchanged; raw evidence and its hash inventory are retained.
  Verify201c also passes, including Chrome/WASM, and final manifest201c matches.
  This implementation increment is locally verified for commit. The first
  Verify201 never started after the earlier application-gate failure.
- Work199+200 is pushed as756f5473; exact-head hosted chain remains queued.
  Strict audit200 records pending evidence, not green deployment. PR93 is draft;
  no merge, publication, version change or whole-goal completion claim.

### Work200 Call Overlay Regressions

- Fast200 passes. Real-controller widget fixtures complete26 tests; the unchanged
  source fails6 tests covering light label contrast, dark decline-icon contrast,
  accessible names and2x-text de/fr/pt overflow. Fix fixture fake-async completion
  and sanitized-error assumptions before attributing failures to production.
- Promote semantic label/icon colors, localized tooltips, wrapping actions and
  scrollable incoming content, preserving the active dark call surface. All26
  focused tests pass, including accept/busy behavior, voice/video toggles, speaker
  capability, decline/hangup, error recovery, sibling answers and dismissal.
  Renderer mirror wiring uses real uninitialized RTCVideoView objects, NOT
  device-level media transport evidence.
- Four selected fault controls produce1/1/2/1 expectation diagnostics. Flutter
  wrappers remain recorded as error events; no arbitrary crash/timeout credit.
  Baseline/restored runs and source/test hash inventories match.
- All345 canonical app tests pass; VM client9083/10277 (88.38%), overlay180/180.
  Analysis/format and frozen-input checks pass. Verify200 passes including
  Chrome/WASM with matching manifest200. Locally verified for commit.
  Current OAuth199 full campaign remains live under cell3730; no completed
  new mutation score or hosted-green claim.

### Work199 Application Coverage Baseline

- Push verified discovery fixes as3cd5e0f4. Exact-head deployment dry-runs remain
  queued; strict audit exits1 for pending evidence. PR93 stays draft.
- Application198 completes all client/shared/server VM suites with unchanged
  source/test/config and dependency hashes. Client7385/10266 (71.94%), server
  3298/3531 (93.40%), shared1537/1540 (99.81%). Fourteen source files remain
  unmeasured;98% strict gate exits1. Keep the published beta.5 dependency boundary
  explicit. Raw/normalized LCOV, test logs and evidence.sha256 are retained.
- Fast199 passes. Promote82 localization contract tests and explicit French/
  Portuguese ARB zero branches after reproducing four incorrect singular-count
  assertions. All324 canonical client tests pass; measured VM lines rise from
  7385 to8915 of10266 (86.84%). Authored ARBs are the independent string oracle;
  exact key-set inventories, interpolation, plural boundaries, regional selection,
  unsupported locales and mounted switching are covered. No scope exclusions.
- Four selected localization controls fail assertions with passing original/
  restored baselines and matching inventories. Label/locale faults also produce
  Flutter diagnostic wrappers; preserve them, not an assertion-only claim.
- OAuth198 is stopped for a confirmed guarded-zone test fixture defect, with
  incomplete logs/report retained. Observe async-body failures inside the error
  zone before awaiting outside it; all original failure assertions remain.
  Four selected faults each produce24 assertions and no runtime errors, rather
  than timeouts. Full isolated MCP suite passes2524; no new full mutation score.
- Verify199 passes including Chrome/WASM, and manifest199 matches. Start a fresh
 419-mutant OAuth199 campaign; its clean baseline passes, under cell3730.
  No completed current score. Formatting-only cleanup of the localization test
  follows Verify199 and will be included in the next frozen verification.
- Work200 call-overlay tests drive real CallController transitions and controlled
  signaling/media boundaries. Correct fixture synchronization and sanitized-error
  expectations before attribution:26 complete tests,20 pass and6 failures expose
  light text contrast, dark decline-icon contrast, missing localized accessible
  names and2x-text layout overflow in de/fr/pt. The candidate fix uses semantic
  colors, tooltips and wrapping actions; analysis passes. Fast200 and subsequent
  candidate Flutter tests are serialized under cell3741; not yet canonical.
- Client home/call UI, platform WebRTC integration and controller/gateway paths
  remain substantive gaps after localization. The Flutter client also has no
  mutation target yet; do not treat existing package campaigns as app evidence.

### Work198 Terminal Discovery Timeouts

- Fast196 passed; promote Work197's discovery body/deadline fixes and50 tests.
  The isolated full MCP suite passed2512 cases, but Verify197 exits1 on three
  real-timer AS body tests. The planned application measurement did not start.
- A fake response reused after retry exposed a production edge: a millisecond
  Timer can fire before the high-resolution Stopwatch reports budget exhaustion.
  Twelve isolated cases reproduce successful AS fallback after the timeout
  outcome at open/headers/body stages, across ownership and late success/error.
  These are assertion failures, not timed-out test runners.
- A private terminal timeout subtype keeps the public discovery exception and
  prevents further fallback; ordinary metadata-failure fallback remains tested.
  The isolated full MCP suite passes2524 tests and analysis passes. Three selected
  controls produce12/12/4 assertion failures only, with matching test inventories
  and passing original/restored baselines; these are not a full mutation score.
- Fast198 reproduces one pre-fix body test failure with unchanged inputs. Promote
  the tested terminal-timeout correction and12 new tests. Verify198 passes,
  including Chrome/WASM, and manifest198 matches. Supervisor3631 starts
  application198/session66687 as the sole native owner. Preserve its frozen
  inputs until collection finishes. The complete OAuth198 campaign has419
  generated mutations and a passing baseline, supervised separately by cell3646.
  Preserve old campaign outcomes without retroactive credit or classification
  changes; no new mutation/coverage score is claimed. Locally verified for commit.

### Work195 OAuth Body Ownership And Completed Mutation Audit

- Fast195 and the opt-in real Dart-to-native instrumentation fixture pass.
  Promote the independently tested body-ownership fix: retain the whole-body
  deadline, consume an owned StreamIterator and cancel it without awaiting slow
  cleanup; observe cleanup errors without replacing the operation outcome.
  Thirty-six new tests cover timeout, chunk delivery and slow/error cleanup
  after timeout or oversize rejection across all three operations/client owners.
- The120-case focused fixture passes. Four selected controls fail36/12/36/36
  assertions and0 runtime errors, with unchanged inventories and passing
  original/restored baselines. The promoted source/test hashes match the saved
  oauth-body-controls195 inputs. These controls are not a full mutation score.
- Verify195 passes, including Chrome/WASM, and the frozen input manifest matches.
  Supervisor3556 then starts Fast196/session29852 as the sole native owner.
- OAuth192 independently audits317/326 (97.24%) assertion-backed detections,
  nine survivors,87 compile exclusions, no timeouts or equivalence waivers.
  Its gate passes for its pre-Work194 snapshot only; final-source evidence still
  needs a complete rerun. Discovery191 remains failed on its two timeout results.
- The isolated discovery candidate adds32 cases for real synchronous deadlines,
  future-error observation, owned/shared clients and successful metadata. Its
  full MCP suite passes2458 visible cases. Five selected controls, including the
  old source, produce8/4/4/4/20 assertion failures, no errors, with passing
  original/restored baselines. This candidate is not included in Verify195.
  Real late-open HTTP controls pass; a different discovery body-cleanup fixture
  produces12 assertions and remains an isolated follow-up. No new package-wide
  coverage claim, publication, merge, version change or hosted-green claim.

### Work194 Synchronous OAuth Deadlines And Measured FFI Fixture

- Push verified Work193 as b0a9a9e0. PR93 stays draft; exact-head CI/package,
  native35590095042, router35590096360 and profile35590098675 dry-runs remain
  queued. Strict hosted audit exits1 for pending evidence. No release or merge.
- Fast194 passes with unchanged inputs before promotion. Add39 regressions for
  real synchronous deadline expiry in callback/setup/close/body, late future
  errors, generic callback exceptions and client ownership. The old source
  fails39 assertions. Preserve sanitized generic errors and specific OAuth
  exception identity, abort at most once and observe futures when deadline
  calculation throws before timeout attaches. The84-case focused baseline and
  restored baseline pass; six selected controls fail33/12/12/3/6/33 assertions
  with0 runtime errors. Full isolated MCP suite passes2430 tests. No full
  mutation-score claim follows from these selected diagnostics.
- Include metadata_projection in native FFI coverage collection exactly once.
  The selection test fails before and passes after; the tooling suite passes
  with its opt-in real-instrumentation fixture skipped. Analysis/formatting and
  Verify194 pass, including Chrome/WASM. Supervisor3485 completes real native194
  FFI collection including the metadata fixture with matching input hashes.
  Identical native193-unit/native194-FFI source scopes allow a combined report:
  ct_core8864/10064 (88.08%), ct_ffi5204/5798 (89.76%). Unmeasured sources stay
  explicit. Fast195/session86647 is the next sole native owner before promotion.
- Discovery191 finishes453 mutants; independent audit retains348/366=95.08%
  assertion-backed detections,16 survivors,2 timeouts,87 compile exclusions,
  no equivalence waivers. Strict gate remains failed on timeouts. OAuth192 is
  still live from its original snapshot. Do not duplicate its campaign.
- SDK inspection disproves companion suggestions about callback-before-await,
  Future.ignore error handling and shared retry state; source and regression
  oracles cover those contracts. Separately, SDK abort after response completion
  is a no-op. Six new isolated body-subscription cancellation assertions expose
  this further leak. Its isolated candidate passes120 focused and2466 MCP tests,
  including slow/error cleanup, oversized responses and whole-body deadlines.
  Four selected controls yield36/12/36/36 assertions,0 errors, with passing
  original/restored baselines. It is not promoted or included in Verify194.
  A second isolated discovery fixture reproduces4 unobserved late close/body
  future assertions against unchanged production; no discovery fix is claimed.

### Work193 Lossless Nullable Native Metadata

- Push verified Work192 as c40129e8. Verify192, native192 FFI collection and all
  frozen input checks pass. Matching source scopes (only trailing JSON newline
  differs) and newline-safe LCOV union yield ct_core8866/10064 (88.10%) and
  ct_ffi5078/5798 (87.58%),91 additional FFI lines over Native151 combined.
  Unmeasured sources remain listed. Exact-head hosted chains stay queued and
  the strict audit exits1 for pending evidence; no green hosted claim.
- Fast193 passes with unchanged inputs. Real FFI tests produce42 assertion
  failures:39 explicit false values become null across13 nullable fields and
  three serializers, plus3 incorrect direct-binding flags.87 controls pass.
  Preserve the earlier wrong-library run as129 infrastructure errors, not
  assertion evidence. Native parser/projection tests produce2 assertions before
  the fix. All before/after logs and input/library hashes are retained.
- Fix the13 nullable Some(false) branches to reject direct projection, keeping
  the existing lossless details fallback and payload slices. No ABI layout or
  flag change. True/absent remain fast; nonnullable YIELD progress stays false.
  All129 real-FFI tests and10 native matrix tests pass afterward, no skips.
  Tests assert tri-state values, lazy payload after release, original metadata,
  numeric/string type boundaries, routing filters, unknown/nonstring keys and
  mixed flags. Targeted analysis and formatting pass.
- Thirteen independent false-branch fault controls produce assertion failures,
  with passing original/restored baselines and the same ten-test inventory.
  These are diagnostic controls, not a complete native mutation score.
  Local companion concerns were checked against the actual fixtures, unchanged
  ABI declaration, nullable Dart fields and successful real-FFI matrix; no
  substantiated remaining finding. A bounded GLM review supports the fallback
  approach; its earlier token-limited attempt is not review evidence.
- Verify193 passes including Chrome/WASM. Supervisor3405 completes serial unit
  and FFI coverage with matching input hashes after every stage. Matching-scope
  native193 combined coverage measures ct_core8864/10064 (88.08%) and
  ct_ffi5203/5798 (89.74%),125 additional FFI lines over Native192 combined.
  Unmeasured sources remain listed. The instrumented FFI collector has not yet
  selected the new metadata fixture; its129 cases pass in full verification.
  Metadata changes are verified for commit. Discovery191 and OAuth192 continue
  from their own unchanged snapshots; do not duplicate them.
- While canonical inputs remain frozen, investigate the previous OAuth deadline
  survivor in an isolated candidate with the same production source hash. Three
  public exchange/refresh/revocation cases synchronously consume the deadline in
  onRequestOpened and reproduce missing aborts through assertions, no other
  errors. A candidate local abort-once helper handles McpOAuthTokenException
  cleanup while preserving callback exception identity. Expanded stage-boundary
  cases reproduce12 unobserved-future assertions and3 post-deadline dispatch
  assertions. The candidate guards dispatch and observes futures when synchronous
  deadline checks throw;72 focused tests and analysis pass. This is NOT canonical
  or in Verify193. Callback errors, full MCP tests and fault controls remain.
  No equivalence waiver or new full mutation score is claimed.

### Work192 Native Forwarding And OAuth Timeout Oracles

- Push the verified Work191 increment as178ca8f3; draftPR93 remains unmerged.
  Exact-head CI/package/native/router/profile checks are queued; strict audit
  exits1 for incomplete hosted evidence. Fast192/session81134 passes and its
  frozen source/test/config hashes match before promotion.
- Add eight native tests spanning three encodings, four payload shapes,
  disclosure metadata, independent progress flags, results/errors, malformed
  PPT fields, unsupported encodings and external-buffer range/null boundaries.
  Assert success and complete independently decoded WAMP frames, exact payload
  pointer/length reuse, and output ownership after dropping source messages.
  Six diagnostic fault injections detect1/1/1/1/2/1 assertion failures, no other
  failures; original/restored baselines pass. No complete mutation score inferred.
- Native192/session64804 exits0 with matching canonical inputs. The new test
  module is AST-classified test-only; production denominator remains5798 lines.
  ct_ffi unit-only coverage rises4658->4749 lines (80.34%->81.91%); ct_core is
  8800/10064 (87.44%), with two previously hit listener-loop branches unhit.
  A fresh Dart-FFI measurement is required before a new combined native score.
- Promote the previously validated OAuth nullable-header fixture correction.
  Complete OAuth192/session53855 is live with413 generated mutants; its first
  invocation rejected an incorrect target name before starting any campaign,
  and that CLI error log is retained separately. Discovery191/session66371 is
  still live from its own unchanged snapshot. Do not duplicate either campaign.
- Formatting and the targeted native suite pass. Verify192/session2955 completes
  with exit0, including Chrome/WASM, and its frozen input hashes match.
  Supervisor3330 is terminal and starts native192-ffi-current/session7464 as the
  sole native owner. Preserve /tmp/connectanum-coverage192-inputs.sha256 until
  collection finishes. No new combined coverage, mutation gate, or hosted-green
  claim yet; the implementation increment is locally verified.

### Work191 Shutdown Admission And Completed OAuth Measurement

- VM189 exits0 and frozen hashes match: overall92.30%, client93.35%, router89.22%,
  other package percentages unchanged. Keep59 unmeasured library files and12
  unmeasured packaging files visible; packaging765/787 (97.20%). OAuth token
  exchange480/483 (99.38%) is module-only evidence. Fast190 exits0 and hashes match.
- Four assertions reproduce HTTP application work admitted during delayed file
  cleanup after disposal starts. Promote a binding-wide disposed latch and early
  HTTP503 rejection with finally-based handshake release. Eight new tests cover
  existing/new connections, cancellation errors and rejection-send failures.
  The first post-fix fixture incorrectly indexed fake responses by handshake
  instead of connection ID; preserve that failure log, then correct the fixture.
  All23 focused cleanup/admission cases and285 complete router runtime cases pass.
- Four explicit fault controls detect8/8/8/4 assertions, no other errors, with
  passing original/restored baselines and frozen source/test hashes. No full
  mutation score inferred. Promote30 discovery tests with matching candidate hash
  and a passing canonical run; full453-mutant Discovery191/session66371 is live.
- OAuth188 finishes315/326 assertion-backed (96.63% raw/adjusted),9 survivors,
  2 timeouts,87 compile errors and passing baselines. Independent audit exits0.
  The strict gate fails for timeouts despite meeting the numerical threshold.
  Both timeouts expose a null dereference in a test HTTP handler when Basic
  authorization is omitted. Isolated nullable capture plus post-response assertion
  retains the credential checks. Full-MCP selected controls/session26478 finish
  with24 assertion-only failures and173 assertions/14 runtime errors respectively,
  no timeouts, and passing original/restored baselines. The correction remains
  isolated; historical timeouts stay uncredited and no equivalent waiver is made.
- Targeted analysis/formatting pass. Verify191/session69945 completes with exit0,
  including Chrome/WASM, and the final frozen input hashes match.
  Pending OAuth fixture correction is not canonical or in the live campaigns.
  Implementation is ready for a verified feature-branch commit; PR93 stays draft
  at f44fdabd and hosted jobs remain queued. No release, merge or version change.

### Work190 Verified Cleanup And Discovery Boundary Oracles

- Verify189 exits0 including Chrome/WASM and its frozen source/test/config hashes
  match. Supervisor3151 is terminal and starts VM189/session96503, the sole native
  owner. Keep canonical inputs frozen until collection and its hash check finish.
- The verified bundle contains the router ownership/disposal fixes,15 file cleanup
  regressions and203 OAuth boundary/persistence tests. OAuth188/session69980 stays
  live on its original frozen snapshot; no duplicate full campaign is started.
- A separate30-case discovery fixture targets explicit non-default resource-port
  equality, exact array diagnostics, successful fallback without abort, trailing
  separators, quoted escapes and malformed-field recovery. The2387-case full
  candidate MCP suite and targeted analysis/format pass. Initial unused fake
  constructor-parameter warning is corrected; preserve the original fixture.
- Final29-outcome focused controls detect13 assertion-only failures, with16
  survivors, original/restored baselines0 and input hashes retained. Prior full
  timeouts remain uncredited; no new complete score or equivalence waiver.
  This fixture remains isolated until VM189 releases canonical inputs.
- DraftPR93 and strict hosted deployment evidence remain pending. No merge,
  version change or publication. Recovery: coverage184-probes/WORK190.md.

### Work189 Asynchronous File Cancellation Completion

- Verify188 completes with exit 0 including Chrome/WASM; canonical source, test
  and configuration hashes match the frozen manifest.
- A controlled delayed onCancel reproduces early disposal as one assertion,
  without timeout or error-only evidence. Preserve the pre-fix fixture and log.
- Candidate follow-up retains active file readers through cancellation, shares
  one cancellation future across sender/disposal, joins cleanup during disposal,
  and propagates the first cancellation error after other resources are closed.
  Four delayed/concurrent success/error cases pass. Fast189/session29013 and its
  frozen-input check pass before promotion. All 277 tests in the candidate router
  runtime test file pass, including the final 15 file-response cleanup cases.
- Four explicit cancellation controls fail assertions only (4/4/4/2), without
  test errors or timeouts; original/restored baselines pass and hashes match the
  promoted files. No complete mutation score is inferred from these controls.
- Canonical follow-up is promoted; targeted analysis/formatting pass. Verify189,
  session1178, is the sole native owner. Keep canonical inputs frozen against
  /tmp/connectanum-coverage189-inputs.sha256 until verification and any subsequent
  measurement finish. Supervisor3151 starts VM/packaging collection in vm189-current
  only after Verify189 exits0 and its input hashes match. OAuth188/session69980 remains live on its earlier frozen
  target snapshot; do not duplicate or alter it. Implementation stays uncommitted
  pending verification; no new global coverage result or green hosted claim.

### Work188 OAuth Mutation Oracles And Router File Ownership

- Work186 verification completes and8680a025 is pushed to the coverage branch.
  Fast188/session5284 passes with matching pre-promotion input hashes.
- Add176 OAuth endpoint validation/response cases and27 persisted-state cases.
  Assert exact preflight/response errors, URI/ASCII boundaries, inclusive byte
  limits, scope restriction, zero expiry, nested JSON ownership and diagnostic
  identity. Full candidate MCP2357 tests and client analysis pass. Selected
  controls detect41 validator,10 persistence and6 response faults through
  assertions only, with passing original/restored baselines; no full score is
  inferred. OAuth188/session69980 runs all413 generated mutants on the new frozen
  target snapshot. An earlier attempt from a git-ignored candidate failed before
  dependency resolution/inventory; preserve it but do not count it as a campaign.
- Router file-response tests reproduce five premature-handshake-release assertions
  and a separate observer-related stream leak. WAMP onDone must not complete the
  pending HTTP call while the asynchronous file response still owns its handshake.
  Add per-response ownership, unconditional finalization, cancellable file reading
  and disposal guards. Dispose all pending HTTP calls before returning; continue
  cleanup after observer exceptions and then rethrow the first captured error.
- Eleven file/disposal regressions pass, including two pending streams with
  throwing cleanup observers. Full router candidate273 tests pass before the
  final additional cancellation-completion assertion/barrier; final focused and
  fault-control baselines pass. Six explicit controls are assertion-backed:
  five assertion-only, one mixed. The earlier premature-completion control
  timed out in a fixture wait and remains uncredited; an explicit event-loop
  barrier now tests the WAMP onDone ordering before waiting for the file reader.
- Canonical source/tests match the candidate and targeted analysis/format pass.
  Verify188/session68096 is live as sole native owner, with source/test/config
  hashes in /tmp/connectanum-coverage188-inputs.sha256. Keep inputs frozen until
  terminal; do not commit the new changes before full verification passes.
- Discovery184 completes and independently audits337/366 (92.08%) assertion
  detections with26 survivors,2 timeouts,1 error-only outcome and87 compile errors;
  both baselines pass and95% remains unmet. Exact8680a025 hosted checks remain
  queued. Native35573674944 and router35573677301 use dry_run=true; profile
  35573679939 is requested once. Strict audit exits1 for incomplete evidence and
  unprotected feature branch. PR93 stays draft; no releases/protection changes.
- Preserve setup failures: response fixture MIME handling initially omitted UTF-8
  encoding and two expectations used the wrong size-limit wording; final fixtures
  encode bytes explicitly and use the verified diagnostics. A new router test
  initially omitted the required response status, then compiles/passes after the
  fixture correction. Local companion suggestions are advisory: retain the
  existing scopes key for empty persisted scopes and inclusive byte-limit
  semantics. GLM judge timed out without a response; Gemma lifetime/race claims
  were checked against source and deterministic disposal controls rather than
  accepted as facts. Full recovery is in coverage184-probes/WORK188.md.

### Work186 OAuth Late-Open Ownership And Measured Floors

- VM185/session67136 completes with exit0 and matching source/test/config hashes.
  Full VM coverage is auth100%, bench99.36%, client93.32%, core94.34%, MCP96.13%,
  router89.09%, overall92.23%;59 library sources remain unmeasured. Packaging
  remains765/787 (97.20%) with12 unmeasured sources. These are the pre-fix inputs.
- Fast186/session47711 passes with unchanged pinned inputs. Promote a separate
  opening observer in _postOAuthForm: Future.timeout does not cancel postUrl,
  so late requests must be aborted without sending credentials or invoking
  owner callbacks. Keep completion state local to each operation and close only
  internally created clients.45 fakeAsync cases cover all three public OAuth
  operations, owned/borrowed clients, late success/error, on-time success,
  owner rejection, close/body deadlines and shared-client retry isolation.
  Original code fails9 assertions only. Candidate full MCP suite2154 tests and
  analysis pass. Four explicit cleanup fault controls fail assertions only,
  with clean/restored baselines; they are not a complete mutation score.
- Strengthen49 revocation regressions with exact preflight diagnostics, zero
  network/owner-hook side effects, and positive internal-space header delivery.
  Raise benchmark package and token-exchange module floors to98%. The new policy
  contract fails first, then all20 policy tests pass and actual VM185 data passes
  the raised floors. Earlier42-case candidate collection measures478/483 token
  module lines (98.96%); do not treat this as package-wide or final runtime coverage.
- OAuth184 completes and independently audits203/322 (63.04%) assertion-backed
  detections,85 survivors,2 timeouts,32 error-only outcomes and87 compile errors.
  Both baselines pass; the95% gate fails. Preserve its old snapshot.117 selected
  survivor/error-only controls using the strengthened fixture finish with46
  assertion-only,2 mixed,2 error-only and67 survivors; only48 have assertion
  evidence. These controls do not replace a full campaign. Discovery184 completes
  at337/366 (92.08%) assertion-backed,26 survivors,2 timeouts,1 error-only outcome
  and87 compile errors excluded. Original/restored baselines pass;95% is not met.
  Full Verify186/session15492 passes after promotion, including Chrome/WASM,
  with matching frozen source/test/config hashes. Canonical MCP2154 tests and
  tooling92 tests (one conditional skip) pass as well.
- PR93 body now reflects pushed07f11c91. Exact-head native35570568032 and
  router35570570370 explicitly use dry_run=true; WAMP profile35570572639 is also
  requested once. CI/package/dry-run checks are queued. Read-only strict audit
  exits1 for incomplete evidence and the unprotected feature branch, not test
  failures. Do not merge, publish, change versions or change protections.
- Retain failed setup attempts: the first isolated command omitted -p vm and
  incorrectly selected Chrome for IO-only tests; explicit VM passes. An initial
  fixture assumed access-token revocation instead of the API's refresh-token
  default. Getter/setter overrides resolve two Dart test-double lints. Qwen's
  review exceeded its output cap; completed Gemma suggestions were independently
  checked against the existing all-exit finally and typed-error behavior.
  Recovery and exact logs/hashes are in coverage184-probes/WORK186.md.

### Work185 Revocation Oracles And HTTP Decoder Verification

- Fast185/session16041 completes with exit0 and matching pinned inputs. It
  includes the full benchmark suite with the pending streaming decoder fix.
  Promote49 OAuth revocation/refresh/expiry/diagnostic regressions afterward.
  An isolated control run reproduces all14 selected completed survivors from
  the running OAuth campaign as assertion-only failures, with no other errors
  and passing original/restored baselines. The first control version had12
  assertion-only and2 mixed detections; synchronous diagnostic rendering now
  has an explicit returnsNormally assertion, and the success helper does not
  render an unexpected exception while deciding whether it was rejected.
  Deadline/socket/unrelated errors still propagate and have direct helper tests.
- Six additional form cases cover2/3/4-byte Unicode values with split/unsplit
  input and valid recovery. The initial expectation that raw non-ASCII form
  components were accepted was wrong; SDK Uri._uriDecode rejects them. Retain
  those six assertion failures and test400 for raw fields and200 for the proper
  percent-encoded equivalents, without changing production behavior.
- Verify185/session80102 was deliberately terminated (exit143) before the
  fixture correction. Supervisor2926 is terminal and never started coverage.
  Final focused verification passes2146 tests with zero errors. Final-v2 input
  hashes are pinned. Verify185-v2/session83352 completes with exit0, including
  Chrome/WASM, and final-v2 input checks pass. Supervisor2933 is terminal and
  starts VM185/session67136, the sole native owner. Preserve canonical inputs.
  Fresh canonical MCP-only collection passes2109 tests and measures token
  exchange471/477 (98.74%). No competing native run or mutation snapshot edits.
  Full98%/95% scope remains open.
- An isolated fakeAsync late-open probe reproduces four assertion failures
  among eight refresh/revocation ownership/failure cases, with no other errors.
  Unlike discovery, token exchange leaves a late-opened request unaborted after
  its deadline. A separate request observer gated by operation completion fixes
  all eight cases without closing borrowed clients, sending credentials or
  invoking late owner callbacks. This candidate is not canonical; full-suite
  validation and promotion must wait for the current measurement's frozen input
  boundary. Evidence is retained in coverage184-probes and the late-open logs.
- Completed Gemma reviews were checked against source and tests: the claim that
  a typed-only catch swallows SocketException is false, and transport-interruption
  tests protect the HTTP error path. Exact diagnostic field rendering is an
  intentional observable contract. Qwen requests exceeded their output limits;
  GLM independently refused connections. No incomplete review is claimed as done.

### Work184 HTTP Fallback, OAuth Persistence And Challenge Lists

- Fast182 finishes with exit0 and pinned inputs match. Promote the HTTP fallback
  ownership fix after reproducing four canonical assertion failures. All144 HTTP
  regressions pass, including64 new cases. The complete HTTP mutation inventory
  retains native integration and adds the new suite with a fail-first guard.
- Add114 independent versioned OAuth token-grant persistence tests, covering
  malformed state, identity/resource binding, expiry, nested ownership, valid
  JSON extensions and secret-redacted diagnostics. A nullable extension fixture
  initially failed before production because Dart inferred a non-nullable map;
  explicitly typing that map fixes the fixture. Full MCP tests then pass1919.
  Focused token-exchange coverage is431/477 (90.36%), not package-wide coverage.
  A new complete-source token-exchange mutation target retains the95% default.
- Discovery178 finishes317/360 assertion detections (88.06% raw/adjusted), with
  138 assertion-only and179 mixed detections,30 survivors,2 timeouts,11 error-only
  detections and87 compile errors. Both baselines and independent audit pass;
  the gate fails. The separate118-case boundary probe detects14 of43 selected
  prior non-assertion outcomes with assertions only;27 survive and2 time out.
  These diagnostics are not a complete score or equivalent-mutant waiver.
- Challenge-list regression research uses
  [RFC9110 section11.3](https://www.rfc-editor.org/rfc/rfc9110.html#section-11.3)
  and [section11.6.1](https://www.rfc-editor.org/rfc/rfc9110.html#section-11.6.1).
  The generic challenge syntax permits an auth scheme without parameters, and
  the list syntax permits empty members. A bare unknown scheme must not prevent
  discovery of a later Bearer challenge. Empty parameter-list entries must not
  discard resource metadata. The23-case fixture reproduces17 assertion failures
  before fixing cursor advancement and empty-member handling. All2060 MCP tests
  pass in a package-shaped candidate with clean analysis; canonical MCP/HTTP
  focused verification passes2204 tests after promotion. This does not claim
  complete support for every authentication scheme's credential grammar.
- Both full Verify184 attempts exit1 on an HTTP connection-close error; the
  second reproduces it in the new500-cycle streaming/recovery regression.
  Cell2865 is terminal and never started VM184. SDK inspection identifies
  Stream.join cancelOnError cancelling the HTTP parser's incoming stream before
  the malformed response completes. The pending fix uses a chunked UTF-8
  decoder and deferred format error while draining the request, without a
  second whole-body byte buffer. Its focused suites pass, including genuine
  interrupted-body error propagation. Preserve both failed logs; no retry
  suppression or broad exception swallowing is used. Fast185/session16041 is
  the sole native owner before promotion and a fresh Verify/measurement.
- The additional35-case isolated revocation/refresh probe passes2095 complete
  MCP tests with zero errors. It asserts exact forms/client authentication,
  response validation, secret redaction, preflight rejection and grant ownership.
  Token-exchange module coverage is471/477 (98.74%), not a package-wide score.
  Its helper preserves deadline/transport errors instead of claiming mutation
  assertion credit for them. Neither running campaign contains this probe.
- Discovery184/session79866 is a new complete campaign for the final snapshot.
  OAuth184/session7112 has409 generated mutants on the earlier1919-test snapshot,
  before the parser additions. Neither has a final score yet. Keep snapshots
  separate and all source/tests frozen for native verification/measurement.
  Local Qwen advice was checked against source; unsupported scope/expiry claims
  were rejected. HTTP/parser review attempts exceeded their output limits and
  are not completed reviews; the independent GLM backend refused connections.
  No merge, release, version change, threshold reduction or new waiver occurred.

### Work182 Verified Browser Gate And HTTP Transition Reproducers

- Verify181/session31694 completes with exit0, including Chrome/WASM. The
  final-v2 source/test/config hashes match. Terminal supervisor2738 starts full
  VM/packaging coverage/session54817; it is the sole native owner. Keep its
  inputs frozen. Discovery178/session81842 continues from its separate snapshot.
- WebSocket181 finishes50/54 raw assertion detections (92.59%) and50/50 adjusted
  (100%) after the four existing individual source-pinned equivalences. Nine
  compile errors are excluded;39 assertion-only and11 mixed detections have
  explicit assertions, with zero error-only/timeout credit and no remaining
  non-equivalent survivors. Original/restored baselines and independent audit
  pass, and all production/test/support hashes match canonical. This target
  passes95%; it does not establish client-wide/all-runtime completion.
- An isolated public API fixture adds64 HTTP event metadata, explicit progress,
  malformed text, zero/timing bounds, final-only fallback and late-chunk cases.
  Four assertions reproduce duplicated first-write callbacks after fallback and
  mutable-header capture in fallback responses. The five-line candidate fix
  uses the parent stream's guarded notification methods and immutable headers.
  All144 new/existing focused tests pass without loading a native library.
  Its original attempt to call a library-private copyWith extension was a
  fixture compile error, not a product failure; the final fixture uses respond.
- Retain coverage182-probes source/tests/control reports and raw logs. HTTP
  candidate changes are not yet canonical and are excluded from Verify181/VM181
  attribution. Promote only after the current native measurement releases and
  a fresh Fast gate. Full component/native/application coverage remains open.
- The verified increment is committed/pushed as08a38c01 and PR93 is updated.
  Supervisor2777 owns measurement54817 and queues Fast182 only after successful
  coverage and pinned input checks. Final21 selected HTTP controls produce19
  assertion-backed detections (18 assertion-only, one mixed), one uncredited
  timeout and one unwaived exact-timestamp survivor; all144 candidate cases pass.
  Exact-head hosted chains remain queued; strict audit exits1 for incomplete
  hosted evidence and an unprotected feature branch. No protection changes.
- VM181 library formatting completes: auth455/455, bench2318/2333,
  client8736/9411, core6837/7247, MCP3775/3927 and router17266/19391. There
  remain59 unmeasured library files. Packaging completes765/787 (97.20%) with12
  unmeasured sources; coverage and final input checks pass. Terminal2777 starts
  Fast182/session66476 as the sole native user. Router's one-line difference is
  internal session line83, not a production edit; preserve the fresh measurement.

### Work181 Browser Buffering And Snapshot Ownership

- Real WebSocket MessagePack/CBOR reproducers prove that a frame arriving during
  an earlier Blob decode is lost by the direct DOM EventStream.asyncMap path.
  Stream.multi buffers input before decoding, retains broadcast semantics and
  cancels the DOM listener when the subscription is cancelled. All56 cases pass
  on JS/WASM, including pause/relisten, pending-Blob cancellation, ordering and
  per-attempt isolation. Removing the fix fails two real-network assertions on
  each compiler. The initial WASM fixture raced a second native Blob read; the
  final independent read-completion barrier fixes the fixture, not production.
- Fresh complete selected-browser inventory reports client2703/2785 (97.06%) and
  core7424/7695 (96.48%); core3988/client2622 tests pass. WebSocket105/105 mapped
  lines does not replace package/runtime targets. All162 missing library sources
  remain visible, and WASM has no line-coverage measurement. Frozen input hashes
  pass. The full WebSocket181 run has63 mutants and four individual source-pinned
  equivalents for unused browser certificate-flag defaults; IO/native TLS is
  explicitly outside those proofs. No complete new mutation score is claimed.
- Native HTTP172 finishes at77/175 assertion detections (44%):275 generated,
  100 compile errors,62 survivors,23 timeouts,71 assertion-only/6 mixed/13
  error-only detections. Original/restored baselines and independent audit pass;
  the95% gate fails. New54 HTTP snapshot cases cover deep header immutability,
  case-insensitive repeated overrides, body-view ownership, optional metadata
  and malformed representations. All11 selected exact survivors fail assertions
  only, with clean/restored baselines. This is not a new complete HTTP score.
- Fast175 passes with frozen canonical hashes. The accumulated candidate is now
  promoted with Work174's late benchmark-session cleanup fix and17 diagnostics.
  All71 newly promoted HTTP/benchmark tests pass. Both complete mutation targets
  register/hash their new tests; the old exact HTTP inventory expectation first
  fails and is updated to retain the larger inventory. Browser integration
  contracts are wired into both Fast and Verify. All71 runner contracts pass
  (one conditional skip). A new import guard initially rejected Dart's valid
  line wrapping; its whitespace-tolerant form preserves the required import
  and registration. The first Verify was deliberately stopped before that edit
  and is not passing evidence. Verify181/session9697 then passes Rust but fails
  a second exact benchmark inventory guard missing the new suite. The expected
  set is expanded, not weakened, before a fresh full run. Implementation
  commit/push remain pending.
- All74 verification-script contracts and all4 generator contracts subsequently
  pass. Cell2738 now owns final Verify181/session31694 and queues full VM plus
  packaging coverage only after its success and final-v2 input checks. Poll the
  supervisor, not its child, and do not start another native user. Source/test
  inputs stay frozen; docs bookkeeping may be bundled with the verified code.
- Recovery: coverage181-probes contains candidate patch/archive/manifests, real
  network controls, raw logs, HTTP diagnostics/audit and the promotion patch.
  WebSocket181/session88283 and discovery178/session81842 are live in separate
  frozen clones. Cell2450/cell2596 are terminal; no duplicate native campaign.
  No version/publication/merge change or all-runtime completion is claimed.

### Work179 Independent Serializer Wire And Fragment Assertions

- A separate candidate retains all Work178 changes and adds558 inbound metadata
  and78 PPT fragment tests. JSON/MessagePack/CBOR wire fixtures are encoded
  independently; assertions cover six message types, optional metadata, malformed
  field types, recovery, isolation, retained-byte precedence and guarded buffer
  views. The first probe's nine failures were incorrect test assumptions about
  nullable empty CALL/PUBLISH/YIELD options, not production bugs; explicit
  regressions now preserve that existing contract.
- Full core VM3942 and JavaScript3988 tests pass, as do636 focused WASM tests and
  the2753-test serializer mutation wrapper. One fail-first integration assertion
  detects absent suite registration; all70 runner checks pass after registration
  and support-hash updates (one conditional skip). Analysis exits0 with one
  independently confirmed pre-existing informational lint. No production core
  behavior, exclusions or thresholds change.
- Twenty-four selected VM controls finish with assertions and zero other errors:
  eight generated AST fragment faults and sixteen explicitly labelled manual
  metadata-drop faults. Both636-test baselines pass. This is not a complete
  mutation score. Full inventory still generates1041 MessagePack and1166 CBOR
  serializer mutants; additional full campaigns require integrated final inputs.
- Core-only coverage is VM6755/7238 (93.33%), JS7357/7636 (96.35%), with12 core
  sources unmeasured per runtime. It excludes client/router consumer tests, so
  do not compare it directly with the whole-repository package scores or merge
  stale evidence into the new snapshot. Raw/policy VM reports agree. The initial
  formatter used the macOS /tmp alias and produced rejected relative source
  paths; formatting against the resolved root corrects the report without
  changing source scope. WASM success is not measured WASM coverage.
- Frozen canonical, Work178 and new-candidate input checks pass. Cell2450 still
  owns native HTTP and queued Fast175. Cell2596 audits completed WebSocket177
  (35/53 assertion score66.04%, clean baselines), starts WebSocket178 and waits
  discovery177 before its new full rerun. Do not duplicate live campaigns. The
  coverage179-probes archive/manifest and EVIDENCE.md preserve the candidate and
  exact commands; retain the Work174 pending benchmark cleanup fix. No canonical
  promotion, fresh Verify, commit, push, merge or publication is claimed.
- WebSocket178/session22654 subsequently completes and independently audits:
  62 generated,53 viable,44 assertion detections (83.02%),46 conventional kills
  (86.79%),seven survivors,nine compile errors,two error-only failures and zero
  timeouts. Both baselines0 and final candidate hashes pass; the95% gate fails.
  Allnine previous timeouts become assertion-backed detections. Preserve this
  complete report separately from both prior scores and selected controls.

### Work178 Event-Backed Completion And Discovery Setup

- Canonical172 and candidate177 input checks still pass. Their three full
  campaigns remain live; cell2450 owns native HTTP/session8963 and queued Fast175.
  No canonical implementation change, commit, push, merge or publication.
- Browser tests independently observe actual native WebSocket events, then
  assert completion after event-loop turns without an elapsed-time budget. The
  legacy fixture's concurrent initialization double-completion is reproduced in
  the first baseline and corrected by serializing notification processing.
  All36 cases pass on JS/WASM. Four selected opening timeouts become assertion-only
  failures with no other errors; original/restored/JS-WASM baselines pass.
  Four further readiness/loss controls also finish assertion-only (3/3/19/20
  assertions), with zero other errors/timeouts and passing clean/restored JS and
  WASM baselines. All eight remain selected controls, not a complete score.
- Three shared OAuth setups previously prevented test execution and one leaked
  its partially acquired server. Cleanup registration now follows acquisition;
  discovery success runs in each test. Four controls over the full MCP inventory
  now produce49-53 assertions plus35 other errors, no setup failures or deadlines,
  with both baselines passing. Do not retroactively upgrade the older campaigns.
- Eleven protected-resource bearer-method cases cover absent/null/empty/ordered
  extension values, malformed fields and immutable result lists. The empty-list
  survivor initially remained error-only because completion(...) forwards failed
  futures. An explicit success helper now yields an assertion-only detection;
  deadline exceptions remain unwrapped. Six helper regressions prove that boundary.
- Final isolated candidate passes1805 MCP tests, clean client analysis and151
  tooling tests (one conditional skip). A pre-change inventory assertion fails
  until the browser observer is explicitly included in supportHashes. Fresh
  inventory preserves all62 WebSocket mutants and all three transport suites.
  No new full-client coverage or complete mutation score is inferred.
- Recovery/evidence: coverage178-probes contains the final candidate input
  manifest, patch, untracked-test archive and selected-control reports. The
  isolated checkout is recorded in its EVIDENCE.md, not a new release branch.
  Preserve the Work174 pending benchmark cleanup fix as well. Promote only
  after Fast175 passes; then run canonical Verify and complete affected campaigns.
  Cell2596 owns the two Work177 non-native campaign handles, audits them after
  completion and starts full Work178 reruns from the frozen candidate. Preserve
  that checkout and do not duplicate its child polls or mutation runs.

### Work177 Isolated Attempt Ownership And Complete Evidence

- Older discovery172/session79902 and WebSocket175/session19457 are terminal and
  independently audited. Assertion-backed scores are221/360 (61.39%) and20/40
  (50%); conventional scores66.11% and55%. Both original/restored baselines pass,
  no waivers; gates fail. Discovery retains60 survivors,18 timeouts,87 compile
  errors,44 error outcomes and17 error-only detections. WebSocket retains13
  survivors,five timeouts,nine compile errors andtwo error-only detections.
- Isolated Work176/177 browser tests reproduce11 canonical assertions, including
  stale open/error callbacks, duplicate completion, late malformed Blob delivery,
  and old/new sent/received Goodbye classification. Candidate lifetime ownership
  guards and per-socket close state pass36 JS/WASM tests. Failed handshake behavior
  remains unchanged. The initial CLOSED-to-OPEN mock transition was corrected;
  it is not claimed as a production bug.
- Package-shaped candidate integration adds143 discovery cases, retains every
  existing MCP suite, repairsfive request-start barriers, and includes the complete
  WebSocket source/test inventory in mutation and browser verification/coverage
  selectors. All1788 MCP tests, clean package analysis and150 tooling checks pass
  (one existing conditional skip). Three inventory assertions fail before wiring.
  Five selected browser timeout controls andfour selected AS error controls now
  finish with explicit assertions plus other errors; both baselines pass. Do not
  retroactively credit them to completed full campaigns.
- Stage-one candidate JS measurement passes at client2697/2779 (97.05%) and
  core7391/7695 (96.05%), with162 unmeasured sources and WebSocket99/99 mapped
  lines. It predates the lastfive browser assertions; no WASM line score is claimed.
  Final browser session98279 is terminal, exit0:3352 core/2602 client JS tests,
  client2697/2779 (97.05%), core7392/7695 (96.06%), unchanged frozen inputs.
  New full62-mutant browser/session46295 and447-mutant discovery/session32022
  runs use that separately frozen candidate checkout; both baselines pass.
- Fresh MCP-only VM collection/session68399 passes1788 tests and measures
  authorization_discovery.dart at444/444 lines without module ignore annotations.
  Input hashes match. Evidence: discovery177-candidate-final/lcov-final.info;
  this does not replace whole-client VM or complete mutation measurements.
- Canonical code remains088323d6. Cell2450 alone owns native HTTP session8963 and
  queues Fast175 after terminal passing baselines/input hashes. Do not start a
  competing native user. After Fast175, promote the validated candidates and the
  pending Work174 benchmark cleanup fix, run canonical Verify and fresh complete
  affected measurements, then bundle these notes with implementation. Evidence,
  candidate recovery artifacts and exact handles: coverage177-probes/EVIDENCE.md.
  Keep PR93 draft, no merge/publication/version changes, full98%/95% goal active.

### Work175 Browser Measurement And Isolated Oracles

- Full Work172 VM/packaging collection is terminal with passing frozen inputs:
  client92.73%, router89.05%, other package results unchanged; packaging97.20%.
  Keep 59 library and 12 packaging sources unmeasured, not implicitly covered.
  Fresh browser175-current passes existing floors at client96.29% and core96.01%,
  with 162 unmeasured sources. WASM test success is not measured WASM coverage.
- The ignored coverage175-probes contains 90 passing ownership/direct-metadata
  tests and two readiness-fixture copies retaining all 19 existing tests. Requests
  rejected before server barriers now fail explicit assertions rather than hang.
  Fifteen exact former survivors fail assertions only; six selected former-timeout
  controls finish with assertions (two pure, four mixed). Original/restored control
  baselines pass. Preserve original and corrected control logs; do not upgrade the
  still-running complete discovery campaign with later candidate tests.
- Seventeen browser WebSocket lifecycle tests cover failed handshake, receive
  before open, normal/abnormal close, sent/received Goodbye and malformed frames
  with JSON/MessagePack/CBOR. JS and WASM pass after correcting the hybrid harness
  to accept numeric ports on both runtimes. Final JS mapped-line coverage is79/79
  for the implementation, not package coverage. A complete49-mutant isolated
  WebSocket campaign/session19457 has a passing baseline; no final score yet.
- Canonical production/tests remain frozen. Native HTTP session8963 belongs to
  supervisor cell2450, which will inspect terminal baselines/input hashes before
  starting Fast175. Discovery session79902 remains separate. After the relevant
  owners finish, promote the late-session cleanup fix and prepared discovery/web
  tests, update complete mutation inventories and browser selectors, run Verify,
  and repeat complete affected measurements. Keep bookkeeping uncommitted until
  bundled with implementation; no merge/publication/version change.

### Work172 HTTP Context And MCP Discovery Regression Matrices

- Fast172 passes before canonical edits. Promote 26 HTTP-context tests and 181
  discovery tests. All 207 focused tests and analysis pass. Cases assert exact
  bytes, copying, final/progressive wire state, callback order, completion,
  malformed descriptor recovery and concurrent response isolation; metadata and
  challenge boundaries, byte limits with multibyte text, and exact fallback URLs.
- Two failing inventory contracts reproduce missing complete targets. The new
  client-mcp-discovery-vm target includes all MCP consumer tests and all 447 AST
  mutations. Router-http-context-vm includes all 275 AST mutations plus existing
  request-body, runtime and native integration suites, with native artifact
  requirements and per-file isolation. No operator exclusions, score waivers or
  threshold reductions. Tooling passes 143 tests with one existing conditional
  skip. Pure discovery measurement is 439/444 (98.87%) lines; this does not replace
  full package/runtime coverage.
- The discovery campaign/session79902 is live with passing baseline. Preserve
  its inputs; no final score is claimed. Verify172/session66326 passes, including
  native and Chrome/WASM suites; frozen-input checks pass. Supervisor cell2363
  completed vm172-current/session60878 and launched native HTTP-context/session8963
  after releasing the coverage native window. Cell2363 is terminal; cell2450 now
  supervises the native campaign. Keep live processes, do not duplicate them. The full 98%/95% objective
  remains incomplete, including unmeasured files and browser/native/app scopes.
- Work171 workload evidence is now complete: 205/343 assertion-backed (59.77%),
  versus Work167's 154/339 (45.43%). There are 532 generated, 79 survivors, 30
  timeouts, 189 compile errors and 29 uncredited error-only detections, no waivers.
  Both baselines, independent classification audit and source/native hashes pass.
  The 95% assertion gate still fails; retain bench171-workload-mutations.
- Follow-up probes remain ignored, not canonical. Four late-discovery tests pass;
  dropping late abort or owned-client close causes two assertions each, with no
  timeout/error credit. Six workload diagnostic tests pass and two new assertions
  reproduce sessions leaked when opening succeeds after the workload deadline.
  An isolated late-session cleanup fix passes 13 tests, including bounded cleanup,
  error containment and no double-close. Promote only after review and a fresh
  baseline; current complete campaign scores do not include this candidate.
- Routine local reviews were checked against source and executions. Suggested
  changes based on missing exports, missing FFI setup in deliberately pre-FFI
  tests, or path-order races were not substantiated. The GLM judge endpoint was
  independently unreachable for the isolated cleanup candidate; its review and
  final canonical verification remain pending.

### Work171 Deterministic Buffer Assertions And Required HTTP Gate

- Fast171 passes before promotion. Eight dedicated event-buffer tests and four
  legacy cases use explicit microtask completion assertions, preserving the 11
  previous cases and adding live nonmatching-event FIFO/replay coverage. The
  direct fake_async dev dependency avoids transitive test dependencies. No real
  or fake deadline is used as an assertion substitute.
- Combined negative controls complete for 15 former timeout mutations: 11
  assertion-only, two mixed and two error-only, with zero timeouts. Error-only
  results remain uncredited. All 111 focused tests and final analysis pass.
- Two canonical pre-change contract failures prove that HTTP mutations were
  absent from CI and missing evidence could pass its audit. The complete HTTP
  target now runs with the unchanged default 95% gate and always-uploaded
  artifacts. The deployment audit requires it and rejects missing, queued,
  in-progress, failed, cancelled and skipped evidence. All 102 tooling tests pass.
- The fresh complete HTTP campaign passes at 56/58 assertion-backed detections
  (96.55%), 90 generated, two survivors, 32 compile errors, no timeouts, no
  error-only credit and no waivers. Original/restored baselines and independent
  audit pass. Its recorded target inputs match the final code. Evidence is in
  bench171-http-mutations under out/regression-coverage-2026-09-15.
- Verify171 passes, including 1307 benchmark, 3894 router, 3343 core WASM and
  2568 client WASM tests. Its final frozen-input checks pass. Session72541 and
  cell2234 are terminal; the complete 532-mutation workload campaign/session95122
  is now terminal. Its audited 59.77% assertion score and remaining failures are
  recorded above. Logs are retained in coverage171-verification. Check exact-head
  hosted evidence after pushing; keep the full goal active and PR #93 draft.

### Work170 HTTP Assertion Gate And Scenario Copy Matrix

- Fast169b passes before promoting the corrected startup/EOF fixture and 37
  scenario-copy tests. The copy matrix independently checks all 25 fields,
  nullable clearing, retention, source immutability and false/zero overrides;
  all 25 separate ignored-override controls fail assertions. Complete mutation
  wrapper/support inventories and their exact tooling contract include it.
- All 130 focused tests, package analysis and 73 tooling contracts pass. The
  complete HTTP campaign passes 95% at 56/58 (96.55%) assertion-backed detections:
  90 generated, two survivors, 32 compile errors, zero timeouts, zero error-only
  credit and no waivers. Both baselines and independent audit pass. The nine
  prior fixture timeouts now fail explicit assertions; prior lifecycle controls
  still detect the original bugs. Evidence: bench170-http-mutations.
- Verify170 passes, including 1306 benchmark, 3894 router, 3343 core WASM and
  2568 client WASM tests. Frozen source/test hashes match; cell2171/session77450
  is terminal. Logs are retained in coverage170-verification. Isolated
  coverage171-probes has eight passing microtask delivery/error tests and four
  passing legacy replacements. Its 15 selected controls yield 13 assertion-backed
  and two error-only failures, no timeouts. Error-only cases are uncredited.
  Promote both suites with a direct fake_async dev dependency, preserving all
  other tests, before remeasuring the complete workload target. Require the
  now-passing HTTP gate in CI and its exact deployment-audit contract. Keep all
  component/runtime gaps in scope; no final milestone completion is claimed.
- The two remaining HTTP survivors concern numeric-host argument representation
  and private configuration-list growability; neither is waived. The passing
  HTTP target is not completion of the benchmark component or the wider goal.

### Work169 HTTP Lifecycle And Workload Timing Assertions

- Fast169 passes before promotion of nine tests: controlled HTTP shutdown and
  rollback, transport-error classification, and independent millisecond/byte
  accounting for authentication, RPC, publish-ack and subscription/registration
  cycles. All 166 focused tests, clean package analysis and 73 tooling contracts
  pass. Both suites are included in the complete mutation inventories.
- The complete HTTP campaign and independent audit report 47/58 assertion-backed
  detections (81.03%), two survivors, nine timeouts, 32 compile errors and no
  waivers/error-only credit. Both baselines pass. Three previous survivors are
  detected, but nine configuration/early-response mutants expose fixture waits
  for callbacks that cannot occur. Preserve these outcomes instead of upgrading
  timeouts to assertions. Evidence: bench169-http-mutations.
- Verify169 passes, including browser WASM tests, and frozen inputs match.
  Cells2078/2091 are terminal. The follow-up startup/EOF candidate and its
  controls are promoted and remeasured in Work170; keep the original HTTP169
  evidence rather than retroactively attributing its timeouts to assertions.
- Work168 fed2cc82 is pushed and PR93 updated. CI35543464622, package35543464626,
  image35543523851, profile35543524908 and native dry-run35543587393 are queued.
  Strict hosted audit remains non-green with no demonstrated hosted test failure.
  Keep the full scope and 98%/95% gates intact; no merge/release/version change.

### Work168 File Registration And Cleanup Ownership

- Fast168 passed before promotion. Twenty-six tests cover file receiver deadlines,
  late success/error/cancellation ownership, all-resource cleanup, primary-error
  preservation, actual generated bytes, latency units, in-flight capacity and
  shared HTTP listener routing. Eight canonical pre-fix failures are assertions,
  not converted deadlines or crashes. The implementation bounds registration,
  cancels late resources, attempts every cleanup, and preserves the first relevant
  failure without logging exception data. Public API and wire behavior stay intact.
- All 182 focused tests, clean benchmark package analysis and 73 verification
  tooling contracts pass. The four new file suites and shared-listener test are
  included in the complete mutation inventories. The complete HTTP campaign now
  independently audits 53/58 assertion detections (91.38%), with both baselines
  passing, five survivors, 32 compile errors, no error-only detections and zero
  waivers. The 95% gate still fails; input hashes pass. Evidence is retained in
  bench168-http-mutations. Verify168 passes, including 3343 core WASM and 2568
  client WASM tests. Fresh complete repository VM/packaging coverage passes at
  vm168-current: benchmark 2307/2322 (99.35%), workload 1249/1262 (98.97%),
  client 92.09%, router 88.84%, core 94.34%, MCP 96.13%, auth server 100%.
  Measured packaging is 765/787 (97.20%), with 12 sources unmeasured. The full
  98% audit still fails; 59 library sources and external scopes lack evidence.
  Passing WASM tests are not measured coverage. Source/test/native hashes pass.
  Do not attribute Work167 workload scores to this new source/test
  snapshot; the full goal remains active.
- Cell2011, Verify168 and coverage/session59965 are terminal and release the
  native window. Fast168 and the HTTP campaign are complete. Retain their final
  logs and hashes with this implementation bundle; check the exact-head
  deployment chain after pushing.
- Nine isolated follow-up tests at coverage169-probes pass: controlled real-HTTP
  parser shutdown/rollback/disconnect tests plus independent latency and byte
  accounting for authentication, RPC, publish-ack and subscribe/register cycles.
  Three HTTP and five individual latency mutation controls fail by assertions,
  not deadlines or crashes. They are not complete campaign scores or canonical
  tests; promote after fresh test-fast, then collect complete affected campaigns.
- The complete Work167 workload campaign independently audits 154/339 assertion
  detections (45.43%), raw 183/339 (53.98%), 120 survivors, 36 timeouts, 181 compile
  errors and zero waivers. Both baselines and final hashes pass; 95% fails.
  Cell1935 and audit session61299 are terminal. Preserve their raw evidence under
  bench167-workload-mutations, rather than rerunning or narrowing the inventory.
- Isolated selected controls prove the new file assertions detect byte corruption,
  excessive active transfers and incorrect latency units. They are diagnostic
  evidence, not a complete mutation score. Results assert unordered iteration
  identities because concurrent completion order is not launch order. The GLM
  endpoint was unavailable; routine review identified the reproduced cleanup bug,
  while unsupported advice to weaken assertions was rejected against source/tests.

### Work167 Malformed Requests And Workload Failure Assertions

- Fast167 passed before promotion. Thirty real-HTTP malformed/auth-order/recovery
  tests reproduce 18 canonical assertion failures before the narrow parser fix.
  Malformed UTF-8 and form escaping now return HTTP 400 inactive JSON without
  input reflection; authorization still runs first. Thirteen workload regressions
  verify chunk-count validation, timeout failure modes, missing IDs, diagnostics
  and cleanup. All 96 focused tests, analysis and 73 tooling contracts pass.
- Complete HTTP mutation campaign: 90 generated, 58 viable, 51 assertion kills
  (87.93%), two error-only detections, five survivors, 32 compile errors, no
  waivers. Raw detection is 53/58 (91.38%). Both original/restored baselines pass
  and the independent audit passes; the 95% gate fails. New parser branches add
  four viable candidates, including a surviving non-parse-error rethrow guard.
  Do not exclude it or count bind crashes as assertion kills.
- Verify167 passes, including 1234 benchmark, 3894 router, 3343 core WASM and
  2568 client WASM tests. Fresh complete parent/child benchmark coverage is
  2292/2307 (99.35%), workload 1234/1247 (98.96%), with all measured library
  source files above 98%. Ten real child reports and frozen input/native hashes
  pass. The full scope audit still fails on absent packages/runtimes; the
  exports-only barrel is not fabricated as covered. Cell1891 is terminal.
- Cell1935 completed the full workload mutation campaign and released its native
  window; see Work168's terminal audit summary. Initial cell1932 stopped
  before creating a campaign due to missing CONNECTANUM_NATIVE_LIB; the corrected
  launch explicitly reused the verified artifact without rebuilding it. No hosted
  pass is claimed.
- Separate ignored follow-ups pass: one shared-listener/route test with two
  selected equality mutants rejected by assertions, and nine real generated-file
  integrity/cleanup tests. They do not contribute to Work167's scores. Promotion
  steps, hashes and review checks are in coverage167-probes/EVIDENCE.md. After
  the frozen window ends, integrate these with fresh verification and whole-source
  campaigns rather than applying historical mutation scores to new tests.

### Work166 Child VM Coverage And Boundary Mutation Evidence

- Fast166 passed before canonical changes. Added opt-in child VM instrumentation
  to the existing real-process native-build matrix and wired raw child reports
  into bin/test-coverage. Direct workspace collectors retain VM service auth,
  loopback ephemeral binding, the original build deadline and exact output.
  Report validation, atomic exclusive creation, process errors, malformed data,
  timeout cleanup and a real process-reaping control pass 41 helper tests.
- Promoted 18 HTTP configuration and nine transport-ranking tests with complete
  mutation support inventories. Analysis and 73 tooling contracts pass.
  Verify166 passes, including 1191 benchmark, 3894 router, 3343 core WASM and
  2568 client WASM tests. Full parent/child benchmark VM coverage is 2272/2301
  (98.74%), with runner 180/180 (100%) and workload still 1220/1247 (97.83%).
  The complete coverage audit still fails; missing packages/runtimes and the
  exports-only barrel are not claimed as covered.
- Fresh complete campaigns and independent audits: transport 33/34 strict
  assertion-backed kills (97.06%, 30 assertion-only/three mixed, one survivor,
  eight compile errors); HTTP auth 48/54 (88.89%, raw 50/54, two error-only
  detections, four survivors, 32 compile errors). Both baselines pass; no
  waivers or timeouts. Only the transport target clears 95%. Native/source/test
  hashes match. Evidence: bench166-final, bench166-boundary-mutations and
  coverage166-verification in out/regression-coverage-2026-09-15.
- Local Qwen reviews were independently checked. Atomic output ownership was
  hardened with a competing-writer test; malformed diagnostic decoding does not
  mask exit failures, and pipe failures still propagate. The separate GLM
  endpoint is unavailable. Hosted evidence remains pending, not green.
- Next, after a new baseline, promote the isolated malformed HTTP request fix:
  two pre-fix assertion failures, 55 passing candidate tests including exact
  HTTP 400 inactive JSON and successful subsequent authentication. The source
  currently leaks FormatException/ArgumentError from its async request handler.
  Also promote 13 passing workload failure probes, then recollect complete
  campaigns rather than assigning old scores to new tests. See
  coverage166-probes/EVIDENCE.md for pinned inputs and the unsuccessful
  force-close fixture that must not receive regression/mutation credit.
- Keep the full goal active and PR #93 draft. No merge, version change or
  publication. All Work166 verification/coverage/mutation processes are terminal.

### Work165 Integrated Benchmark Failure Regressions

- Fast165 passed before canonical edits. Runner163 completed, both baselines and
  final input/native hashes pass, and its independent audit reports 26/72
  assertion-backed detections (36.11%), 21 error-only detections, 25 survivors,
  17 compile errors and no timeouts/waivers. Its 95% gate fails.
- Promoted HTTP startup rollback, replay FIFO restoration, and joint pub/sub ACK
  and delivery error ownership. The canonical pre-fix run reproduces all 11
  assertion failures. The complete benchmark suite now passes 1123 tests;
  package analysis and all 72 verification-tooling contracts pass.
- Added native runner counter/latency/scheduling assertions and six worker
  handoff controls. No change to WAMP wire behavior or public APIs.
- Full-source mutation targets now include all promoted boundary suites plus
  HTTP auth and transport target modules. Their first complete audited scores
  are 40/54 (74.07%) and 28/34 (82.35%) assertion-backed kills, with raw detections
  42/54 and 30/34. Retain compile errors, test errors and survivors separately;
  no waivers, both 95% gates fail. Evidence: bench165-boundary-mutations under
  out/regression-coverage-2026-09-15.
- Verify165 passes including 3894 router, 3343 core WASM and 2568 client WASM
  tests. Full benchmark VM library coverage passes all 1123 tests and measures
  2260/2301 lines (98.22%), versus 2189/2296 (95.34%). The complete target audit
  still fails: runner 168/180 (93.33%) and workload 1220/1247 (97.83%) miss
  per-file floors, and absent other packages/runtime scopes remain unmeasured.
  The sole unmeasured benchmark library path is its exports-only barrel.
  Do not credit CLI, Rust/FFI or browser coverage from this library-only report.
- Supervisor cell1759 is terminal; frozen source/test and native hash checks
  pass. Follow-up HTTP configuration (18 cases) and transport-ranking (nine)
  tests pass as ignored probes; their assertions are not credited to the frozen
  campaigns. Promote them with inventory contracts, strengthen remaining
  runner/workload assertions, then recollect whole-target mutation evidence.
- A narrow local review was checked independently: eagerError does not cancel
  Future.wait inputs or delay the first error; success still requires ACK and
  all deliveries. Replay restores a local queue in FIFO order. No demonstrated
  HttpServer.close failure justifies speculative injectable-server APIs. GLM's
  separate endpoint is unreachable. Whole-goal completion remains unproven.

### Work164 Isolated Failure Ownership Regressions

- Preserve the live full runner163 mutation campaign and its frozen root/native
  inputs. All new source/test experiments are ignored copies under
  `out/regression-coverage-2026-09-15/coverage164-probes/`.
- Reproduce partial HTTP auth harness bind rollback failure for one and three
  earlier listeners. Both canonical cases fail rebind assertions before isolated
  cleanup-on-failure candidates; 32 candidate tests pass, including retry.
- Reproduce replay matcher data loss at the first/middle/last queued event.
  Preserve synchronous exception behavior and FIFO while restoring the scanned
  prefix. Seven candidate tests pass versus three canonical assertion failures.
- Reproduce pub/sub errors escaping while ACK is pending, or after synchronous
  and asynchronous publish failure. Candidate Future.wait owns ACK and delivery
  errors together and fails promptly without abandoning secondary errors.
  Six canonical assertion failures become 12 passing cases, including two-peer
  success, ACK/event ordering, metadata forms, error identity and payload release.
- The combined candidate/boundary matrix passes 292 tests, including 60 existing
  workload tests, 50 sample, 109 scenario and 22 transport-target cases. Scratch
  analyzer exits zero with dependency-scope informational diagnostics, not a
  clean package analyzer claim. Frozen source/test and native hashes still match.
- Qwen review leads were checked against the behavior tests; its FIFO reversal
  and Future.wait secondary-error claims are invalid. Add the useful mixed
  payload-delivery failure control. Keep candidate evidence distinct from
  package verification, and promote only after the live campaign is terminal.
- No canonical implementation/test edit, commit, publication or version change
  in Work164 yet. After promotion, run fresh package analysis, coverage, bin/verify
  and full target campaigns; older mutation scores do not describe these tests.
  Evidence.md records commands, caveats and promotion steps. The whole 98%/95%
  goal remains incomplete; GitHub's 74 exact-head checks remain queued.
- Investigate worker survivors without treating unexplored guards as equivalent.
  A six-position microtask handoff/close probe passes on canonical code; the
  copied lifecycle suite passes 36 cases. The suspected hang is not reproduced,
  so no worker fix or waiver follows. GLM is independently unavailable and Qwen
  did not supply a concrete reachable counterexample. Final scratch analysis
  has 46 dependency-scope info diagnostics; worker163 scores remain unchanged.

### Work163 Conservative Deadline Accounting

- Two classifier negative controls reproduce missed deadlines: the exact legacy
  fixture's Expected/Actual failure and throwsA wrapping an actual TimeoutException.
  Reject both as assertion kills; preserve genuine business-text assertions.
- Add opt-in historical kill-to-timeout correction with original report/log hashes,
  original summaries/statuses and conservative gate recomputation. Default audit
  rejects mismatches; opt-in still rejects crashes and inconsistent input scores.
  Never overwrite the source report or earlier audit files.
- Make the fixture throw typed TimeoutException. Its type regression fails before
  the change and passes after. All 47 focused tests and analysis pass. The complete
  tooling suite has 66 passing tests plus one Linux-only skip on macOS, including
  real Dart reporter wrappers. Fast163 and Verify163 passed, including WASM tests.
- Canonical deadline-corrected-audit.json results: historical worker 15/69 (21.74%),
  runner 21/72 (29.17%), workload 134/338 (39.64%). Thirteen worker outcomes are
  reclassified, zero runner/workload outcomes. These do not describe newer tests.
- Verify162 completed before these changes; its bench run passed 878 cases and
  measured 2189/2296 (95.34%). The following hash check stopped its supervisor
  before a stale runner campaign could start. Both old supervisors are terminal.
  Preserve raw/partial campaigns and collect fresh final evidence after review.
- Focused companion gate review is complete and independently checked; its
  contradictory opening finding is rejected by the AND-gate logic, explicit
  historical gate copy and single-read log hashing. GLM remains unavailable.
  Further canonical replays of lifecycle154, auth135, ci143 remote/MCP, remote144,
  base64-153 VM/JS, msgpack152 JS and meta-cache145 VM/JS find zero additional
  deadline corrections. The ci143 MCP campaign remains incomplete.
- Fresh worker163 coverage passes 37 tests and measures 209/209 worker lines,
  still VM/POSIX-only. Full bench163 coverage passes 879 tests and measures
  2189/2296 (95.34%). Its 98% target audit still fails; other packages/scopes are
  not measured by that report. Source/test and native hashes match. Cell1590
  completed verification/coverage and owns the full runner mutation campaign;
  cell1591 owns the independent fake-child 85-candidate worker campaign. Both
  campaigns remain active, not stalled or restartable.
  Freeze: /tmp/connectanum-coverage163-frozen-inputs.sha256; logs/manifests retained
  in coverage163-verification. Final mutation results are pending. Bundle this
  bookkeeping with the implementation commit; keep the milestone incomplete.
- Implementation 5c56a12b is pushed. Cell1591 completed worker163: 85 candidates,
  69 viable, 22 assertion kills (19 pure, three mixed), four error-only detections,
  37 timeouts, six survivors and 16 compile errors. Both baselines pass. Raw
  detection 26/69 (37.68%); strict/adjusted assertion 22/69 (31.88%), no waivers.
  Independent audit and input hashes pass; the 95% gate fails. Cell1591 is terminal.
  Cell1590 still owns the full 89-candidate runner campaign with a clean baseline.
  Exact-head CI35531155716/35531153071, package35531155711/35531153050,
  image35531168113 and profile35531169225 are queued; all 74 PR checks are queued.
  Strict audit exits1 for pending evidence and feature-branch protection, not a
  demonstrated test failure. PR #93 is updated and remains draft/unmerged; no
  publication or version change. Notes stay uncommitted for the next code bundle.

### Work162 Build Pipe Drain And Worker Assertions

- Priority correction: fixture polling deadlines and TimeoutException values
  wrapped by throwsA can be misclassified as assertion kills. Negative controls
  in coverage162-probes reproduce both. Supplementary replay changes 13 Work161
  worker outcomes to timeout (15/69 = 21.74% conservative); original 40.58% strict
  claim is withdrawn. Work160 runner/workload scores are unchanged by this replay.
  Correct the canonical classifier and fixture, regression-test them, re-audit
  old reports and rerun affected campaigns. Do not modify original raw evidence.
- Fast161/Verify161 passed on the pre-edit snapshot. Promote the isolated fake
  cargo repro into ten public BenchmarkRunner tests: six controls pass and four
  large-stderr cases hang before production changes. Drain both pipes concurrently;
  all ten now pass. Preserve byte order/non-UTF-8 data, exact exit metadata,
  arguments, cwd and disabled-build behavior. POSIX scope is explicit.
- Child probe failures remain test errors; timeouts/crashes get no mutation
  assertion credit. A missing router config prevents accidental native loading.
  Parent-only coverage does not measure the child build path; keep that gap
  visible until independently instrumented.
- Strengthen worker survivor assertions for logger identity, each close future,
  late diagnostics, file/package/direct launch cwd and relative file paths.
  All 46 focused cases and analysis pass. Seventy-one tooling contracts pass.
- Extend the full runner mutation target's test/support inventory; do not narrow
  its production scope. Cell1543 completed Verify162 and full bench coverage;
  changed classifier-test hashes stopped its planned mutation phase.
  Cell1544's worker campaign was deliberately interrupted after 30/85 outcomes
  (exit130, complete=false) due to the measurement defect. Preserve its raw logs,
  the frozen inputs and native reservation;
  do not duplicate these jobs. Work162 is uncommitted; 98%/95% is not achieved.

### Work161 Worker Lifecycle Ownership

- Preserve Work160's isolated native campaign and reserve its native test window.
  The preceding fast test and final Verify160 passed before production edits.
- Reproduce 11 failures in 21 new fake-process lifecycle cases before changing
  production code. Startup races, close during Process.start, stale cleanup,
  concurrent scenario ownership, EOF and UTF-8 decode failures are observable
  through public operations, independent child PID/request markers and reaping.
- Give each generation its own launch/readiness, response, subscriptions and
  close completion. Serialize scenarios without reusing their native runtime.
  Explicit close invalidates queued operations and pending starts. A separate
  failing close-during-cleanup test drives the additional startup epoch guard.
- Final focused matrix: 32 tests pass and 209/209 worker source lines are covered.
  Keep VM/POSIX fixture scope explicit; this is not whole-package, Windows or
  native Rust coverage. All 71 verification-tool contracts and analysis pass.
- Controlled deadlines fire only the configured readiness/shutdown timer after
  independent OS child barriers. This avoids startup timing flakiness; actual
  process creation, pipe failures, signal delivery and reaping remain real.
- Complete 85-candidate worker campaign originally recorded 28/69 (40.58%) kills, 13 survivors,
  24 timeouts, four error-only detections, 16 compile errors. Both baselines and
  independent audit passed under the old classifier, but the strict score is
  withdrawn by Work162's deadline audit. No waivers; 95% gate fails. Its fixtures do not load the
  native library. Keep its frozen tests and raw evidence distinct from follow-ups.
- Production and test reviews were attempted locally. Completed Qwen findings
  are rejected after checking synchronous ordering, caller-visible errors,
  awaited exit futures, existing timeout guards and Process.killPid behavior.
  Earlier token-limited reviews remain incomplete, and GLM is unavailable.
- Work160's native campaign and both independent audits completed; frozen hashes
  match. Fast161 and Verify161 exit 0, including browser WASM tests. Supervisor
  cell 1462 completed final benchmark collection: all 864 tests pass, covering
  2189/2295 measured lines (95.38%). Frozen input and native hashes still match.
  The benchmark-only audit fails 98%; other packages are absent, not measured.
  Implementation 994fc7e9 is pushed. PR #93 remains draft/unmerged; exact-head
  CI/package/image/profile checks are queued. The strict deployment audit fails
  pending evidence and feature-branch protection, not a proven test failure.
  The complete per-component/runtime 98%/95% milestone remains incomplete.

### Work160 Benchmark Factories And Runner Evidence

- Fast160 passes before repository edits. Add independent wire peers for all
  Dart/native transport/serializer combinations, TLS, ticket rejection, payload
  preservation and owned provider disposal. Explicit defaults and independent
  benchmark-key decoding strengthen assertion-based mutation detection.
- Expand real YAML runner coverage to exact six-sample/102-byte accounting,
  dry-run/no-load distinctions and CLI requirements/defaults. Focused suites have
  66 factory and 18 runner cases. The reversed file order fails before native
  client runtime teardown and passes afterward; keep that negative control.
- Add a complete runner mutation target and extend the workload target's hashed
  support inventory and required native artifact. Seventy tooling contract tests
  pass after updating the stale inventory expectation exposed by first verify.
- Final full benchmark-only collection: 2118/2254 (93.97%), with all 836 tests
  passing. This is not a new whole-workspace VM score. Final bin/verify exits 0,
  including browser WASM tests; frozen source/test hashes match. The complete
  89/519-candidate campaigns are running in isolated workspaces (session 51979),
  with the native test window still reserved. No completed mutation score yet.
  The pre-teardown campaign was deliberately interrupted, retained without a
  completed score, and will not be attributed to the final test snapshot.
- Work154 completed its original campaign and independent audit. Historical
  strict scores are Invocation VM 91/108, Invocation JS 92/108 and Session JS
  222/460, all below 95%. Timeouts and error-only outcomes receive no kill credit.
- A minimal public NativeWampWorker.start concurrency repro produces two child
  processes (expected one); both are cleaned up. Next implementation work should
  make startup and old-exit/pending ownership generation-safe and cover failure,
  restart and cancellation with fake child processes. Preserve this pre-fix
  evidence under coverage160-verification; it does not load the native library.
- Evidence root: out/regression-coverage-2026-09-15/coverage160-verification;
  bench160-current is initial coverage, bench160-final is reserved for the final
  snapshot, and bench160-final-mutations is the final campaign output.

Work160 is pushed as 67092fc9. All 74 PR checks are queued, and strict hosted
audit exits 1 for pending evidence/feature-branch protection. Exact-head CI
35525099435/35525096784, package 35525099454/35525096726, image 35525141697 and
profile 35525142318 are already dispatched; do not duplicate them. The complete
runner target records 21/72 (29.17%) assertion-backed kills: 29 survivors,
22 error-only detections, 17 compile errors, clean before/after baselines.
The workload target also completed: 134/338 (39.64%) strict kills, 146 survivors,
22 timeouts, 36 error-only detections, 181 compile errors. Both baselines and the
independent audit pass; the native artifact is unchanged. These are not Work161
snapshot results. All three benchmark targets still fail the 95% assertion gate.

A separate public BenchmarkRunner.run repro with controlled fake cargo confirms
a stdout/stderr pipe deadlock. Preserve coverage162-probes and its failed log;
no real native artifact is loaded or built. After Work161's frozen verification,
drain build streams concurrently and promote the six-case fake-build matrix:
three controls pass and three stderr-backpressure cases fail. The fixture waits
for PROBE_READY and the fake cargo PID before imposing operation deadlines;
zero-byte streams do not call macOS head with an invalid zero count.

### Work159 Active MCP Stream Failure Isolation

- Fast159 passes before edits. Add 23 public-router cases for active resource,
  catalog and heartbeat failures, throwing diagnostic observers, secondary close
  failures, healthy retained owners, last-owner WAMP unsubscribe, bounded
  replacement admission, canceled-but-queued heartbeats, notification opt-outs,
  and exact ACK/completion frame limits (limit-1, limit, limit+1). The focused
  41-case matrix and analyzer pass. A frozen pre-fix replay of b9378544 fails
  eight assertions with no test errors.
- Active write errors now initiate an asynchronous report-and-close operation
  whose finally guarantees cleanup. Errors remain observable after cleanup,
  without interrupting fanout or catalog refresh. Separate the low-level checked
  stream write from the synchronous admission diagnostic wrapper to avoid
  catching/reporting the observer's own exception twice.
- The first complete 38-candidate probe records 14/29 assertion-backed kills,
  9 timeouts, 6 survivors and 9 compile errors. Retain it unchanged. Strengthen
  public metadata barriers, notification selection and exact ACK-boundary tests;
  rerun the full selected inventory on the final test snapshot. No historical
  outcome is attributed to the changed tests. Whole-source inventory 2308 remains
  visible; this is not a whole-router mutation percentage.
- Three candidate equivalences are individually documented and source-hash
  pinned: two discarded private activation return values and one unmodified
  loop-copy growable flag. Do not waive the response-limit guard: public route
  options are a caller-provided Map, so a stable-limit assumption is insufficient.
- Qwen planning and production/test reviews were completed; reject suggestions
  to weaken exact error assertions or make the injected stream leak native
  resources. GLM was checked independently and unavailable. Preserve review
  triage with the evidence. The controlled clock is scoped to router startup
  and intercepts only 15-second periodic timers; real HTTP/WAMP still proves
  delivery and ownership.
- Fresh JS159 exits 0: core 7388/7695 (96.01%), client 2651/2753 (96.29%). All 162
  unmeasured sources remain visible and the 98% target audit fails. Full
  Verify159 exits 0, including 3894 router, 3343 core WASM and 2568 client WASM
  tests. Frozen inputs match. Fresh VM159 starts after verification's native
  consumers; the native-library hash matches. Serialize native consumers;
  preserve the isolated older Work154 campaign. The full 98%/95% milestone is active.

VM159 library coverage completes at 38964/42685 (91.28%), including router
17222/19391 (88.81%); other package scores are unchanged. The 98% target audit
fails and 59 unmeasured sources remain visible. Full VM159 exits 0. Packaging
remains 765/787 (97.20%), with 12 unmeasured sources and a failing 98% audit.
All native tests passed; after-test source/native hashes match and the shared
native window is released. Final measurement input hashes match.

Final 38-candidate probe completes: 22 assertion-backed kills (8 pure, 14 mixed),
3 timeouts, 4 survivors, 9 compile errors. Raw assertion score 22/29 (75.86%);
three individually hash-pinned equivalences yield 22/26 (84.62%) adjusted. No
error-only detections or timeout credit. The notification opt-out bypass and
ACK exact-limit mutations now fail assertions. The response-limit guard remains
unwaived because callers can supply mutable route options. The three remaining
timeouts suppress ACK/notification delivery; they are not assertion kills.
Both baselines, independent log audit and frozen source/test/native hashes match.
The initial and final snapshots remain separately auditable; no 95% claim.

Evidence: mcp159-live-probe (initial snapshot), mcp159-live-final-probe,
js159-current and coverage159-verification under
out/regression-coverage-2026-09-15.

Implementation `235b3faf` is pushed; PR #93 remains draft/unmerged. Exact-head
CI runs 35522595419/35522592735, package dry-runs 35522595435/35522592722,
explicit image dry-run 35522602053 and profile benchmarks 35522603252 are queued.
All 74 PR checks are queued. The strict audit exits 1 on pending/unstarted jobs
and feature-branch protection, not a proven test failure. Preserve these run IDs;
do not duplicate dispatches. VM159 and packaging formatting exited 0. Post-push
bookkeeping waits for the next code bundle. The complete coverage goal is active.

### Work158 MCP Subscription Admission Ownership

- Fast158 passes before edits. Sixteen public HTTP/WAMP cases cover unsupported
  and native stream-open errors, acknowledgment add/close errors, diagnostic
  callbacks that throw, and an existing healthy owner sharing the resource.
  A pinned replay of8698b3d0 produces eight assertion failures. After the fix,
  all sixteen pass: exact diagnostic order, failed-stream closure, public WAMP
  lookup/count, bounded listener recovery, and notification subscription IDs.
- Always release admission preparation if stream open/reporting throws. Roll
  back registered ownership if acknowledgment/activation fails. Run unused WAMP
  resource cleanup even when close-error reporting throws. Preparation release
  is explicitly idempotent; callbacks remain observable and no wire API changes.
- Complete25-candidate selected-region probe:7 assertion-backed kills (3 pure,
  4 mixed),2 error-only detections,6 timeouts,4 survivors,6 compile errors.
  Raw detection47.37%, strict assertion7/19 (36.84%), no equivalence waivers.
  Preserve every outcome. Source inventory2312 remains visible; this is not a
  whole-router campaign. Baselines, independent log audit and input/native
  hashes agree. Surviving private return values and response-limit boundaries
  need individual investigation; no passing95% mutation gate is claimed.
- Qwen planning/two reviews completed. Source inspection disproves double
  release and nondeterministic synchronous diagnostic-order claims. Later
  heartbeat/fanout observer failures remain distinct coverage work. GLM was
  independently checked and unavailable. Review triage is retained with evidence.
- Fresh JS158 exits0: core7388/7695 (96.01%), client2651/2753 (96.29%), with162
  unmeasured sources and a failing98% audit. Full Verify158 exits0, including3871
  router,3343 core WASM and2568 client WASM tests. Final frozen inputs match.
  Fresh VM158 collection started after native verification;
  the native artifact hash matches and no native
  users overlap. Full VM158 exits0:38952/42681 (91.26%), including router
  17210/19387 (88.77%); other package scores are unchanged. The98% audit fails
  and59 unmeasured library sources remain visible. Packaging is765/787 (97.20%),
  with12 unmeasured sources and a failing98% audit. Final input hashes match.
  Serialize all native consumers. Keep the older154 campaign on its immutable
  snapshot. Do not merge, publish, change versions or mark the milestone done.

Evidence: mcp158-admission-probe and coverage158-verification under
out/regression-coverage-2026-09-15.

Implementationb9378544 is pushed and PR93 remains draft/unmerged. Exact-head
CI35519470503/35519468734, package35519470645/35519468709, image35519479078
(explicit dry-run) and profile35519480115 are queued. Strict audit exits1 on
pending/unstarted jobs and feature-branch protection, not a demonstrated test
failure. VM158 tests and LCOV formatting passed. Final input and
native-library hashes match; the native window is released. Post-push docs wait for the next
implementation bundle; do not create a docs-only commit.

### Work157 HTTP Cleanup And Browser Coverage Gates

- Fast157 passes before edits. Public-router regressions reproduce skipped
  handshake release when stream finish and its diagnostic observer throw.
  The pre-fix two-method negative control fails five assertions against the
  final12-case matrix, including normal/direct/hybrid ownership and terminal
  success/error. This is an ownership bug, not a WAMP wire-format change.
- Always attempt remaining owned cleanup in finally blocks. Keep observer
  exceptions observable, remove pending ownership before callbacks, do not
  finish an already-completed direct response, and preserve independent calls.
  Tests assert exact finish attempts/diagnostics, one release before an error
  escapes, late-open rejection and a second concurrent response completing.
  The deliberately unallocated direct handle tests the real borrowed FFI error
  path, not a successful native socket close. The full runtime file passes262.
- A complete16-candidate AST probe of both methods kills all4 viable mutations
  with pure assertions;12 candidates fail compilation. No timeout/error-only
  credit, survivors or waivers. Original/restored baselines, independent log
  audit and source/test/native hashes agree. Full binding inventory2399 remains
  visible: this method-level100% is not a whole-router score. The earlier probe
  produced four timeouts and remains retained; the final barrier waits for any
  observable completion, then asserts exact values instead of timing out while
  waiting for the expected diagnostic.
- Browser policy previously omitted client package coverage and retained an
  obsolete core83.5% floor. Fail-first tests pin both packages. Raise core to96%
  and add client96.29%; the final98% target is unchanged. Additional fail-first
  tests expose binary-float rejection of exact96.29% equality. Fraction-based
  decimal comparison fixes all threshold paths without rounding or tolerances.
  Coverage-tool tests pass19; verification wiring tests pass69.
- Qwen planning/review completed; unsupported double-close claims were checked
  against descriptor/stream types, synchronous ownership removal and the hybrid
  assertions. GLM was checked independently and is unavailable. JS157 passes
  the stronger floors: core7388/7695 (96.01%), client2651/2753 (96.29%). The
  explicit98% audit fails, with162 unmeasured sources visible; frozen inputs
  match. The final replay pins pre-fix commit78c544c3 and reproduces all results.
  Full Verify157 exits0, including3855 router tests and3343 core/2568 client
  WASM tests; frozen inputs match. VM157 library coverage is38925/42680 (91.20%),
  including router17183/19386 (88.64%). Other package percentages are unchanged
  from VM156; the98% audit fails and59 unmeasured sources remain visible.
  Full VM157 collection exits0; packaging remains765/787 (97.20%), with12
  unmeasured sources and a failing98% audit. Final input hashes match.
  Native consumers were serialized and final
  source/artifact hashes checked before releasing the shared native window.
  WASM test passes are not measured WASM line coverage.
  Evidence: http157-cleanup-probe, http157-finalizer-probe and
  coverage157-verification. Keep PR93 draft; no merge/publication/version change.
- Implementation8698b3d0 is pushed. Exact-head CI35517491832/35517488279,
  package35517491702/35517488255, image35517507306 (explicit dry-run) and
  profile35517507747 are queued. Strict audit exits1 on pending jobs and
  feature-branch protection, not a proven test failure. PR93 is updated and
  remains draft/unmerged. Post-push bookkeeping waits for the next code bundle.

### Work156 Progressive Input Finalization And Pacing

- Fast156 passes before edits. Public-session prototypes produce32 assertion
  failures before the fix: eight ordinary/lazy and eight file reentry cases on
  each of VM/WASM. Bounded synchronous callbacks expose extra accepted CALLs or
  segments, not merely a transient local flag. The file E2EE cases exercise the
  portable provider/transport interface, not a real native crypto integration.
- Reserve the finished state before final dispatch and roll it back on a
  synchronous throw. Share the invariant between finishLazy and finishFileSegment
  without changing public void callbacks or WAMP messages. Keep progressive
  reentry valid, preserve exception identity and rejected-send retries, and do
  not reopen an accepted nested final when an outer progress callback throws.
- Protocol rationale: [WAMP section11.2 Progressive Call Invocations](https://wamp-proto.org/wamp_latest_ietf.html#name-progressive-call-invocations)
  requires the input sequence to end with progress absent/false, with a common
  request ID across chunks. Results remain independent of the input sequence.
  Reserving the local terminal state preserves that boundary under synchronous
  reentry; it is an implementation choice, not a spec-mandated private flag.
  Rollback preserves local dispatch rejection semantics, not delivery assurance.
- Integrate the public drain prototype with controlled completion, failure/retry,
  independent concurrent futures and no-op unsupported transports. Final input
  still allows local write pacing; it must not wait for a remote RESULT. The new
  complete19-case suite and eight additional file cases pass67 total per runtime
  on VM, explicit dart2js and dart2wasm. All69 script tests pass after a fail-first
  check of fast/full, VM/JS coverage and session mutation command selection.
- Qwen reviewed the actual diff; the proposed async callback API change is not
  compatible with the existing contract, and retained file tests already cover
  its alleged missing retry scenario. GLM is independently unreachable. Keep
  native verification serialized and retain the older Work154 isolated campaign.
  Full Verify156 exits0, including3343 core and2568 client WASM cases. Frozen
  input hashes match. Full VM156 collection exits0 and the shared native window
  is released. Packaging remains765/787 (97.20%), with12 unmeasured sources;
  the explicit98% audit fails. Final input hashes match, and the native-library
  hash matched when the native test/collection phases finished before release.
- The complete ProgressiveCall-class AST probe executes24 candidates per VM/JS:
  15/15 viable assertion-backed detections (12 pure,3 mixed),9 compile failures,
  no survivors, timeouts, error-only kills or waivers. Original/restored baselines
  pass and independent log auditing agrees; all package Dart source/test hashes
  match the snapshot. The former drain-delegation survivor now fails assertions.
  This is class-only evidence, not a whole-session score. Sharing the finalization
  guard removes two duplicated mutations: the full source inventory is648 rather
  than650, and both complete inventories remain visible. The live Work154
  campaign still describes its older650-candidate snapshot.
- Full JS156 collection exits0: core7388/7695 (96.01%) and client2651/2753
  (96.29%), with162 unmeasured sources. Both complete suites pass and frozen
  canonical inputs match. The explicit98% audit still exits1; no WASM line
  measurement is inferred. The full VM collection follows serialized
  verification. Browser package regression floors still need refreshing,
  including an explicit client package floor; this does not change the98% goal.
- VM156 library evidence is38877/42680 (91.09%), with59 unmeasured sources.
  Auth100%, bench89.17%, client92.07%, core94.34%, MCP96.13%, router88.39%.
  The explicit98% audit still fails. Do not hide the lower router measurement:
  unchanged production sources lose12 previous hits and gain one. Missing hits
  are native/runtime.dart1869/3844/3861/3863, router_binding.dart7256-7266's
  borrowed-stream cleanup/error branch and router_internal_session.dart83;
  router_mcp.dart3221 is newly covered. Add deterministic failure/lifecycle
  assertions instead of rerunning or substituting older counts for this report.
- Implementation78c544c3 is pushed; PR93 remains draft/unmerged. Exact-head CI
  35514530549/35514527810, package35514530479/35514527815, image35514537707
  (explicit dry-run) and profile35514538403 are queued. Strict audit exits1 on
  pending checks/feature-branch protection, not a proven test failure. Keep the
  post-push measurement notes uncommitted until the next implementation bundle.

### Work155 Invocation Success Oracles And Finite Reentry

- Pre-edit Fast155 exits0. Keep every prior value and rejection assertion while
  asserting normal completion for valid lazy/PPT/E2EE dispatch, authenticated
  unpacking, null/zero timeout validation and explicit non-progressive error
  replies. Capture result values without repeating the operation under test.
- Bound the rejecting callback's nested response attempt to its first dispatch,
  and require exactly one dispatch. Preserve exception identity, stack, closed
  state and later retry checks. The Work154 guard-removal VM mutant timed out
  after entering this test; it now finishes with eight assertion failures.
- Canonical invocation tests pass273 each on VM and WASM. Full VM inventory has
  130 outcomes:102/108 assertion detection (94.44%),81 pure/21 mixed kills,
  6 survivors,22 compile failures, no timeouts or error-only credit. Both original
  and restored baselines pass. No production changes or equivalence waivers.
  The complete JavaScript campaign has identical outcomes; independent log audit
  and source/test/support hashes agree. Both targets still fail the unchanged95%
  gate and the campaign exits1. Full Verify155 exits0, including core/client WASM;
  frozen input hashes match. The shared native window is released. Exact-head
  hosted CI/deployment evidence remains outstanding; PR93 stays draft/unmerged.
- Preserve the live Work154 session campaign. Its first drain-delegation survivor
  7243fe2c0f60c00646a5 has a concrete counterexample in session155-drain-probe:
  controlled pending completion, identical transport failure with retry,
  concurrent independent futures and no-op unsupported transports. The public
  Client/Session API prototype passes all four tests on VM/JS and the mutant fails
  four assertions on each; restored baselines pass. Initial prototype compile
  errors are retained separately and earn no kill credit. These new tests are
  outside the canonical campaign snapshot and cannot improve its score.
- Next integrate the pacing prototype, pin it in VM/web session support
  inventories, and verify VM/JS/WASM without duplicating the existing campaign.
  Retain all six invocation survivors unwaived pending individual proofs or
  meaningful counterexamples. Broader native/runtime/application gaps remain.

### Work154 Progressive Reply Abandonment And Lifecycle Oracles

- Pre-edit Fast154 exits0. Add a45-case public session matrix across ordinary,
  native-lazy and native-materialized delivery, distinguishing goodbye while
  the transport remains ready, closed input, lost readiness before/during send,
  active send rejection/retry, forwarded timeout reset and terminal cleanup,
  and nullable-mode native/materialized interrupts. Preserve existing assertions.
- Before production edits,16 assertions fail across VM/WASM because materialized
  callbacks ignore false dispatch results for progressive replies. Make both
  callbacks close the local response handler in that case, matching native-lazy
  behavior. Add idempotent Invocation.closeResponse; explicit abandonment releases
  the callback and cannot be undone by a later callback failure or reattachment.
  Ordinary throwing adapters retain retryability; callback API and wire format
  remain compatible. Five core regressions cover payload views and reentry.
- Focused session tests pass163 per VM/JS/WASM runtime; core lifecycle passes15
  on VM. A complete method-only probe covers all19 AST mutations in
  _sendInvocationResponse on VM and JS:18 assertion-backed kills (16 pure,
  2 mixed),1 compile failure, zero survivors/errors/timeouts and no waivers.
  Independent audit reclassifies preserved logs; original/restored baselines and
  hashes match. Keep the scope boundary explicit: this is not a650-candidate
  whole-session campaign or a new whole-package line coverage measurement.
- Pin the core Invocation dependency in both session mutation support inventories;
  the wiring regression fails first then passes. All69 verification-script tests
  pass. Full Verify154 exits0, including browser WASM, with frozen inputs
  matching; the shared native window is released. Broader refreshed mutation
  campaigns and exact-new-head hosted evidence remain required before claiming
  milestone completion. Current8a141e65 checks remain queued and the older MCP
  diagnostic jobs remain live; do not duplicate them.
- Runtime evidence correction: local bin/verify selects WASM; hosted Linux
  selects JavaScript. Work154's JavaScript evidence is the separate focused
  session run and complete method probe, not a full local JS verification run.
- Implementation02433aea is pushed; PR93 stays draft/unmerged. Fresh complete
  core-invocation-vm, core-invocation-web and client-session-web campaigns run
  serially in lifecycle154-full-mutations, unified session32167/PID9326. Do not
  restart this live campaign or treat partial scores as finished evidence.
  Exact-head CI35511282499, package35511282498, image35511337428 (dry-run) and
  profile35511338422 are queued; strict audit exits1 on outstanding checks.
  This runtime correction/delivery bookkeeping awaits the next code bundle.
- Local Qwen reviews were checked against source and tests. Their claim that
  active failures always become abandoned contradicts the guarded call sites;
  the two states deliberately differ. Timer cancellation is observed through
  the Zone-created timers as well as transport output, not inferred from elapsed
  sleeps. Cross-isolate shared-object and network-ack claims do not apply to this
  synchronous callback change. GLM independently remains unavailable.

### Work153 Base64 Contexts And Required Runtime Gates

- Complete Fast153 before edits. Retain all previous tests and add independent
  mixed-alphabet octets, all alphabet-class contexts in both quartet positions,
  malformed Latin-1/UTF-16 boundaries and padding-bit matrices. Focused VM and
  JS tests each pass20. Production codec behavior is unchanged.
- Both complete269-candidate campaigns exit0 with221 pure assertion kills,
  45 survivors and3 compile failures; no errors/timeouts or error-only credit.
  The new oracles kill a006f04adb7f935512f9,659a8e6c61608d477adc and
  ced5d0ea751b21a26f15 rather than waiving these real behavior differences.
  Raw221/266=83.08%;44 individually written immutable-string proofs pinned to
  the source hash yield adjusted221/222=99.55%. Candidate8be0ffb08e2b2f783bc2
  for mutable byte input remains unwaived. Both original/restored baselines,
  independent log audits and canonical source/test hashes agree. Preserve152.
- Separate targeted line collection measures Base64 VM130/130 andJS144/144.
  This does not replace broader package measurements or measure WASM. The
  functional SDK-delegation proofs do not claim performance equivalence.
- Make both Base64 inventories required CI gates at the unchanged95% threshold,
  configure Chrome and a45-minute full browser job budget, and require the jobs
  in the strict deployment audit. A new wiring regression fails before the
  workflow change, then passes. Initial Verify153 identifies four stale audit
  success fixtures; update them and extend the missing-job rejection loop to
  both gates. The focused audit regression and all69 verification-script tests
  pass. Final-b full bin/verify exits0, including JS/WASM, with frozen inputs
  matching. Release the shared native window. Commit/push and exact-head hosted
  deployment-chain evidence are next; no green-chain claim yet.
- Qwen's proposed hardcoded bytes and two speculative test-review concerns were
  checked against arithmetic, SDK behavior and Uint8List's input domain; no
  assertions were weakened. GLM is unavailable. Keep raw and adjusted scores,
  dependency-proof boundaries and the failed initial verification visible.

### Work152 Serializer Assertions And Wire Boundaries (Locally Verified)

- Push verified151 as0d6bec0b and update PR93. Exact-head image35506393279 and
  profile35506394230 were dispatched once; strict hosted audit exits1 while
  required CI/package/image/profile checks are queued. No green-chain claim.
- Start Fast152 before edits; it exits0. Preserve the stronger existing wire
  comparisons and malformed-input matchers, adding single-execution
  returnsNormally assertions for valid operations. Add empty MessagePack scalar
  boundaries, nested wide-key/binary-view encoding and oversized-length cases,
  plus Base64 RFC4648 section10 vectors and byte-buffer ownership/range checks.
  Focused canonical VM codec tests pass104 cases. No production changes.
- Base64 VM152 completes269 candidates with218 assertion kills,48 survivors,
  3 compile failures, no errors/timeouts or error-only kills, no waivers:
  raw/adjusted218/266=81.954887%. Both baselines pass, source/test hashes match,
  and independent log audit agrees. This improves assertion quality, not the
  conventional218 detections. Base64 JS independently completes with the same
  counts and assertion score. MessagePack JS completes234 candidates with198/225
  assertions (88.00%),26 survivors,9 compile failures and1 infrastructure error
  from a lingering renderer. No kill credit for that error; cleanup completed.
  Both browser original/restored baselines pass, source/test/support hashes
  match and independent audits agree. All three full campaigns exit1:95% gates
  remain unmet. No equivalent waivers or aggregate-completion claims.
- Initial Verify152 fails the unchanged complete-inventory regression because
  four broader serializer target support lists lack the new MessagePack helper.
  Add the helper to all four, retaining the check and source scope. The focused
  regression now passes. Frozen final-b full bin/verify exits0, including JS/WASM
  tests, and input hashes match. Release the shared native window. Passing WASM
  tests are not measured WASM line coverage.
- Inspect survivors rather than treating SDK fallback as blanket equivalence.
  An isolated two-candidate probe uses independently expected `00A0` and `00a0`
  bytes to kill two previously surviving alphabet mutations. Both original and
  restored two-test baselines pass. These assertions are not yet integrated in
  the frozen canonical152 test set, so this is only a probe and does not change
  its complete score. Integrate mixed-class contexts in the next test snapshot.
- Qwen planning/review/triage is advisory; inspect matcher source to reject the
  false suggestion that single-execution success assertions require idempotency.
  The heavyweight GLM backend is unavailable. Preserve failed/truncated review
  attempts separately rather than calling them completed reviews.

### Work151 Registry Contracts And Exact Mutation Scope (Locally Verified)

- Integrate nine isolated registry/body regression groups after Fast151-before
  exits0. Cover connection identity/protocol boundaries, FIFO response ownership,
  close cleanup, send-queue backpressure, inline ownership/overflow and streaming
  completion/errors. Canonical baseline runs all nine and passes. No production
  transport behavior changes.
- Reproduce whole-production-body rejection with actual Cargo mutations and
  same-line test-only admission with adversarial fixtures before fixing either.
  Rust AST metadata identifies exact first-to-last statement spans of production
  functions, impl methods and trait defaults. Require remaining production tokens;
  no empty/test-only-body fallback. Only exact FnValue matches may overlap test
  scopes. Half-open span intersections reject test operators on mixed lines.
  All13 analyzer and32 native mutation tooling tests pass. A real analyzer/Cargo
  integration fixture verifies column normalization and actual assertion evidence.
- Re-audit the frozen registry-b71 inventory without rerunning it. All previous
  source/test/build hashes, exclusions and classifications match; only analyzer
  identity and production-body metadata change. Score49/52 (94.23%), two error
  outcomes, one unwaived platform-guard survivor and19 compile failures. Preserve
  old rejected evidence. Explicit presence/delivery assertions repair the two
  unwrap observations without deleting value checks. The separate registry-c71
  campaign completes51/52 assertion kills (98.08%), one unwaived platform-guard
  survivor and19 compile failures, no errors/timeouts. Original/restored nine-test
  baselines, complete inventory and independent audit agree; canonical/restored
  probe source/test/build hashes match. The score is helper scope, not all native.
  Preserve its initial missing-certificate fixture build failure; no campaign
  ran on that failure, and the corrected baseline runs all nine tests.
- Fresh Cargo151 and ten-group FFI151 collection have equal parsed source scopes.
  Newline-safe union: core8865/10064 (88.09%), FFI4987/5798 (86.01%). Denominators
  and missing-source inventory remain unchanged. Evidence is under
  `out/regression-coverage-2026-09-15/native151-{current,combined}`,
  `native-ffi151-current` and `native151-registry-probe-{b,c}`. Initial Verify151
  passes, then the final-snapshot rerun including the later hosted launcher fix
  also exits0. It runs3319 core and2496 client WASM cases and all68 verification
  script tests; frozen final source/test/config hashes match. The shared native
  window is released. No whole-native98%/95% or green-hosted-chain claim.
- Individual f289d029 hosted diagnostic jobs expose missing transport Cargo.lock
  in fresh Linux/macOS checkouts despite the queued run-level status. Preserve
  artifacts under `hosted151-diagnostics`. Prepare a missing lock in the canonical
  launcher before snapshotting, never relax --locked or rewrite existing locks.
  Launcher fixtures fail before the fix and pass afterward for fresh/existing/
  generation-failure cases; a real offline Cargo fixture accepts the generated
  lock with --locked. MessagePack VM0.44% and Base64 VM67.67% assertion gates also
  fail; their outcomes/runtime applicability need investigation, not exclusions.
  MessagePack JS finishes140/225 (62.22%),57 error-only detections,28 survivors;
  Base64 VM is180/266,38 error-only detections,48 survivors. Both baselines and
  current source/test/support hashes match for these two hosted targets. Improve
  explicit positive-result assertions and investigate survivors without giving
  unhandled errors kill credit.
- Session144 JS completes644 candidates with both baselines passing. Independent
  audit agrees:205/454 assertion-backed kills (45.15%);137 pure assertions and68
  mixed diagnostics,17 error-only detections excluded,122 survivors,110 timeouts,
  190 compile failures, no waivers. Preserve its original snapshot: nine of ten
  source/test/support hashes match current files, but the later145 meta-cache
  test differs. This is not final-current Session evidence. Retain the independent
  audit in `session144-web-mutations/independent-assertion-audit151.json` and its
  explicit hash-mismatch check. No duplicate campaign is started.

### Work150 Native Transport Auth And Diagnostic Trigger (Locally Verified)

- Five pure helper regression groups pass in the canonical and isolated copies. Cover
  TLS/mTLS/bearer precedence, valid UTF-8 parity, malformed byte rejection,
  bearer presence boundaries and preflight opt-in without bypassing TLS/mTLS.
  Do not conflate presence screening with downstream credential validation.
- Initial and second42-candidate probes give38 strict assertions, two mixed/error
  outcomes and two survivors. Preserve those uncredited errors. The final order
  checks a complete wrong scheme before a truncated prefix, preserving every
  assertion while making false acceptance fail before a later indexing panic.
  Final selected-mutations-c gives40/42 assertions (95.24%), two survivors,
  no errors/timeouts/compile failures and no waivers. Both five-test baselines
  pass; independent audit verifies source-scopes-c.json. Individual source-hash
  proofs for the length-boundary equivalents are in the probe README, but neither
  is waived. Inventory review subsequently finds16 whole-function replacements
  omitted by the original `in <function>$` filter. Preserve42 as an operator-only
  probe, not complete helper coverage. A fresh58-candidate complete helper run
  includes all16 replacements:54/56 assertions (96.43%), two compile failures
  and two unwaived survivors, no errors/timeouts. Original/restored five-test
  baselines pass. Independent canonical audit verifies the exact snapshot and
  every outcome; generated full helper inventory exactly matches the campaign.
- Fast150-before exits0 before canonical integration. The shared native window
  was released after Verify149, then reserved again after confirming the other
  task is idle. Preserve the Session144 JS campaign; do not start a duplicate.
- Cargo150 and all ten FFI150 groups finish; parsed source inventories match.
  The newline-safe union measures core8835/10064 (87.79%) and FFI4987/5798
  (86.01%), macOS arm64 only, with missing sources retained. Full Verify150 exits0,
  including3319 core and2496 client WASM cases. The frozen source/test/config
  manifest still matches. The shared native reservation is released.
- GitHub returns404 for the new manual-only Mutation Diagnostics workflow before
  merge. GitHub's [workflow-dispatch rule](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax#onworkflow_dispatch)
  requires the file on the default branch; its [push/path filters](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax#onpushbranchestagsbranches-ignoretags-ignore)
  permit a branch-push trigger for changes to this workflow. Add that trigger,
  preserving manual dispatch and byte-identical job definitions. One new wiring
  assertion fails first, then all three focused wiring tests pass. Ruby YAML
  parsing confirms sibling events; no actionlint result is claimed. A local
  review's indentation objection is disproved by the actual YAML and parser.
  Require an actual exact-head hosted push run after publishing this change;
  configuration alone is not hosted evidence or a95% diagnostics gate.

### Work151 Isolated Registry Follow-Up (Not Integrated)

- The initial seven-test operator probe completes25 candidates:16 actual
  assertions, eight survivors and one error-only outcome, not17 assertion kills
  despite Cargo's17 catches. Original/restored seven-test baselines pass.
- A separate probe-b adds active RawSocket/WebSocket send-queue/error/close
  contracts and streaming-body delegation, and replaces one unchecked result
  unwrap with an explicit expected-result assertion. All nine tests pass after a
  fresh build. Reusing the earlier source root's Cargo cache initially gave exit0
  with zero tests; preserve and reject that result. Use a distinct target per
  isolated source root. No sockets or shared global native runtime are used.
- The fresh71-candidate helper inventory includes46 whole-function replacements.
  Cargo finishes51 caught,19 unviable and one survivor. Original/restored
  nine-test baselines pass and the full inventory matches. Strict audit rejects
  a production FnValue overlapping nested ffi-test debug blocks before scoring.
  No strict score is established. A real cargo-mutants fixture reproduces this
  failure in native151-audit-probe. Do not filter it away or count an unviable
  candidate as a kill. Next fix needs production-function scope validation while
  retaining test-only/operator rejection and strict assertion classification.
  The sole cfg-to-true survivor is equal on macOS, not proven on unsupported
  platforms, and remains unwaived. This is not canonical integration, a
  whole-native mutation score, or a line-coverage gain.
  Preserve the original Session144 campaign. Local companion suggestions that
  HTTP/3 cannot queue HTTP requests contradict the source; do not adopt them.
  Qwen review completed; GLM judgment was blocked by connection refused at its
  separate local endpoint. Fast151-before exits0 before canonical changes;
  release the shared native window while preparing the auditor fix. Canonical
  Cargo151/FFI151/Verify151 have not started.

- Work150 is pushed asf289d029; PR93 is updated. GitHub now lists Mutation
  Diagnostics active and has exact-head push run35503564490 with all12 expected
  jobs, including native RawSocket/WAMP on Linux/macOS. One Dart job starts.
  Package35503565926, image35503609163 and profile35503610161 are queued.
  Strict audit150 exits1 on incomplete CI and unprotected feature branch;
  the earlier missing-workflow finding is resolved. Preserve its log in
  coverage150-verification. No merge, release or version change.

### Work148/149 Native Target Reproduction And Helper Contracts (Locally Verified)

- Fast148-before exits0 before canonical edits. Add four collector regressions
  and one workflow regression first: the original code gives two assertion
  failures and ten missing-target/CLI errors. Integrate the isolated target
  mapping without changing the default RawSocket invocation, complete candidate
  inventories, source/tool hashes, private Cargo directories, timeout evidence or
  assertion scoring. All29 focused tooling/wiring tests pass afterward, including
  the real Rust and cargo-mutants fixtures. `bin/collect-native-mutations --help`
  lists both targets. Unknown targets fail in the Python collector before its
  filesystem/process effects; the shell wrapper still runs its preflight checks.
- The manual native diagnostic workflow runs both core-rawsocket and core-wamp
  on Linux/macOS. Each matrix entry retains uniquely named artifacts with
  `always()`, independent failures and no error suppression or candidate sampling.
  The existing diagnostic failure policy remains; this is not a claimed95% pass.
- Three native helper regression groups compare generic serializer wire bytes
  and decoded nested values on every segment boundary, reject empty/unsupported
  input and invalid JSON map keys, preserve signed numeric and Unicode conversions
  with exact error labels, and preserve all17 non-payload messages on replacement.
  Existing public wire and ownership regressions remain. All38 canonical WAMP
  tests pass. Five selected surviving numeric/character mutants now produce five
  independently audited assertions with matching38-test original/restored
  baselines and unchanged source hashes. Keep this probe separate from the full
  campaign score; no production behavior or equivalence policy changes.
- Cargo149 coverage completes: wamp.rs1750/1764 (99.21%), core8717/10064 (86.62%)
  and FFI4658/5798 (80.34%) before adding Dart-driven FFI evidence. The unchanged
  production denominator prevents credit from newly added test-only lines. FFI149
  completes all ten groups and its parsed source inventory equals Cargo149's.
  Their newline-safe union measures core8787/10064 (87.31%), FFI4987/5798 (86.01%)
  and wamp.rs1750/1764 (99.21%). Missing sources remain visible. The complete
  canonical core-wamp149 mutation campaign completes399 candidates with matching
  original/restored38-test baselines. It credits273/330 assertions (82.73%),
  with48 errors, six survivors, three timeouts and69 compile failures, no waivers.
  Independent audit agrees on every outcome. Cargo's321 catches are not assertion
  kills. Full Verify149 exits0, including3319 core and2496 client WASM tests.
  The final code/test/configuration hashes still match the frozen149 manifest.
- Companion review was checked against the actual tests/configuration. The
  nested map and expected JSON have identical shapes; unsupported codecs assert
  rejection, not round-trip success. Conditioning artifact upload on a successful
  mutation run would discard required failure evidence and was not adopted.
- Work147 is pushed as c5aeb13d and PR93 is updated. Package dry run, WAMP
  profile35499859544 and image35499858505 pass; main CI remains incomplete.
  Preserve Session144's live isolated campaign; no newer test score is inferred.
- Work148/149 is now pushed as9494ee5f and PR93 is updated. Exact-head CI/package
  checks and image35501906117/profile35501906948 remain queued. Strict audit
  exits1 and also reports Mutation Diagnostics is not discoverable by GitHub;
  do not claim hosted native diagnostic execution. No merge/publication/version
  change. Keep this post-push bookkeeping with the next implementation commit.

### Work147 Native Assertion Oracles And Completed MCP Evidence (In Progress)

- Fast147-before exits0 before canonical edits. Integrate six native groups:
  all nine CBOR payload variants retain original wire bytes and allocation,
  length words preserve nonuniform bytes across offsets/segments, exact CBOR
  headers and MessagePack payload header widths are checked, HEARTBEAT preserves
  its existing serializer-specific null contract, and CALL identifiers preserve
  positive integer widths and reject negative wraparound.
- Replace test unwraps and custom panic-only observations with explicit success,
  presence, rejection and message-variant assertions. Preserve all previous
  payload/ownership/error assertions and add two fixed helper controls proving
  value/error identity and false-expectation assertion diagnostics. The helper
  controls catch only their own fixed failures, not production parser calls.
  The production parser prefix and mutation auditor are unchanged. An old
  unsupported-serializer test now asserts its formerly discarded `matches!`.
- All35 canonical native WAMP tests pass. A selected17-candidate probe now has
  17 independently audited assertions and matching35-test original/restored
  baselines, versus13 assertions/four errors before strengthening. This is not
  a full score. Preserve compile-only probe errors separately. A fresh complete
  native147 campaign finishes all399 candidates on a private snapshot whose
  hashes exactly match canonical native sources/tests/fixtures. Original and
  restored35-test baselines pass. The strict audit credits268/330 assertions
  (81.21%),48 errors,11 survivors, three timeouts and69 compile failures; no
  waivers. Cargo's316 catches (95.76%) do not meet the assertion-backed gate.
  Preserve all individual logs and operator outcomes in native-wamp147-mutations.
  Cargo147 and all ten FFI147 groups complete with identical parsed source
  inventories. The newline-safe raw union in native147-combined measures core
  8765/10064 (87.09%), FFI4987/5798 (86.01%) and wamp.rs1726/1764 (97.85%).
  Core has one unmeasured source and FFI three; this is macOS arm64 evidence,
  not other-platform or legacy-ABI completion. Full Verify147 exits0 including
  2496 client WASM cases, with frozen147 inputs unchanged. A fresh canonical-tool
  audit independently agrees on every native outcome, count and score. Preserve
  the verification logs and input manifest in coverage147-verification.
- Final helper review was checked manually: `as_ref()` borrows the original
  error, and Rust captured-format syntax retains context; the suggested
  ownership/format defects are not present. No production panic is intercepted.
- Next integrate native148-runner-probe after a fresh fast gate. Its four new
  tests cover target/source/filter identity, default compatibility, CLI argument
  forwarding, unknown-target rejection before effects, and incomplete timeout
  evidence. Initial missing-target API errors are preserved; all27 isolated
  tooling tests then pass, including real Rust/cargo-mutants fixtures. Add
  core-wamp alongside core-rawsocket to the canonical collector and Linux/macOS
  diagnostic matrix with a fail-first workflow guard. Do not claim this probe
  as canonical verification. Qwen review did not complete; Gemma's suggested
  missing nested WAMP tests is contradicted by the actual35-test inventory.
- MCP144 completes all1098 candidates, original/restored baselines pass and
  independent audit agrees:812/836 assertions (97.13%),24 survivors,262 compile
  failures, no waivers, no timeouts or error-only kills. The report retains583
  pure assertion and229 mixed diagnostic outcomes. All36 source/test/support
  hashes still match. This measures the MCP library target, not CLI coverage or
  the complete package/runtime milestone. Inspect remaining lifecycle and
  capability survivors; no security-critical survivor is waived by assumption.
- Work146 is pushed as e1f4b785. Its package dry run and WAMP profile gate pass;
  image/main CI are incomplete. Strict audit exits1 while those checks remain
  unfinished. Preserve the original Session144 JS campaign; it is still live.

### Work146 Native Message Boundaries And Meta CI Gates (In Progress)

- Fast146-before exits0 before canonical changes. Add twelve table-driven native
  regressions for25 known variants and unknown messages, per-field missing/type
  errors, payload absence/null/empty/populated values and invalid shapes, every
  split boundary, MessagePack markers/widths/truncations, CBOR array headers,
  optional metadata/counters, invalid codes and buffer ownership/reader behavior.
- Initial run has a genuine boundary assertion failure: JSON and MessagePack
  ignore trailing values/garbage in contiguous and segmented inputs; segmented
  CBOR does too. A second failure is a test assumption: JSON non-string fields
  already yield Deserialize rather than ExpectedString. Correct that oracle,
  retaining exact rejection behavior rather than changing public errors.
- Require end-of-input after JSON and segmented CBOR deserialization and exact
  consumed length for MessagePack. All27 WAMP tests pass afterward, including
  valid JSON whitespace and unchanged lazy binary payload bytes/ownership.
- Protocol rationale: [WAMP Basic Profile](https://wamp-proto.org/wamp_bp_latest_ietf.html)
  transmits one WAMP message per unbatched WebSocket message; [RawSocket framing](https://github.com/wamp-proto/wamp-proto/blob/master/_work/rawsocket-transport.md)
  bounds one serialized WAMP message. [Batched WebSocket framing](https://wamp-proto.org/wamp_latest_ietf.html)
  is a separately negotiated format, not permission to discard extra serialized
  values. Therefore rejecting suffix bytes is a protocol-boundary correction,
  not a new application feature or change to valid message serialization.
- The meta-cache CI wiring test fails before adding both VM/JS targets to the
  matrix, Chrome setup and strict-audit job inventory. Preserve default95%
  assertion-backed threshold, complete inventories and always-uploaded evidence.
- Cargo146 and all ten Dart-driven FFI146 groups pass on frozen inputs. Parsed
  source-scope inventories match; the newline-safe raw LCOV union gives core
  8758/10064 (87.02%), FFI4987/5798 (86.01%), wamp.rs1718/1764 (97.39%).
  Investigation of the FFI denominator exposes malformed144 concatenation:
  `end_of_recordSF:` assigned the next report's first source to the previous
  source. Its union totals are invalid, not a baseline for claiming FFI gains.
  Preserve it unchanged as counterevidence. Verify146 completes exit0 including
  2496 client WASM tests, with frozen hashes unchanged. Two canonical LCOV tests
  then reproduce five missing-rejection assertions before the reader fix. All15
  native coverage tests pass afterward, including a real LLVM fixture. Valid LF,
  CRLF and no-final-newline inputs retain per-file attribution; the malformed144
  report is rejected, and re-filtered146 production LCOV is byte-identical.
  Follow-up Verify146b includes the tooling fix and exits0, including2496 client
  WASM cases; the final source/test/config manifest still matches. Hosted
  main CI remains incomplete;2155af06 package/image/profile checks pass.
  Preserve live MCP144 and
  Session144 campaigns; new native tests do not upgrade their snapshot scores.
- Narrow Gemma review completed. Its suggestions about missing full-consumption
  checks are contradicted by the complete parser paths and boundary regressions;
  no unsupported review finding is used as evidence.
- The LCOV Qwen review hit its output limit. A narrower Gemma review completed;
  its suggested CRLF defect is contradicted by `splitlines()` and the passing
  CRLF regression. Do not strip malformed suffix whitespace as suggested. GLM
  was independently unreachable. Native follow-up ideas likewise contained
  incorrect CBOR widths; use independently checked wire fixtures instead.
- Full native WAMP146 completes all399 generated candidates on the private
  snapshot; original/restored27-test baselines pass and source hashes match.
  Cargo marks295 caught, but the independent strict audit credits only12/330
  viable candidates (3.64%):283 error outcomes,32 survivors, three timeouts and
  69 compile failures. No waivers. The conventional295/330 (89.39%) is not an
  assertion score. Preserve every raw log, inventory and diagnostic classification.
  Many failures are test unwraps/custom panic diagnostics, with genuine mutated
  production panics also present; none gets assertion credit by assumption.
- Isolated follow-up147 adds five groups for all nine CBOR payload ownership/
  byte-preservation paths, nonuniform big-endian lengths, MessagePack payload
  array/map header widths and existing HEARTBEAT null-counter behavior. All32
  tests pass; preserve the initial module-path error and incorrect assumption
  that CBOR accepts null counters. Seventeen selected probes yield13 clean
  assertion kills and four mixed errors; thirteen previously surviving cases now
  assert. This is a selected probe, not a complete replacement mutation score,
  and the follow-up tests are not yet integrated into canonical sources.

### Work143/144 GOODBYE And CI Mutation Observation

- Integrate the six-case GOODBYE probe, including observer error-identity
  controls, into fast/full VM, JS/WASM, browser coverage and both Session
  mutation targets. Command-selection tests fail before wiring and pass after;
  all64 verification-script tests pass. All418 selected Session cases pass on
  VM/JS/WASM. JS143 core96.01%/client95.86% still misses98% and retains162
  unmeasured sources. Do not infer WASM line coverage from runtime passes.
- Hosted head890ae621 PR/push CI fails remote-WAMP mutation completeness and
  cancels MCP before its complete inventory finishes. Download raw artifacts
  into ci143-remote-pr/ci143-mcp-pr. Remote independent audit agrees197/202
  assertions, two survivors and three timeouts. MCP has974/1098 outcomes;
  its partial score is not a completed campaign or release result.
- Fast144-before passes before canonical edits. The credential fixture now
  caps reads and asserts non-convergence without a production limit; registry
  warmup and authenticator-factory fixtures share that same real-I/O config.
  Assert current RPC ownership before waiting for retired socket closure.
  All221 canonical remote tests pass. Final isolated full-target probes for
  the three CI timeouts produce33/33/5 real assertions and no timeouts.
- MCP pending subscribe tests race callback entry with request completion,
  assert initialization success and forbid cleanup before subscription
  completion. All25 canonical WAMP API tests pass. Across separately hashed
  iterations, eight selected former timeout mutants terminate with assertions.
  Preserve mixed errors and
  earlier failed probe variants; no scoring, threshold or production changes.
- Native Cargo143 and native FFI144 collections finish. FFI collection runs
  all10 groups with frozen inputs and an isolated instrumented library. Parsed
  source scopes match exactly, permitting raw LCOV union: ct_core8509/10052
  (84.65%), ct_ffi5103/5966 (85.53%). Keep individual reports, missing-platform
  sources, legacy-ABI limitations and native mutation gaps visible.
- Independent Session140 audit finishes:170/454 assertion-backed kills (37.44%)
  versus192/454 conventional kills (42.29%),153 survivors,108 timeouts, one
  error and190 compile failures. This predates143/144; do not attribute it to
  their tests. Latest completed VM line report remains VM142 (91.10%).
- Verify144 exits0, including2491 client WASM cases. Frozen code/test hashes
  and the standard native artifact remain unchanged. VM144 collection then
  exits0:38874/42673 library lines (91.10%),59 unmeasured sources. The one-line
  router variation is unchanged-code timing evidence. Packaging765/787 (97.20%)
  retains12 unmeasured sources; all explicit98% VM/JS/packaging audits fail.
- Remote144 completes all303 candidates and both baselines pass. Independent
  audit agrees199/202 assertion-backed kills (98.51%),200/202 conventional
  kills (99.01%), two survivors, one error-only failure,101 compile failures,
  no timeouts and no waivers. Its95% gate passes. The uncredited generation
  invalidation mutant5b5d72d1d64446c3ca1f needs a behavioral assertion rather
  than19 StateErrors. Keep the two previously investigated survivors visible.
- MCP144 remains running; start exactly one fresh Session144 JS campaign now
  that Session140 is complete. Do not attribute their partial results to a
  completed score. Work143/144 is pushed asbfd7af64; PR93 is updated. Both
  package dry runs, Router Image35494454118 and WAMP Profile35494455136 pass.
  Main CI35494381468/35494380114 is incomplete and strict audit exits1.
  No merge, publication or version change.
- Qwen planning completed; disregard its suggestions to call private session
  methods or expect a previously received HELLO to disappear. Debug/review
  attempts timed out or reached output limits; independent GLM endpoint is
  unreachable. Manual review and original/restored baseline evidence remain.

Evidence: remote144-investigation, mcp144-investigation, native143-current,
native-ffi144-current, native144-combined, browser143-current and live
remote144-vm-mutations/mcp144-vm-mutations beneath
out/regression-coverage-2026-09-15. Raw verification logs are
/tmp/connectanum-coverage144-{fast-before,verify}.log. Thresholds remain98%/95%.

### Work145 Meta Event Error Oracles

- Fast145-before exits0 after VM144 completes and before canonical edits.
- The integrated meta145-investigation test copy retains existing malformed-event
  state/recovery assertions, adds snapshot identity and observes independent
  asynchronous dispatch errors. Five controls preserve synchronous/asynchronous
  StateError/TestFailure identity and verify real dispatch-error capture.
- All102 cases pass original/restored baselines on VM/JS/WASM. Selected
  argument mutants9cd52f2a0e836509a21c,bb7662936b00da3a3da4 and
  4b04095d65f5bcae7ebe now yield8/2/7 assertions on VM/JS, zero test errors.
  This is not a complete campaign score or WASM line coverage.
- Source hashfab21ee1da2b2796ad911327e88f621623422d716790295b01f19aba83b08f96
  matches139. The investigation README records individual proofs for one
  equal-branch comparison, the unreachable fixed-topic dispatch default and two
  internal-list growability mutants. The four proofs are now individually pinned
  in both VM/JS equivalence manifests. Other survivors remain unwaived; never
  treat unchanged test results alone as proof.
- Complete157-candidate meta145 VM campaign and independent log audit agree:
  93/101 raw assertion kills (92.08%),93/97 adjusted (95.88%), four waived and
  four unwaived survivors,56 compile failures, no timeouts or error-only kills.
  Initial/restored baselines pass; the95% gate passes without changing thresholds.
- Full meta145 JS campaign and its independent audit agree with VM:93/101 raw,
  93/97 adjusted, four equivalent waivers,56 compile failures and no timeouts or
  error-only kills. Both baselines pass. Verify145 exits0, including2496 client
  WASM tests, with frozen source/test hashes matching afterward. Keep MCP144
  and Session144 campaigns alive on their existing snapshots. Local Qwen and
  broad Gemma attempts did not finish; GLM is unavailable. A narrow Gemma helper
  review completed with no concrete findings; its generic risks do not contradict
  the inspected single-completion flow or error-identity controls. Enable the meta CI
  gates next and target larger native WAMP parser gaps after serialized Fast146.

### Work142 Inbound E2EE Context And Native Error Contracts

- Fast142-before passes before canonical edits. Add 24 EVENT/INVOCATION cases
  crossing native/materialized input, actual/fallback URI and metadata presence,
  plus a prefix-registration peer-authentication case. Assert decrypted content,
  local/peer identity, event-only trust metadata and correlated invocation reply.
- Add real-native invalid-resource and wrong-protocol tests, optional-capability
  defaults, idempotent cleanup and failed TLS reload recovery. Source inspection
  corrects two initial test assumptions: optional WebSocket polling returns zero
  on non-WebSocket connections; TLS reload counts cleartext listeners too.
  Preserve failed initial probes; no production fix or mutation credit claimed.
- All412 canonical Session cases pass VM/JS/WASM; all28 native runtime cases pass.
  Analysis/formatting pass. Full VM142 and JS142 collections finish exit0 on
  frozen inputs. VM38875/42673 (91.10%), client8655/9408 (92.00%), router17147/
  19386 (88.45%),59 unmeasured sources. Native runtime gains45 covered lines to
  1239/1521 and Session gains one to993/1027; other router variation is not
  attributed to these tests. JS core7383/7690 (96.01%), client2615/2728 (95.86%),
  162 unmeasured sources. Packaging765/787 (97.20%),12 unmeasured sources. All
  explicit98% audits fail. Original serialized Verify142 exits0 after VM142,
  including3319 core/2485 client WASM cases. Final input/native hashes match;
  no native consumers remain.
- Three isolated single-mutant probes (lost materialized invocation URI, lost
  native event URI, forced native trust presence) run all117 copied client cases
  on VM/JS and produce3/4/8 assertion failures respectively, zero other errors.
  Preserve session142-context-investigation and native142-investigation evidence.
  These are individual non-equivalence proofs, not new complete mutation scores.
- Native reservation explicitly extends through143. Older Session140 JS campaign
  continues without duplication. Bundle141/142 implementation and state after
  full verification; no merge, publication or version change.
- The isolated six-case GOODBYE probe passes VM/JS/WASM. Three individual mutant
  probes yield4/2/3 actual assertions on VM and JS, zero other errors. Controls
  preserve action exception identity across zones. Preserve initial compile and
  wrong-browser-root setup failures separately. Integrate after Fast143, then
  refresh coverage, including the older Cargo/Dart-driven native measurements.
  Single-mutant probes do not upgrade complete campaign scores.

### Work141 Healthy Session And Startup Failure Oracles

- Fast141-before exits0 before canonical integration. Add connected-state checks
  after normal successful handshakes in client/meta/lazy/progressive fixtures,
  including timeout-wrapped setups. Preserve immediate-GOODBYE fixtures.
- Nine startup tests cover named authenticator selection, synchronous challenge
  errors, receive error/closure and early GOODBYE identity, verifier failure with
  throwing close, and cancellation of later methods despite one cleanup failure.
- Await the mock's existing1ms receive delivery before asserting captured
  invocation replies. No guessed longer sleep, new timeout, production change,
  classifier change, waiver or lowered threshold. Retain failed initial probe
  ordering and cascade-compile experiments as failures, never mutation credit.
- All387 canonical cases pass VM/JS/WASM; analysis and formatting pass. Three
  isolated mutants run all387 cases on VM/JS and terminate with323/1/1 actual
  assertions respectively, zero other errors. They do not upgrade full scores.
- JS141 completes exit0: core7383/7690 (96.01%), client2612/2726 (95.82%),
  retaining162 unmeasured sources. VM141 finishes exit0: library38820/42673
  (90.97%), client8654/9408 (91.99%), router17093/19386 (88.17%),59 unmeasured
  sources. Packaging765/787 (97.20%) retains12 unmeasured sources. All98% gates
  still fail. Session VM gains18 covered lines to992/1027; unchanged-code router
  variation is not attributed to these tests. Original serialized Verify141
  exits0, including2460 client WASM cases; final input/native hashes match and
  no native consumers remain. Fast142-before starts before integration.
  Reservation explicitly extended through142. Original Session140
  JS campaign continues on its older snapshot without duplicate campaigns.
- Work140 e433d615 pushed; both package dry runs pass, image/profile and main CI
  running; main CI queued. Strict audit remains non-green. Full98%/95% goal
  remains incomplete.

### Work140 Session Oracles And Native Message Dispatch

- Integrate the proven Session probe after Fast140-before exits0. Await actual
  PPT RESULT and assert its complete metadata/payload; correct fake-router YIELD
  conversion and progressive keyword setup. Observe five expected WAMP errors
  directly without swallowing StateError/TimeoutException. Four helper controls
  prove the distinction. No runtime timeout is converted into a mutation kill.
- Four new portable native-message cases cover ordinary RESULT request matching,
  unknown/retired IDs, mixed EVENT consumers and unsubscribe wire identity, and
  materialized INVOCATION response/interruption plus unregistration. These do
  not claim actual FFI ownership or Rust execution coverage. Explicitly close
  fixture controllers with listeners still attached, then cancel listeners.
- All83 canonical cases pass VM/JS/WASM; formatting and analysis pass. Retain
  initial root-launched browser failures due to fixture-relative script paths;
  package-root runs pass. Session139 isolated evidence remains hash-matched.
- Full VM140/JS140 collections finish exit0. VM38814/42673 (90.96%), client
  8636/9408 (91.79%), router17105/19386 (88.23%);59 unmeasured sources remain.
  Packaging765/787 (97.20%) retains12 unmeasured sources. JS core7383/7690
  (96.01%), client2593/2726 (95.12%);162 unmeasured sources remain. All98%
  audits fail. Session VM gains10 covered lines to974/1027; other unchanged-code
  line deltas are timing-dependent, not credited to the new tests.
- Original serialized Verify140 finishes exit0, including2451 client WASM cases.
  Final source/test/native hashes match; no native consumers remain. The one
  Session140 JS campaign remains live on its isolated snapshot; never relabel
  its eventual result as evidence for later tests. Reservation extension through
  Work141 is requested, not yet confirmed.
- Isolated five-file readiness copies pass all378 cases VM/JS/WASM; a single
  incomingClosed=true mutant produces322 actual assertions and no other errors
  on VM/JS. Six startup probes cover named auth selection and early failures.
  Preserve initial mixed-timeout and invalid browser-launch evidence. Integrate
  only after the next fast baseline; isolated probes do not upgrade full scores.
- Pushed ede8ab16 includes Work139. Package/image/profile checks pass; main CI
  remains queued and strict audit exits1. Full98%/95% scope remains incomplete.

### Work139 Fingerprint And Startup Ownership Regressions

- Integrate the previously isolated completed-replacement fingerprint probe as a
  canonical test, using a typed forwarding configuration and real secret rotation.
  Assert RPC connection indexes[0,1,1], not the mutant's[0,1,2]. Integrate both
  meta healthy-startup probes with pre-disposal ownership assertions and later
  event delivery. All221 remote tests and97 meta tests on VM/JS/WASM pass.
- Observe concurrent call settlement alongside peer receipt, preserving genuine
  errors and teardown joining. Observe retired socket closure before reusing a
  cached connection. Do not relabel deadline expiry or infinite mutated retries
  as assertions. No production, inventory, classifier, waiver or threshold change.
- Fast139-before and analysis pass. Complete157-candidate meta139 VM/JS campaigns
  and independent audits agree:90/101 assertion kills (89.11% raw/adjusted),
  eight survivors, three error-only outcomes,56 compile failures, no timeouts
  or waivers. Both baselines pass;95% gates still fail. Original Verify139
  exits0, including2443 client WASM cases; final input/native hashes match and
  no native consumers remain. Complete303-candidate remote139 and independent
  audit agree:197/202 assertion kills (97.52% raw/adjusted), two survivors,
  three timeouts,101 compile failures, no error-only kills or waivers. Both
  baselines pass; the gate still fails on timeouts. Work140 fast baseline runs
  under the explicitly extended native reservation.
  Current line measurement remains138; do not attribute it to139 tests.
- Pushed552ab403 package/image/profile checks pass and main CI
  is queued. Parent04b9aa33 consumer failure is a published beta.5 checksum HTTP500,
  not a test assertion. Same URL now returns200; one job retry request was refused
  because the parent workflow remains active. Preserve its log and current strict
  audit findings. Do not bypass published package consumption or cancel campaigns.
- An isolated Session probe restores inert PPT result assertions and correct
  fake-router RESULT framing, fixes progressive keyword setup, and replaces five
  error-completer waits while preserving unexpected error identity. All79 copied
  cases pass VM/JS/WASM. An earlier isolated incomingClosed mutant fails an
  actual readiness assertion on VM/JS, not a deadline. Integrate after fast140;
  do not attribute isolated probes to the older Session134b mutation score.

### Work138 Generation-Owned Remote Sessions

- Reproduce nine actual assertions across ten new remote-auth wire cases on
  original source before changing behavior. Own session installation, RPC results,
  failure cleanup and disconnect callbacks by generation; retry current state
  after stale fingerprint I/O. Preserve public WAMP behavior and best-effort
  warmup/abort. All220 remote tests, Fast138-before and analysis pass. Keep the
  original failing logs/source hash; a mistaken nonexistent-file test command is
  separately retained as a command error, not a production regression.
- Integrate two meta-cache disconnect-order tests. Full157-candidate VM/JS
  campaigns and independent audits agree:88/101 assertion kills (87.13% raw/
  adjusted), eight survivors, five error-only outcomes,56 compile failures;
  no timeouts/waivers. Both baselines pass;95% gates still fail. Never upgrade
  the score using separate ignored probes or by crediting generic test errors.
- Fresh VM138 exits0:38799/42673 library lines (90.92%),59 unmeasured sources;
  packaging765/787 (97.20%),12 unmeasured sources. Fresh JS138 exits0: core
  7383/7690 (96.01%), client2582/2726 (94.72%),162 unmeasured sources. All98%
  audits fail. Preserve exact per-file delta:20/22 new delegate covered/measured
  lines, plus timing-dependent socket/router changes in unmodified production.
- Original Session134b JS campaign completes with140/451 assertion kills
  (31.04%),178 survivors,23 error-only outcomes,108 timeouts, two infrastructure
  errors and190 compile failures. Both baselines and independent audit agree.
  Its recorded source/tests are older, not current138 inputs. Keep renderer
  cleanup failures uncredited even when the test process has passed or asserted.
  Triage finite procedure-registration/invocation observations and cleanup before
  refreshing the full Session campaign; do not increase deadlines to force a pass.
- Full remote138 campaign and independent audit agree:193/202 assertion kills
  (95.54% raw/adjusted), three survivors, one error-only outcome, five timeouts
  and101 compile failures. Both baselines pass; gate fails on timeouts. Original
  serialized Verify138 exits0, including3817 router,3319 core WASM and2441 client
  WASM cases. Final input/native hashes match; no native consumers remain.
  The confirmed shared native reservation continues into Work139 verification.
  Preserve coverage138-verification and full reports. New remote fingerprint
  survivor afa0f0b40a8bbada4530 is proven non-equivalent by an ignored real-wire
  probe: a delayed old fingerprint opens a third connection after its replacement
  has completed. No waiver or current-score credit. Two ignored meta probes also
  produce independent premature-UNSUBSCRIBE assertions while retaining original
  errors; full copied97-case suite passes VM/JS/WASM. Integrate these after
  frozen verification, refresh matching campaigns, then address larger
  Session/router/native coverage gaps. Complete98%/95% scope remains open.

### Work137 Remote Authentication Behavioral Assertions

- Add13 canonical regressions: an old failed warmup cannot clear replacement
  connection ownership; repaired cryptosign-file warmup must establish one real
  HELLO; public authenticators preserve safe HELLO/AUTHENTICATE denial payloads
  across six RESULT/ERROR shapes without authorizing conflicting success fields.
  Release held responses and join pending work; genuine timeouts remain errors.
- All210 focused tests and frozen Fast137-before pass. Full292-candidate campaign
  and independent saved-log audit both exit0:189/191 assertion kills (98.95288%
  raw/adjusted),100 assertion-only,89 mixed, two survivors and101 compile errors.
  Initial/restored baselines pass; no timeout, error-only or waiver credit.
  Candidate IDs and source/support/runner hashes match136b. All six old error-only
  cases and the connection-identity survivor now have behavioral assertions.
  Source-inspect both remaining survivors (absent-field early return and internal
  list growability), retaining them unwaived. No production/classifier change.
- Complete VM137 collection exits0:38784/42651 library lines (90.9334%),59
  unmeasured sources; packaging765/787 (97.2046%),12 unmeasured sources. Both98%
  audits fail. Preserve the exact per-file delta: six socket partial-frame lines
  lose observations and12 unchanged router lines gain them. Do not attribute
  those timing-dependent differences to the new authentication tests. JS136
  selected inputs are unchanged. Original serialized Verify137 exits0, including
  3807 router,3319 core WASM and2439 client WASM cases. Final source/dependency/
  native hashes match; release the native reservation after confirming no users.
- Ignored meta137-investigation proves four non-equivalent disconnect-ordering
  mutations using unwanted wire unsubscribes, without exception-to-assertion
  wrappers. The copied95-case suite passes VM/JS/WASM. Integrate its two new
  cases after frozen verification, then collect separate canonical evidence.
  Preserve source/config/probe hashes, each mutated copy, logs and companion
  adjudication; no full-campaign score is changed by these probes.
- Preserve coverage137-verification, remote137-mutations, vm137-current and
  meta137-investigation. Pushed28adca89 package/image/profile checks pass; main
  CI stays queued. The original full Session JS campaign continues on its own
  older snapshot. The complete98%/95% milestone remains open; no merge/release.
- Next correctness priority: remote137-investigation reproduces stale successful
  connection installation after reset. Complete a replacement, verify a real RPC
  uses connection1, then release connection0's late WELCOME; the next RPC uses0
  instead of1. Retain actual failing assertion/source hashes. Integrate before
  fixing attempt/session ownership, and inspect stale disconnect callbacks;
  Work137 changes no production behavior and does not fix this new finding.

### Work136 Progressive Native File Lifecycle

- Reproduce13 actual assertions among40 portable cases on original VM/JS/WASM
  source before adding a pending-call guard to the native encrypted-file branch.
  Reject after Result, canceled/timed-out/unauthorized Error, disconnect or result
  listener cancellation, without retiring another active call. Check before E2EE
  preparation/send; retain source-opening/ownership and zero-copy forwarding.
- All40 cases pass on each runtime after the fix. Positive controls independently
  assert exact request/source/range/options/context and no extra buffered packing;
  preparation/send failures preserve retryability and do not finish/close sources.
  This is portable boundary evidence, not native crypto/performance measurement.
  Canonical VM/browser verification, coverage and complete Session mutation targets
  retain the whole suite. All64 selection controls pass; no classifier/threshold/
  operator/waiver changes. The original session134b campaign keeps its old hashes.
- First Fast136 exits127 after a live script edit invalidates Bash's input offset.
  Preserve it as failed harness evidence. Frozen-input Fast136 exits0. Fresh JS136
  passes3327 core and2439 client cases without skips: core7383/7690 (96.0078%),
  client2582/2726 (94.7175%),162 unmeasured sources. The explicit98% audit fails.
  VM136 exits0: library38778/42651 (90.9193%), client8632/9408 (91.7517%),59
  unmeasured sources; packaging765/787 (97.2046%),12 unmeasured sources. Both
  explicit98% audits fail. Original frozen-input Verify136 exits0; final input and
  native hashes match. Release its native reservation only after observing the
  original terminal result; a new reservation covers the136b refresh.
- Inspect and independently audit parent CI35431908342 remote-WAMP artifact:
  292 candidates,191 viable,149 assertion kills, six uncredited error-only outcomes,
  33 timeouts, three survivors and101 compile errors. Assertion score78.0105%; no
  waivers. All33 timeouts include remote_wamp_delegate_wire_test.dart line227's
  impossible HELLO wait after an early mutated warmup failure. Current source/test
  hashes match. Work136b races HELLO against early settlement while retaining
  held-WELCOME sequencing/cleanup and propagating genuine TimeoutException.
  All197 focused tests pass. Full292 mutations and independent saved-log audit
  agree:182/191 assertion kills (95.28796% raw/adjusted), three survivors, six
  error-only outcomes and101 compile errors. Both baselines pass with no timeouts
  or waivers. Compare identical candidate IDs and production/support/runner
  hashes: all33 former timeouts now have actual assertion evidence (eight
  assertion-only,25 mixed). Historical timeout outcomes remain unchanged.
  VM136b exits0 with unchanged measured totals and failed98% target audits;
  original frozen Verify136b exits0, including2439 client WASM cases. Final
  source/dependency/native hashes match; release the native reservation only
  after verifying no remaining consumers.
- An ignored public-API probe demonstrates survivor36559fd15fde79a61e99 is
  non-equivalent. Hold an old ABORT, clear the registry, start a replacement and
  hold WELCOME; finish the old failure and start another warmup. Original source
  shares two connections; the isolated guard-removed package opens three and
  fails the explicit count assertion. Initial mistaken best-effort error and
  duplicate-type compilation attempts are retained, not counted as kills.
  Integrate the regression and rerun complete evidence separately; this probe
  does not belong to the running136b campaign's hashes.
- Parent81b3a76e package/image/profile checks pass but main CI stays queued. CI
  triggers both push and pull_request without concurrency, so duplicate runs are
  visible; do not cancel unfinished mutation evidence merely to clear the queue.
  Preserve coverage136-verification, coverage136b-verification, browser136-current,
  vm136b-current, remote136b-mutations, remote136b-investigation and
  hosted136-parent-remote-wamp. Push this implementation increment and refresh
  hosted checks/strict audit. The complete98%/95% milestone remains open.

### Work135 Complete Authentication Lifecycle Mutation Oracles

- Download and independently audit the complete hosted parent auth-server and
  HTTP-auth reports. Their19 and13 timeouts include earlier assertion failures;
  preserve timeout precedence rather than regrading those campaigns as passing.
  The timeout stack traces identify three auth lifecycle tests and one HTTP
  stalled-body test. Their pre-edit hashes match the hosted inputs.
- Observe HELLO completion over the existing finite microtask drain while the
  provider callback remains held. Retain all capacity, reentrant/duplicate
  cleanup, status and late-error assertions; release callback/cleanup holds in
  teardown even when assertions fail. The observer does not catch Future errors,
  so real exceptions/timeouts remain visible to the test runner. The HTTP test
  races response entry against authentication, observes the configured500ms
  deadline with the body still held, releases it and joins the original operation.
  It asserts an already-returned auth_timeout result, not a watchdog exception.
- Fast135-before, all367 focused auth/HTTP cases and original Verify135 exit0.
  Analysis is clean; frozen input and native hashes match. Verification includes
  3794 router,753 benchmark,3319 core WASM and2399 client WASM cases. Native users
  have finished and the shared runtime window is released. No new line-coverage
  measurement or WASM instrumentation claim; existing missing scopes remain.
- The original complete auth135 process exits0:294 auth-server candidates have
  182 assertion-backed kills (160 assertion-only,22 mixed), seven survivors and
  105 compile errors. Raw/adjusted score96.2963%, no waivers. All274 HTTP-auth
  candidates have186 assertion-backed kills (159 assertion-only,27 mixed),11
  survivors and77 compile errors. Raw94.4162%, adjusted98.9362% with exactly nine
  pre-existing source-hash-pinned equivalents; two other survivors remain.
  Both initial/restored baselines pass; no timeout/error-only/crash credit.
  Independent saved-log audit and current source/test/support hashes agree.
  Both unchanged95% gates pass. All32 formerly timed-out candidates now contain
  actual assertion evidence. Inventories, production and classifier are unchanged.
- All seven auth survivors/source hashes match the prior individual control-flow
  investigation; copy that evidence and its equality check, without adding a
  waiver or deleting defensive guards. Qwen review's alleged missing HTTP
  teardown contradicts existing setup. Retain true exception propagation and
  the finite in-memory oracle, rather than following advice to weaken thresholds.
- Preserve auth135-mutations and coverage135-verification with logs, hash checks,
  companion advice, survivor notes and per-candidate before/after comparisons.
  Parent e8118321 hosted Fast Checks now passes, confirming Work134's fixture fix.
  Package/image/profile checks pass; main CI still contains the pre-Work135 auth
  gate failure at86.24%. Collect candidate hosted evidence after this test/code
  increment. Strict branch-protection/default-workflow findings remain separate.
- Keep original session134b JS process running; its641-candidate inventory is
  isolated and not attributable to later test/source changes. Next address any
  fresh CI failure, then the confirmed progressive encrypted-file terminal-state
  bug. The complete per-component/runtime98%/95% objective remains open; no
  merge to master, publication or version change.

### Work134 Native Reply Payloads And Portable Mutation Fixtures

- Reproduce33 native reply assertion failures in the corrected86-case probe on
  VM/JS/WASM before changing production. Share outbound lazy payload packing with
  the normal path and attach Yield E2EE context first. Preserve packed-byte
  identity for matching encodings, transcode mismatches, preserve empty values,
  and use explicit fallbacks only for null payload members. The final118 portable
  regressions cover payload forms, three serializers, progressive/final replies,
  closed/error handling and real Dart E2EE. They model the native message boundary,
  not FFI execution. Six separate real-native RawSocket/WebSocket serializer cases
  verify72 RPCs with a dedicated callee isolate and bounded cleanup.
- Select full reply/profile suites in canonical VM/browser verification and
  measurement. Add complete641-candidate Session VM/JS targets without claiming
  passing gates. Move the genuine native-provider client test to the native suite,
  preserving all six assertions and awaiting the publish. Keep it in the VM
  mutation target; portable client tests no longer skip a native-only case.
  The unchanged classifier accepts the326-case clean JS campaign baseline.
- Hosted Fast Checks failed after bootstrap resolved test1.32.0 but the isolated
  reporter fixture demanded offline test1.31.2. Copy the workspace lock into the
  fixture and retain real offline resolution and the four-target classifier
  campaign. Mocked version controls verify both lock snapshots. All64 runner
  controls (one Linux-only skip) and64 verification-script controls pass. No
  classifier, inventory, timeout-credit or threshold weakening.
- Original Fast134-before and frozen-input Verify134b complete with exit0.
  Final input/native hashes match. Native integration, packaging/consumer smokes,
  router3794, bench753, core3319 WASM and client2399 WASM pass; final JS also
  passes2399 client cases with zero skips. Analyzer is clean. Native users are
  finished and the shared runtime window is released. Preserve original logs,
  hashes, companion reviews and corrected failing probes in coverage134-verification.
- VM134 measures38770/42649 (90.90%) with59 unmeasured library files, before the
  final native-test move. Packaging765/787 retains12 unmeasured sources. Final
  browser134b is core7382/7689 and client2527/2666, with162 unmeasured sources;
  the denominator changes partly because the native-only stub left JS. Explicit
  98% audits fail; WASM passing tests are not measured line coverage. Preserve
  historical snapshots instead of reattributing them to final harness inputs.
- Full157-candidate meta134 VM/JS campaigns agree:84/101 assertion kills,
  56 compile failures, six uncredited error-only outcomes and11 survivors.
  Raw/adjusted assertion score83.17%, no waivers; initial/restored baselines and
  independent saved-log audit pass. Both95% gates fail. Session134b JS remains a
  live full641-candidate campaign with isolated, hash-pinned inputs; do not restart
  or relabel it as later-source evidence.
- Parent5ece94bb hosted package/image/profile checks pass. Main CI has failed
  Fast Checks and auth-server/http-auth mutation gates (86.24%/92.02%). Retain
  hosted134-auth-server and hosted134-http-auth artifacts for timeout/oracle
  investigation. Refresh the chain after pushing this implementation increment.
  An ignored18-case progressive-file probe passes10 and fails eight actual
  assertions on VM/JS/WASM: the encrypted native branch sends after final result,
  RPC error, disconnect or subscription cancellation. Fix after CI blockers;
  preserve the probe and pre-fix hashes. No full-goal completion, merge or release.

### Work133 Profile Negotiation And Finite Meta Disposal Oracles

- Integrate40 portable session-E2EE negotiation tests covering both supported
  ciphers, required-provider rejection, exact establishment/version types,
  directional key precedence, partial/missing keys and preserved rejection
  metadata. Tests cover negotiation, not cryptographic handshake completion.
  Select the entire suite in VM/browser verification and JS coverage; the separate
  VM coverage script still needs an explicit selection.
- Replace five unbounded meta completion waits with finite exactly-once listener
  assertions, retaining teardown and event ownership checks. Add a deterministic
  concurrent-close test with held unsubscribe acknowledgements and error-visible
  cleanup. All93 meta cases and40 profile cases pass on VM; canonical final
  browser runs retain both complete suites. All60 script-selection controls pass.
- Original Fast133-before and frozen-input Verify133 exit0. Final manifests and
  native artifact hash match, with no remaining native consumers at completion.
  Keep the shared native window reserved for Work134's reproduced reply bug.
  Canonical JS coverage and WASM verification each pass2281 client cases plus one
  native-only skip. JS core7383/7691 and client2518/2701 retain161 unmeasured
  library files; explicit98% audit fails. No new whole-VM or WASM score is claimed.
- Full157-mutant inventories on VM/JS agree:101 viable,56 compile failures,
  84 assertion-backed kills (58 assertion-only,26 mixed), six error-only outcomes
  and11 survivors. Raw/adjusted assertion scores83.1683%; conventional89.1089%
  is not credited as assertion coverage. Both95% gates fail. Initial/restored
  baselines pass and the independent saved-log audit agrees. No equivalence
  waivers or crash/timeout credit. Preserve meta-cache133-mutations and
  coverage133-verification with the exact source/test/support hashes.
- Qwen test/review advice prompted additional profile parameter cases and a
  queued-callback drain. Reject suggestions that would deadlock held unsubscribe
  replies or incorrectly ban a supported cipher. Isolated18-case normal/native
  reply comparisons fail eight native PPT payload assertions on VM/JS/WASM;
  normal cases pass. The expanded62-case VM probe fails21 native cases, including
  missing E2EE packing/provider rejection and progressive reply payloads. These
  controlled metadata-boundary probes are not actual FFI measurements. Fix and
  integrate them next, retaining the pre-fix logs and fresh final verification.
- Parent5ece94bb package/image dry runs pass; CI is queued without an observed
  failure and the profile run remains pending. Refresh hosted evidence after push.
  The complete98%/95% goal remains active; no merge/publication/version change.

### Work132 Complete VM Mutation Oracles And Meta Lifecycle Assertions

- Remove pure-VM fail-fast, retaining complete browser/native-file execution,
  isolated-file sequencing, deadlines and classification. Reproduce the old
  omission using a real Dart package: an early runtime error hides a later
  assertion, timeout or process exit. The canonical four-target control verifies
  actual mixed evidence only when an assertion fails; error-only, timeout and
  process failure remain uncredited. All63 runner controls (one Linux-only skip)
  and59 script controls pass, including positive/negative complete-suite selectors.
- Integrate the92-case meta suite with finite first/duplicate event assertions,
  immutable no-op identity, failed disconnect and exact concurrent-disappearance
  success oracles. Both VM scripts explicitly select the entire suite. Focused
  VM/JS/WASM pass; final VM meta coverage259/259 is a module slice only.
- Preserve and finish the original Fast132, Verify132, browser coverage and full
  mutation processes. Fast and Verify exit0; frozen inputs and native hash still
  match. Release the native window after lsof confirms no remaining users.
  Browser coverage and WASM verification pass2240 client cases plus one genuine
  native-only skip. Canonical JS core7383/7691 and client2506/2698 retain161
  unmeasured sources; the98% audit remains red. No measured WASM score is claimed.
- Full157-candidate inventories per runtime have56 compile failures and101 viable
  mutants:82 assertion kills (58 assertion-only,24 mixed), six error-only
  detections,12 survivors and one timeout. Both raw/adjusted assertion scores are
  81.19%, with no waivers. Initial/restored baselines and independent log audit
  pass; recorded source/test hashes match. The unchanged95% gates fail honestly.
- Qwen review completed. Its alleged isolated-file argument retention and absent
  fixture teardown contradict source/controls; no-op identity is observable
  because public immutable models retain identity equality. Do not weaken these
  assertions. The unbounded disconnect wait is a real remaining mutation-oracle
  gap, not a passing-score claim; improve it in the next snapshot. Optional GLM
  judge endpoint is unavailable independently of the working Qwen backend.
- Preserve coverage132-verification, coverage132-meta, browser132-current and
  meta-cache132-mutations. The ignored32-case session-E2EE profile probe passes
  all three runtimes but remains outside canonical evidence. Integrate it next.
  Parent f6049b8e package/image/profile checks pass; CI remains queued. Refresh
  the hosted chain after push; no merge, publication or version change.

### Work131 Meta Hydration Race And Portable Binding Regressions

- Preserve the original Fast131, Verify131 and two mutation processes until
  their observed terminal exits. Fast and Verify exit0; both mutation gates exit1
  with complete inventories, not an infrastructure failure. Frozen inputs and
  ffi-test library hashes still match. Release the shared native window only
  after verify finishes and no library users remain.
- Reproduce successful cache initialization after the last hydration reply
  closes its transport before the asynchronous disconnect callback runs. The
  production fix checks Session.isConnected before accepting the snapshot.
  Add78 canonical malformed-input, cleanup, concurrency, immutable-snapshot and
  error-identity regressions. All82 meta cases plus1814 binding and9 local cases
  pass on VM, JS and WASM. Canonical browser verification and measurement retain
  those full suites, with2230 client cases and one native-only skip. No native
  binding regressions or assertions are removed.
- Verify131 and focused runtime suites pass;58 script controls,62 mutation
  controls (one Linux-specific skip) and27 audit controls pass. Analysis exits0
  with seven informational missing-brace lints, no errors/warnings. Local review's
  alleged topic-count and cleanup issues are contradicted by the ten-topic source
  inventory and independently verified cross-runtime cleanup/error assertions.
- Canonical JS measures core7383/7691 and client2506/2698, with161 unmeasured
  library sources. Meta JS301/302, binding JS643/652 and focused Meta VM258/259
  remain explicitly scoped measurements. The explicit98% audit fails; WASM
  runtime success remains distinct from measured executable-line coverage.
- Both full meta-cache mutation inventories generate157 candidates,56 compile
  failures and101 viable mutants. VM has65 assertion-backed kills,16 error-only
  detections,19 survivors and one timeout; JS has66 assertion-backed kills,
  nine error-only detections,19 survivors and seven timeouts. Raw/adjusted
  assertion scores64.36%/65.35% agree with the independent saved-log audit.
  Initial/restored baselines exit0; hashes match. No equivalence waivers or
  timeout/error-only credit. Keep the unchanged95% gate failing honestly.
- Prepared ignored92-case follow-up passes all three runtimes; eight isolated
  controls using its earlier89-case snapshot turn survivors into assertion-only
  kills. Changes separately observe first/duplicate deletes, burst snapshot
  identity, no-op member updates, failed disconnect and missing Meta objects.
  Replace unbounded changes.first in the probe with finite event collection.
  These diagnostic outcomes do not change canonical131 scores. Further controls
  using unchanged82-case tests show VM fail-fast hides later genuine assertions
  for two error-first mutants; a third remains error-only. Correct the runner
  with regression controls, integrate the follow-up and explicit VM meta suite
  selection, then collect fresh complete inventories.
- Evidence: coverage131-verification, browser131-current, coverage131-meta and
  meta-cache131-mutations. Parent ad456802 package/image/profile checks pass;
  main CI remains queued without known failures. Refresh checks after push,
  preserving pending/default-workflow/branch-protection findings. No merge,
  release, version change or whole-milestone completion claim.

### Work130 Canonical Client Browser Scope And SCRAM Request Gates

- Resume the original Fast130 process rather than starting another baseline;
  observe exit0 before edits. Reproduce the main-client suite's FFI import loading
  failure on JS/WASM, then conditionally export the unchanged native probe or a
  browser skip reason. Preserve the native-provider case: the focused VM run
  passes90 tests without skips; canonical browser selection passes329 plus one
  genuinely native-only skip on each compiler. Add main-client and meta-cache
  suites to verification; coverage now includes those and WebSocket/form suites.
- Assert positive SCRAM lower-bound acceptance by observing only the recognized
  ArgumentError rejection. Rethrow unrelated errors; no generic exception-to-
  assertion conversion. Complete12-candidate VM and12-candidate JS request
  inventories score100% raw/adjusted assertion kills. Both initial/restored
  baselines exit0, hashes match and independent saved-log audit agrees. JS has six
  assertion-only and six mixed outcomes, all with actual assertion failures;
  there are no test-error-only kills, timeouts, compile failures or waivers.
  Register both CI gates at the unchanged95% threshold and require their jobs in
  the strict deployment audit. The wider Work129 Worker50% result remains open.
- Analysis,58 script controls,27 audit controls and frozen Verify130 pass; verify
  includes3794 router,3319 core WASM and329 client browser tests. All recorded
  inputs and native artifact hash match; release the native window. Local review's
  suggestion to loosen the narrow error-message filter is rejected: a valid
  constructor must not reject, and unrelated errors must remain uncredited.
  Its untracked-file concern is addressed by committing both helper variants;
  focused CI review finds no concrete issue. No threshold or timeout change.
- Canonical JS measurement passes3327 core and329 client tests: core7364/7676
  (95.94%), client1785/2240 (79.69%),162 library files unmeasured. The broader
  client scope exposes actual gaps; it does not regress to the forms-only98.59%
  claim. Preserve raw reports and failed explicit98% target audit. These are
  measured compiler-selected sources, not complete package/WASM coverage.
- Ignored browser probes preserve every one of1814 message-binding cases and
  pass on JS/WASM with only entrypoint/relative-import changes; all9 unchanged
  local-transport auth cases pass too. Integrate their entire suites next.
  Both default and stateless MCP HTTP constructors reproduce Unsupported
  operation: Platform._version through dart:io HttpClient on both compilers.
  Portable form tests do not establish browser HTTP/session/OAuth readiness.
  No production HTTP change is made here. Retain probes and hashes separately.
- Evidence directories: coverage130-verification, browser130-current,
  scram-request130-mutations and coverage130-client-browser under the milestone
  output root. Parent a0897235 package/image/profile checks pass; main CI remains
  live with no observed failure. GitHub CI triggers both push and PR and has no
  concurrency cancellation; do not assume older runs were canceled. Inspect
  current-head hosted checks after push without duplicating manual dispatches.
  Keep the full component/runtime98%/95% goal active; no merge/release/version bump.

### Work129 Deterministic SCRAM Lifecycle And Remaining Browser Scope

- Observe the original fast129 baseline and JS/WASM prototype sessions exit0
  before integrating tracked changes; do not restart completed campaigns. Add14
  browser lifecycle cases plus10 portable request/exception cases. A controlled
  Worker records transfer arguments without pretending to perform real buffer
  detachment; real-worker cryptography, cancellation and responsiveness tests
  remain. Restore globals per test and use explicitly delivered events/manual
  timers rather than counting test-runner deadlines as assertions.
- All55 focused cases pass on each browser compiler,10 request cases pass on VM,
  and the new files analyze cleanly. Canonical JS coverage completes3327 core and
  248 client-form cases: core7319/7631 (95.91%), client forms279/283 (98.59%),171
  unmeasured library sources. Worker boundary94/94 is a measured slice, not a
  component/runtime completion claim. The explicit98% target audit fails.
- Add reproducible core-scram-worker-web, core-scram-request-vm and
  core-scram-request-web targets, retaining the full source/operator inventories
  and all existing worker tests. Run bin/test-mutations with all three targets,
  output scram-lifecycle129-mutations and process timeout60. Report complete=true;
  every initial/restored baseline exits0, and source/test hashes match.
- Worker27 candidates produce12 assertion-backed kills, four uncredited test
  errors, six timeouts, two survivors and three compile errors:50% raw/adjusted
  assertion score, not66.67% conventional detections. Late-result guard removal
  now causes six test errors; retain that diagnostic without assertion credit.
  Repeat-dispose and disposable snapshot growability survive; no equivalence
  waivers. Request VM/JS each produce11 assertion kills and one uncredited test
  error among12 candidates:91.67%, not100%. The latter always rejects valid
  keyLength values; add an explicit positive acceptance assertion, not blanket
  conversion of arbitrary crashes/deadlines to test failures. All three95% gates fail
  honestly. A separate audit of saved logs agrees with the campaign classifications.
- Frozen Verify129 exits0, including Rust/native, public installed-package/live
  router checks,3319 core WASM cases and250 client browser cases. All recorded
  inputs and native artifact SHA256 match afterward; release the native window.
- While inputs were frozen, an ignored main-client browser probe replaces only
  its FFI-only support import and adds browser metadata. All76 cases remain:
  75 pass on JS/WASM; one genuine native provider case is inapplicable. Four
  meta-cache cases pass on both compilers. Diagnostic JS1198/1588 (75.44%) retains
  223 repository library sources as unmeasured and fails policy. Preserve the
  prototype, hashes and logs in coverage129-client-browser; it is not canonical
  package coverage. Next integrate conditional test support and broader client
  browser selection without removing native cases.
- Parent b6b62f4f package, image35421916560 and WAMP35421917385 dry runs pass.
  Main CI35421877676 is still live with no observed failed job. Strict audit129
  remains non-green for pending CI, unprotected feature branch and the mutation
  diagnostics workflow not yet discoverable from the default branch. No merge or
  branch-policy change to silence these findings. Refresh hosted evidence after
  push. Evidence lives under coverage129-verification, browser129-current and
  scram-lifecycle129-mutations. Narrow local review found no concrete global
  restoration bug; suggested timer cleanup is already owned by deriver teardown,
  and the manual timer does not schedule platform work. GLM is independently
  unreachable; routine local companions ran successfully. The full goal is open.

### Work128 Full Core Browser Integration And Worker Length Validation

- Revalidate the native window rather than inferring liveness from stale logs.
  Session3580 is absent and no matching mutation/native artifact user remains.
  Its2399-candidate RouterBinding report stops at559 outcomes, complete=false:
  205 detected failures (188 assertion-backed,16 test errors,one unknown),122
  compile failures,186 survivors,46 timeouts. No accepted
  final score. Preserve it; the current runner cannot resume existing output.
- Fast128-before completes exit0 before tracked implementation edits. Integrate
  the prepared Work127 conformance/SCRAM tests without deleting original cases.
  All29 vendored fixture files preserve exact bytes, including numeric spellings,
  Unicode and line endings. Python stdlib generation plus SHA-pinned freshness
  checks requires no new Node runtime in canonical verification. Ten controls
  reject changed/added/deleted sources, modified/missing outputs, symlinks, unsafe
  names, empty inventories and input drift; empty files remain represented.
- Retain101 conformance cases and add96 literal/malformed controls for an
  independent test-only MessagePack reference. BigInt bounds precede int conversion;
  unsupported values fail closed. VM/WASM cross-check the original msgpack_dart
  oracle too. Preserve all17 legacy SCRAM cases and fixed native proof vectors;
  browser Argon2 uses real workers, with seven additional worker contract tests.
- Add18 worker boundary/lifecycle regressions. Five wrong-length cases reproduce
  an actual missing check on both JS and WASM from the canonical package path.
  Validate exact requested keyLength before copying/completing and clear malformed
  results before failing with a fixed diagnostic. Cover valid16/32/64-byte results,
  non-byte responses, concurrent request isolation, failure recovery and disposal.
  All245 focused browser tests pass per compiler;214 conformance/SCRAM VM cases pass.
  These are test-worker fault injections, not evidence of attacker control of the
  production Worker. Existing64MiB event-loop responsiveness regressions also pass.
- Canonical browser verification/coverage now runs the entire core test directory
  from its package root; source-contract tests reject reversion to a selected
  subtree or test-name filters. All56 script tests pass. Increase the bounded
  whole-suite allowance from420s to900s for the larger inventory; per-test timeout
  and coverage targets remain unchanged. Upload raw browser coverage in CI.
- Canonical browser coverage128 completes exit0 with3303 core tests and248 client
  form cases. Current hashes match: core7307/7631 (95.75%), client forms279/283
  (98.59%),171 unmeasured library sources. The explicit98% audit fails. This is
  JS measurement, not WASM or Worker-module coverage.
- The complete27-candidate worker campaign finishes with both baselines exit0,
  matching source/test hashes and an agreeing independent kill-log audit. Nine
  assertion-backed kills, six uncredited test errors, six timeouts, three survivors
  and three compile failures yield37.5% raw/adjusted assertions, not the62.5%
  conventional detection score. Removing/inverting the new length guard produces
  assertion failures; always rejecting valid lengths currently yields test errors
  and is uncredited. No waivers or policy changes. Investigate survivors at the
  repeated-dispose guard, disposable list growability and completed-result guard;
  the latter requires explicit queued-response/late-result coverage. Next use
  deterministic browser boundary fault injection rather than turning timeouts
  into assertions or attributing old scores to stronger tests.
- Frozen-input Verify128 completes with observed exit0 on original session88782,
  including Rust/native, installed-package/live-router checks,3295 core WASM tests
  and250 client browser cases. All recorded source/test/tool hashes match. No
  native artifact users remain, its SHA is unchanged, and the coordinated native
  window is released. No new native campaign. The full98%/95% milestone is not
  complete. Main PR CI35382375488
  at4bfd4c2d is now green across32 jobs; refresh hosted evidence after this increment.
- Evidence: /tmp/connectanum-coverage128-* logs and input hashes, plus ignored
  coverage128-worker-boundary, scram-worker128-mutations and browser128-current
  under out/regression-coverage-2026-09-15. Broader local review hit its output
  limit; a narrow worker-check review found no concrete issue. Fixture review
  incorrectly claimed empty-string decoding and impossible traversal filenames
  were bugs; source inspection and integrity controls refute those claims. The
  independent GLM endpoint is unavailable. Do not treat advisory output as proof.

### Work125/126 WASM Integrity And Collector Overhead

- Independently decode source-map VLQ and verify exact inventories, source/module/
  map hashes, breakpoint classifications and raw pause locations. Inventory350
  production Dart files across packages and example application; unselected or
  unmapped files stay visible. The validator's43 unit tests pass.
- Original browser session83543 completes exit0 with212 unchanged completion tests.
  Observe144 of149 mapped source lines, four not observed and one partially
  instrumented/not observed. Keep349 other files unmeasured. The smaller two-test
  compilation mapped130 lines: compiled maps alone are not an executable-source
  denominator, even with O0. No package-wide WASM percentage is claimed.
- A new ignored one-shot launcher retires each exact breakpoint only after a
  validated hit and acknowledged removal, preserves its initial inventory and
  retirement events, and atomically replaces reports. Session40513 passes the
  same212 tests, with720 debugger pauses instead of42202. Independent validation
  confirms identical line states and all25 unresolved offsets. These are boolean
  observations, not hit-frequency or production performance measurements.
- Inspect raw module hash differences rather than hiding them. They occur only
  in generated package:test bootstrap names in the debug name section and one
  source-map URI per module. A section-aware comparator verifies byte-identical
  executable/other sections and exact source-map content except that URI. Its12
  tests reject code, offset, production-URI and unrelated-debug-name corruption.
  Together with23 retirement/I/O tests, all78 Node tests pass.
- Inventory-driven session88665 passes77 MessagePack codec WASM tests. Two sources
  have212 mapped lines: nine observed,185 not observed,18 partially instrumented
  and not observed. Preserve348 unmeasured sources. The existing JS-only fallback
  suite is not applicable to this run; WASM takes its supported64-bit ByteData
  delegate path. Do not import JS hits or automatically exclude fallback lines.
- [V8 IsBreakable](https://raw.githubusercontent.com/v8/v8/14.9.155/src/wasm/wasm-opcodes-inl.h)
  and [FindNextBreakablePosition](https://raw.githubusercontent.com/v8/v8/14.9.155/src/wasm/wasm-debug.cc)
  explain the captured control-opcode relocations. Keep those unresolved without
  credit. An observed different exact offset on the same Dart line is independent
  evidence, not a waiver. The [WASM custom-section definition](https://webassembly.github.io/spec/core/appendix/custom.html)
  supports retaining debug names separately from executable-section comparison.
- Workers/startup/deferred-target completeness, executable-line inventory and
  portable canonical/CI integration are still open. Prototype files, validators,
  raw maps/modules and reproducible commands are in wasm125-validator and
  wasm126-one-shot. They are not a shipped measurement gate.
- Preserve native campaign3580 and its frozen artifact/source/test snapshot.
  All captured hashes match settled Verify123. Full-core JS session36285 completes
  exit1 with3077 passing tests and five failures. Four legacy tests incorrectly
  expect synchronous Argon2 to succeed on web; conformance setup attempts to read
  vendored fixtures through dart:io. The7237/7602 (95.20%) line result remains
  diagnostic, not accepted green coverage. Preserve raw data in browser126-core-all.
- Prepare seven real-worker SCRAM contract regressions in the ignored
  coverage126-scram-browser-contract directory. JS session3463 and WASM22985 pass
  all seven: synchronous Argon2 rejects without producing a client key, async
  derivation preserves the unchanged ASCII/UTF-8/UTF-16 proof vectors, and properly
  bound worker-derived client/server keys reproduce the cached proof. The first
  outside-package browser invocation41438 times out during suite loading; running
  from repository root resolves the test-server path. It is a retained diagnostic,
  not a passing test. Scratch-path analysis reports two dependency-layout infos;
  package integration and canonical verification remain pending.
- Next integrate platform-correct SCRAM regression expectations without deleting
  native vector assertions and make the conformance fixture harness browser-readable
  rather than dropping its tests. Do not restore synchronous web Argon2 or infer
  final runtime coverage from this failed full-core baseline.
- Main PR CI35382375488 has11 successful jobs, including Fast Checks, WampApp
  Consumer and Core Browser Coverage, with no failed jobs observed at this check.
  Remaining jobs and final strict hosted success are still pending.
- Local companion advice was checked independently. Broad requests hit output
  limits; narrow advice to mark a removal retired before acknowledgement was
  rejected. The paused target cannot execute another hit before resume, and a CDP
  error invalidates the report. GLM was separately checked and unavailable.
  No production changes, new waivers or threshold/operator changes. Bookkeeping
  remains uncommitted until it can accompany an implementation increment.

### Work124 WASM Measurement Feasibility

- Preserve the original full RouterBinding mutation process and frozen inputs.
  Browser-only probes use `CONNECTANUM_SKIP_NATIVE_BUILD=1` with the native
  library environment unset; no native build/runtime or replacement campaign.
- Confirm an instrumentation gap with identical canonical MCP completion tests:
  Chrome JS emits134 coverage source entries, including production Dart sources;
  WASM emits `coverage: []` despite both tests passing. Installed versions are
  Dart3.13.1, test1.31.2, coverage1.15.1 and Chromium149.0.7805.0.
- Investigate the [Chrome debugger protocol](https://chromedevtools.github.io/devtools-protocol/v8/Debugger/)
  and [WebAssembly source-map conventions](https://github.com/WebAssembly/tool-conventions/blob/main/Debugging.md).
  Unlike the JS profiler path, debugger breakpoints can observe actual WASM byte
  offsets. Six separate controls distinguish taken and untaken branches in a
  tiny fixture and the real MCP completion validator. Browser bytecode matches
  the compiled module, all selected fixture breakpoints resolve exactly, and
  each hit's call-frame location matches its requested offset.
- An ignored prototype Chrome launcher inserts a barrier after WASM compilation
  but before instantiation, then instruments the unchanged package:test harness.
  Final v4 session8795 exits0 with both existing tests passing, no observer
  errors,393 exact breakpoint locations and94 observed Dart source lines. The
  complete402-offset selected inventory retains nine relocated locations as
  unresolved; those are removed and receive no hit credit. Do not treat nearby
  instruction placement as execution of the requested source location.
- Preserve compiled WASM, source maps, source hashes, debugger events and browser
  version. Independent report checks pass and reject ten corrupted/incomplete
  evidence controls. Earlier v1/v2/v3 probes retain their source-map URL,
  nonexact-breakpoint and output-pipe diagnostics; they are not final evidence.
  The first local review's proposed profiler cross-check is inapplicable because
  the profiler emits no WASM entries. The later broad review was token-limited
  and is not approval.
- Evidence is under `out/regression-coverage-2026-09-15/wasm124-debugger`, with
  controls in `wasm124-probe` and `js124-control`. Reproduce the checks with
  `node out/regression-coverage-2026-09-15/wasm124-debugger/check-results.mjs`.
  This does not yet establish a production collector, executable-line inventory,
  package-wide percentage, worker/deferred-module coverage or startup coverage.
  Source maps also contain declaration/end positions; they are not an independent
  executable-line denominator. No source exclusions, threshold changes or
  package-wide WASM coverage claims are introduced.
- Package dry runs, router-image35382402068 and WAMP-profile35382403818 pass for
  exact head4bfd4c2d. Strict audit124 exits1 while main CI is queued; branch
  protection/default-workflow findings remain. Keep original CI observers and
  the full2399-candidate native mutation process. Settled Verify123 and captured
  workspace hashes still cover the untouched implementation. Leave these notes
  uncommitted until they can accompany an implementation increment.

### Work123 HTTP Authentication Lifecycle

- Add26 focused contracts for multi-round state rotation, replay, identity and
  route/profile binding, async pending/grant capacity, failure/expiry/lockout,
  late factory creation and shutdown. A controllable authenticator suspends
  callbacks without relying on timing races. Preserve normal wire semantics.
- Reproduce late HELLO/AUTHENTICATE completion after dispose: success returns200
  and issues a token, challenge returns401 and recreates state, late exceptions
  leave the synthetic request unanswered. Eight regressions fail on the old code.
  Track active transactions, mark auth disposed before cleanup, abort active and
  pending work, and guard results in the caller after awaiting. Make abort
  idempotent. Two more regressions reproduce unhandled cleanup errors; contain
  those during disposal with a sanitized event, never plugin error details.
- All26 focused tests pass. Poll helper deadlines now raise TimeoutException,
  not TestFailure; positive/negative controls ensure timeouts cannot become
  assertion mutation credit. The initial grant-capacity fixture incorrectly
  expected429 rather than the existing503 contract and was corrected; this was
  not a production bug. The late-error pre-fix timeouts are not assertion kills.
- Fast123 and original Verify123 session25534 pass. Final cleanup/test changes
  happened during that run, so settled-input Verify123 session7615 also runs and
  completes with observed exit0, including native, installed-package/live-router
  and Chrome WASM tests. All workspace input hashes match afterward. Full VM123
  refresh completes once on original session52707 with observed exit0 and matching
  hashes. Measured library lines38711/42670 (90.72%); router17073/19364 (88.17%).
  Binding3090/3666 (84.29%) still leaves576 unhit lines. Client8570/9427 (90.91%)
  is six hits below VM115 because unchanged socket-fragmentation buffering was
  not exercised in this run; retain the lower current measurement. Packaging
  remains765/787 (97.20%). Both explicit98% target audits fail, with59 library
  and12 packaging sources still unmeasured. Floors passing is not completion.
  Runtime coverage session57025
  passes245 tests but predates final inputs and remains diagnostic only.
  Preserve red/green logs and settled-input hashes under coverage123-http-auth-
  lifecycle. New full router-binding inventory has2399 candidates with matching
  source/test hashes; it is not a campaign or score. The consumer task explicitly
  yields the native window through validation and the subsequent full campaign.
- Narrow Qwen test advice informed replay/capacity cases. Its first full review
  was truncated; speculative GC, map atomicity and double-abort claims were
  independently rejected. The cleanup-error concern was reproduced and fixed.
  The separate GLM endpoint is unavailable. Keep the full milestone active;
  no merge, publication, version or threshold changes.

### Work122 Native Binding Boundary Contracts

- Add 128 regressions for direct/non-direct loader state, absent fragments,
  caller-owned overrides, conflicting INTERRUPT mode sources, full HELLO/WELCOME
  identity, minimal unknown frames, optional ABORT payloads and normalized JSON
  nested-list behavior. Existing negative tests and all helper controls remain;
  no exception catches, production changes or equivalence waivers are added.
- All 3687 focused tests pass (1814 client,1873 router), analysis and diff checks
  pass, and measured binding-file lines remain584/584 and575/575. The focused
  LCOV correctly fails whole-workspace policy because other sources are absent;
  it is not a package-wide pass. Fast122 completes before edits; frozen-input
  Verify122 also completes with observed exit0, including Rust/native, installed
  consumer smoke and Chrome WASM. Final hashes match. Release native to the
  consumer task before further native work.
- Full client492/router666 campaigns complete on original sessions72358/77614
  with observed exit0. Client381/398 viable assertions (95.73%),9 uncredited errors,
  8 survivors,94 compile failures; router496/519 assertions (95.57%),10 uncredited
  errors,13 survivors,147 compile failures. Raw/adjusted scores match; no new
  equivalents. Both baselines, current input hashes, full source/operator inventory
  comparisons and independent kill-log audits pass. Prior Work121 reports remain
  separate. These focused file gates do not establish whole-component coverage.
- JS coverage session41373 completes exit0 in browser122-current: selected core
  6628/6973 (95.05%), client forms279/283 (98.59%),172 unmeasured library sources.
  All browser input hashes match. Do not infer WASM coverage from passing tests.
  Keep VM115 as the last full VM snapshot until it is actually refreshed.
- Qwen's initial paired review was truncated; both narrowed reviews complete
  without concrete findings. Discard unsupported GC/atomicity speculation after
  source inspection. Evidence and logs are under coverage122-binding-boundaries.
  The next largest concrete line-gap lead is HTTP multi-challenge state rotation,
  route/identity/profile preservation and capacity/failure cleanup in router
  binding. Those paths are live, not candidates for coverage exclusions.

### Work121 Native Binding Assertion Oracles

- Add198 metadata dispatch contracts across JSON/MessagePack/CBOR and direct/
  non-direct binding. A valid competing UnknownMessage frame makes mistaken
  fallback observable without relying on malformed-frame errors. Assert exact
  classes, codes, distinct IDs and control fields. Keep existing negative and
  invalid-full-frame/no-decode tests intact.
- Assert known-valid synchronous full-frame parsing and nullable field presence
  before casts/dereferences. Catch only FormatException/ArgumentError in these
  success fixtures. Thirty controls preserve single evaluation, returned object
  identity, nullable values and unchanged runtime, unsupported-serializer, type,
  timeout, filesystem/socket/process, assertion and resource errors.
- All3559 focused tests pass (1732 client,1827 router;3331 previously). Focused
  analysis and diff checks pass. Fresh VM file lines584/584 client and575/575
  router are100%, not whole-package coverage. The scoped whole-workspace policy
  check correctly fails for unrelated unmeasured files; no policy was relaxed.
- Fast121 and frozen-input Verify121 complete with observed exit0, including
  Rust/native, installed-package/live-router and Chrome WASM. All final input
  hashes match; explicitly release the native window for the consumer task.
  Do not claim a new whole-VM snapshot or WASM line measurement.
- Client492 completes with369 assertions,11 uncredited errors,18 survivors and
  94 compile failures:92.71% raw/adjusted assertions versus58.04% previously.
  Both baselines, all three input hashes and independent kill-log audit pass;
  the492-candidate source/operator inventory is unchanged. Its95.48% conventional
  score does not satisfy the95% assertion gate; session29088 exits1 as expected.
  Router666 also completes:484 assertions,17 uncredited errors,18 survivors,
  147 compile failures;93.26% raw/adjusted assertions versus64.74% previously.
  Both baselines and the independent log audit pass, and input hashes matched
  before Work122 edits. Session94472 exits1 as expected. Preserve both completed
  reports as Work121 evidence. The existing client fallback mutant now has an assertion
  instead of an error-only outcome. Do not credit remaining runtime errors.
  Investigate full-frame type/length checks, conflicting INTERRUPT mode fields
  and unnecessary non-direct custom loaders; these leads are not equivalences.
- Both Qwen reviews completed; independently reject their inconsistent-helper,
  nonexistent YIELD-mode assertion and ABORT-null-safety claims. GLM's separate
  endpoint is unavailable. Keep evidence, original failures and final-input
  hashes under coverage121-binding-oracles and bindings121-vm. No production,
  threshold, equivalence or version changes. At predecessor c7710381 package,
  router-image and WAMP-profile dry runs pass; main CI is queued. Refresh hosted
  status after pushing. The complete regression/mutation milestone stays open.

### Work120 Remote Credential Isolation And Wire Contracts

- Add valid/default parser, TLS opt-in, credential file identity, authentication
  cardinality, anonymous/non-remote warmup and explicit response discriminator
  tests. Preserve all negative tests and exact wire-value checks. Runtime,
  filesystem, socket, process and timeout failures do not become parser kills.
- Reproduce a real32-bit credential fingerprint collision with three failing
  tests before changing production code: inline delegate identity, file-backed
  credential rotation and live-session reconnect. Replace the short fingerprint
  with SHA-256 over exact UTF-16BE code units, clear the temporary encoding, and
  verify five independent Unicode vectors including unpaired surrogates. This
  hash is an in-memory identity, not a password KDF or persisted verifier.
- Add a controlled wire warmup test: a later malformed configuration must not
  report aggregate completion before an earlier pending connection settles.
  Preserve transport/process failures; do not treat them as assertion kills.
- All197 focused tests pass (146 before); analysis is clean. Final focused VM
  source lines571/574 (99.48%); three unhit lines remain. Fast120 and original
  Verify120 pass. Two narrow test guards changed during that verifier, so
  frozen-input Verify120b also completes with observed exit zero, including
  Rust/native, installed-package/live-router and Chrome WASM. Final hashes match;
  release the native window. Assert the
  CA map type before containsPair and successful RangeError-free synchronous
  inline cache-key construction. Other runtime/infrastructure failures remain
  uncredited. No change to mutation operators, thresholds or equivalent waivers.
- Earlier286-candidate remote-wamp120 completes below gate at172 assertion
  kills,11 uncredited errors,four survivors,99 compile failures:91.98% raw and
  adjusted assertion score. Keep it as old-source diagnostic evidence, not
  final-snapshot evidence. The292-candidate120b campaign also predates final
  guards:172 assertions,16 errors,three survivors,101 compile failures (90.05%).
  It confirms the new controlled warmup assertion kills the eagerError survivor.
  Final120c completes with observed exit zero:292 candidates,182 assertion kills,
  six uncredited errors,three survivors,101 compile failures;95.29% raw/adjusted
  assertions,98.43% conventional detection. Both baselines and all14 source/test/
  support hashes pass; independent audit agrees and the292-candidate inventory
  matches120b exactly. No new waivers. Final snapshot is final120c-input.sha256.
- GLM's independent endpoint is unavailable. Two focused Qwen fingerprint
  reviews hit output limits and are not approval. Later completed fingerprint
  and cache-key assertion reviews have no concrete findings; independently
  inspect call sites, code-unit bounds, collision reproductions and vectors.
  Three120b survivors remain reviewed and unwaived: absent-key early return,
  connecting-future identity guard and private authmethod-list growability.
  Evidence: coverage120-remote-oracles, remote-wamp120c-vm and the named mutation
  reports under the shared root. No merge, publication or version changes.
- At predecessor f9fd4f41 package dry runs and WAMP35362469253 pass; CI is queued.
  Refresh all required hosted evidence, including router-image dry run, after
  pushing this production fix. Next client/router binding assertion gaps remain
  58.04%/64.74%. The unchanged client binding baseline passes1621 tests; inspected
  failure categories and rejected companion suggestions are in
  coverage121-binding-oracles. No new binding score or whole-component gain.

### Work119 Benchmark Configuration And Browser Evidence

- Preserve malformed-input tests and exact values while asserting that known
  valid parser calls succeed. Only FormatException/RangeError are converted to
  parser-contract assertions; controls preserve other error identities, single
  evaluation and nullable returned values. No production or policy changes.
- Add fixed-length YAML scenario/nested-list tests with element replacement,
  mutable programmatic construction and top-level options/JSON ownership checks.
  All102 focused tests pass (86 before); analysis is clean. Focused parser VM
  coverage88/89 (98.88%), not whole-package coverage.
- Full72 benchmark-config inventory passes:44 assertion kills,28 compile
  failures, no survivors/errors/timeouts/waivers;100% raw/adjusted assertions
  versus70.45% previously. Both former growability survivors now have actual
  assertions. Baseline/restored tests and source/test hashes pass; candidate IDs,
  operators and replacements match the original inventory. Independent log audit
  confirms the score. Fast119 and settled-input Verify119 complete with observed
  exit zero, including native, installed-package/live-router and Chrome WASM
  tests. Final input hashes match and the native window is explicitly released.
- Final lazy118c JS finishes on its original handle:223 assertion-backed kills
  (143 assertion-only,80 mixed),16 survivors,50 compile failures;93.31% raw,
  96.54% adjusted using eight existing equivalents. Both baselines and current
  input hashes pass; independent kill audit agrees. Survivor IDs match VM, so
  retain the individual Work118 review. No error-only/unknown/timeouts.
- Audit older complete, still input-matching remote-delegate97b/client-binding92/
  router-binding93 logs rather than inheriting conventional scores: assertion
  scores59.89%/58.04%/64.74%, with68/149/165 uncredited errors. These are the next
  gates, not fresh current-runner results or qualifying evidence. Original and
  audited reports remain separate. Do not mask socket/process/FFI failures.
- Qwen's proposals to unify constructor mutability or deep-freeze options were
  rejected after source inspection; both would change existing behavior outside
  this task. No deep-immutability claim is made. Evidence/review notes live under
  `coverage119-bench-oracles`, `bench-config119-mutations`, `bench-config119-vm`,
  and `coverage118-oracles/lazy118c-web-kill-audit.json` in the shared evidence root.
  No merge, publication, version change or whole-milestone completion.

### Work118 Payload And Remote Auth Contracts

- Add a payload contract suite without removing any legacy tests. Check nullable
  fields, decode counts, byte/alias ownership, map-form and serialized PPT,
  plaintext discrimination, and encrypted forwarding. Both wrappers retain all
  four suites and support hashes; tooling guards their imports and invocations.
  VM file sorting made JSON list order ineffective, so use an explicit entry
  point to run contract assertions before fail-fast legacy dereferences.
- Final lazy118c VM has289 candidates,221 assertion kills,two error-only,
  16 survivors,50 compile failures:92.47% raw/95.67% adjusted with eight unchanged
  pinned equivalents. Baseline/restored tests pass; source/test/support hashes
  match. The two forced-getter null errors remain uncredited. Earlier VM
  campaigns remain diagnostics, not final evidence.
- Final payload selection passes155 tests on VM and JS (113 before). Focused
  payload file VM lines are412/413 (99.76%). The earlier JS mutation snapshot
  completed below gate and predates the final boundary cases. The final
  `lazy118c-web-mutations` campaign is running without duplicating the earlier
  process. Passing JS tests are not a mutation score or WASM line measurement.
- Remote-auth tests preserve exact values while checking status/cardinality
  before dereference. New cases cover absent failure payloads, sub-threshold
  rate limits, immutable delegate lists and pending proofs after delegate
  unavailability. Helper controls preserve timeout, unknown, stack/OOM and
  preexisting assertion identity. All128 tests pass versus93 before; focused
  file coverage366/368 (99.46%).
- Final remote118c inventory:191 generated,125 assertion kills,three survivors,
  63 compile failures,97.66% raw/adjusted; no error-only kills,timeouts or waivers.
  Both baselines and input hashes pass. The pending-delegate availability bypass
  is now killed by the no-proof-forwarding assertion. Remaining list-growth and
  exact-clock-boundary survivors are reviewed and unwaived in the evidence notes.
- Fast118 passes. Initial Verify118 fails the old cross-runtime inventory
  expectation, now corrected without loosening it. Verify118b and settled-input
  Verify118c complete with observed exit zero, including Rust/native, installed
  package/live-router and Chrome WASM tests. Final input hashes match. The61-test
  mutation tooling suite (one Linux-only skip) and54-test verification tooling
  suite pass. The native window is explicitly released to both consumer tasks.
  Evidence: `coverage118-oracles`, `contracts118-vm`,
  `remote118c-vm`, `lazy118c-vm-mutations`, `remote118c-mutations` under the shared
  evidence root. No production edits, new equivalents, merge or publication.
- Next inspected gate: benchmark-config has72 candidates,31 assertion kills,
  11 error-only,2 survivors,28 compile failures in hosted114 (70.45% assertion,
  95.45% conventional). Current86 baseline tests pass. Fixed-length scenario and
  nested YAML list contracts need assertions; do not waive observable behavior.
  No benchmark input changes were made during final verification.

### Work117 Config And Native Auth Assertions

- Known-valid config parses now have explicit success assertions; negative calls
  remain raw. Preserve exact settings and add caller-mutation/collection checks.
  Error allowlist controls keep timeout, filesystem, process, socket and unknown
  failures as errors. All424 focused tests pass versus413 before. Focused loader
  VM coverage522/525 (99.43%); no whole-router improvement claim.
- Config117 full396 inventory passes with346 assertion kills,three error-only,
  ten survivors,37 compile failures:96.38% raw/adjusted versus49.86% before.
  Conventional detection97.21%, no waivers, both baselines and input checks pass.
- Native auth asserts nested credential creation and certificate discovery;
  unrelated runtime/infrastructure failures propagate. Exact TLS authorization,
  output files and listener cleanup checks remain. All42 tests pass versus33.
  Full35 inventory:19 assertions,16 compile failures,100% raw/adjusted, no
  survivors/errors/timeouts/waivers, baseline/restored zero, native artifact
  unchanged and input hashes matching.
- Keep support-file contract exact: config helper is hash-pinned by the target
  and its tooling regression. The60-test runner suite passes with one Linux-only skip.
  Fast117 passes. Initial Verify117 failed the stale support-file expectation;
  preserve its log. Settled-input Verify117b passes with observed exit zero,
  including Rust/native, installed-package/live-router and Chrome WASM tests;
  final hashes match. A consumer preview held the shared native lock; our parent
  was suspended before native tests and resumed after owner-confirmed release,
  without restarting campaigns. The native window is explicitly released.
- MCP114 finishes1098 inventory:812 assertion kills,24 survivors,262 compile
  failures,97.13% raw/adjusted, no error-only/timeouts/equivalents. Both baselines
  and current source/test/support hashes pass. Individual survivor review is in
  coverage117-oracles; capability handler combinations and pending-release
  retry/interleavings remain targeted follow-ups despite the passing gate.
- E2EE116 finishes both runtimes with269 candidates each:VM207/214 assertions
  (96.73%),three errors;JS210/214 (98.13%),including56 mixed outcomes with real
  assertions. Four survivors and55 compile failures per runtime; no waivers or
  timeouts, both baselines and final input checks pass. Retain Work116 review.
- Qwen reviews were advisory and independently checked. GLM judge connection
  was unavailable; no heavyweight approval is claimed. Separate kill-log audits
  confirm completed MCP/config/native-auth assertion scores. Continue remaining
  gates and full-scope line gaps; this does not finish the overall milestone.

### Work116 Installer And E2EE Success Assertions

- Full VM115 completes with exit zero and matching input hashes before these
  edits:38,647/42,637 measured library lines(90.64%),client8,576/9,427(90.97%).
  Other package percentages stay unchanged. Packaging765/787(97.20%);59 library
  and12 packaging sources remain unmeasured. Retain this pre-Work116 snapshot.
- Reuse the known-valid install assertion across download/extraction/retry
  success paths. Keep negative calls and exact output, requests, cleanup and
  idempotency checks. Preserve TimeoutException, ProcessException and
  SocketException identity; eight new helper controls cover sync/async
  infrastructure failures. Focused tests:102 before,110 after, all passing.
- `installers116-mutations` completes with exit zero and unchanged inventories:
  client105 generated,96 assertions,two error-only,three survivors,four compile
  failures;95.05% assertion versus97.03% conventional detection. Router103
  generated,95 assertions,four survivors,four compile failures;95.96%.
  Raw/adjusted assertion scores agree; no waivers/timeouts, both baselines pass.
  Windows sibling tar path checks explain the two client errors, not assertion
  credit. Seven filesystem/shell survivors retain Work115's unwaived review.
- E2EE tests assert known-valid construction, packing, decryption and context
  copying once before existing exact expectations. Three controls cover identity,
  nullable values, single evaluation, timeout propagation and error diagnostics.
  All73 tests pass versus70 before; analysis is clean. Both VM and JS mutation
  targets hash the support file explicitly; inventories/policy are unchanged.
  VM269 candidates completes with207 assertions,three error-only,four survivors,
  55 compile failures:96.73% raw/adjusted assertion evidence, no waivers and both
  baselines passing. Full `e2ee116-mutations` still runs its JS scope.
- Core115 finishes all six VM/JS targets with exit zero: registration24/24,
  metadata213/213,PEM87/94 raw and87/87 adjusted with seven existing equivalents
  per runtime. No error-only/timeouts; baseline and final component hashes match.
  Browser116 passes:core6628/6973,forms279/283,172 unmeasured files, WASM lines
  unmeasured. Fast116 and final Verify116 pass with observed exit zero, including
  native, installed-package/live-router and Chrome WASM tests. Input hashes match
  and the coordinated native window is released. Preserve the separate MCP114
  campaign and do not duplicate it.
- Qwen planning/review was advisory. Verified actual mutation diagnostics retain
  original errors and all post-success cleanup/count checks remain. Individual
  E2EE survivor review, logs and hash checks are in `coverage116-oracles`; none
  was waived. Remaining coverage/CI gates still prevent milestone completion.

### Work115 Core Success Assertions

- Hosted artifacts identify unchecked valid-input failures in PEM/PKCS8,
  registration handler setup and lazy metadata parsing. Assert successful
  construction/materialization before exact seed, lifecycle or feature checks.
  Assert the advertised role/features before dereference. Keep negative-input
  expectations and exact delivery/ownership assertions unchanged.
- Replace the OpenSSH line-wrapping test's self-derived expected value with the
  fixed seed shared by independent fixture encodings. Construct valid PKCS8
  under a success assertion before corrupting its envelope for rejection tests.
  No production source, mutation inventory, threshold or equivalence changes.
- All 414 focused VM tests pass before and after edits. Completed VM inventories
  have registered24/24 and metadata213/213 viable assertion kills. PEM/PKCS8 has
  87/94 raw (92.55%), 87/87 adjusted (100%) using seven unchanged pinned
  equivalents; no error-only detections/timeouts, both baselines passing.
  JavaScript inventories continue in `core115-gate-mutations`; the overall
  campaign gate is pending. No completed subset substitutes for the full goal.
- Focused VM coverage: PEM85/85, registered69/69, Details346/346,
  CustomFields46/46, PKCS8 61/63. Its whole-workspace policy intentionally fails.
  Browser115 passes at selected core6628/6973 (95.05%), form-only client279/283
  (98.59%), 172 unmeasured sources. Keep compiler denominators separate. WASM
  line instrumentation remains open. Input hashes match. Evidence is in
  `coverage115-core-oracles`, `core115-vm` and `browser115-current`.
- Client/router installer CLI fixtures now assert valid installation success
  before exact path, content and stream checks. Ten controls prove identity and
  sync/async error rejection and preserve timeout identity. Negative installer
  calls remain separate. All46 CLI tests pass. `installers115-mutations` exits
  one: client89/101 (88.12%) and router88/99 (88.89%) assertion scores, identical
  raw/adjusted, no waivers/timeouts, both baselines passing. Nine client and
  seven router error-only detections remain in valid extraction/download tests;
  do not count them as assertions. Three client/four router survivors have
  pinned investigations in review-notes.md, with no new equivalence waivers.
- The original complete MCP109 client campaign exits one: 514 pure assertion
  and two mixed detections with assertions, 452 error-only detections, 308
  survivors, 70 timeouts, 251 compile errors. Both baselines pass. Conventional
  raw/adjusted detection is 71.92%; assertion lower bound is 38.34%. This is the
  original pre-111 test snapshot, not a score for the later client regressions.
- Fast114b passes. Preserve Verify114's native-lock failure: a separate
  consumer benchmark started during remote-auth integration and held the
  global lock. Its owner confirmed completion and a free verification window;
  do not terminate unrelated work or weaken locking. Fast115 and settled-input
  Verify115 pass with observed exit zero, including Rust, installed-package
  smokes, live native router tests and Chrome WASM. Separate browser115 supplies
  JS coverage. Final input hashes match. New-head hosted evidence is required;
  existing CI is still red, including newly downloaded E2EE, lazy-VM and router
  config loader gaps in `hosted115-gate-failures`.

### Work113/114 MCP And Hosted Gate Assertions

- Add 88 MCP regressions for ten standard meta topics (publish denied before
  dispatch, subscription and release allowed), fifteen standard meta procedures
  with all raw argument forms and open keyword schemas, invalid match options,
  URI/tool-name aliases, tag deduplication and readable-template selection.
  Seven success-oracle controls preserve return identity, reject unexpected
  errors and propagate sync/async TimeoutException unchanged. The MCP suite
  passes all 851 tests. No production source or protocol changes.
- Retain exact wire/value/rejection assertions while checking valid constructor
  acceptance, response shapes and collection sizes before casts/dereferences.
  Explicit asynchronous success assertions cover cleanup and retry. An
  independent literal response replaces a self-derived expected tool result.
- Preserve the initial 202-candidate diagnostic: 127 assertion kills, 48
  error-only detections and 27 survivors, both baselines passing. It selects
  old MCP100 survivors/error-only outcomes and is not the full target score.
  Later changes do not alter that historical snapshot. Start the complete
  unchanged 1,098-candidate `mcp114-library-mutations` only after that diagnostic
  exits; final score is pending. Keep the original MCP109 client campaign.
- Downloaded hosted artifacts at `06726965` show metrics83.33%, adjusted
  authorization92.96% and JS subscription93.33% assertion detection. The fixed
  metrics114c inventory has 63 assertion kills/three survivors (95.45%).
  Authorization114b has 69 assertion kills/28 compile errors/five survivors:
  93.24% raw, 97.18% adjusted using three existing source-pinned equivalents.
  All five authorization and three metrics survivors have individual pinned
  control-flow reviews; no new waivers. Subscribed114c has 15 viable detections
  and seven compile errors on VM and JS separately, both 100%. JS includes
  eleven pure assertions and four mixed outcomes containing real assertions;
  VM has fifteen pure assertions. Final input hashes match.
- Preserve failed intermediate runs: authorization import collision in114,
  metrics four error-only outcomes in114, and VM subscription four error-only
  outcomes in114b. The last came from the earlier VM test order; assert handler
  installation in both source suites rather than reordering the campaign.
- Fresh `mcp114-vm` is a package-test-only selection: non-CLI library
  1,605/1,617 (99.26%), all MCP 2,544/3,927 (64.78%). It omits the broader
  router-hosted CLI integration suite; its whole-workspace policy correctly
  fails. Do not replace historical full-package numbers with this subset.
  WASM line coverage remains unmeasured. Coverage input hashes match.
- Qwen triage/review used. Verify its claims independently: raw keyword tests
  omit positional arguments via a conditional map entry; lookup match coverage
  already exists; synchronous helpers have only synchronous callers. Add
  explicit timeout/error controls rather than weakening assertions. Evidence
  and survivor reviews live in `coverage114-ci-mcp-oracles`.
- Fast114b passes; Verify114 stops on external native-lock contention as recorded
  above, not a clean verification pass. At the
  existing head package/image dry runs and WAMP profiles pass, but hosted CI
  also exposes PEM/PKCS8, installer, remote-authenticator and native benchmark
  auth assertion gaps. Retain `hosted114-gate-failures` for next repairs. No
  merge, publication, version bump or whole-milestone completion.

### Work112 Assertion-Based CI Gate And Oracles

- Two fail-first CLI regressions prove that test-error-only and unclassified
  detections previously returned success. Gate the default 95% threshold on
  adjustedAssertionScoreLowerBound, require complete classification and retain
  the existing rejection of infrastructure errors/timeouts. Keep conventional
  score/adjustedScore, individual outcomes and equivalence validation unchanged.
- Persist the gate metric/threshold separately from conventional scores. A list
  run has no gate result; failed baselines remain incomplete. Tests cover the
  exact threshold, mixed evidence with real assertions, unknown evidence above
  threshold, crashes/timeouts, compile-only and equivalent-only inventories,
  and preserved raw/adjusted summaries. All 60 runner tests pass on macOS with
  one explicitly Linux-only test skipped.
- Valid MCP completion constructors/parsers now assert success before exact
  field, wire, boundary and immutability checks. Assert reference type and
  non-null context before dereferencing. All 212 tests pass. Focused VM coverage
  measures 104/104 completion lines; whole-workspace policy intentionally fails
  on this selection. The identical 54-candidate inventory improves from 19
  assertion kills and 25 test-error detections to 44 assertion kills, ten compile
  errors, no survivors/errors/timeouts, on VM and JavaScript separately. No
  exclusions/waivers or production protocol changes. WASM coverage is unmeasured.
- Auth selection tests require the intended provider identity and one options
  record before using single. Repeated binding close must complete successfully
  while retaining exact unregister/owner isolation checks. All 86 tests pass;
  focused library VM coverage remains 455/455. The initial full 294-candidate
  campaign records 173 assertions, three mixed detections with assertions, six
  test-error-only detections, seven survivors and 105 compile errors. Its strict
  gate fails at 93.12%, versus 96.30% conventional. The intermediate auth112b
  result is 94.71%: matcher completes propagates Future errors instead of
  reporting assertion failures. Inspect the explicit fake-binding success/error
  outcome instead, rethrowing TimeoutException; two controls preserve the exact
  timeout for both sync/async callbacks. Final auth112c passes with 176 pure
  assertions and six mixed detections containing real assertions, seven
  survivors, 105 compile errors, no error-only detections/errors/timeouts.
  Raw/adjusted assertion score 96.30%; no equivalents. Inventory and final hashes
  match. Keep both earlier failed reports unchanged.
- Inspect all seven auth survivors without waivers: initial busy state, release
  reentrancy/identity guards, null terminal cleanup, and empty method-list
  guards. Public lifecycle tests already cover delayed/reentrant cleanup and ID
  reuse. Record individual, source-hash-pinned control-flow investigations in
  the evidence directory; no public counterexample found, no waiver applied.
  GLM's separate backend refuses connections; no heavyweight
  review was obtained. Routine Qwen review is advisory: alleged missing summary
  validation is inapplicable to internally generated summaries, and the claimed
  missing high-score/unknown test already exists. The completion review reports
  no actionable findings; retain its narrow-context limitations. The final
  helper-only review reached its token cap, not a completed review; actual
  mutant logs prove an assertion failure plus the unchanged cleanup error.
- Preserve `assertion-gate112-mutations` as pre-oracle-change evidence; never
  overwrite it with the passing `core-completion112b-mutations` or separate
  `core-completion112-web-mutations`. Final auth rerun is `auth-server112c-mutations`.
  Coverage: `core-completion112-vm`, `auth-server112c-vm`. Fresh browser112b has
  123/123 completion JS lines, selected core 6,628/6,973 (95.05%) and form-only
  client 279/283 (98.59%); 172 unmeasured sources remain. All 469 Dart hashes
  match. Preserve browser112, whose broad input hashes drifted in the unrelated
  auth binding test before the final recollection. Logs and review context:
  `coverage112-assertion-gates`. Original MCP109 keeps running unchanged.
- Fast111/Verify111 passed before Work112. Fast112 and intermediate Verify112
  pass; the latter began before the last test change. Final settled Verify112b
  passes with observed exit zero, including Rust, installed-package smokes,
  JavaScript and WASM; final component hashes match. The native owner is
  released; new-head hosted checks remain required. Work111 is
  pushed as `a3892e14`; package/image dry runs and WAMP profiles pass, CI remains
  pending. MCP100-library source/test/support hashes still match: 170 error-only
  detections leave assertion evidence at 75.84%, so the stronger gate correctly
  requires more work despite the old conventional pass. Prioritize those test
  gaps next, retaining its complete 1,098-candidate inventory and old report.
  No merge, publication, version bump or whole-milestone completion.

### Work111 MCP OAuth Boundary Assertions

- Add 12 mismatched resource URI cases and four valid exchanges through the
  public client. Require the exact rejection type/resource and zero postUrl
  calls before any token request; valid cases verify the complete token form
  and grant fields. Preserve case-insensitive schemes/hosts, default ports and
  case-sensitive paths/queries. Credentials and even empty fragments are rejected.
- Add 289 step-up cases: every ASCII code point plus non-ASCII boundaries in
  both previous scopes and server challenges, empty scopes, exact ordered union
  and duplicate removal, and HTTPS/loopback metadata URL acceptance/rejection.
  Expected scope characters use an explicit independent alphabet. Construction
  makes no HTTP calls. Deterministic persisted grants avoid wall-clock expiry.
- Valid form and step-up constructors now use returnsNormally before their
  existing exact-value assertions. Successful asynchronous grant exchanges
  capture synchronous throws with Future.sync and assert completion contents.
  Do not change mutation classification or relabel historical test errors.
- All 1,464 MCP VM tests pass; 248 form tests pass separately on JavaScript and
  WASM. `client-mcp111-vm` measures the complete HTTP client file at 1,862/1,955
  lines (95.24%); the whole-workspace policy fails on this focused selection as
  expected. Source/test/config hashes are retained. No WASM coverage claim.
- `client-oauth111-diagnostics` replays all 53 previously recorded candidates
  at lines 42..81 plus the recorded form minLength error, using the complete
  current MCP test directory. Both baselines exit zero; 50 assertion kills,
  four compile errors, no survivors/timeouts or equivalents. This is a scoped
  diagnostic, not a replacement full-target score. Original MCP109 remains
  running unchanged with all 1,597 candidates and its old test hashes.
- Local review's alleged form-recording race is refuted: the server records
  the form before writing its response. Construction checks already wrap both
  identified calls. throwsA explicitly invokes Future-returning functions;
  the mutation log proves a mismatched resource returning a grant fails that
  matcher, refuting the suggested silent pass. The final scope-fixture review
  reports no findings; retain
  the first token-limited review as incomplete. The first browser launch used
  an absent Chrome path; corrected runs use the verified repository launcher.
- Fast110/Verify110 passed before these test changes. After native110 exits,
  fresh Fast111 and settled-input Verify111 pass with observed exit zero,
  including native tests, installed-package smokes, JavaScript and WASM.
  Source/test/configuration hashes still match the diagnostic and VM evidence.
  Evidence lives under
  `coverage111-mcp-oauth`, `client-mcp111-vm` and `client-oauth111-diagnostics`.
  Work110 is pushed as `72c6b904`; package/image dry runs and WAMP profiles pass,
  while main CI is pending. The strict hosted audit remains nonzero.
  No merge, publication, version bump, waiver or whole-goal completion claim.
- Measurement follow-up: the Dart runner's exit threshold still compares the
  conventional adjustedScore, not adjustedAssertionScoreLowerBound. Its green
  CI jobs do not prove the goal's assertion threshold. Enforce assertion-based
  completion before the milestone can close, preserving historical results and
  fixing genuine test gaps rather than relabeling test-error detections.

### Work110 Native Result And Consumption Oracles

- Reproduce the native108 fixture gaps from preserved mutant logs before
  changing tests: completed WebSocket client failures become listener timeouts,
  no-op HTTP/stream/upgrade completions block peer reads, and missing metadata
  pointers reach unsafe slice construction. These are test-observation gaps,
  not new defects in unmutated production code.
- Add a test-only client helper that observes completed calls before server
  polls, retains early successful RawSocket IDs, allows server acceptance before
  client completion, and bounds waits. Preserve worker panic payloads and
  non-assertion deadline panics. Five deterministic helper regressions and all
  177 FFI library tests pass.
- Existing live fixtures now assert synchronous ownership postconditions:
  successful HTTP responses and WebSocket acceptance consume their handshake;
  finished response streams reject further writes. Keep exact wire/payload
  assertions. Validate borrowed metadata pointers before unsafe reads.
- `native-fixtures110-probe` completes all 16 generated candidates with the
  entire 177-test suite, passing baseline and unchanged 180-second deadline.
  Strict audit: 15 assertion kills, one error, zero timeouts/survivors, 93.75%
  raw/adjusted, no equivalents. The remaining error is a custom assert! message
  on a real completed-client return check, not a timeout. Preserve the report
  and `native110-current/source-scopes.json`; future checks use standard assert!
  diagnostics. Do not loosen the auditor or reclassify historical errors.
- The initial invocation rejected --jobs with --in-place before running tests;
  preserve its log separately. The corrected command uses the wrapper's single
  in-place worker in a disposable native tree. Local review found no concrete
  issue; the existing global test guard serializes native runtime access.
- Evidence: `out/regression-coverage-2026-09-15/coverage110-native-fixtures`.
  Fast109/Verify109 passed before changes. Fresh Fast110 and settled-input
  Verify110 pass with observed exit zero, including Rust, installed-package
  smokes and Chrome JavaScript/WASM tests. Final `native110b-current` input
  hashes match. After verification exits, the complete 81-candidate boundary
  rerun runs as the sole native owner; its inventory is identical to native108.
  Final strict audit: 78 assertion kills, three errors, no survivors/timeouts,
  96.30% raw/adjusted, no equivalents. All three errors are SIGSEGV after mutating
  null-pointer guards before CStr::from_ptr in the RawSocket/WebSocket client
  functions. Keep them as errors; this does not establish a defect in unmutated
  code. Strict audit exits one with evidenceClean false, whereas cargo-mutants
  reports 81 conventional detections. This remains a boundary slice, not the
  whole native component or unsafe-function coverage. The new helper
  files are test-only under the unchanged analyzer; no production exclusion,
  native behavior change, waiver, merge, publication or version change.
- Work109 is pushed at `e5410370`; both hosted package dry runs, image dry
  run and WAMP profiles pass. Main CI remains pending. The initial strict audit
  remains nonzero for pending evidence and existing branch protection/workflow
  visibility findings. Old-head CI was cancelled only after new-head runs
  appeared; cancelled runs are not passing evidence. The full goal stays open.
- During the preserved, still-running MCP campaign, individual mutation logs
  identify valid-input construction errors before eager expect() evaluation:
  OAuth step-up scope construction and form minLength boundaries are examples.
  These remain test-error detections, not assertion kills. Follow-up should
  explicitly assert successful construction/completion plus exact values for
  valid inputs, alongside the already-identified OAuth negative resource cases.
  Do not edit the current campaign snapshot or infer its final score early.

### Work109 MCP Form And Content Boundaries

- Add 248 public form regressions for malformed roots/properties, wire request
  decoding, independent required/optional fields, Unicode rune lengths, finite
  numbers, inclusive bounds, enum/cardinality constraints and exact action
  output. Thirty assertion failures reproduce calendar normalization and
  invalid RFC3339 grammar acceptance, plus rejection of lowercase `t`/`z`.
  Validate calendar fields without overflow and enforce timestamp grammar;
  retain offsets, fractions and possible month-end UTC leap-second placement.
  This is not an IERS announcement lookup. Record primary sources and the
  validation decision in `docs/mcp_integration_research.md`.
- Add 592 real loopback HTTP cases covering tool, prompt, resource and catalog
  content across both protocol eras and direct/streamable helpers. Independently
  reject malformed values, then receive exact valid data on the same client.
  Verify wire method counts and Accept negotiation; modern direct requests
  still advertise both JSON and SSE. All cases pass.
- Final focused VM collection `client-mcp109c-vm`: all 1,159 client MCP tests
  pass, complete HTTP-client file 1,860/1,955 measured lines (95.1407%), 95 missed
  lines. Source/test/config hashes match. Retain the full unmeasured inventory
  and expected whole-workspace-policy failure for this narrow selection; do
  not replace the historical whole-VM package table with this file score.
- Form-only JS and WASM behavior: 248 tests pass on each, launched from the
  package root. Add these cases to canonical browser verification and JS
  collection, with a fail-first script-inventory check. All 54 verification
  script tests and 56 mutation runner tests pass (one optional platform skip).
  `browser109-current` succeeds: selected core 6,628/6,973 (95.05%) and form-only
  client 279/283 (98.59%), with 172 unmeasured library sources. Browser tree
  shaking makes the form-only denominator narrower than the full VM HTTP file;
  it is not full client/browser completion. WASM counters remain unavailable.
- Preserve failed collection attempts separately: selecting default platforms
  also ran HTTP-server tests in WASM; workspace-root browser commands failed
  generated HTML loading. Corrected explicit VM and package-root browser runs
  pass. Early new wire-fixture failures were a missing constructor argument and
  an incorrect modern-direct Accept expectation, not production defects.
  Local companion timezone/rollover and missing-assertion suggestions were
  refuted using exact cases and source inspection, not accepted uncritically.
- Add `client-mcp-http-vm` over the complete HTTP client source and entire MCP
  test directory. `client-mcp109-mutations` retains all 1,597 candidates and
  passes its baseline. It is still running; no final score or new CI mutation
  gate is claimed. Do not change its tests and reuse this evidence as final.
  Early security-relevant survivors replace conjunctions in
  `_sameMcpOAuthResource` with disjunctions. Its only caller is
  `exchangeAuthorizationCode`; the unmutated implementation rejects mismatched
  resource URIs before opening the token exchange. Existing lifecycle tests use
  matching resources, so follow-up must vary scheme/host/port/path/query and
  reject user-info/fragments with an explicit zero-network-call assertion.
  These are uncovered negative contracts, not established production bypasses
  or equivalent-mutant waivers. Preserve the current campaign snapshot first.
- Native108 completes with 81 candidates: 66 strict assertion kills, 12 errors,
  three timeouts, no survivors or equivalents; raw/adjusted 81.4815%. Retain
  its conventional 78 detections separately. The strict audit exits one with
  `evidenceClean: false`, matching the unchanged native108 scope. Continue
  native missing-result fixture work and unsafe-function instrumentation; do
  not convert clock/timeout failures into assertion kills. Do not rerun the
  completed campaign merely because the score is incomplete.
- Evidence root: `out/regression-coverage-2026-09-15/coverage109-mcp-client`.
  Pre-change Fast108c and Verify108 were observed passing on the clean starting
  snapshot. Fresh Fast109 passes with observed exit zero after the native owner
  exited. Settled-input Verify109 also passes with observed exit zero, including
  Rust, installed-package smokes and Chrome JavaScript/WASM tests. Recorded
  source/test/config hashes still match. New-head hosted checks remain pending.
  No merge, publication, version change, exclusion or equivalence waiver. The
  whole goal remains unmet.

### Work108 Native TLS Boundaries And Lab Startup Race

- Add five native FFI regressions for null/empty/non-UTF-8 client strings, exact
  HTTP response status boundaries, both TLS client policy flags and zero-length
  WebSocket subprotocol output. TLS fixtures generate fresh self-signed
  certificates, accept any surfaced upgrade even on the expected-denial path,
  alternate zero/nonzero opt-in flags on one listener, and assert exact
  bidirectional payloads. Strengthen live invalid-status retry checks and
  assert buffer metadata before unsafe test reads without dropping payload checks.
- Reproduce the HTTP handshake test helper's negative-result deadline bypass
  with an expired deadline and injected pending-then-success poll. The real
  fail-first run is `coverage108-wait-fail-first2.log`; the earlier compile error
  is not behavioral evidence. Apply the deadline to negative and zero results,
  preserving legitimate transient retries. All 172 FFI tests pass with observed
  exit zero. Retain timeout/custom I/O wait panics as non-assertion failures;
  changing their syntax into assertions would not improve mutation detection.
- Fast108b fails in the lab-runner cleanup regression: its fake Flutter child
  writes the test marker between the first grep and the process-exit check.
  Inject that ordering deterministically into the actual Bash helper; the new
  test fails on the old implementation. Check the terminal log again, leaving
  later child wait/exit-status validation unchanged. All 15 lab-script tests
  pass with observed exit zero. This is script evidence, not emulator UI proof.
- Local companion findings were checked independently. The expired-deadline
  test does not iterate a positive pending handle; the listener exposes a
  connection only after successful TLS/protocol negotiation; the lab regression
  demonstrably fails when the final log check is absent. Do not weaken those
  assertions based on the advisory false positives.
- Evidence: `out/regression-coverage-2026-09-15/coverage108-native-tls-boundaries`.
  Settled Fast108c and Verify108 pass with observed exit zero, including Rust,
  installed-package smokes and Chrome JavaScript/WASM tests. The six changed
  implementation/test file hashes still match after verification. Fresh
  Cargo-only `native108-current` coverage completes with matching scope at core
  8,431/10,052 (83.87%) and FFI 4,655/5,798 (80.29%). Retain one core and three FFI
  unmeasured sources; do not combine this with older Dart-driven profiles.
  `native-boundaries108-mutations` runs the complete boundary inventory and
  full FFI library suite in an isolated native tree, with one local native owner,
  unchanged 180-second per-mutant limits and no skipped candidates. The final
  score is pending. Preserve the previous 81-candidate report and unsafe-function
  instrumentation gap. New-head hosted checks and strict audit remain required.
  No score waiver, merge, publication, version change or completion claim.

### Work107 Hosted Campaign Budgets And Completed Native Audit

- At `92f5c33f`, [PR CI MCP job](https://github.com/konsultaner/connectanum-dart/actions/runs/35300196245/job/105461036336)
  is cancelled by its 120-minute job limit after 1,062/1,098 mutants. The
  [push CI remote-WAMP job](https://github.com/konsultaner/connectanum-dart/actions/runs/35300192654/job/105461025721)
  processes all 286 mutants but hits its 20-minute limit before reporting final
  success. Both logs show continuing progress, not a stalled candidate. Their
  other same-head executions pass (MCP approximately 118 minutes, remote-WAMP
  approximately 15 minutes), but both overall CI runs remain cancelled.
- Replace the compound timeout expression with explicit matrix include budgets:
  MCP 180 minutes, remote-WAMP 45 minutes, all other budgets/default unchanged.
  Preserve complete inventories, 95% configured score gates, per-mutant limits,
  fail-fast=false and unconditional artifact uploads. Do not use retries or
  skipped candidates to mask incomplete campaigns. A fail-first configuration
  test verifies exact budgets, duplicate/unknown targets and default fallback;
  existing tests guard the mutation command and target inventory. Both focused
  workflow tests and all 27 deployment-audit tests pass. Local companion review
  finds no concrete defect; its fallback concern is covered by the exact default
  expression assertion. Fast107 and settled-input Verify107 both complete with
  observed exit zero, including Rust, installed-package smokes and Chrome
  JavaScript/WASM tests. Passing browser tests are not coverage measurements.
- Preserve cancelled-job logs and annotations under
  `out/regression-coverage-2026-09-15/coverage107-ci-budgets`. Full Verify, browser/VM
  coverage, consumer checks, package/image dry runs and WAMP profiles pass for
  the preceding head; require replacement hosted evidence after this fix.
- The original native106 campaign is terminal, not duplicated. Audit all 81
  candidates with `tool/native_mutations.py`, the native106b source scope and
  existing coverage-scope analyzer. `native-boundaries106-mutations/audited-results.json`
  records 48 assertion kills, 17 survivors, 13 errors and three timeouts,
  59.26% raw/adjusted, zero equivalents, with all per-mutant log hashes retained.
  The auditor exits nonzero as intended for unclean evidence. Conventional
  cargo-mutants reports 61 caught, which must not be presented as assertion kills.
  Unsafe function bodies remain outside the generator's inventory.
- Next native actions: exercise both FFI TLS verification flags through real
  connections, empty client arguments and HTTP status boundaries. Inspect
  missing-result test panics and unbounded fixture waits separately; improve
  behavioral oracles, not classification policy. Final coverage must still be
  refreshed against the final source/test snapshot. No merge/release/version
  changes; the original full milestone remains open.

### Work106 Native FFI Buffer And Handshake Boundaries

- Add 13 C-ABI regressions covering HTTP header arrays/fields, buffered bodies,
  streamed chunks, WebSocket protocol/reason strings, signed status/length
  boundaries, client port narrowing and nullable empty header values. Use live
  HTTP/WebSocket peers to verify exact response bytes, preserved handshakes and
  stream writers after invalid input, successful retries and consumed handles.
  Fixture runtime ownership is RAII-managed even if setup fails.
- Fail-first logs `/tmp/connectanum-coverage106-*-fail-first.log` retain assertion
  failures for status, optional lengths, body and client validation; invalid
  header/range/chunk cases abort with SIGABRT, and wrapped WebSocket string
  ranges segfault. Preserve those as crash reproductions, never assertion kills.
- Share pointer/length metadata checks before constructing borrowed slices or
  allocating header vectors. Keep valid null/zero-length buffers, UTF-8 decoding,
  public ABI signatures and WAMP wire behavior. The caller still owns allocation
  liveness, initialization and immutability; these checks do not make arbitrary
  foreign addresses safe. Follow Rust's
  [slice safety contract](https://doc.rust-lang.org/std/slice/fn.from_raw_parts.html)
  for alignment, maximum byte length and address wrap. Validate HTTP statuses
  within 100..599 before narrowing, as required by
  [RFC 9110 section 15](https://www.rfc-editor.org/rfc/rfc9110.html#section-15).
- Client WebSocket connect now shares header validation, rejecting a null array
  with positive length rather than silently discarding it. Both native client
  transports reject ports outside 1..65535 instead of wrapping the destination.
- All 13 focused tests pass. Full Rust workspace tests and fresh final
  `native106b-current` LLVM collection pass, including 165 FFI unit tests.
  Cargo-only totals: core 8,416/10,052 (83.72%), FFI 4,649/5,798 (80.18%).
  Existing platform/unmeasured-source gaps remain explicit. The intermediate
  `native106-current` predates the final string-range change; neither report
  can be combined with the different-input Work105 Dart/native collection.
- Native mutation inventory probing confirms cargo-mutants 27.1.0 deliberately
  skips unsafe function bodies (`visit.rs::fn_sig_excluded`), including the new
  pointer/header helpers. Retain that instrumentation gap; do not call a generated
  subset whole-FFI mutation completion or turn crash repros into assertion kills.
- VM105 completes with observed exit zero and 632 matching Dart input hashes
  before native edits: 38,515/42,612 (90.39%); router 17,003/19,331 (87.96%).
  Other package/packaging percentages match VM101; 59 library and 12 packaging
  source files remain unmeasured. Fast106 and settled-input Verify106 pass with
  observed exit zero, including Rust, installed-package smokes and Chrome WASM
  tests; the final native source/test/build scope still matches afterward.
- Start `native-boundaries106-mutations` using `bin/test-native-mutations`,
  package `ct_ffi`, feature `ffi-test`, file `ct_ffi/src/runtime/ffi.rs`, and regex
  `(checked_ffi_slice|read_http_headers|ct_http_response_|ct_connection_(accept|reject)_websocket|ct_client_connect_)`.
  Use `--cargo-test-arg=--lib --timeout 180 --build-timeout 600` and the
  full FFI library test suite, retaining the actual generated inventory rather
  than assuming the regex covers every helper. The campaign is running; no
  completed native mutation percentage is claimed for this increment.
  The wrapper's isolated `--in-place` execution is serial; cargo-mutants rejects
  an explicit `--jobs 1` alongside it before starting a campaign.
- At pushed head `ab8942b3`, package/image dry runs and WAMP profiles pass; main
  CI has pending jobs and no observed failed jobs. Require fresh hosted evidence
  after pushing this implementation. No merge/publication/version change.

### Work105 Instrumented Dart-To-FFI Coverage

- Complete fresh Cargo-only `native105-current` on macOS ARM64: core
  8,374/10,052 (83.31%); FFI 4,589/5,808 (79.01%). Keep the inactive/empty-source
  inventory explicit, including one core and three FFI unmeasured files.
- Add `bin/test-native-ffi-coverage` and its Python collector. Use the installed
  cargo-llvm-cov 0.9.1 external-test protocol (`show-env`, instrumented Cargo
  build, Dart callers, `report`), without evaluating its output as shell code.
  Fresh target/output directories prevent stale profiles or release-library
  substitution. Keep Cargo-only and Dart-driven native reports separate.
- Preserve per-group profiles, command logs and outcomes, the instrumented
  artifact hash, exact Rust scopes, and source/test/dependency hashes. Pin ignored
  Pub lock/override and package-map files as well as tracked inputs. Fail closed
  on missing/empty profiles, build/test errors, timeouts, changed inputs/artifact,
  or a surviving child that could write counters after its parent completes.
- Add nine collector tests. A real Dart executable calls a tiny Rust cdylib:
  verify the called branch has nonzero counters and the uncalled branch remains
  zero. The two fail-first probes in `/tmp/connectanum-coverage105-ffi-child-fail-first.log`
  and `/tmp/connectanum-coverage105-ffi-input-fail-first.log` expose process
  quiescence and ignored dependency-input gaps before correction. Native
  coverage-tool checks now run this suite; hosted Fast/Verify already enable
  its actual LLVM fixture. All 52 verification-script tests pass.
- `native-ffi105-current` completes with observed exit zero, 337 passing Dart
  tests across ten isolated groups and ten nonempty profile sets. Dart-driven
  native coverage alone: core 6,508/10,052 (64.74%); FFI 3,426/5,808 (58.99%).
  This selection covers buffers, E2EE, restart, transports, files, native
  runtime/lifetime, router integration, zero-copy and remote authentication;
  it does not claim legacy-ABI, other-platform or all-executable completion.
- The two Rust scope snapshots compare identically. Union their raw LCOV using
  `native_coverage.filter_lcov`, which deduplicates lines before computing
  totals: core 8,445/10,052 (84.01%), FFI 4,915/5,808 (84.62%). This establishes
  71 additional core and 326 additional FFI hits beyond Cargo tests, not new
  product behavior or a passing 98% threshold. `native-combined105-current`
  retains raw/filtered LCOV, summary and parent report/scope/collection hashes;
  calculation output is also in `/tmp/connectanum-coverage105-native-union.log`.
- Baseline Fast105 and settled-input Verify105 pass with observed exit zero.
  Verify105 includes Rust, installed-package smokes, 2,970 core Chrome WASM
  tests and two client WebSocket Chrome WASM tests. Collection precedes Verify;
  no native test/collection remains running. At pushed head `8b60e7f6`, package/image dry runs and WAMP profiles
  pass; main CI is pending with no observed failed jobs. Require new-head hosted
  evidence after pushing this implementation. No merge/publication/version change.
- Next: close the remaining genuine native/Rust and router gaps with targeted
  behavioral regressions and mutation evidence, add other native variants and
  applicable runtimes, and keep all final evidence input-matched.

### Work103/104 Exact Claims, Expiration And Result Contracts (Verified Locally)

- Separate untrusted issuer/audience comparisons from normalized configuration.
  Signed JWT/OIDC and actual HTTP introspection tests reject number/bool/object
  coercion, padded strings, case and Unicode-normalization mismatches, nested
  lists and mixed-type arrays before/after a matching audience. Valid exact
  scalar/list claims, optional restrictions, configuration normalization and
  successful recovery remain compatible. Initial 90-case run has 24 passes and
  66 assertion failures; preserve `/tmp/connectanum-coverage103-claims-fail-first.log`.
- [RFC 7519 sections 4.1.1/4.1.3](https://www.rfc-editor.org/rfc/rfc7519.html#section-4.1.3)
  require string issuer and string/array-of-string audiences;
  [section 7.3](https://www.rfc-editor.org/rfc/rfc7519.html#section-7.3)
  requires exact JSON string comparison. OAuth introspection uses the same claim
  definitions in [RFC 7662 section 2.2](https://www.rfc-editor.org/rfc/rfc7662.html#section-2.2).
  [RFC 7519 sections 4.1.4/4.1.5](https://www.rfc-editor.org/rfc/rfc7519.html#section-4.1.4)
  make expiration exclusive and not-before inclusive. Add optional factory
  clocks, preserving const zero-argument constructors and Stopwatch deadlines.
  Five deterministic expiry cases fail before the comparison fix, with zero or
  nonzero leeway and one-microsecond before/at/after assertions. Returned expiry
  remains the original timestamp, not the leeway-shifted deadline.
- HTTP103 completes with both baselines zero: 274 candidates, 186 detections,
  11 survivors, 77 compile errors, no timeouts/errors. Raw/adjusted detection is
  94.4162%; 170 assertions and 16 test errors give an 86.2944% assertion lower
  bound. HTTP104 preserves these raw outcomes and adds nine individual equivalent
  records in `tool/mutation_equivalents.json`, pinned to the provider source hash:
  zero-leeway branch equality, inaccessible null role-map lookup, null helper
  fallthrough, false/null at the sole TLS opt-in caller and a private list's
  unobservable growability. Adjusted detection is 98.9362%; adjusted assertion
  lower bound is 90.4255%. Do not waive the deadline-zero or BytesBuilder-copy
  survivors. Local review was checked against the RFC and Dart SDK: suggested
  permissive claim matching, inclusive expiry and null.toString() throwing were
  incorrect, and were not adopted.
- Add explicit result-contract assertions for valid configurations and malformed
  token/header/signature/date/introspection inputs. Catch Future errors as test
  observation values and assert HttpAuthResult, before checking success, identity
  and error reason. Invalid operator configuration retains its legitimate throws.
  Keep fail-fast mutation outcomes honest: later tests are not evidence when an
  earlier error stopped execution. HTTP104b is a fresh complete-source campaign
  with these assertions; do not relabel HTTP103/104 outcomes. All 281 provider
  tests pass, including blank scalar roles granting no empty role. The final
  focused HTTP104b coverage is 304/305 (99.67%), only the private constructor
  unexecuted, no exclusions. Its campaign completes all 274 candidates with both
  baselines zero: 186 assertions, 11 survivors including nine justified equivalent,
  77 compile errors, no test-error detections/timeouts/infrastructure errors.
  Raw assertion/detection is 94.4162%, adjusted assertion/detection 98.9362%.
  Source/test/support hashes match. Remaining unwaived candidates are the exact
  zero remaining deadline (potentially different timeout scheduling, not proven
  equivalent) and response buffer copying (ownership/performance distinction,
  not waived). Keep their outcomes and do not claim whole-router mutation coverage.
- Ten new loopback reverse-proxy regressions use the fake native boundary to
  assert exact UTF-8 byte limits, oversized and stalled header/body responses,
  actual upstream EOF after client cleanup, same-binding recovery, safe error
  events and invalid numeric/target options rejected without opening a socket.
  They and all 224 router-runtime tests pass. Final `router-runtime104b-vm`
  measures 2,469/3,636 binding lines (67.90%) with that single test-file selection;
  31 lines missed by VM101 are now exercised. It is not a whole-VM replacement
  or a merged percentage. Hashes match. These are Dart binding tests, not native
  socket implementation coverage. All focused coverage runs correctly fail the
  whole-workspace policy because other sources were not measured by that run.
- Wire router-http-auth-vm into the hosted matrix with the existing 45-minute
  auth-job budget, keeping 95% detection and per-mutant timeouts unchanged. Add it
  to the deployment audit's exact required job set and simulated job fixtures.
  A source-scope/CI test first fails for the missing job, then all 83 runner/audit
  tests pass (one Linux-only skip). Preserve `coverage104-ci-gate-fail-first.log`
  and `coverage104-ci-tool-tests.log` in `/tmp` with the connectanum prefix.
- Fast103 and Verify103 finish with observed exit zero. Verify103 predates final
  test edits. Verify104 stops at formatting before tests; fix the test indentation
  and run settled-input Verify104b, which completes with directly observed exit
  zero, including Rust, package consumer smokes and browser JS/WASM tests.
  The native runtime is released for fresh native coverage collection. Preceding
  `1f07e393` package/image/profile dry runs and hosted Full Verify pass; other
  main CI jobs are still running. New-head hosted evidence/audit remain required.
  Keep PR93 draft and preserve the complete cross-component/runtime goal.
  Next prioritize the remaining binding request/auth/continuation branches and
  native/runtime gaps; a passing HTTP-provider subcomponent is not completion.
  Refresh the historical native23 LLVM report before choosing native tests.
  `bin/test-native-coverage` currently collects Cargo workspace tests; investigate
  instrumented Dart-to-FFI execution separately rather than treating ordinary
  Dart integration passes against a release library as LLVM coverage evidence.

### Work102 HTTP Deadline Error Ownership And Bounded Date Arithmetic (In Progress)

- Work100/101 is committed/pushed as `9ae1c14e`; PR93 remains draft. Verify101
  and VM101 both complete with directly observed exit zero. The fresh whole-VM
  library report is 38,482/42,609 (90.3143%), with 59 unmeasured sources retained.
  Packaging remains 765/787 (97.20%) with 12 unmeasured sources. Preserve the
  raw/LCOV/summary/input manifest at `vm-current101`; hashes were checked before
  subsequent Work102 edits. Do not relabel it as current Work102 evidence.
- Current-head package dry runs, image dry run 35290093456 and WAMP profile run
  35290095322 pass. Main CI is still pending. Cancel only superseded runs
  35286985122 and 35286988885 to release capacity. Strict audit remains required.
- A standalone public-factory probe reproduces unhandled SocketException after
  an otherwise handled auth_timeout, plus RangeError for extreme valid JWT
  dates with leeway. Checked-in fail-first tests reproduce JWT/OIDC failures and
  assert the guarded zone contains no leaked errors. Preserve
  `/tmp/connectanum-coverage102-{probe,http-fail-first}.log`.
- Compare date differences rather than adding/subtracting leeway from bounded
  DateTime values. Observe each HTTP operation before remaining-budget evaluation
  can throw; continue awaiting its original result with the same shared deadline.
  Late errors after a terminal timeout remain redacted, not logged. GLM review
  confirms awaited pre-deadline errors remain observable; its suggestion to log
  discarded late errors is intentionally rejected. The remaining-budget helper
  already throws for nonpositive durations; no timeout-clamping workaround.
- Expand to 173 passing provider tests: late open/close errors, literal complete
  vs partial Basic/bearer credentials, exact chunked/content-length UTF-8 bounds,
  rejection before reading an oversized declared body, invalid UTF-8 followed by
  recovery, a valid JWT plus an extra segment, empty-identity fallback and negative
  skew. Correct an initial test fixture to use the supported username fallback,
  not an invented authid alias; no production change for that fixture failure.
- Replace the forever-pending setup-deadline fixture with a valid eventual result:
  ignoring the timeout can now fail the authentication assertion rather than hit
  the runner deadline. Retain real HTTP/TLS coverage alongside synthetic phase
  fixtures. Targeted analysis passes. `http-auth102-vm` preserves raw/LCOV/input
  hashes and measures 305/306 (99.67%); only the private constructor is uncovered.
  Its isolated test run is not a passing whole-workspace coverage gate.
- HTTP102 completes all 272 generated candidates: 176 kills, 19 survivors,
  77 compile errors, no timeouts or infrastructure errors. Both baselines pass,
  and source/test/support hashes match. Conventional raw/adjusted detection is
  90.2564%; its 158 assertion and 18 test-error detections give an 81.0256%
  assertion lower bound. No waivers or passing 95% HTTP gate. MCP100 completes
  all 1,098 candidates: 804 kills, 32 survivors, 262 compile errors, no timeouts
  or infrastructure errors, both baselines zero. Raw/adjusted detection is
  96.1722%; its 634 assertion and 170 test-error detections give a 75.8373%
  assertion lower bound. Source/test/support hashes match. Keep all survivors
  explicit; this is non-CLI library coverage, not whole-package completion.
  Fast102 and Verify102 both pass with directly observed exit zero, including
  Rust, package/consumer smokes and browser JS/WASM tests. All local campaigns
  are complete and the native runtime is free. Pushed-head
  Fast Checks now passes; hosted Full Verify is running and the strict audit
  remains non-green for pending CI. Keep all mutation outcomes and the full milestone
  open, with no equivalence waivers, merge, publication or version change.
- Survivor follow-up probe `/tmp/connectanum-coverage102-claim-probe.dart` signs
  independent fixture tokens and reproduces audience coercion/normalization:
  numeric 42 authenticates for string "42", an empty array for literal "[]",
  and padded scalar/list strings for an unpadded audience. Preserve its failing
  exit and log. This is a real next security defect, not an equivalence waiver.
  [RFC 7519 section 4.1.3](https://www.rfc-editor.org/rfc/rfc7519.html#section-4.1.3)
  defines scalar string or array-of-string audiences, with section 7.3's exact
  string comparisons. Next add checked-in JWT/OIDC/OAuth fail-first cases and
  separate strict token audience/issuer comparison from configuration parsing.
  Do not alter the live verification or mutation snapshots to imply this is fixed.

### Work101 HTTP Bearer Validation And Hosted Analyzer Failure (In Progress)

- Hosted push run 35283872576 now has a failed Fast Checks job 105411747954.
  It exits during analysis, before running regressions: receive().listen() in
  the native paused-listener regression dereferences a nullable stream. The
  local analyzer reproduces it; an explicit non-null assertion fixes analysis
  without skipping the test or changing its behavioral assertions. Preserve
  `/tmp/connectanum-coverage101-{ci-fast,native-analysis-before,native-analysis-after}.log`.
- Push the one-line CI correction separately as `1a187bc2`. Both package dry
  runs pass; current main CI is pending. Cancel only six older active CI runs on
  this branch to release hosted capacity, retaining logs and all local campaigns.
  The strict audit still fails pending CI and stale profile evidence.
- The replacement hosted Fast Checks job 105421393404 in run 35286985122 gets
  past analysis and fails the WebSocket JSON EOF/reconnect case while rebinding
  the old port. The helper force-kills the peer before its asynchronous finally
  block has completed server.close(). Waiting for natural exit fails Verify100
  in all three WebSocket EOF cases, so use an explicit listener-closed message
  sent only after awaited server.close(), then dispose/rebind. Keep forced
  teardown for remaining isolate resources; do not enable shared binding, add
  sleeps or weaken the reconnect test. All six EOF and all 50 native transport
  cases pass, as do focused analysis and formatting. Preserve
  `/tmp/connectanum-coverage101b-ci-fast.log` and the failed Verify100 log.
  Fresh Verify101 completes with directly observed exit zero on settled inputs,
  including Rust, package smokes and browser JS/WASM suites. Hosted CI remains red
  until the correction is pushed and replacement checks pass.
- Native99 completes 368 candidates with 157 kills, 94 survivors, 32 timeouts,
  one error and 84 compile errors; both baselines pass. Raw/adjusted conventional
  score is 55.2817%. Its 93 assertion, 35 mixed and 29 test-error detections give
  an assertion lower bound of 45.0704%. No waivers. Its native-test hash predates
  the analyzer correction; do not claim it as final-snapshot evidence. The queued
  Fast100 passes; after the recorded Verify100 failure, Verify101 passes and
  releases the native runtime for fresh whole-workspace VM coverage. MCP100 stays
  live.
- Public-factory JWT/OIDC and real-loopback OAuth tests reproduce four defects:
  malformed signature decoding throws; malformed present exp/nbf can authenticate;
  fractional JWT expiry is truncated; OAuth ignores future nbf despite active=true.
  The first targeted run records two passes and 63 failures, including explicit
  fail-closed assertions. Preserve `/tmp/connectanum-coverage101-http-auth-fail-first.log`.
- Parse all JWT segments inside the format-error boundary and return a generic
  failure without reflecting encoded token data. Time validation distinguishes
  absent optional claims from present invalid claims, checks finite/range bounds
  before scaling, preserves JWT fractions and requires integral OAuth timestamps.
  Check OAuth nbf. Never reuse the permissive configuration integer parser for
  security-sensitive token claims.
- Standards: [RFC 7519 sections 2 and 4.1.4-4.1.5](https://www.rfc-editor.org/rfc/rfc7519.html#section-2)
  define optional numeric dates, including fractions for JWT. Present null or
  strings are not NumericDates. [RFC 7662 section 2.2](https://www.rfc-editor.org/rfc/rfc7662.html#section-2.2)
  specifies integral exp/nbf introspection timestamps. This deliberately rejects
  previously accepted malformed claim types; valid public factory APIs and
  omitted optional dates remain compatible.
- Expand to 153 passing provider tests: independent HMAC fixtures, recovery,
  fractional/integral/non-finite/bounded dates, issuer/audience rejection,
  identity/role mapping, immutable registry snapshots, encoded HTTP requests,
  configuration errors, endpoint failures and client disposal after synchronous
  setup exhausts the deadline. Final `http-auth101d-vm` measures 301/302 (99.67%)
  with only the private registry constructor uncovered. Retain raw/LCOV/summary
  and exact input hashes; earlier 101/101b/101c reports remain separate. The focused
  report does not pass whole-workspace gates. Add a 98% file floor.
- The first complete-source router-http-auth-vm mutation campaign finishes all
  268 candidates: 141 kills, 49 survivors, one timeout and 77 compile errors,
  with both baselines zero. Raw/adjusted score 73.8220%, assertion lower bound
  63.8743% (118 assertion, four mixed, 19 test-error detections); no waivers.
  Preserve this report unchanged. Its surviving active-token check exposes an
  otherwise-invalid inactive-token fixture. Add usable-identity inactive cases,
  real TLS handshake default denial/explicit opt-in, canonical claim precedence,
  iterable scope mapping and truncated signatures. Pin the existing certificate
  fixtures as mutation supportFiles. The full `http-auth101b-mutations` rerun
  completes with 158 kills, 32 survivors, one timeout and 77 compile errors;
  both baselines zero. Raw/adjusted detection improves to 82.7225%, assertion
  lower bound 73.2984% (136 assertion, four mixed, 18 test-error detections).
  Source/test/support hashes match. The timeout_ms fallback mutant still times
  out and is not an assertion kill. Remaining TLS-parser-equivalence candidates,
  credential precedence, byte-limit equality, deadline-budget and helper cases
  stay explicit; no waivers or 95% gate. Targeted analysis,
  coverage-tool tests and 55 runner tests pass (one optional skip). Local GLM
  review misstates Dart's DateTime bounds; verify the SDK's documented
  100,000,000-day limits and add passing endpoint tests rather than widening to
  overflow-prone values. No underlying token exceptions are added to logs.
- HTTP and MCP implementation changes pass final Verify101 and are ready for
  the feature-branch implementation commit; replacement hosted checks remain
  required. Keep the complete cross-runtime milestone open, with no
  merge, publication or version change.

### Work100 MCP Survivor Oracles And Listener Cleanup (In Progress)

- Preserve completed MCP97 evidence: 1,098 candidates, 798 kills, 38 survivors,
  262 compile errors, both baselines zero and 95.4545% conventional detection.
  Its read-only `kill-evidence100.json` audit reports 627 assertion detections
  and 171 test errors, giving a 75% assertion-detected lower bound. This report
  predates the tests below; do not relabel it current or waive its survivors.
- Add real LocalTransport assertions for recipient selection and option-alias
  precedence, removing consumed aliases without mutating caller inputs. Mixed
  recipient lists must return actionable errors before any Publish, and a later
  valid Publish must succeed. Preserve raw meta argument compatibility with an
  explicit match override, precise completion errors and subsequent recovery.
  A serialization observer distinguishes discarding revoked pending events from
  merely suppressing their eventual response; prove its positive control first.
- Extend the HTTP peer with request-scoped SSE notifications. Successful updates
  acknowledge only the requested resource, publish, reread and remain sessionless.
  Reject empty acknowledgements, unrequested resources/list-change subscriptions,
  malformed notification URIs and publication failures without subsequent reads.
  Correct initial fixture assumptions: WAMP publish uses the generic tool-call
  envelope; unrequested acknowledgements are rejected by the client parser.
- `/tmp/connectanum-coverage100c-resource-fail-first.log` isolates a real defect
  after those fixture corrections: the publication error is handled, but listener
  cleanup leaks `StateError: No element` into the zone. Observe the pending
  notification future before publishing; retain its later await and fail-closed
  notification behavior. The regression asserts the separate unhandled-error
  collection is empty, rather than treating a runtime error as an assertion kill.
- All 756 MCP cases and targeted analysis pass. `mcp100b-vm` preserves matching
  source/test hashes, raw coverage and LCOV: non-CLI library 1,605/1,617 (99.26%),
  CLI 939/2,310 (40.65%), combined 2,544/3,927 (64.78%). The isolated MCP test run
  omits cross-package CLI integration coverage; it is not comparable to VM96's
  complete-workspace percentage and does not pass whole-workspace policy gates.
  Preserve preliminary `mcp100-vm` separately; it predates the listener tests/fix.
- Fresh full `mcp100-library-mutations` runs 1,098 candidates after its clean
  baseline, with no new equivalence waivers. Native99 is still live and is the
  sole native-runtime owner. One queued validation process waits for its exact
  PID/command to finish, then runs `bin/test-fast` and `bin/verify` sequentially
  into `/tmp/connectanum-coverage100-{fast,verify}.log`. These gates are pending;
  the previous Fast98/Verify99 results are not Work100 completion evidence.
- Changes remain uncommitted until verification. Work99 `94c04567` package dry
  runs, router-image dry run and profile benchmark pass; main CI jobs remain
  running/queued, so hosted handoff is not green. Keep PR #93 draft and the full
  milestone active. No merge, version change or publication.

### Work99 Native EOF And Receive-Worker Lifecycle

- A real loopback RawSocket test fails first with the assertion "peer EOF must
  notify connection loss" after a peer sends WELCOME and closes. The old
  receive worker silently leaves its handle stream open: its exit port is only
  consumed by explicit `close()`. Preserve
  `/tmp/connectanum-coverage99-eof-fail-first.log` as the behavioral repro.
- Use a single ordered port for data, errors and exit, with a buffered
  single-subscription handle stream. Capture the controller and completion
  futures for each attempt; old pumps cannot replace/clear a newer connection.
  Notify loss without awaiting a paused subscriber's close. Normal EOF after
  GOODBYE closes the stream and completes disconnect without a connection-loss
  error. Yield between synchronous 50 ms native waits to handle stop messages.
  Shutdown remains bounded; SDK error-listener payloads support a nullable
  stack string and preserve RemoteError stack traces.
- Add 19 regressions across both transports and all serializers: abrupt EOF,
  reconnect with fresh completion state, received GOODBYE, explicit close while
  the worker is spawning, and paused-listener notification. All 107 combined
  transport/file cases pass, as does focused analysis. Correct test fixture
  port reuse: the HTTP peer still listens when its first upgraded connection
  closes without Hello; reuse it rather than killing and immediately rebinding.
  This fixture failure is distinct from the reproduced production EOF defect.
- `native-transports99-vm` measures 418/466 lines (89.70%), with 48 uncovered
  lines retained, versus Work98's 388/440. Its six input hashes match the tests,
  source, runtime, support helper and ffi-test artifact. The focused checker fails
  whole-workspace gates; this is not Rust coverage or a 98% achievement.
  Verify99 passes with directly observed exit zero on settled inputs, including
  Rust, package/consumer smokes, browser JS, 2,970 core WASM and two WebSocket
  WASM tests. Its native runtime is released for the next complete campaign,
  `native-transports99-mutations`. Fast98 passed before this increment. No final
  mutation score yet; passing WASM tests are not measured WASM line coverage.
- Local Qwen/GLM reviews are advisory: completing both disconnect and connection
  loss contradicts the existing transport/client contract; the SDK specifies
  two-element error lists, not bare strings. Do not infer native double-release
  from isolate exit because the receive isolate does not release sent handles.
  Keep immediate-EOF trailing-handle and materialization-failure cleanup tests
  as explicit follow-ups rather than claiming the timed peers prove them.
- Work98 `e94f5462` is committed and pushed to the coverage branch and PR #93
  updated. Its router-image dry run `35282024554`, profile benchmark run
  `35282026997` and package dry run `35282002153` pass. Strict audit remains
  non-green while main CI is queued; retain
  `/tmp/connectanum-coverage98-hosted-audit.log`. No merge or publication.

### Work98 Mutation Evidence And Native Boundaries

- Add per-kill cause evidence (assertion, caught test error, mixed or unknown)
  and assertion-detected lower bounds while retaining all existing raw/adjusted
  scores and denominators. Reset reporter IDs across isolated commands. The
  separate `tool/audit_mutation_kill_evidence.py` reclassifies saved kill logs,
  checks their existing counts/scores, hashes input/report/log/tool evidence,
  rejects escaping paths and derived re-audits, and exclusively creates output.
  It never rewrites originals or makes historical source/test hashes current.
  All 55 tooling tests pass, one optional skip. Real Dart reporter probes
  protect assertion versus caught exception and mixed teardown attribution.
- Preserve and finish native97: all 348 candidates complete, with 107 kills,
  126 survivors, 23 timeouts and 92 compile errors; 41.796875% raw/adjusted,
  clean initial/restored baselines and unchanged native artifact. No waivers.
  Its read-only audit reports 58 assertion, 36 test-error and 13 mixed kills;
  71/256 gives a 27.734375% assertion-detected lower bound. Other historical
  audits preserve remote-auth96b (96.875%), remote-delegate97b (96.2567%) and
  router-config96 (97.2145%) conventional scores without claiming assertion-only
  detection. Derived reports are `kill-evidence98.json` beside each original.
- Add 12 native regressions: literal MessagePack/CBOR length headers at uint32
  and int64 boundaries without huge allocations; corrupted suffix bytes and
  truncated tails for every serializer; batch sentinels and exact one/default
  caps; refused connection, fresh readiness/lost futures, idempotent open/close
  and successful same-port reconnect for RawSocket/WebSocket and all serializers.
  Peer helpers run in separate isolates and close only after Hello/Welcome.
  An initial expected batch size of 64 was a test-authoring mistake, corrected
  to the source's 32; it is not reported as a production bug fix.
- Focused 31 transport plus 57 file/runtime tests pass. With explicit ffi-test
  artifact and matching input hashes, `native-transports98-vm` measures 388/440
  lines (88.18%), up from 377/440 (85.68%). Keep all 52 uncovered lines visible.
  Native97 predates these test changes and must not be relabeled current evidence.
  Whole-workspace VM96 remains 89.82%; do not add focused gains to that snapshot.
- Fast98 passes. Verify98 runs through the final successful 2,970 core WASM
  and two WebSocket WASM cases and its PIDs are terminal. The app restart lost
  its original command handle, preventing direct recovery of the exit status;
  retain `/tmp/connectanum-coverage98-verify.log` and this evidence limitation.
  Qwen and GLM reviews were checked against source: no verified reporter defect;
  the proposed int64 header correction and pre-Hello peer timer race were false
  leads. Formatting, focused analysis and diff checks pass. MCP97 remains live.
  No merge, publication, version change, lowered threshold or equivalence waiver.

### Work97 Trust Roots And Native File Transport Wrappers

- Resume clean `c769e76f`, preserving live VM96/MCP95 runs. VM96 finishes zero
  at 38,236/42,569 measured library lines (89.82%) with 59 unmeasured sources;
  keep it separate from this turn's focused additions. MCP95 finishes 1,098
  candidates at 798 kills, 38 survivors and 262 compile errors, 95.4545%, both
  baselines zero. Its CLI-options test hash differs from the current file, so
  start MCP97 only after confirming MCP95 terminal. No final-snapshot claim.
- Add a subprocess-local trust fixture using Dart `--root-certs-file` and the
  independent HTTP3 and remote-auth CA fixtures. Eight real TLS handshakes
  prove default and client-only contexts accept the default root, while custom
  CA contexts accept only their configured root, with/without client identity.
  No public network or machine trust-store changes. The previous security
  survivor `ae7cfcc5b9c3e81af8cd` now fails the explicit trust-result assertion.
  Add the test, probe and all certificates/keys to mutation input hashing.
  The initial partial campaign is interrupted to remove an unused import;
  preserve it as incomplete, superseded evidence. `remote-delegate97b-mutations`
  completes all 286 candidates on the settled snapshot: 180 kills, seven
  survivors, 99 compile errors, 96.2567% raw/adjusted, both baselines zero and
  all 14 source/test/support hashes matching. Keep the other seven survivors
  visible; no equivalence waivers or source changes.
- Add 18 file-wrapper cases: two transports, three serializers and three
  encryption modes. Reuse the RawSocket peer and add a WebSocket peer in a
  separate isolate; validate negotiated subprotocol and text/binary frames.
  Decode received WAMP independently, decrypt with portable providers, check
  exact ranges/header boundaries through 65,536 bytes, reject foreign runtime
  contexts/invalid sources, close sources twice and send ordinary messages on
  the same connection afterward. All 57 runtime/file tests and existing
  transport tests pass. The first focused report is 376/440 (85.45%). Repeat with
  an explicit current `ffi-test` library and record its artifact hash:
  `native-files97b-vm` measures 377/440 (85.68%) for the complete wrapper versus
  271/440 (61.59%). Keep 63 uncovered lines and missing workspace
  scopes visible; the focused report intentionally does not pass workspace gates.
- Add whole-source target `client-native-transports-vm` with both test files,
  native-runtime support hashes and serialized native execution. Its 348-mutant
  inventory is generated. After verification releases the native runtime,
  `native-transports97-mutations` starts with a clean baseline and the recorded
  `ffi-test` artifact hash. It is the sole native owner; retain its initial
  timeout outcomes separately from kills and do not overlap new native runs.
  The manifest guard fails first; all 48 runner tests then pass (one optional
  skip). Do not add a passing mutation CI gate before measuring its score.
- Qwen's suggested WebSocket file-capability rejection contradicts the source
  and real native wire results. Its proposed uniform foreign-source exception
  also contradicts the distinct clear/E2EE API contracts. Keep the verified
  assertions. The TLS process has an exit deadline and teardown kill; stderr
  collection does not replace that deadline. SDK WebSocket/server closes are
  idempotent; the fixture's cleanup remains defensive.
- Fast97 passes as the starting regression check. Focused tests, formatting and
  analysis pass. Verify97 passes on settled test/manifest inputs, including Rust,
  native/package/consumer smokes, 2,970 core WASM and two WebSocket WASM tests.
  Passing WASM tests are not measured WASM line coverage. Work96's
  package/image/profile dry runs pass and its main CI is in progress. No merge,
  package publication, version change, coverage exclusion or equivalence waiver.
- A scoring audit distinguishes caught test exceptions from process crashes.
  `classify` currently counts a completed real test's failure or error as a kill;
  process/suite/infrastructure failures and deadlines are separate outcomes.
  The remote-authenticator96b kill logs contain 85 expectation-failure and 39
  runtime-error events across 124 killed mutants. Earlier "assertion kill"
  wording is inaccurate for these conventional mutation rates. GLM review
  confirms the distinction, independently verified in the JSON test events.
  Expose separate kill causes/scores in follow-up measurement tooling; retain
  original reports and do not claim that the current rates are assertion-only.

### Work96 Configuration Survivors And Remote Authentication

- Preserve VM95 and MCP95 processes on resume. VM95 completes successfully at
  38,176/42,569 measured library lines (89.68%) with 59 unmeasured sources.
  This predates the following tests; retain that snapshot boundary and the
  separate packaging report. MCP95 remains live on its earlier test snapshot.
- Configuration regressions now assert secure disclosure/auto-create defaults,
  primary auth identity precedence, absent sections, retained authenticator
  options, fixed-length lists, zero-valued supported limits and legacy
  protocol/type selection. The full five-file suite passes 413 cases.
  `router-config96-vm` retains 522/525 lines (99.43%). Its report deliberately
  fails whole-workspace scope checks rather than concealing missing files.
- `router-config96-mutations` completes 396/396: 349 kills, 10 survivors,
  37 compile errors, 97.2145% raw/adjusted, both baselines zero, verified input
  hashes. This improves 85.5153% without waivers. Remaining mutations affect
  intermediate collection growth, empty collection construction, the temporary
  OpenMetrics object's unused enabled flag, numeric fast paths and private
  nullable-map defaults. Keep each outcome visible. Add the complete-source
  target to CI at 95%, with a 45-minute job budget.
- Direct remote-authenticator tests complement the existing worker suite.
  Cover malformed success/challenge/failure responses, provider allowlists,
  deep immutable copies, correlated single-use proofs, abort failures,
  expiry/disabled expiry, static realm/identity throttling and delegate failover.
  `remote-auth96c-vm` measures 365/368 lines (99.18%) from 297/368 (80.71%).
  The private registry constructor and two defensive pending-delegate branches
  stay in the denominator. The final 93-case suite, formatting and analysis pass.
  Add a 98% file floor and full-source target `router-remote-authenticator-vm`;
  the manifest guard fails first, then all 47 runner tests pass (one optional skip).
- The first authenticator campaign completes 191 candidates: 102 assertion
  kills, 26 survivors, 63 compile errors, 79.6875% raw/adjusted, both baselines
  zero. Provider acceptance, fake-challenge identity, disabled expiry/throttling,
  bounded numeric options and overlapping failure backoff gain independent
  assertions. `remote-auth96b-mutations` completes the full rerun on final tests:
  124 kills, 4 survivors, 63 compile errors, 96.875% raw/adjusted, both baselines
  zero and source/test hashes verified. Add its complete-source 95% CI gate
  with a 45-minute job budget. No equivalence waivers. Remaining outcomes are
  private handle-list growth, pending-delegate cooldown and the two exact-time
  window comparisons; retain them for further lifecycle/clock-boundary work.
- Qwen/GLM advice was checked against source: the limiter intentionally shares
  state by realm/authId; no per-instance isolation change is justified. The
  pending proof is held by a Completer, not awaited before testing duplication.
  Tests inspect backoff without sleeping through it. Further investigate the
  static failure-map lifetime/capacity against worker-level security guards;
  high line coverage does not establish resistance to unique-identity floods.
- `dart --verbose --help` confirms `--root-certs-file` as a possible deterministic
  subprocess fixture for the earlier custom-CA/system-root policy survivor.
  This is a next-test lead, not evidence that trust-root isolation is verified.
- Correct the deployment auditor's stale inventory for five existing gates
  plus both new gates. A fail-first matrix consistency test also rejects
  duplicate targets. All 27 audit tests and Bash syntax checks pass. Unknown and
  missing jobs still fail strict auditing. The prior head's package/image/profile
  checks pass; hosted CI remains pending.
- Fast96 passes. Verify95b captured three corrected fixture-development errors;
  Verify96 captured stale audit fixtures while the CI gate was being updated.
  Verify96b passes on settled Dart/Rust inputs, including final regression
  cases, native/package smokes and 2,970 core plus two WebSocket WASM cases.
  The final authenticator gate is added only after the audit phase terminates;
  a separate full 27-case audit run also passes for the final workflow/fixture
  snapshot. Bash syntax, workflow YAML parsing, targeted Dart analysis and
  formatting checks pass. WASM tests remain distinct from unmeasured WASM lines.

### Work95 Configuration Validation Coverage

- Implementation is pushed as `64dfc805`; draft PR #93 is updated. Both package
  dry runs pass; CI/image/profile evidence remains pending. Strict audit finds
  five newer mutation gates absent from its hard-coded required-job inventory.
  A workflow-matrix regression fails first. Update that inventory and all audit
  fixtures, retaining strict unknown/missing-job rejection; all 27 audit tests
  and Bash syntax checks pass. This follow-up awaits Verify95b and a bundled
  implementation commit. Verify95b is the only native-runtime test user; VM95
  is now formatting after all runtime tests finished. Do not restart either.
  Feature-branch protection and default-branch workflow visibility findings
  remain explicit, and queued hosted checks do not satisfy the strict audit.
- The complete configuration campaign finishes 396/396 with 307 assertion kills,
  52 survivors and 37 compile errors: 85.5153% raw/adjusted. Both baselines exit
  zero; all source/test/support hashes match. Keep every outcome, no waivers.
  Next cover legacy transport selection, absent/default sections, disclosure
  defaults and retained authenticator options with independent assertions.
  High line coverage has not met the mutation target; do not gate this target as
  passing or reduce the threshold. MCP95 remains live on its earlier test snapshot.
- Add malformed-configuration tests through map, JSON and YAML entry points.
  Exact FormatException messages distinguish schema validation from decoding or
  fixture failures. Permission/authentication/provider/listener/header/metrics
  and rate-limit inputs cannot silently become defaults. Positive cases assert
  alias precedence, explicit disabling, immutable results, input preservation,
  legacy WebSocket/HTTP normalization and default RawSocket selection.
- All 385 focused configuration tests pass; the complete loader improves from
  429/525 (81.71%) to 522/525 (99.43%) in `router-config95b-vm`, with seven input
  hashes. The remaining private constructor and two unreachable private helper
  branches stay measured and unexcluded. Add a 98% file floor, not a claim that
  the complete router package meets the goal.
- A fail-first manifest guard protects `router-config-loader-vm`: the entire
  loader, five configuration test files and external quickstart YAML fixture.
  All 46 runner tests pass with one optional skip. The separate 396-candidate
  `router-config95-mutations` campaign starts with a clean baseline; no final
  mutation score or new CI gate for this target is claimed yet.
- Qwen review's possible YAML false-positive is contradicted by assertions on
  the exact configuration error, not just any FormatException. Header-key
  coercion would fail the explicit throw assertion, not falsely pass it.
  Assertions cover the named immutable maps, not unproven deep immutability.
- Fast95 and full Verify95 pass, including the final configuration tests, router
  CLI integration, native/package smokes, Rust and browser WASM checks. WASM
  line coverage remains unmeasured. Separate final formatting/analysis and the
  updated 46-case runner test suite pass. Start `vm-current95` with recorded
  inputs as the only native-runtime owner. The mutation campaigns are Dart-only.
  Prior head CI `35263839205` and package/image/profile dry runs pass. New package
  percentages remain pending collection, not extrapolated from focused reports.
- Early configuration survivors identify missing legacy transport selection and
  absent/default-section assertions. Inspect the complete inventory after the
  live campaign ends before batching survivor-directed tests and a final rerun;
  high line coverage is not evidence that mutation coverage meets the goal.

### Work94 Remote Delegate Wire Coverage

- Preserve the live VM93b/MCP92 processes; do not restart them. VM93b completes
  at 37,903/42,555 measured lines (89.07%), with 59 unmeasured library sources.
  This is pre-Work94 evidence. The previous head's package/image/profile checks
  pass; CI is pending. Fast94 finishes zero.
- Fifteen fail-first wire cases demonstrate explicit invalid status maps falling
  into legacy challenge/success parsing. Guard legacy fallback with absence of
  the `status` key; valid modern and status-less legacy replies remain supported.
  Extend the negative cases across challenge/camel/snake result shapes.
- All 145 focused tests pass: six transport/serializer combinations, concurrent
  request correlation, timeout/rejection recovery, proof/abort payloads, detailed
  WAMP errors, credential/key parsing and rotation, registry warmup, TLS options
  and malformed configuration. `remote-delegate94d-vm` measures the complete
  source at 568/571 (99.47%) with input hashes. No exclusions; missing whole-
  workspace scope still fails the focused canonical check. Add a 98% file floor.
- A fail-first manifest regression protects the entire source, both test files,
  three TLS fixtures and core cryptosign fixture input. The 45 tooling cases
  pass with one optional fixture skip. The initial 286-candidate campaign scores
  87.70% (164 kills / 23 survivors / 99 compile errors). TLS flag, cache identity,
  alias precedence and failed-warmup recovery assertions lift the separate final
  `remote-delegate94b-mutations` to 179 / 8 / 99, or 95.7219% raw/adjusted.
  Original/restored baselines exit zero and all input hashes match. Add its
  complete-source 95% CI gate. No waivers or outcomes counted as assertion kills
  other than actual test assertion failures.
- Investigate surviving security-sensitive guards: custom-CA contexts must not
  gain system trust roots, but local certificate fixtures alone do not observe
  that root-store distinction. Retain this explicit test gap. The file-path
  cache mutant changes absent/null metadata rather than resolved credentials;
  connection-future identity, anonymous/factory collection guards and resource
  lifetime survivors remain visible for further tests, not equivalent waivers.
- Full Verify94 fails a real router CLI login: generated base64url tokens can
  start with `--`, which the parser rejects as a missing value. Four deterministic
  credential cases fail before the fix. Preserve known-option missing-value
  errors, accept opaque credentials, add `--option=value` with embedded equals,
  and reject duplicate/valued flags. The 69 real-router CLI cases pass after
  that parser fix. Work95's GLM review identifies a genuine assignment-form
  lookahead ambiguity; 16 fail-first cases reproduce it before checking the
  next token's option prefix. All 393 final CLI tests pass. Credential values
  followed by realm/auth-id/tool options and assignment syntax in CLI help
  protect the public consumer path.
  Fast95 and Verify95 pass; final workspace coverage owns the native runtime.
- MCP92 completes at 798 kills / 38 survivors / 262 compile errors: 95.4545%
  raw/adjusted, original/restored baselines zero and matching input hashes.
  Retain individual outcomes with no waivers. Inspect the pending-revocation
  survivors: revoked subscriptions are rejected before handle publication,
  reconciliation drains pending buffers and release futures deduplicate cleanup.
  These guards merit further resource/lifecycle assertions; do not call them
  equivalent or claim whole-package coverage. Add the complete library 95% CI
  gate; CLI and other runtime/component obligations remain open.
- MCP92's test inventory predates the CLI regression additions. Keep its score
  historical, not final evidence for the new snapshot. Start the separate
  `mcp95-library-mutations` only after the earlier campaign is terminal; its
  baseline passes and it remains in progress. The subsequent assignment-form
  lookahead regressions also postdate this campaign's test snapshot. Retain
  it as historical evidence and rerun final inputs only after it is terminal;
  do not duplicate the live run or attribute its score to later tests.
- Qwen review's status-null compatibility suggestion contradicts the documented
  explicit-status contract. Its abort-session concern contradicts `_ensureSession`
  and the passing two-connection regression. WebSocket cleanup is awaited; the
  mutation runner does not use line-coverage policy to exclude candidates.
  No production behavior is changed for those hypothetical findings.

### Work93 Remote Auth Benchmark And Binding Gates

- Revalidate the pending work and live processes after the status-only table.
  Fast93 and VM92 finish zero. The VM92 main report is 37,779/42,555 (88.78%),
  with 59 unmeasured library sources; packaging is 765/787 (97.20%), with 12
  unmeasured sources. These are pre-Work93 measurements.
- Five fail-first cases in `/tmp/connectanum-coverage93-remote-red.log` show
  malformed RPC/transport keys and transport types throwing casts. Validate
  string keys and compare the transport type without a cast. Preserve the
  parser's skip-invalid-candidate semantics and prove a later valid service
  remains discoverable. All 32 configuration tests pass.
- Add real native TLS ticket RPC coverage for both configured realms,
  authentication failure, invalid shared token, service permission boundaries,
  nested fixture credential files, listener release and restart. The 33-test
  focused run passes and `remote-auth93-vm` measures 137/138 lines (99.28%)
  in the harness versus the prior 36/138 (26.09%). Add a 98% file floor. The
  focused canonical check correctly fails missing workspace scope; this is not
  a whole-package score. The only uncovered harness line throws on missing
  certificate fixtures. Strengthen restart with explicit stale-transaction
  rejection and collect new final-snapshot evidence after verification.
- Inventory the entire harness in `bench-remote-auth-native`, including its
  unit/integration tests and all five certificate inputs. Guard the manifest
  with a fail-first tooling test; all 44 mutation tooling tests pass (one
  optional fixture skipped). Serialize its future native campaign with the
  repository verification and coverage jobs.
- Client binding92 finishes 492/492: 380 assertion kills, 18 survivors and 94
  compile errors, both baselines zero, no timeouts/errors/equivalents; raw and
  adjusted scores are 95.4774%. Source/test/support hashes still match. Protect
  this complete source target in CI, keeping the default 95% threshold and
  allowing sufficient job time. It does not represent the whole client.
- Router binding91 finishes 666/666: 483 kills, 36 survivors, 147 compile
  errors, both baselines zero; 93.06% raw/adjusted. Add 39 JSON/MessagePack/CBOR
  cases for absent trailing fields, heartbeat field boundaries, empty unknown
  messages, authoritative ABORT metadata and absent versus empty AUTHENTICATE
  extra. All 1,710 binding tests pass; analysis is clean. Start the distinct
  `router-binding93-mutations` campaign against the final tests, preserving
  MCP92. Full `bin/verify` remains the sole native-runtime user.
- Qwen's stale-state concern leads to the explicit restart-transaction check.
  Its ABORT precedence proposal contradicts the inspected implementation;
  retain the independent metadata override assertions. Do not weaken tests or
  count hypothetical future refactors/fixture paths as defects.
- Full `bin/verify` finishes zero, exercising the final tests, native/Rust,
  installed-package/router/MCP smokes, 2,970 core WASM tests and two browser
  WebSocket tests. WASM line coverage is still unmeasured. The final 33-test
  focused run passes wrong service-ticket rejection, stale transaction rejection
  and fresh authentication after restart. `remote-auth93b-vm` measures 137/138
  (99.28%), with matching source/test/certificate hashes; its canonical checker
  deliberately reports missing whole-workspace scope rather than a false pass.
  Fresh `vm-current93` collects with a complete input hash inventory as the only
  native-runtime owner. Keep the new benchmark native mutation campaign deferred
  until this collection releases the slot; do not duplicate either live campaign.
- Push `add1cda2` and update PR #93. Both package dry runs and the image dry run
  pass; profile/CI remain pending. The strict audit selects the correct head,
  fails pending logs/jobs and retains the known unprotected feature branch and
  default-branch mutation-workflow visibility findings.
- VM93's native collection completes before starting the new native campaign.
  Its main report is 37,886/42,555 (89.03%): bench 89.17%, client 88.46%, with
  59 unmeasured library sources. Packaging formatting continues. This report
  predates the survivor assertions below; preserve that historical boundary.
- `remote-auth93-mutations` completes all 35 candidates with both baselines
  zero: 16 kills, three survivors and 16 compile errors (84.21% raw/adjusted).
  Investigate every survivor: the missing cases are supplied logger routing,
  fake challenge on identity denial and recursive creation with multiple absent
  parent directories. Add behavioral assertions for those contracts, including
  failure without an auth role after the fake challenge; do not change production.
- All 33 focused tests pass. `remote-auth93c-vm` remains 137/138 (99.28%) with
  final input hashes. `remote-auth93b-mutations` completes 35/35: 19 assertion
  kills, 16 compile-invalid outcomes, zero survivors/errors/timeouts/equivalents,
  100% raw/adjusted, original/restored baselines zero and unchanged native artifact.
  All source/test/certificate hashes match. Add this complete source target to
  the CI mutation matrix with conditional Rust setup and native-library build,
  preserving the default 95% gate. No full-bench mutation claim is implied.
- Qwen's follow-up review finds no concrete defect. Run full `bin/verify` again
  for the final assertions/config before committing; it is the only native user.
  Keep router93/MCP92 live without restarting them.
- Router binding93 completes 666/666: 501 kills, 18 survivors, 147 compile
  errors; 96.5318% raw/adjusted, both baselines zero, no timeouts/errors or
  equivalence waivers, and matching source/test/support hashes. Add its full
  source target to the 95% CI matrix with the same 90-minute job allowance as
  client binding. The YAML parses with all three new targets present. Remaining
  survivors are retained, not suppressed. VM93 also finishes packaging and exits
  zero: 765/787 (97.20%) and 12 unmeasured packaging sources. This is still the
  pre-survivor-assertion test snapshot; retain MCP92 as the only live mutation run.
- The second full `bin/verify` finishes zero on the final assertions/config:
  722 benchmark cases, native/Rust and installed-package smokes, 2,970 core WASM
  cases and two browser WebSocket cases pass. No WASM line-coverage claim is
  implied. Start `vm-current93b` with the final input inventory as the only native
  runtime user, leaving MCP92 untouched. Commit the test/CI follow-up together
  with these material evidence updates, without publishing or changing versions.

### Work92 MCP Handshake And Pending Cleanup

- The preceding short table was status only. Revalidate current processes:
  preserve binding91, let VM91 finish and use the already-running fast gate.
  VM91 completes at 37,776/42,553 (88.77%) with 59 unmeasured library sources;
  client is 88.40%, router 85.68%, core 94.22%, MCP 95.91%, auth-server 100%,
  bench 84.69%. Packaging remains 97.26% client / 97.14% router, with 12
  unmeasured sources. Do not attribute this snapshot to Work92's newer code.
- Twelve fail-first tests show tool handlers execute when an initialized
  notification follows no initialize request, an initialize notification or a
  failed initialize request, both individually and inside batches. The
  [MCP session lifecycle](https://modelcontextprotocol.io/specification/2025-11-25/basic/lifecycle)
  requires an initialize request/response before the client's initialized
  notification. Record successful response construction in a private boolean;
  keep the public enum unchanged and require created state as well. Early
  acknowledgements must not carry over to a later successful initialization.
  Router stateless/direct JSON routing is separate and remains unchanged.
  This finding establishes a protocol gate bypass, not an auth bypass.
- Correct one test fixture that previously sent only initialized before testing
  operation parameter validation. Add unrelated-notification, closed-state,
  notification-only batch, duplicate-invalid-ID isolation and explicit malformed
  message error assertions. Pending pub/sub tests use controlled Completers to
  prove concurrent revocations share one release, failed release remains retryable,
  successful cleanup removes pending work even after callbacks are withdrawn,
  and failed subscribe leaves no acquired subscription or stale cleanup entry.
- All 689 MCP tests pass (28 new cases). Package analysis reports only four
  pre-existing informational suggestions. `mcp92-vm` measures all 13 library
  component sources at 1,601/1,617 (99.01%) with source/test input hashes. Its
  canonical policy correctly fails incomplete workspace/native CLI scope;
  do not use its package percentage as an integration coverage result.
  `mcp92-library-mutations` starts 1,098 candidates with a passing baseline,
  retaining complete source/test/support inventories. MCP89's 94.36% becomes
  historical after this source/test change. Binding91 stays live and unchanged.
- `bin/test-fast` and full `bin/verify` finish zero. The verify log includes the
  final client closing-boundary cases, all 689 MCP tests, Rust, installed-package/
  native router/MCP smoke, 2,970 core WASM tests and two browser WebSocket tests.
  WASM line coverage remains unmeasured. Fresh `vm-current92` now collects as
  the sole native-runtime owner. Focused MCP coverage and both fresh mutation
  inventories have matching source/test/support hashes. Hosted package/image/
  profile checks on pushed `3192d18d` pass;
  current-head CI remains pending, with no known new red job. No merge,
  publication, version change, lowered floor or equivalence waiver.

- The client binding91 target completes at 378 assertion kills / 20 survivors /
  94 compile errors, with both baselines zero and no errors/timeouts/waivers.
  Its raw/adjusted 94.9749% is still below 95%. Three new per-serializer closing
  frame regressions cover details present but reason absent, preserving text,
  ABORT extensions and the existing empty default. All 1,621 client binding
  tests pass and analysis is clean. Start `client-binding92-mutations` only
  after confirming the earlier client target is terminal; leave the router
  half of binding91 running. The old client result is now historical.
- Local test advice was checked against public APIs. Qwen's lifecycle review
  suggested cross-thread locks and throwing for ignored duplicate/closed
  notifications; neither follows from this isolate-local synchronous transition
  or the JSON-RPC notification contract. GLM's cleanup review found no concrete
  defect: both failure expectations attach before completing the shared error,
  and the held release future makes concurrent cleanup deterministic. Some
  narrower Qwen review attempts reached their output limits and are incomplete;
  do not count them as completed reviews. Final client tests were also inspected
  directly against the existing two length guards and closing-message models.
- Push `7c64f901` and update PR #93. New-head push package dry-run
  `35258344706` passes. PR package check `35258355527`, CI
  `35258344621`/`35258355550`, image dry-run `35258371694` and profile run
  `35258373290` remain pending; the CI watcher is live. Strict audit exits one
  for pending evidence and the known unprotected feature branch/default-branch
  mutation-workflow visibility findings. All selected run heads match. No
  assertion of a clean hosted chain; leave post-push bookkeeping uncommitted
  for the next implementation increment and preserve current evidence collectors.

### Work91 Native Metadata And Fragment Boundaries

- Resume pending tests after the status-only table response. Inspect current
  processes and reports rather than restarting the fast gate, VM90 or either
  mutation campaign. VM90 is terminal with 37,704/42,553 measured VM lines
  (88.60%); client is 88.00%, router 85.50%, core 94.22%, MCP 95.91%, auth-server
  100% and bench 84.69%. Keep 59 missing library sources and 12 missing packaging
  sources visible. Do not attribute these scores to Work91's newer tests.
- Add 645 contract cases, with 3,289 focused tests passing. Cover all 14 lazy
  session message types, independent IDs, payloads and ownership anchors;
  unsupported codes and absent metadata flags must fall back, while explicit
  invalid wrappers fail materialization. Direct-only flags cannot authorize
  metadata binding. HELLO/WELCOME auth slots, including empty strings, override
  decoded fields only under the direct flag; missing slots use the lazy map.
  Separate numeric presence and boolean bits, including zero values, and test
  non-direct options and custom-field separation rather than only direct paths.
  Single non-null PPT/policy slots must preserve an options object, while wholly
  absent options without detail bytes stay null; this targets short-circuit
  mutation survivors hidden by tests that populate every field together.
- Cover nullable closing messages, missing/null detail maps, malformed fragments,
  ABORT fragment overlays preserving the unselected frame field, recursive JSON
  binary markers and unsupported payload serializers. Assert the empty-frame
  error message so a downstream RangeError cannot masquerade as the intended
  shape rejection. Shared handshake contracts now assert authmethods, topic,
  procedure, authextra and extension separation. No production behavior edits.
  Initial property-name/type-inference errors and the mistaken null expectation
  for YieldOptions.progress are test-authoring errors, not production bugs.
- Final focused `binding91g-vm` records 584/584 client binding and 575/575 router
  binding lines, both 100%. Source/test/support/policy hashes accompany it. Add
  98% floors for these complete files without altering other targets or scope.
  Its canonical checker intentionally exits one for incomplete workspace scope;
  never present its two-file totals as package or native-runtime coverage.
- The old mutation campaign finishes: client 304 assertion kills, 94 survivors
  and 94 compile errors, 76.38% raw/adjusted; router 334 kills, 183 survivors and
  147 compile errors, 64.60% raw/adjusted. Both original/restored baselines pass,
  with no errors/timeouts or equivalents. These snapshots predate Work91 tests/
  support; router also predates the final Work90 shorthand correction. After
  confirming termination, start fresh `binding91-mutations` for both targets.
  Keep MCP89 running with its unchanged snapshot. No new equivalence waivers.
- Local companion test advice was checked against source. Reject the earlier
  suggestion that non-direct identity fields should stay null: lazy Details uses
  map fallback. Review's default-value and nullable-map concerns are not defects;
  YieldOptions.progress is deliberately non-null false, and explicit closing/map
  tests already cover absence. The focused auth/flag review found no concrete
  defects. Slot-review speculation is resolved by the explicit production
  mapping of Register stringC to invoke. Full `bin/verify` finishes zero and its
  log includes the final auth/feature/PPT assertions. Rust, installed-package/
  native smoke checks, 2,970 core WASM tests and two browser WebSocket tests pass.
  WASM line instrumentation remains missing. Workspace analysis has five
  informational suggestions, no errors/warnings; final changed-test analysis
  retains only the existing fixture suggestion. `vm-current91` now collects as
  the sole native-runtime owner. Commit/push and new-head hosted checks remain
  pending. No merge, publication, version change or weakened threshold.
- Post-push evidence: `3192d18d` is on the coverage branch and PR #93 is updated.
  New-head package dry runs pass; CI, image and WAMP profile checks are queued/
  running. The strict audit retains pending evidence plus known feature-branch
  protection/default-branch workflow visibility findings, not a green chain.
  MCP89 now finishes at 94.36% raw/adjusted: 786 assertion kills, 47 survivors,
  262 compile errors, both baselines zero, no errors/timeouts or equivalents.
  All source/test/support hashes still match. This is the complete library
  target, not the CLI. Investigate JSON-RPC request validation/lifecycle and
  pub/sub cancellation/release/revocation survivors first. Do not restart the
  live fresh binding91 campaign or native VM91 collector. Keep these post-push
  notes uncommitted until the next implementation increment.

### Work90 Native Feature And Abort Contracts

- Classify the previous short coverage-table turn as status only. Revalidate the
  clean worktree, native VM89 collector and MCP89 campaign; preserve both.
  VM89 completes with auth-server 455/455, core 6,823/7,243, client 8,126/9,355,
  MCP 3,752/3,912, router 16,318/19,287 and bench 1,909/2,254. Keep its 59 missing
  library sources visible. Packaging is unchanged at client 391/402 and router
  374/385, with 12 unmeasured sources. This is pre-Work90 evidence, not a score
  for subsequently changed code/tests.
- Start `bin/test-fast` before substantive edits, after VM89 has released native
  use and is formatting reports only; it finishes zero. Use shared independent
  wire/property oracles for every public role feature, omitted/null/false/true
  values, role isolation, dealer reflection, broker trust-level alias precedence
  and independent message state. Run both full-frame and metadata HELLO/WELCOME
  decoders across JSON, MessagePack and CBOR; unsupported inbound serializer IDs
  must fail explicitly. Initial enum spelling/exhaustiveness errors are test
  authoring errors, not production reproductions.
- Eighteen valid full-frame cases fail with false instead of the announced true
  progressive invocation capability; the 18 corresponding metadata cases pass.
  Add the missing assignments in both native caller/callee/dealer mappers.
- Expanded request-frame tests expose ABORT with an empty details dictionary
  throwing. A separate 201-case abort run has 135 failures before the fix,
  including lost full-frame/custom/fragment payload fields. The
  [WAMP ABORT contract](https://wamp-proto.org/wamp_latest_ietf.html#section-4.1.3)
  permits optional closing information and optional positional/keyword payloads.
  Preserve details and payloads without changing the wire schema. Abort is not
  an AbstractMessageWithPayload and its fields are final, so fragment overlays
  construct an immutable Abort rather than relying on generic lazy payload setup.
  Missing message text is valid; non-text message values still reject.
- Additional regressions assert request/entity IDs, ACK versus revocation,
  cancellation modes, registration policy/disclosure/timeout options, progressive
  results, passthrough metadata, custom-field separation and lazy ERROR payloads.
  Review reproduces a patch regression in three cases: preserving full-frame
  router details must not reject its existing text shorthand. Keep the shorthand
  while preserving dictionary details. All 2,644 focused tests pass.
  `binding90e-vm` measures client message binding
  545/584 (93.32%) and router message binding 515/575 (89.57%). Keep its failing
  canonical partial-scope report and input hashes; these are not package totals.
- Add full-source client/router message-binding mutation targets, explicitly
  inventorying the shared test oracle. A fail-first manifest check guards both
  targets. All 43 mutation tooling checks pass, with one optional native fixture
  skipped. `binding90-mutations` has a passing client baseline and 492 generated
  candidates; router follows serially. The router snapshot predates the final
  shorthand fix and must be rerun after this campaign terminates; it is not
  final-source evidence. The client source/test/support hashes still match.
  Keep the existing MCP89 campaign running.
  Neither partial campaign is a final mutation score. Early fragment-fallback
  survivors remain to investigate after the complete inventory finishes, notably
  kwargs-only fragments and preserving the other full-frame payload field when
  one fragment overrides it. Also distinguish the intended empty-frame
  ArgumentError from a downstream RangeError, which the broad matcher accepts;
  do not waive that survivor without examining the public error contract.
- Qwen advice is advisory: reject its proposed expectation that an explicitly
  announced progressive feature should remain false. Missing feature dictionaries
  yield null, not default feature objects. Review's alleged null-cast and omitted
  metadata-details regressions are disproved by source and tests: String? accepts
  null, malformed scalars already rejected, details are explicitly passed, and
  the client optional decoder delegates to the same non-null fragment semantics.
- Full `bin/verify` finishes zero, including Rust, installed-package/native
  router/MCP smoke checks, 2,970 core WASM tests and two browser WebSocket tests.
  Its router suite includes the final shorthand compatibility regression, and
  final changed-file formatting is clean. Workspace analysis exits zero with
  five informational null-aware-element suggestions, four pre-existing; no
  errors or warnings. WASM line coverage remains unmeasured. Fresh `vm-current90`
  coverage is running as the sole native-runtime owner. New-head push and hosted
  checks remain pending. Work89 package/image/
  profile checks pass while both CI runs continue. No master merge, publication,
  version change or equivalent waiver. The overall coverage goal is not complete.

### Work89 Public MCP Contracts And Mutation Follow-Up

- Revalidated the unfinished catalog test file and the live Work88 mutation
  process rather than restarting it. The short user-requested coverage table
  was a status-only turn. The existing Work89 `bin/test-fast` finishes zero.
  Correct test construction against the actual public record/FutureOr APIs;
  initial compile errors and mistaken ordering/default expectations were test
  authoring errors, not production bugs. No production behavior changes.
- Add 156 regressions across four new contract suites and the existing session
  bridge suite. Exact schemas and safety hints are observed through initialized
  MCP `tools/list`; individual metadata fields, including false/empty values,
  remain distinct from omission. Session selection is independent and discovery
  issues no WAMP call, subscribe or publish. Per-procedure mapping/deadlines
  override shared defaults; pending providers are released in finally so a
  missing deadline fails an assertion rather than a runner timeout.
- All four registry types test closed cursor boundaries, malformed namespace,
  shape and offset, immutable page snapshots and terminal next-cursor absence.
  Resource checks cover zero size, isolated annotations and unrelated template
  rejection without handler invocation. Capability and continuation tests retain
  explicit server configuration, individual annotation hints, absent versus empty
  result fields, recursive JSON normalization, and fail-closed form capability,
  result-type and continuation-state validation. Pub/sub covers exact byte/count
  capacity, overflow, cleanup and independent publish/subscribe permissions.
- All 661 MCP tests and package analysis pass. `mcp89-vm` measures all 13 MCP
  library component sources at 1,598/1,615 (98.95%). Native CLI integration is
  absent from this focused collection; retain its failing canonical report and
  do not substitute its partial package percentage for the full VM result.
- Work88's `mcp88-library-mutations` finishes all 1,095 candidates: 664 kills,
  169 survivors, 262 compile errors, 79.71% raw/adjusted, both baselines zero,
  no errors/timeouts/equivalents. It is historical after the new tests. The
  fresh complete-source `mcp89-library-mutations` campaign includes all 20
  current test files and has a passing baseline; do not report its partial
  counts as a completed score or start a duplicate campaign.
- Qwen review prompted explicit next-cursor assertions. Reject unsupported
  claims that an exception skips finally or that `toTools().single` constructs
  a server: the timeout fixture invokes a tool directly and releases its
  pending provider. Keep exact scalar conversion expectations rather than
  weakening them to type-only checks. Cursor fixture encoding was checked
  against the actual generated format before constructing malformed inputs.
- Full `bin/verify` passes, including Rust, installed-package/native router
  smoke tests, 2,970 core WASM tests and two browser WebSocket tests. WASM line
  coverage remains unmeasured. Fresh `vm-current89` workspace collection is
  running as the sole native-runtime user; do not start another native suite
  until it terminates. VM88 remains the last complete workspace measurement.
  Pushed Work88
  package, image and profile checks pass, with both CI runs still running.
  Commit/push, fresh whole-workspace coverage and new-head hosted evidence remain
  pending. The whole multi-runtime/package/application goal remains active.

### Work88 MCP Lifecycle Oracles And Key-File Boundaries

- Resume with the existing native87 process confirmed live, not merely a lock.
  Preserve it as the sole native-runtime owner and do not restart it. All eight
  recorded source/test/support hashes still match. The previous work made
  implementation and verification progress; the short user-requested coverage
  table was status only. Work88 adds new executable tests and fail-first fixes.
- Twenty HTTP CLI cases cover refresh credential rotation, exact authorization
  and trace headers, token-type-specific revocation, absent/blank refresh grants,
  exact 401 rejection semantics, intermediate endpoint failures, no subsequent
  side effects, and no success/credential output on failure. Two WAMP API tests
  retain registered tool objects while withdrawing/rebinding callbacks: failed
  reconciliation must preserve ownership for retry, and later cleanup releases
  once via either the rebound callback or explicit override. All 505 MCP tests
  and package analysis pass. No production MCP behavior was changed.
- `out/regression-coverage-2026-09-15/mcp88-final-vm` measures the complete MCP
  library at 1,592/1,615 (98.58%), WAMP API 620/630 (98.41%). Enforce a 98% WAMP
  API file floor. Its CLI measurement is only 890/2,297: this focused run does
  not include native integration and is deliberately not substituted for full
  workspace coverage or merged with older CLI evidence. The canonical policy
  correctly exits nonzero for missing scopes in this partial report.
- Add the complete `mcp-library` mutation target, retaining the existing `mcp`,
  `mcp-cli` and `mcp-cli-native` scopes. A fail-first inventory test proves all
  library implementation files agree with the measured component and that the
  whole-package/native CLI scopes remain intact. Its 1,095-candidate campaign
  is active in `mcp88-library-mutations`, with a passing clean baseline.
- A fresh pure core baseline passes 3,072 tests without using the occupied
  native FFI runtime. Five new failing cases prove that a repeated header check
  accepts three incorrect OpenSSH footers and that an unchecked inner ASN.1
  parse rejects existing legacy raw 32/64-byte PKCS8 representations. Validate
  the footer after CR/LF normalization. Catch inner parse failures only for
  already-supported raw lengths; retain outer structure/version/OID checks and
  successfully parsed nested-seed precedence. These are key-file fixes, not
  changes to WAMP wire behavior, algorithms or SCRAM derivation.
- Fifty-one new key tests cover invalid writer lengths, missing PEM markers,
  short outer sequences, versions/OIDs, missing algorithms, nested/raw sizes,
  raw byte prefixes, ownership isolation, encrypted-password requirements and
  valid newline variants. All 59 focused existing/new cases pass independently
  on VM, JavaScript and WASM. Full core VM passes 3,123 tests. The focused
  `keys88-final-vm` / `keys88-final-js` reports measure PKCS8 at 61/63 VM and
  56/56 JS, PEM at 77/85 VM and 67/73 JS. They are not whole-core reports;
  their canonical policy failures retain missing scopes. WASM is test evidence
  only, not line instrumentation. No coverage exclusions were added.
- A fail-first launcher test adds key boundary and existing cryptosign vectors
  to both canonical browser commands. `browser88` passes 2,970 JavaScript tests
  and measures core 6,623/6,973 (94.98%), with 173 unmeasured library sources
  still visible. Fifty launcher checks, 41 mutation-runner checks (one optional
  native fixture skipped), 16 coverage-checker checks, workspace analysis,
  formatting, shell syntax and public-artifact-reference validation pass.
- `core-pem-pkcs8-vm` and `core-pem-pkcs8-web` retain complete source inventories,
  the same behavioral suites, and `keys.dart` fixture hashes. The VM half of
  `keys88-mutations` completes all 100 candidates: 77 kills, 17 survivors and
  six compile errors, 81.91% raw/adjusted, both baselines zero. No crashes,
  timeouts or equivalence waivers. Browser work is still running. This is not
  a passing 95% gate or whole-core mutation score.
- Initial survivor triage, not waivers: PEM source SHA-256
  `bedf8eeb2232a5fd71ebd75faa229c5ba0d20f3470f25cce2c9b2c45c48013cf`
  retains unchecked test gaps for magic (`a5e934ebeb80937ea8a5`), key count
  (`a27071569effbb67e9cc`), KDF selection (`ecfa469f9236571a6a84`), key type
  (`08b134214c19ca9fba9a`), and CBC selection/decryption
  (`e8f7e664af2b2957d7d1`, `dba002ad3529615892c1`, `9880fcd4981ccf506019`,
  `864fa50c714d2c69e6f3`, `df6ec1b2f18bfa90fc09`). CTR direction mutant
  `e16f0ec1d91b3fb31ca6` needs separate cipher-semantics review, not a blanket
  waiver. PKCS8 SHA-256
  `b6e4af02f6b9397dfe9c65ed40cca765320cb3859093435a26b3975b6a7871b3`
  has six fixed-size PEM line-wrap survivors (`03e7cb535020ebe724ef`,
  `755837de2fcc0c9f37a8`, `a76f9526176f467f61dc`, `cbd93bcb29a9f0a1084c`,
  `aa84cab9ebb7581c989b`, `21708c630192b37e0270`) and inner-parse guard survivor
  `5f333271cf0dcfbb657d`; the latter still fails closed at the later length
  check, so existing broad throws matchers do not distinguish error provenance.
  Investigate individually after the shared VM/JS snapshot finishes.
- Local Qwen/GLM reviews were checked against source and tests. Rebinding is
  intentional, idempotent release is directly asserted, and exact diagnostics
  must not be weakened on speculative advice. PKCS8 outer OCTET STRING remains
  required; do not broaden that boundary. A truncated test-ideas response is
  not accepted review evidence. Gemma's native-survivor grouping is advisory
  only, not an equivalence or completed-score claim.
- Published `417b2ca1` push CI `35233785010` and PR CI `35233789407` both pass.
  Both package dry runs, image dry run and profile benchmarks pass. The fresh
  completed-head strict audit retains only the known unprotected feature branch
  and mutation workflow absent from default-branch discovery findings. Neither
  is bypassed. The preceding audit's pending-PR findings are superseded.
  These hosted results cover Work87, not the uncommitted Work88 changes.
  Final fast/full verification, full VM coverage, implementation commit/push,
  PR update and new-head hosted checks remain queued behind native87. Do not
  edit an executing Bash launcher. No merge, publication or version change.

Work88 follow-up after the initial key campaign completed:

- Both VM and JS finish the original 100-candidate snapshot with 77 kills,
  17 survivors and six compile errors, 81.91% raw/adjusted, both baselines zero.
  No errors/timeouts or waivers. Preserve that report as the earlier snapshot.
- Add eight cases using the existing public Ed25519 fixture independently
  re-encrypted by OpenSSH with AES-256-CBC and the literal `test-only` password.
  Assert the known seed, then reject altered binary magic/key count/key type
  and unsupported cipher/KDF labels without accepting the still-decryptable
  ciphertext. Preserve truncated/unsupported inner DER error provenance outside
  the legacy raw lengths. An initial test expectation incorrectly called all
  malformed lengths unsupported tags; the all-0xff DER length prefix instead
  throws RangeError. Correct the fixture oracle, not production behavior, and
  add a distinct unsupported-tag case with a valid zero length byte.
- All 67 focused cases pass on VM and JS. The new `keys88c-vm` / `keys88c-js`
  reports measure PEM 85/85 VM and 72/73 JS, PKCS8 61/63 VM and 56/56 JS. Add
  98% floors for PEM on both runtimes and PKCS8 on JS. The full rerun at
  `keys88c-mutations` is active, with no copied outcomes or equivalence waivers.
  The earlier 59-case WASM/browser-wide evidence is historical until rerun.
- Native87 completes all 613 candidates: 214 kills, 259 survivors, 107 compile
  errors, 14 errors and 19 timeouts, 42.29% raw/adjusted. Original/restored
  baselines are both zero, the native artifact is unchanged, and all eight
  recorded input hashes match. Crashes/timeouts remain non-kills. Native
  ownership is released; fresh `bin/test-fast` passes. Full VM88 collection is
  now the sole native owner; `bin/verify` follows serially.
- `keys88c-mutations` finishes both runtimes at 87 kills, seven survivors and
  six compile errors (92.55% raw/adjusted), both baselines zero, no errors or
  timeouts. The eight follow-up cases kill all ten actionable old survivors.
  Add seven individual source-hash-pinned equivalence records per runtime.
  The fixed 32-byte seed writer produces 46 ASN.1 content bytes plus its two-byte
  outer SEQUENCE header: 48 DER bytes, exactly 64 base64 characters, one loop
  iteration. Six line-wrap mutants therefore select identical bounds or change
  an unreachable branch. Independently decoding the existing fixture confirms
  48 bytes; GLM's contrary 46-byte arithmetic omitted the outer header and is
  rejected. PointyCastle 4.0.0 SIC initialization ignores the CTR direction flag
  and always initializes AES for encryption; the CBC direction is not waived.
  Fresh `keys88d-mutations` validates the equivalence configuration; older raw
  and adjusted reports remain unchanged.
- Canonical `browser88c` passes 2,978 JavaScript tests and measures core
  6,628/6,973 (95.05%); 173 unmeasured sources remain visible. This is measured
  JS evidence, not WASM line coverage.
- A fail-first manifest test catches omission of the existing native library
  loader tests from the full-runtime mutation target. Include that suite and
  require every direct runtime-importing regression while preserving isolated
  test processes and native-library requirements. All 42 mutation tooling tests
  pass, with one optional native fixture skipped. This expands the next native
  campaign's oracles; it does not revise the completed native87 score.
- Add both key-file mutation targets to CI with Chrome setup and the unchanged
  95% gate. The browser target shares the existing 90-minute long-browser job
  budget because its local campaign already approaches 20 minutes; individual
  mutation deadlines/classification remain unchanged. Extend deployment-audit
  required jobs and fake hosted fixtures. A
  fail-first launcher check protects target selection/artifacts; 51 launcher
  tests pass. Local companion reviews are advisory: target manifests and browser
  launchers already include the new tests, artifact names are matrix-specific,
  and speculative findings about unseen symlink code are not adopted.
- Full VM88 collection passes: core 6,823/7,243 (94.20%), MCP 3,746/3,912
  (95.76%), including CLI 2,154/2,297 (93.77%). Auth-server 100%, client
  86.80%, router 84.67% and bench 84.69% are unchanged. All 59 unmeasured
  library files remain visible. Separate packaging remains client 97.26% and
  router 97.14%, with 12 unmeasured files. This is not whole-goal completion.
  All 26 deployment-audit regression tests pass. Serial final `bin/verify` is
  running after coverage has exited, with no overlapping native runtime users.
- Fresh `keys88d-mutations` completes both full 100-candidate inventories with
  exit zero: 87 kills, seven individually justified equivalents, six compile
  errors, 92.55% raw / 100% adjusted. Both original/restored baselines pass,
  no errors/timeouts occur, and all source/test/support hashes match. This is
  the new equivalence-configured snapshot, not a rewritten older report or a
  whole-core mutation score.
- Final serial `bin/verify` passes, including Rust, installed-package MCP/router
  smoke checks, all 3,131 core VM tests, 2,970 core WASM tests and two browser
  WebSocket cases. WASM remains uninstrumented for line coverage. Native runtime
  ownership is released. All key-campaign input hashes match the final tests;
  the MCP campaign continues with matching source/test hashes and must not be
  duplicated. The implementation bundle is ready for coverage-branch commit/push
  and new-head hosted evidence; no merge, publication or version changes.
  Full VM collection and `bin/verify` follow serially before commit/push.

### Work87 Native Client Boundaries And Auth Gate Repair

- Pushed work86 as `a7562b23`, updated PR #93, and dispatched exact-head image
  and profile dry runs. Package checks `35228604211`/`35228608689`, image
  `35228708346` and profile benchmarks `35228710567` pass. Push CI
  `35228603988` exposes an auth-server mutation gate failure; the PR CI and
  remaining jobs are still running. This red gate is not waived.
- Native UTF-8 key tests reproduce 16 failures before changing production:
  multibyte IDs are rejected or truncated, same-prefix IDs alias a different
  key, and encrypted file sends fail key lookup. Correct four byte-length
  arguments in the native client runtime. The wire format, ciphers and public
  signatures are unchanged. A pure Dart provider is the independent crypto
  oracle rather than relying on a native self-roundtrip that could hide aliasing.
- The 39-case real RawSocket suite covers exact WAMP framing for JSON,
  MessagePack and CBOR, binary/base64 length boundaries, offset slices, native
  owned segments, rejected file/range/key/cipher inputs, both file-encryption
  ciphers, and received direct/wrapped E2EE payloads. Cached plaintext has
  independent ownership from its consumed message; altered cache parameters
  and reads after external ownership release fail closed. Tests assert exact
  content and recovery, not only successful calls.
- Initial fixture expectations incorrectly used wire nibble 15 rather than
  negotiated bit exponent 24, and omitted the CBOR envelope from encrypted
  file length. These fixture errors are corrected, not production bugs. Final
  fail-first log `native-red-final` retains only the 16 genuine key failures.
  Focused reports `native87-regression` and `native87b-regression` do not claim
  whole-client coverage. A full-source `client-native-runtime-vm` mutation
  target retains native artifact provenance and file-isolated test execution.
- A fail-first launcher check found the new suite absent from all three
  verification/coverage commands; it is now included. All 49 launcher tests
  pass. Fast87's first run was invalidated by editing its active Bash script;
  retain the exit-127 log, do not classify it as a product regression or a pass.
  The clean fast rerun, full VM87 coverage and serial `bin/verify` pass.
  The native runtime inventory has 613 candidates, not a sampled
  subset; no completed native-runtime mutation score is claimed yet.
- Auth-server hosted inventory remains all 294 candidates: 180 kills, seven
  survivors, 105 compile errors and two timeouts (95.24%, but not clean). The
  two timeouts are `9e33a2db89a2a9823589` (duplicate AUTHENTICATE admission) and
  `532a04779244e577ebf8` (terminal cancellation notification). Strengthen three
  existing tests to assert callback/response state before releasing their
  pending provider, with finally cleanup. All 84 auth tests pass. Auth87 reruns
  the entire unchanged production inventory and completes at 96.30%
  raw/adjusted: 182 kills, seven survivors and 105 compile errors, no errors,
  timeouts or waivers, both baselines zero. All ten source/test/support hashes
  match. The two prior deadlines now fail explicit callback-count and response
  presence assertions while the provider remains pending.
- Reinspect all seven Auth87 survivors through symbol references; none is
  waived or counted as a kill. At `pending_transaction.dart` SHA-256
  `8d587073290ecd510597b14242277df9bd26bf870e902338db4c8b8eb60827c6`:
  `0cc1ead8b574c8cf203d` changes the initial busy value, overwritten by `_run`
  before provider work; `f0f7947b4129955b0d95` removes the releasing guard and
  `b427e0e5e565adf26797` removes its assignment, while the two release callers
  remain separated by busy/finished state; `06d5f692caa982dc1a65` forces the
  abort branch, but a null terminal failure throws inside the existing cleanup
  catch before invoking a non-null authenticator; `61dd92199791b8c1fad0`
  removes the identity guard, while `_onHello` rejects occupied IDs and release
  is the sole map remover. Existing reentrant cleanup/ID-reuse tests pass under
  these mutants. No distinguishing public behavior is established, not proof
  that these defensive guards should be removed. At `selection.dart` SHA-256
  `555bcc0d43cd62d282117cd205f11b471697814272612f878379b2a068a187dc`,
  `33646fef253d12eefb8d` and `b4d522ace2dd2d9e1360` add empty lists to the
  candidate ordering; the nested loop makes no selection from either empty
  list. Keep all seven individual outcomes and the unchanged raw denominator.
- Local Qwen/GLM advice was checked against real implementations. Reject the
  proposed JSON string oracle: the serializer encodes Uint8List as WAMP binary.
  Reject the alleged independent FFI UTF-8 encoder: ffi's `toNativeUtf8` calls
  the same `utf8.encode`. Native error constants are negative and decrypted
  buffer ownership is deliberately separate from the consumed message. Do not
  weaken ownership tests or change protocol behavior on those speculative claims.
- Full `vm-current87/summary.json` measures client 8,120/9,355 (86.80%),
  native runtime 608/755 (80.53%), and router 16,330/19,287 (84.67%). Core
  remains 93.90%, MCP 95.40%, auth-server 100%, bench 84.69%. The 59 unmeasured
  library sources remain visible. Packaging retains separate denominators:
  client 391/402 (97.26%), router 374/385 (97.14%), 12 unmeasured sources.
  These VM measurements are not browser/WASM/native Rust coverage claims.
- Final verification includes Rust, installed-package MCP smoke checks,
  2,903 core WASM tests and two browser WebSocket tests. Logs use
  `/tmp/connectanum-coverage87-*`. Work87 is pushed as `417b2ca1` and PR #93
  updated. Native87-mutations starts all 613 candidates with a clean baseline
  and the unchanged native artifact hash; it is the sole native-runtime owner.
  No completed native mutation score is claimed. Hosted CI
  `35233785010`/`35233789407`, packages `35233785025`/`35233789398`, image
  `35233804665` and profile `35233807361` are exact-head runs. Both package
  checks pass; remaining hosted evidence is pending. Strict audit fails closed
  on pending jobs and the known feature-branch protection/workflow discovery
  findings. Leave this post-push bookkeeping uncommitted for the next code
  increment rather than creating a docs-only commit. Whole-goal
  targets remain unmet; no version, publication or merge action.

### Work86 Security Oracles And Evidence Integrity

- Revalidated existing processes before starting tests. Full VM85 completed
  successfully at the pushed `9e9579bf` snapshot. Package dry runs
  `35222915512`/`35222919508`, router-image dry run `35222988471` and canonical
  WAMP benchmarks `35223059950` pass. CI `35222915528`/`35222919475` subsequently
  completed successfully. No release/merge was performed.
- A pending GitHub run has an empty conclusion. Bash whitespace IFS collapses
  that column, shifting SHA/event fields. Six real reader snippets and pending
  CI end-to-end cases reproduce 24 failures. A non-whitespace separator now
  preserves empty columns; all 26 audit tests pass. Real strict audit correctly
  recognizes the head and manual dry-run event, but still fails closed for
  pending CI. Feature-branch protection and default-branch workflow visibility
  findings remain visible; neither is bypassed.
- Five runtime regressions exercise protected RPC/publish with the optional
  transport bearer check disabled, disallowed profile and realm methods before
  challenge creation, and changed profile policy after access/refresh issuance
  and cached-session use. Assert no unauthorized invocation/publication, then
  prove valid grants work. Rejected methods do not consume challenge capacity;
  rejected refreshes do not rotate grants. Mutable caller-owned profile method
  lists model the public configuration object's behavior, not a new reload API.
- Full runtime coverage passes 214 tests. The partial report at
  `binding86-regression/summary.json` measures 28 lines previously uncovered in
  VM85. It is not whole-router coverage; its policy failure for unmeasured
  unrelated sources is retained rather than narrowing the inventory.
- Initial replay `binding86-security-replay` exposed a polling deadline counted
  as an assertion kill. It is historical, not accepted final evidence. The
  stronger RPC oracle observes explicit unauthorized dispatch/session errors
  rather than merely waiting for a response. Final diagnostic replay
  `binding86b-security-replay/report.json` kills all six previously listed
  security mutants with explicit assertion failures, both baselines zero and
  unchanged native artifact. All production/test hashes match the current
  files. The full 2,379-candidate inventory is retained; six selected outcomes
  are not a whole-component score or equivalence waiver.
- Seven fail-first reporter cases prove helper deadlines and uncaught
  `Future.timeout` were classified as kills. Classify these as timeouts before
  considering assertion failures; matcher failures merely containing timeout
  text remain kills. Another fail-first test proves VM/browser mutant logs
  overwrite one another. Each target now has independent outcome logs, recorded
  paths and a runner hash. All 39 tooling tests pass (one optional native skip).
  Stored-log check `historical-timeout-reclassification86.json` removes 165
  false kills from incomplete binding66 and 10 from workload84. Binding66's
  partial counts are now 438 kills / 487 survivors / 394 compile errors /
  176 timeouts, still incomplete. Workload84 corrects to 47.93% raw/adjusted
  with 19 timeouts. Serializer82 and HTTP84 stored kills do not change. These
  corrections do not replace current-source campaigns or modify original files.
  Invocation85's per-runtime logs collided; its VM outcomes cannot be independently
  reclassified from those overwritten files. Fresh `invocation86-mutations` is
  complete in both runtimes with distinct recorded logs and the fixed runner:
  100 assertion kills, six survivors and 22 compile errors each, 94.34%
  raw/adjusted, no errors/timeouts/waivers, both baselines zero. All eight
  source/test/support hashes match. Exit one correctly retains the unmet 95%.
- Local companion advice was independently checked. GLM's proposed requirement
  that a timeout have test result `error` is rejected: polling helpers use
  `fail()` and produce `failure`, which must still not inflate mutation scores.
  Its concern that matcher text starts with TimeoutException is contradicted
  by real Dart reporter fixtures. Audit tests execute the actual six reader
  lines, including four-field events, not a reimplementation of their parser.
- Fresh `bin/test-fast` and full `bin/verify` pass with native use serialized,
  including 2,903 core WASM and two browser WebSocket tests. The completed
  prior-head strict audit finds only feature-branch protection and the mutation
  workflow not yet discoverable from master; CI/log/package/image/benchmark
  checks are clean. Commit/push and new-head hosted checks remain pending. Logs use
  `/tmp/connectanum-coverage86-*`; no goal-completion claim.

### Work85 Integration Verification And Completed Campaigns

- Revalidated process handles and the process table before starting a new native
  runtime user. No mutation process remains. Binding66 stopped at 1,495/2,379
  candidates (603 kills, 487 survivors, 394 compile errors, 11 timeouts), with
  `complete:false` and no restored-baseline result. Preserve it as interrupted
  evidence; do not attribute its partial percentage to a completed campaign.
- Serializer82 completes with clean original/restored baselines. CBOR VM has
  768 kills / 158 survivors / 239 compile errors / one timeout (82.85%);
  JavaScript has 762 / 160 / 239 / five (82.20%). MessagePack VM has 670 kills /
  162 survivors / 209 compile errors (80.53%); JavaScript has 867 / 190 / 218
  (82.02%). Raw and adjusted scores match, with no equivalence waivers. Timeouts
  remain failures, not kills. These full-source target scores remain below 95%.
- Workload84 completes all 519 candidates: 172 kills, 157 survivors, 181 compile
  errors and nine timeouts (50.89% raw/adjusted), both baselines zero. This is not
  whole-benchmark-package mutation evidence or a clean CI mutation gate.
- Fresh `bin/test-fast` exposes an integration regression in work78: the existing
  client test requires an invocation to remain open after synchronous transport
  rejection. Two focused core tests reproduce the same incompatibility for final
  results and errors. Preserve local rejection/retry semantics while reserving
  terminal closure during dispatch to reject reentry. Roll back only a rejected
  terminal attempt; progressive callbacks must not undo an accepted nested final
  reply, even when the outer callback subsequently throws. Preserve exception
  identity and stack. No WAMP wire change or new acknowledgement mechanism.
- Correct the uncommitted work78 test that assumed throwing after acceptance
  must permanently close the invocation. A void adapter does not expose whether
  it performed an irreversible side effect before throwing; that assumption
  contradicted established client behavior. Existing client assertions are not
  relaxed and now additionally prove one successful retry and rejection after
  completion. The focused invocation/client suites pass 344 tests. Initial test
  authoring failures (import placement and Yield's invocationRequestId field)
  are separate from the three reproduced behavioral failures.
- GLM review independently identified the invocation compatibility regression.
  Its CBOR-null concern is ruled out by the preceding `is CborMap` guard and the
  map conversion branch always returning a map. Its repeated lazy-loader concern
  is ruled out by `_ensureLoaded` clearing and checking `_loader`; the old fast
  path applied to present, not absent, keys. Qwen proposed retry and nested
  progressive cases; its suggestion to leave a successfully finalized nested
  invocation open is rejected. Final Qwen review completed; its suggested nested
  progressive/final test is already present, and Dart isolates do not share this
  mutable invocation instance. Full gates remain pending.
- Logs use `/tmp/connectanum-coverage85-*`. Existing serializer82/workload84
  report directories retain individual outcomes and hashes. Invocation78 source
  and test hashes no longer match this follow-up, so its 94.29% is historical,
  not the new implementation's mutation score. No final whole-goal claim.
- Next security-focused follow-up after the current implementation clears full
  verification and hosted checks: binding66 survivors `cd43388098f3fafab99e`
  and `850937720626a4942dd9` remove the protected ordinary HTTP call/publish
  bearer requirement; `61f23e93d08141f1bdb4`, `f05d4a1315925a5b4d23`,
  `17cd3ddb730e24c68134` and `0b65936ab4b5a0515784` bypass auth-method policy.
  Reproduce these with independent denial and no-side-effect assertions using
  the existing HTTP bridge/profile/realm fixtures before rerunning full binding
  evidence. This identifies missing mutation protection, not a confirmed bug in
  unmutated production. The colon-joined `_externalSessionCacheKey` is another
  lead, but current external/grant/anonymous-MCP callers all supply explicit
  cache keys; do not assert an exploitable collision or waive the fallback
  survivors without a public-path repro and pinned equivalence analysis.
- Fresh `bin/test-fast` and full `bin/verify` pass after the integration
  correction, with native runtime users serialized. Full verification includes
  Rust/Dart suites, package/CLI/MCP consumers, 2,903 core Chrome/WASM tests and two
  browser WebSocket tests. Logs are `connectanum-coverage85-test-fast-final.log`
  and `connectanum-coverage85-verify.log` under `/tmp`. No WASM line-coverage
  claim follows from these runtime tests. Invocation85 VM and
  JavaScript finish all 128 candidates each: 100 kills, six survivors, 22 compile
  errors, no crashes/timeouts, both original/restored baselines zero. Raw and
  adjusted scores are 94.34%; no waivers. The strict command exits one for the
  unmet 95% floor. All eight source/test/support hashes match current files;
  source SHA-256 is
  `847f7a3b7f7ba7eb8295da80d68a1291a1e51e9f8e5f7cde5afc3b739653497a`.
  Retain `invocation85-mutations/mutation-report.json` separately from work78.
- Qwen CI review flags the absent invocation/serializer mutation gates. They
  remain deliberately non-required while their measured scores are below 95%;
  adding failing gates or lowering their thresholds is not a valid fix. Existing
  selected test inventories and new passing-target gates remain enforced.

### Benchmark HTTP And WAMP Facade Regression

- Work83/84 selects benchmark paths that do not load native FFI while binding66
  owns the native runtime. The pre-change HTTP baseline passes four tests; the
  earlier fast66 workspace baseline remains the last bin/test-fast run. Fresh
  bin/test-fast and bin/verify are queued, not waived or replaced by focused tests.
- HTTP now has 439 tests across the existing suite and two regression files.
  Exact diagnostic snapshots cover optional counters, zero-valued timings,
  ordered/equal/reversed timestamps, aggregation and snapshot independence.
  Streaming tests cover pattern/chunk boundaries, copied versus borrowed bodies,
  empty chunks, drain ordering, first/second-chunk accounting, read/write/close
  failures, cancellation of the source subscription and interleaved requests.
  Synthetic/test body adapters do not access native handles. No production HTTP
  change or coverage exclusion was needed; 222/222 VM lines are covered.
- Initial full HTTP83 mutation evidence has 138 candidates: 51 assertion kills,
  two survivors, 84 compile errors and one timeout (94.44%), both baselines zero.
  A new second-chunk timing oracle catches the survivor that overwrites its
  timestamp with the last chunk. HTTP84 completes with 52 kills, one survivor,
  84 compile errors and one timeout (96.30% raw/adjusted), both baselines zero.
  The command exits nonzero because the timeout remains; do not label it a clean
  CI pass or count that timeout as an assertion kill. No equivalences are waived.
- Remaining HTTP outcomes are retained individually: `a1910c148cc4aee254d9`
  disables the private emit helper's empty-chunk guard; current callers already
  filter empty chunks. `5d76cc3f66fa8a66b730` changes the synthetic loop's `>` to
  `>=`, creating a zero-length infinite loop. An output-byte-budget assertion
  cannot observe this loop because the helper suppresses zero-length writes.
  Keep the timeout visible; do not convert a watchdog deadline to an assertion
  kill. The 98% HTTP line floor is enforced; a required mutation CI gate is not
  added while the strict mutation command is unclean.
- Work84 reproduces 15 incorrect-success cancellation cases with a real Dart
  loopback WebSocket peer, independent JSON wire frames, and all three cancel
  modes. Previously any error completed the benchmark successfully. The facade
  now recognizes only `wamp.error.canceled` and the router's existing
  `wamp.error.invocation_canceled`, propagating all other errors and stack traces.
  It leaves router/client wire behavior unchanged. The
  [WAMP cancellation specification](https://wamp-proto.org/wamp_ap_latest_ietf.html)
  uses the standard cancellation URI and allows a RESULT to win a kill-mode race.
  Such a result remains valid WAMP but does not prove a successful cancellation
  workload, so the benchmark continues rejecting it rather than counting it.
- The final 47-case wire suite additionally asserts all five call variants,
  acknowledged materialized/lazy publishing, event streams/callbacks/lazy payload
  subscriptions and revocation, registration/invocation/unregister, progressive
  input/results, disconnect failure, idempotent close, concurrent outcomes and
  ignoring a late cancelled response before a fresh call succeeds.
- Both mutation wrappers retain complete selected test inventories and hashes;
  the workload wrapper also hashes public TLS test fixtures. The HTTP target
  mutates the entire handler source; the workload target mutates the entire
  workload source and selects unit plus Dart WebSocket wire/TLS suites. Native
  integration is not claimed by this non-native target. Forty-eight launcher
  checks protect these selections; no source ranges or operators are excluded.
- Final focused verification: 558 tests pass in the two wrappers, full repository
  analysis passes, 37 runner checks pass with one optional native fixture skip,
  16 coverage-checker checks pass, and formatting/diff/public-reference checks
  pass. `bench84b-final-vm` measures HTTP 222/222 and workload 1,054/1,243 lines.
  It intentionally does not include native integration or the rest of the bench
  package; its partial package subtotal is not a replacement for whole-workspace
  bench coverage. The policy returns nonzero for missing package/source evidence.
- Local Qwen test planning/review and GLM review completed. A valid coarse-clock
  concern was addressed with inclusive monotonic bounds. Suggestions to return
  a successful RESULT from the cancellation benchmark were rejected: that would
  restore false-success accounting and change its Future<void> contract.
  The legacy URI was verified against the Error constant and router send path;
  the workload runner already applies an event-timeout bound to cancellation.
  Wire tests independently prove unrelated errors and disconnects propagate.
- Evidence under `out/regression-coverage-2026-09-15/`:
  `bench-http83-mutations`, `bench-http84-mutations`, `bench84b-final-vm`, and
  `bench-wamp84-mutations`. The workload campaign is live, with 519 candidates and
  baseline zero; partial results are not a completed score. Logs use the
  `/tmp/connectanum-coverage83-*` and `/tmp/connectanum-coverage84-*` prefixes.
  HTTP source hash is
  `10192da5a56f145772d2e469f04ade76f1eba1a04fd43375217a6f64e3146dca`;
  workload source hash is
  `b7455933e825bb47181564976f66b28de9d9a14eb3b00c86330142dc33a0e1e1`.
  Final report hashes match the current HTTP tests. No older score is attributed
  to newer workload tests. Binding66 and serializer82 owners remain live and
  untouched. Fresh full gates and implementation commit/push remain pending.

### PPT Value Contracts And Serializer Campaigns

- Work79 adds 126 CBOR public-API tests for exact binary headers, borrowed views
  including input offsets, non-minimal lengths, fragment precedence, empty/null
  fields, fallback envelopes, all small-frame truncations, trailing data and
  bounded large declared lengths. VM/WASM pass. A diagnostic replay against the
  old CBOR73 source catches 69 of 87 selected survivors, leaving 18, with clean
  and restored baselines, no errors/timeouts/waivers. This is not a full score.
- Expanded work80/82 tests include byte-for-byte preservation of non-minimal
  fragments, materialized binary plus kwargs, ignored binary-valued fields,
  uint64 declared lengths, and malformed UTF-8 keys. The final CBOR suite has
  158 cases. Two fail-first tests show PPT lookup ignores invalid UTF-8 in
  unknown top-level map keys. Validate text keys in the fallback and redact the
  resulting FormatException. Known-key single-binary decoding stays zero-copy.
  Valid unknown text and non-text extension keys retain their old behavior.
- [RFC 8949 sections 3.1 and 3.2.3](https://www.rfc-editor.org/rfc/rfc8949.html)
  classify invalid UTF-8 as invalid CBOR, including invalid individual text
  chunks. Generic decoder validation policy is application-dependent; strict
  PPT text-key rejection is our fail-closed application policy, not a claim
  that every generic CBOR decoder must perform validation. cbor 6.5.1 stores
  UTF-8 key bytes lazily and lookup does not force text decoding. Its CborString
  interface and both concrete string classes use strict toString() by default.
- Eleven fail-first cases show MessagePack PPT keyword maps cast values to
  non-nullable Object: direct lookup works but values/entries/forEach/map/copy,
  mutation and cross-codec forwarding fail for null values. Preserve the
  declared Map<String, dynamic> contract. Ten additional fail-first cases show
  CBOR and MessagePack return maps with non-string keyword keys that fail only
  on later application access. Both now check keys before returning the payload,
  with redacted FormatException and recovery tests. String keys, including empty
  and Unicode strings, remain unchanged. The shared suite has 43 cases.
- The [WAMP call payload contract](https://wamp-proto.org/wamp_latest_ietf.html)
  permits arbitrary application values in keyword arguments. These fixes retain
  null values and the existing string-keyed dictionary contract; they add no
  wire feature, coercion or new serialization format. Nested application data
  is not reinterpreted as top-level keyword arguments.
- Core82 VM passes 3,071 tests and measures 6,721/7,231 lines (92.95%); CBOR is
  1,281/1,300 (98.54%). Canonical JavaScript passes 2,910 and measures
  6,253/6,591 (94.87%); CBOR is 1,329/1,370 (97.01%). All 181 unmeasured browser
  sources remain visible. WASM passes 2,902 tests without a line-coverage claim.
  Full analysis passes. The core-only VM checker still fails missing-package
  scopes, rather than treating this as whole-workspace evidence.
- Work81 adds shared serializer mutation entrypoints without removing original
  tests. VM retains all applicable suites; the browser wrapper also registers
  the JS-only fallback suite. All original tests and helper files are hashed as
  support inputs, including the common wrapper for browser runs. The inventory
  guard compares filesystem discovery to imports, main calls and support lists;
  it fails before wiring and passes afterward. A formatter-induced multiline
  import parsing failure was corrected without changing the expected inventory.
  All 46 launcher, 37 mutation-runner, four mutation-generator, 16 coverage-checker
  and 24 deployment-audit tests pass, with one optional native fixture skipped.
  Original and wrapped VM runs both pass 2,098 tests;
  measured test-run durations are 6.428s and 4.104s respectively. The browser
  wrapper passes 2,103 tests in 10.734s; no unmatched browser speedup is claimed.
- Fresh full-source snapshot82 VM and JavaScript mutation campaigns run CBOR
  then MessagePack under serializers82-vm-mutations and serializers82-web-mutations.
  Both CBOR baselines pass and each inventory has 1,166 candidates. These runs
  are live, not final scores; no new serializer gate is asserted to pass 95%.
  CBOR hash: bb33063775f7004ecf9b325313ecd0727b6d7fbee202cd2ed67d50b8ed82d500.
  MessagePack hash: 2d18d06a5e8557b11ef77dadc87367255ce3bab1c55d526e667abad6ae87f79d.
  Binary test hash: f99bb12cba3b29316ffe0cd239c6dabf853f3b1f21aaaa2b1ff9dd3a915f2e48.
  Shared PPT test hash: 0c12510ed3d2fd120f439bbb87b60cba940822cca96dc889f94c8dc00389e66c.
- Earlier CBOR73 completes with 684 kills, 238 survivors, 239 compile errors and
  one timeout among 1,162 generated (74.1062% raw/adjusted), passing baselines and
  no waivers. Timeout 4508dcf119881179a1e7 changes the indefinite chunk break
  offset from +1 to -1; it remains a timeout, not an assertion kill. That source
  hash and the diagnostic PPT79 replay predate these fixes; preserve both as
  older evidence rather than attributing their counts to snapshot82.
- Local Qwen planning/review improved fragment-byte and boundary assertions.
  Suggestions to sample truncations or remove view-offset assertions were not
  adopted: the fixed small frame is bounded and borrowed views have observable
  offsets. GLM's deferred-key finding was reproduced and fixed. Its speculative
  claims about CborString strictness/subclasses were disproved by dependency
  source inspection and concrete tests; generic decoder APIs were not invented.
  Final narrow GLM and Qwen reviews reached their output-token limits and are not
  completed clean reviews; retain those diagnostics separately from the completed
  prior reviews and independent source/test verification.
- Binding66 still owns the native runtime. The continuing increment retains its
  pre-change fast66 baseline; fresh bin/test-fast and bin/verify must run after
  that owner finishes, before commit/push and hosted verification. No merge,
  publication, version change or equivalence waiver. Evidence is under
  out/regression-coverage-2026-09-15/core82-vm, browser-current82 and serializers82-*
  with logs /tmp/connectanum-coverage79* through /tmp/connectanum-coverage82*.

### Terminal Invocation Response Dispatch

- Historical work78 snapshot: its post-throw closure behavior is corrected by
  work85 above after full integration validation exposed the incompatible retry
  contract. The measurements below apply only to the original work78 hashes.
- Seven of nine fail-first cases show terminal dispatch is not committed before
  the transport callback runs: a callback can synchronously emit a second terminal
  response, throw after delivery and permit retry, or change options.progress to
  alter completion after emission. Nested progressive delivery and missing-adapter
  recovery are separate controls. Close terminal state before dispatch; never
  reset it after a callback. Keep actual progressive replies open.
- The [WAMP Advanced Profile](https://wamp-proto.org/wamp_ap_latest_ietf.html)
  requires calls to end with a final result or error and permits progressive
  messages only while the invocation is ongoing. Pre-dispatch closure is our local
  enforcement of that lifecycle, not a new wire feature or protocol requirement
  about callback implementation. Post-terminal adapter failure stays closed
  because delivery may already have occurred; failures before dispatch can retry.
- All 267 tests in the expanded Invocation wrapper pass. Core78 VM passes 2,870
  tests and measures 6,715/7,226 (92.93%); Invocation is 190/191 (99.48%). JS78
  passes 2,709, measuring 6,228/6,581 (94.64%) with Invocation 223/225 (99.11%).
  WASM78 passes 2,701. Both complete full-source mutation78 campaigns record
  99 assertion kills, six survivors and 22 compile errors (94.29% raw/adjusted),
  both baselines passing and no errors/timeouts/equivalence waivers.
  Source hash: `f3a143bb7b18c5ac3594850b09141f8405ac6b6139157c6c009ae77beb937c6c`.
- Preserve Invocation77 as older evidence: 75 new regressions, 256 wrapper tests,
  2,859 full-core VM / 2,698 JS / 2,690 WASM passes; 6,717/7,228 VM and
  6,231/6,584 JS lines. Invocation itself is 192/193 VM and 226/228 JS.
  Both full-source mutation77 campaigns record 101 assertion kills, seven
  survivors and 22 compile errors / 130 generated, 93.52% raw/adjusted, passing
  baselines and no errors/timeouts/equivalences. Subsequent orphan-decoder
  assertions and the terminal dispatch change are not covered by those snapshots.
- Reviewed survivors involve repeated PPT checks, redundant assignment, absent
  byte/decoder pairing and terminal error closure. No waiver has been applied.
  The local GLM judge accepted two orphan-decoder equivalences and requested
  re-entrancy evidence for the terminal branch. We added real contract tests and
  investigated the lifecycle instead of using the suggested waivers to pass 95%.
- Both runtimes now enforce a 98% Invocation file floor. Launcher checks reject
  omission of transcoding, regression and response-lifecycle suites. After four
  fail-first metadata audit job-list mismatches, all 24 audit tests pass, including
  missing-job checks. All 45 launcher and 57 measurement-tool tests pass on their
  recorded snapshots, with one optional native fixture skipped.
- Fresh `bin/verify` and commit/push remain gated on the sole live binding66 native
  owner. No merge, publication or version changes. Evidence roots are core78-vm,
  browser-current78, invocation78-mutations and invocation78-web-mutations under
  `out/regression-coverage-2026-09-15`; logs use `/tmp/connectanum-coverage78*`.

### Lazy Invocation Response Transcoding

- Fourteen of 17 initial tests reproduce data loss when non-WAMP PPT re-encodes
  lazy payloads across JSON, MessagePack, CBOR or the unencoded PPT fallback.
  Matching packed encodings already pass and retain byte identity. The fix uses
  lazy positional/keyword fields before explicit arguments when re-encoding,
  matching the existing E2EE fallback precedence without changing the wire format.
- The expanded 25-case matrix verifies partial lazy fields with explicit fallback,
  single decoding, failure before emission and recovery. Together with existing
  Invocation tests, all 45 pass. Two launcher assertions fail before adding the
  new file to both canonical browser commands; all 45 launcher tests then pass.
- Core76 VM passes 2,784 tests and measures 6,683/7,228 (92.46%). JavaScript76
  passes 2,623 and measures 6,194/6,566 (94.33%). WASM76 passes 2,615 without
  a coverage claim. Workspace analysis passes. Core-only reports retain missing
  packages and unmeasured-source inventories; no whole-workspace claim is made.
- Invocation76 inventories the complete invocation.dart source and runs one
  wrapper with hashed Invocation, transcoding, lazy-payload and registration
  suites. All 130 candidates complete: 52 assertion kills, 56 survivors and
  22 compile errors, 48.15% raw/adjusted, both baselines passing, no other outcomes
  or equivalences. Source hash:
  `127abbd818a8b2ea88ef162420493b014dcf068b130c30d722e66b852e3c31ab`.
- Further Invocation regression tests target surviving plain-lazy forwarding,
  fragment assembly, metadata, timeout and lifecycle branches. These tests
  postdate the above snapshots and need fresh mutation/coverage evidence.
- The local Qwen review completed after earlier response-limit failures; GLM
  timed out. Its suggested fallback-to-explicit-only change is rejected: public
  lazy getters already return decoded lists/maps, and cross-serializer fixtures
  independently prove that ignoring them loses data. A serializer mismatch is
  not a validation failure; it requires decoding and re-encoding.
- Evidence: `out/regression-coverage-2026-09-15/core76-vm`,
  `browser-current76`, and `invocation76-mutations`; focused logs use
  `/tmp/connectanum-coverage76*` and the new regressions `/tmp/connectanum-coverage77*`.
  The live binding66 native campaign still prevents fresh full verification,
  commit and push. No merge, publication or version change.

### Lazy Metadata And Subscription Lifecycle

- Eight fail-first metadata cases expose eager-key resurrection after removal
  and explicit value/null overwrites in ordinary-map and Details custom merges.
  Resolve pending entries before removal and use putIfAbsent consistently when
  materializing wire metadata. No authentication or WAMP wire format changes.
- The 21 custom-map and 259 Details regressions cover loader composition,
  independent instances/maps, single evaluation, nulls, clearing, explicit
  replacement after failure, all structured fields and capability isolation.
  Existing feature/handshake/custom tests bring the mutation suite to 295 cases.
  The first Details fixture had 36 generic function-variance errors; correcting
  its typed write helper is test authoring, not a production fix.
- Metadata74 VM completes with 137 assertion kills, 76 survivors and 44 compile
  errors / 257 candidates (64.32% raw/adjusted), with both baselines passing.
  The survivors identify unasserted remote capability defaults and feature keys.
  Independent absent/null/false/true per-role assertions raise metadata74b to
  213 assertion kills, 44 compile errors and no survivors/errors/timeouts/waivers
  (100% viable), both baselines passing. Do not relabel that snapshot after the
  final null-aware-map style fix. Final Metadata74c VM confirms 213 assertion
  kills / 213 viable, 44 compile errors, both baselines passing and no other
  outcomes. Its Details test hash is
  d71d58999cab8b27f0bc7b50b20c4e93e76a499994b6fbfcb4188a700ddda7f5.
  Original browser74 completes at 137/213 (64.32%), matching the older VM scope;
  final browser74b completes at 213/213 (100%), with 44 compile errors, passing
  baselines and no other outcomes. Its expanded tests and hashes match final VM74c.
- Thirty-one new subscription tests expose two override-stream callback
  replacement failures. Delivery now reads the current callback, like Registered,
  rather than retaining the old callback. The other cases cover delivery masks,
  lazy/materialized/payload routing, independent synchronous broadcast consumers,
  revocation reason and cancellation waiting. Two initial stream-object identity
  assertions were corrected to test shared delivery or the saved override;
  retain those fixture errors separately from the two reproduced product failures.
- The 37 subscription cases pass on VM, JS and WASM. Full subscription75 VM and
  JS mutation campaigns each record 15 kills and seven compile errors / 22,
  100% raw/adjusted, passing clean/restored baselines and no other outcomes.
  Source hash: 976bbebabbd12193adf8f5e86bd3fd3522bfa6a4e6b6cfba009dbbfbdb1857c9.
  Regression test hash: 9a5a8dde4b04dc9a9e7978d691051684a15efe9fd65fecf98ecafc71e500ebb8.
- Canonical JS/WASM verification and browser coverage now include metadata and
  subscription suites. Their launcher regressions fail before selection changes.
  Subscription mutation jobs and Chrome setup are wired into CI; audit fixtures
  reproduce the mismatched job set, then all 24 audit tests pass, including
  missing-job checks. All 44 launcher tests and 53 coverage/mutation-tool tests
  pass (one optional native fixture skipped). New 98% VM file floors cover all
  three models; browser floors cover only Details and Subscribed.
- Core75b VM passes 2,759 tests: 6,679/7,226 (92.43%); Details 346/346, custom
  fields 46/46 and Subscribed 51/51. The partial workspace policy retains missing
  other-package findings and 172 unmeasured library sources. Complete JS75 passes
  2,598 tests: 6,180/6,562 (94.18%), Details 379/379, Subscribed 46/46, custom
  fields 54/56. The custom-map remove method boundaries remain uncovered in JS
  despite exercised removal behavior; do not waive them or claim 98%. Separate
  focused subscription JS instrumentation is 48/48, not a replacement denominator
  for the broader 46/46 report. WASM75 passes 2,590 tests without coverage claims.
- Final style-adjusted JS75b repeats 2,598 passes and 6,180/6,562 (94.18%);
  WASM75b repeats 2,590 passes. Workspace analysis passes without issues.
  Focused final analysis and 332 combined model tests pass. GLM reviews completed;
  proposed automatic loader retry and skipped removal loads would change or break
  the map contract. Its missing onEvent attachment claim is contradicted by the
  existing attachment call and both installation-order tests. No such changes.
- Complete MessagePack71 records 668 kills, 162 survivors and 209 compile errors
  / 1,039, 80.48% raw/adjusted, both baselines passing and no errors/timeouts/waivers.
  Preserve MessagePack67's 73.34% separately. This older isolated snapshot does
  not cover later metadata or CBOR changes. Native binding66 and CBOR73 remain
  live; do not duplicate their campaigns or overlap native-runtime users.

Evidence: metadata74-mutations, metadata74b-mutations, metadata74c-mutations,
metadata74-web-mutations, metadata74b-web-mutations, subscribed75-mutations,
subscribed75-web-mutations, subscribed75-vm, subscribed75-js, core74-vm,
browser-current74, core75-vm, core75b-vm, browser-current75, browser-current75b
and msgpack71-mutations
under out/regression-coverage-2026-09-15, plus /tmp/connectanum-coverage74* and
/tmp/connectanum-coverage75* logs. Some named final campaigns are still running
or queued, not completed evidence. Fresh bin/verify, commit and push wait for
native binding66 to release the shared runtime; no merge or publication.

### Registration Lifecycle And CBOR Frame Parity

- Work72 adds 51 registration regressions covering all direct/materialized/lazy
  callback routes, sync/async errors, progressive and already-final responses,
  out-of-order request-ID isolation, fan-out, lazy bytes and stream disposal.
  Full VM72 passes 2,022 tests, JavaScript 1,840 and WASM 1,832. Core-only VM
  measures 6,508/7,229 (90.03%); Registered is 69/69 VM and 84/84 JavaScript.
  Browser core is 5,798/6,424 (90.26%), with 182 unmeasured sources visible.
- Initial registered72 VM mutations record 23 kills, one survivor and 22 compile
  errors / 46 candidates (95.83%). Browser records 20 kills, one survivor,
  three timeouts and 22 compile errors (83.33%, unclean). Mutants preventing
  stream attachment left a test awaiting a cancellation callback that could not
  occur. Work73 asserts attachment and cancellation start explicitly, releases
  held futures in teardown, and listens/cancels a never-listened controller
  before awaiting close. A 52nd regression ensures cancelling one stream listener
  immediately after dispatch does not erase its delivered invocation or stop peers.
- Final registered73 VM and JavaScript campaigns each record 24 assertion kills
  plus 22 compile errors / 46; 100% raw/adjusted viable score, both baselines zero,
  no survivors/errors/timeouts/equivalences. Source remains
  909d34cd280be80ae6c689f8c975bc2d3f15e23c7def21daf616261edd9e1515;
  test hash is f55360da20d7c5d0f6e3a8638327749988ff695c1a12857613dad27be96b0bc1.
  Canonical JS/WASM verification and JS coverage include this suite; VM/JS file
  floors are 98%. Both mutation targets are required by CI/deployment audit.
  A missing-job regression fails before wiring; final audit passes 24 tests.
- CBOR research: RFC 8949 sections [3.2](https://www.rfc-editor.org/rfc/rfc8949.html#section-3.2)
  and [3.4.6](https://www.rfc-editor.org/rfc/rfc8949.html#section-3.4.6) define
  indefinite containers and self-described CBOR (tag 55799). Ordinary definite
  and indefinite WAMP arrays already share the fast scanner; the self-described
  tag exercises the existing fallback without changing represented content.
  Independent fixtures expose 60 cases where fallback silently discarded invalid
  RESULT/INVOCATION progress or INVOCATION receive_progress values. Three bool?
  casts now match fast-path validation; null/true/false behavior remains tested.
- The first CBOR frame suite contains 408 cases: tagged/untagged, definite/
  indefinite outer and nested containers, handshake/acknowledgement metadata,
  custom values, PPT, all seven payload message types and malformed booleans.
  Fail-first result is 348 pass/60 fail; all 408 pass after the production fix.
  Full core73 VM passes 2,431 tests and measures 6,575/7,226 (90.99%); CBOR is
  1,259/1,296 (97.15%). JavaScript passes 2,249 and measures 5,899/6,430 (91.74%);
  WASM passes 2,241 without a coverage claim. A transient partial VM LCOV was
  regenerated after the process completed; only the terminal report is evidence.
- Seventeen further chunked UTF-8/binary, truncation, scalar-type, unsupported-
  message and recovery tests bring the final focused CBOR suite to 425, passing.
  Final core73b VM passes 2,448 tests with 6,592/7,226 (91.23%) core lines and
  1,276/1,296 (98.46%) CBOR lines. The new CBOR VM floor is 98%; unmeasured other
  packages make the workspace policy correctly fail on this core-only report.
  JavaScript73b passes 2,266 tests with 5,923/6,430 (92.12%) core lines; WASM73b
  passes 2,258 without a coverage claim. CBOR production hash is
  09edca3f06b6e9fc097ab588ce474df09013476901906ef3566f183b574cf0e8;
  test hash is 5c879ef8eba2075459adfcbe21944d561071b548aa0f4619eb668a8451650110.
  Local GLM reviews completed; suggestions to preserve malformed booleans were
  rejected because they contradict the established fast path. Suggested stream
  cleanup hazards were checked against final mutation outcomes, not accepted
  as findings without a repro. Preserve initial test-authoring compilation/null-
  wrapper mistakes separately from the actual 60-case production repro.
- Existing serializer challenge/welcome and feature-announcement tests were
  omitted from canonical browser selection. A fail-first launcher test captures
  the omission; both test-all compilers and browser coverage now include them.
  Final JavaScript73c passes 2,275 tests with 6,027/6,430 (93.73%) core lines;
  CBOR remains 1,307/1,363 (95.89%). Do not claim the VM's 98% threshold for JS.
  WASM73c passes 2,267 tests, without measured coverage. Workspace analysis,
  formatting/public-artifact checks, 42 launcher tests, 16 coverage checker tests
  and 37 mutation-runner tests (one optional native fixture skipped) pass.
- New whole-file core-cbor-serializer-vm/web targets include every serializer
  test plus challenge/welcome and lazy-payload regressions. The VM cbor73 campaign
  inventories 1,162 candidates, with a passing clean baseline and matching final
  CBOR source/test hashes. It has completed: 684 assertion kills, 238 survivors,
  239 compile errors and one timeout (74.11%), with the restored baseline also
  passing. This older snapshot is not evidence for the later PPT decoder fixes.
  The web target is configured but not yet run. Existing MsgPack71 and binding66
  campaigns continue on their older snapshots; do not restart or relabel them.
- Evidence: registered72-mutations, registered72-web-mutations,
  registered73-mutations, registered73-web-mutations, core72-vm,
  browser-current72, core73-vm, browser-current73, core73b-vm,
  browser-current73b, browser-current73c and cbor73-mutations under
  out/regression-coverage-2026-09-15. Fast66 is the pre-change baseline of this
  continuing increment. Fresh bin/verify and commit/push remain pending while
  binding66 owns the shared native runtime. No merge/publication/version change.

### MCP Completion Boundaries And Payload Containers

- Work71 adds 210 regression cases alongside the two existing completion tests.
  Public request/result models are asserted against independent expected fields,
  not only round trips. Cases cover prompt/resource references, optional title
  and context, string-only map keys/values, empty and Unicode partial values,
  constructor name validation, immutable input snapshots, candidate order and
  duplicates, 0/1/99/100/101/102 candidate boundaries, total bounds, nullable
  booleans, and field-specific parser diagnostics. No production behavior changes.
- Final core71b-vm passes 1,971 tests and measures 6,462/7,229 (89.39%) core-only
  lines. Completion is 104/104 VM lines. The workspace checker correctly exits
  nonzero for packages not collected in this core-only run. Final canonical
  browser-current71b passes 1,789 JavaScript tests and its policy; completion is
  123/123 lines and core is 5,722/6,358 (90.00%), with 182 unmeasured library
  sources visible. Adding completion/dependencies expands the browser denominator.
  WASM passes 1,781 tests; no WASM line-coverage measurement is claimed.
- Full-source completion71-mutations has 41 kills, three survivors and ten
  compile errors / 54 candidates, 93.18% raw/adjusted, both baselines passing.
  All three survivors concern error diagnostic normalization or string constraints.
  Additional assertions give completion71b-mutations 44 kills and ten compile
  errors / 54, 100% viable kills, both baselines passing, no errors/timeouts or
  waived equivalents. This proves this model file, not all core/MCP components.
  Completion source SHA-256 remains
  e5af50d61cbc1d756c55223af7400556f3459577cc850bac83dbefde2cb588b1.
- The first completion71-web-mutations snapshot records a Chromium renderer
  descendant alive after command exit. Preserve the infrastructure error; it is
  not an assertion kill. The next browser target uses one compilation wrapper
  importing both complete test suites, following the established lazy-payload
  mutation convention. Complete completion71b-web-mutations records 44 assertion
  kills, ten compile errors / 54, no errors/timeouts/survivors/equivalences, with
  passing clean/restored baselines. Its 100% viable score matches VM. Support-file
  hashes are retained by the runner. The final regression test hash is
  5674c6caa42227bdd4e20261e65bf455c0a3c45c20e10ae2765a4f7a0111819b;
  wrapper hash is
  8df0b0507255c7e9a05d9a2580f29ca0ff5990298168c8d9fdb43f6fb4fbb241.
- Canonical browser verification and coverage now include both completion suites.
  A fail-first launcher-selection regression covers both scripts; all 40 launcher
  tests pass after wiring. Completion has a 98% file floor on VM and JavaScript.
  Coverage checker tests pass (16); mutation runner tests pass (37, with the
  optional real-native fixture skipped). Generator tests pass (four). Workspace
  Dart analysis, changed-file formatting and public-artifact checks pass.
  CI now requires both complete completion mutation targets, with Chrome setup
  for the browser target; the deployment audit requires both matching job names.
  The initial missing-VM-job audit regression fails before wiring, then all 24
  audit tests pass with the VM job required. The final dual-job audit run is
  retained separately. GLM verification-diff advice was checked: the unchanged
  job name template matches the audit, and a coverage floor rejecting future
  uncovered code is intended, not a reason to weaken the floor.
- Preserve initial test-authoring failures separately: inferred String-only maps
  rejected malformed fixtures before production parsing, and two assertions
  wrongly rejected valid String candidates. The corrected 204-test snapshot and
  final 212-test snapshot both pass. Qwen test planning/review timed out or hit
  token limits; narrower GLM calls completed. Advisory suggestions were checked:
  total == count with hasMore true and null list entries were already tested;
  singleton/nested-list cases were added without inventing new protocol rules.
- Work70 adds 469 independent-encoder payload-container tests for CALL, PUBLISH,
  YIELD, RESULT, EVENT, INVOCATION and ERROR across all three encodings. Assertions
  preserve absent/empty fields, nested null/binary application values and direct
  binary payloads while rejecting invalid containers and non-string keyword keys.
  Negative closures encompass both decode and public getters, accepting eager or
  lazy validation. Source behavior is unchanged. VM70 passes 1,761 tests and
  stays at 6,427/7,229 core-only lines; JS70 passes 1,577 and measures 5,548/6,164
  (90.01%); WASM70 passes 1,569 without line instrumentation.
- payload70-replay inventories all 31 AST mutations in the selected eager/lazy
  payload guard ranges: 21 kills, five survivors and five compile errors, no
  errors/timeouts/equivalences, passing clean/restored baselines and matching
  restored source hash. All eager guards are killed. The five surviving lazy
  single-binary optimizations remain recorded, not waived or presented as a full
  component score. The test hash is
  2928f684a22aabf957ca0bfbcbf6e7b3c778540db635854cf34dd3410dbe3ed8;
  replay.py and complete logs/inventory are retained in the evidence directory.
- The full older MessagePack67 VM campaign is now terminal: 608 kills, 221
  survivors, 209 compile errors / 1,038 candidates, 73.34% raw/adjusted with both
  baselines passing and no errors/timeouts/equivalences. This is the work67 source
  snapshot, before subsequent auth-extra and payload/outbound changes. Never
  relabel its result as a current-snapshot score.
- A fresh full msgpack71-mutations campaign now inventories 1,039 candidates on
  the current work68 production source with work69/70 test additions. Its clean
  baseline passes; it remains running. Source/test hashes in its report bind
  this measurement to that snapshot. Do not convert partial counts into a score.
- Fast66 remains the pre-change baseline of this continuing increment. The live
  binding66 campaign owns the shared native runtime; full bin/verify and the
  implementation commit/push remain pending. No merge, publication or version
  change. Evidence: core70-vm, browser-current70, payload70-replay, core71-vm,
  browser-current71, core71b-vm, browser-current71b, completion71-mutations,
  completion71b-mutations, completion71-web-mutations,
  completion71b-web-mutations, msgpack67-mutations and msgpack71-mutations
  under out/regression-coverage-2026-09-15.

### Independent Outbound Metadata And Segments

- Work69 adds 279 cases in serializer_outbound_metadata_test.dart. Independent
  JSON/MessagePack/CBOR decoders compare serialized messages against literal WAMP
  IDs, distinct request/resource IDs and explicit expected fields, not a WAMP
  round trip. The cases cover each PPT field individually and together, escaped
  and empty strings, Result progress absent/false/true, Yield constructor
  defaults, null options, revocation request ID zero, and absent/partial/complete
  UNSUBSCRIBED details. CALL/PUBLISH fragments must retain same-encoding payload
  buffers, preserve mixed materialized/encoded fields, insert required empty
  positional placeholders, and transcode foreign encodings instead of splicing
  incompatible bytes. No production behavior was changed in this slice.
- Final core69b-vm passes 1,292 tests and measures 6,427/7,229 (88.91%), compared
  with core-only VM68's 6,360/7,229. JSON serializer is 935/968 (96.59%),
  MessagePack 1,184/1,261 (93.89%), and CBOR 1,192/1,299 (91.76%). The workspace
  checker still fails for other uncollected scopes; this is not workspace-wide
  completion. Final browser-current69b passes 1,108 tests and its policy, with
  core 5,541/6,164 (89.89%), JSON 933/1,049 (88.94%), MessagePack 1,210/1,352
  (89.50%) and CBOR 1,183/1,363 (86.79%). The 185 unmeasured library sources remain
  visible. WASM passes 1,100 tests with no line-coverage measurement. Formatting
  and focused analysis pass. Keep the earlier 216-test core69/browser69 evidence
  separate from the final 279-test snapshot, even where line totals match.
- outbound69b-replay reruns all 25 previously recorded survivors in the selected
  outbound/segmentation range. Eighteen are now assertion-killed, including all
  selected dropped-revocation/PPT-field cases, mismatched encoding and lost mixed
  fields. Seven survive: four buffer-copy flags, two empty-operation guards and
  the no-encoded-buffer guard. No equivalences were waived and no compile errors,
  crashes or timeouts occurred; both clean/restored baselines pass. This selected
  diagnostic is not a full source/component mutation score. Original and current
  mutation IDs, full current AST inventory, old/new hashes, exact UTF-16 offset
  remapping, tests, commands, replay script and logs are retained. The first
  outbound69-replay stopped before baseline execution because a line contained
  two identical operators; the corrected mapping uses the verified offset delta
  as well as line/text/replacement checks. Preserve that authoring failure.
- Source remains work68 MessagePack hash
  54f0fe7363904b4400adbddbe6aac67c1d641ac55e06d3cee8a2fcf823675594;
  final outbound test SHA-256 is
  541437933da11e6f01e07b4b69c74527100af8b9de52f9a6bd0f6deb7b38fcc6.
  Test-authoring failures included incorrect constructor names, treating JSON
  serialize output as bytes, omitting Yield's default false flag, and a misplaced
  test scope. They are not product bugs. Qwen review was independently checked:
  the suite already uses external format decoders and literal expected frames;
  its typed-default suggestion led to additional cases. A wider GLM review
  exhausted its output budget and is not counted as completed review evidence.
  A subsequent narrow GLM oracle review completed and confirmed that dropping
  the cipher field fails the independently constructed expected-frame assertion;
  the isolated replay demonstrates that assertion kill directly.
- binding66 and MessagePack67 remain live on earlier snapshots. Do not restart
  them or attribute their results to later tests. The shared native hash remains
  unchanged. Fast66 is the pre-change baseline for the continuing implementation
  increment; fresh bin/verify, commit/push and exact-head hosted verification are
  still pending until binding66 releases the native runtime. The overall target
  remains incomplete; no gates, scope exclusions, versions or releases changed.

### Authentication Extra Dictionary Guards

- Work68 follows security-relevant MessagePack67 survivors. WAMP defines
  [AUTHENTICATE](https://wamp-proto.org/wamp_latest_ietf.html#section-9.2.2)
  with an Extra dictionary, and its
  [serializer types](https://wamp-proto.org/wamp_latest_ietf.html#section-2.2)
  require string dictionary keys. Non-map Extra values were silently replaced
  with empty maps in all three serializers; MessagePack/CBOR also coerced
  non-string keys, including collisions, to strings. New fail-first tests
  reproduce 37 failures before the fix, with 32 other focused cases passing.
  All 69 pass afterward. Malformed input now throws a constant FormatException
  without source/offset or authentication data. Valid empty, nested, nullable,
  SCRAM and binary metadata remains unchanged; constructors/signature handling
  are unchanged. MessagePack type guards now have direct negative assertions.
- Full core VM68 passes 1,013 tests. Core-only coverage measures 6,360/7,229
  (87.98%); the workspace policy correctly fails for missing package scopes and
  the core floor, as it did for core-only VM67. MessagePack measures 1,150/1,261
  (91.20%). Canonical browser68 passes 829 tests and its coverage policy at
  5,464/6,162 (88.67%), with MessagePack 1,174/1,352 (86.83%) and 185 unmeasured
  library sources visible. WASM passes 821 tests without measured line coverage.
  Evidence lives under core68-vm and browser-current68. Focused analysis and
  formatting pass. Do not merge old source-position LCOV into these reports.
- auth-extra68-replay selects all 13 generated mutations on the three new
  dictionary guards and two MessagePack type guards. Ten are assertion-killed;
  three fail compilation. There are no survivors, crashes, timeouts or waivers,
  and both clean/restored baselines pass with restored source hashes matching.
  The report retains the whole-source inventory, explicit line selection,
  commands, logs and source/test hashes. This is a guard diagnostic, not a
  whole-file or component mutation score. The earlier full MessagePack67
  campaign remains active and does not include these tests or source changes.
- MessagePack source SHA-256 is
  54f0fe7363904b4400adbddbe6aac67c1d641ac55e06d3cee8a2fcf823675594;
  JSON is 8ac0588cf2cb6a0b826604631574d7d851a2faabcfc6ab3fa07185f512b5ed70;
  CBOR is 27a982318cca7f75ccf7b4458c504e5ca1036c0e5e628b0895bb2ed68484e66f.
  Qwen test ideas and GLM review were checked against the implementation and
  runtime evidence. The removed MessagePack normalization only stringified
  top-level keys, not values; valid nested binary tests pass on all runtimes.
  Qwen's first review exhausted its output budget; GLM completed the fallback.
- The binding66 native-runtime owner and MessagePack67 controllers were both
  confirmed live. Their partial reports are not final scores. The shared native
  library hash remains cda2b53349bc6718cc3fd278daf8fd251936fca7a5ed55ed51347f6b54d86363.
  Preserve their snapshots and do not start another native user or rebuild the
  artifact. Fast66 is the pre-change baseline for this continuing increment;
  fresh bin/verify, commit and push remain pending behind that owner. Hosted
  d44d3ea7 verification does not cover work67/work68. The full goal is incomplete.

### MessagePack Framing And Inventory Integrity

- Work67 is uncommitted on top of d44d3ea7. The binding66 campaign continues in
  its isolated snapshot; do not rebuild or replace its native artifact. Fast66
  provided the pre-change baseline. Fresh full verification of work67 remains
  pending until the native-runtime owner finishes; do not attribute verify66
  or d44d3ea7 hosted evidence to these later changes.
- Independent [MessagePack format vectors](https://github.com/msgpack/msgpack/blob/master/spec.md)
  cover scalar widths, legal wider encodings, binary values, collections,
  truncated extensions and trailing bytes in small/depth-checked frames. Of the
  first 179 cases, 54 fail before the fix: the bounds scanner returns null and
  falls through to the generic decoder, exposing RangeError/IndexError or
  FormatError instead of the serializer's FormatException contract. Both scanner
  loops now reject invalid values directly, with no extra work on valid frames.
- Expanded tests assert redaction, nullable metadata, distinct request/resource
  IDs, progressive options, timeout, recipient filters and both payload fields.
  All 210 focused cases, 670 broader VM serializer/lazy-payload cases, 959 full
  core VM cases, 775 canonical JavaScript coverage cases and 667 WASM cases pass.
  Preserve initial fixture getter errors and incorrect error-label assertions as
  test-authoring failures, separate from the reproduced framing bug.
- Core-only VM67 measures 6,361/7,233 (87.94%); its MessagePack serializer is
  1,152/1,264 (91.14%). It excludes cross-package test contributions, and its
  workspace-policy check correctly fails for missing scopes and the core floor.
  It is not directly comparable to full-workspace VM66. Browser67 measures
  5,458/6,164 (88.55%); serializer is 1,170/1,354 (86.41%) and codec 180/185
  (97.30%). Browser policy passes, with 185 unmeasured library sources retained.
  WASM remains passing tests without measured line coverage. Raw evidence is in
  core67-vm and browser-current67; do not merge older source-position reports.
- The first inventory reused existing codec target names, and JSON parsing
  silently shadowed the new definitions. Retain msgpack67-inventory as an
  authoring mistake, not full serializer evidence. Renamed serializer targets
  preserve the existing codec targets. Six fail-first configuration/equivalence
  cases prove that duplicate top-level/nested keys previously started execution.
  The loader now rejects duplicates before creating campaign output. Eight
  final cases also cover escaped duplicate keys; all 37 runner tests pass with
  the optional real-native fixture explicitly skipped, and four generator tests
  pass. The checked-in manifest has a separate unique-key regression.
- Corrected msgpack67b-inventory contains all 1,038 VM serializer candidates and
  all 1,272 browser serializer/codec candidates. The full VM campaign is running
  under msgpack67-mutations; the browser campaign has not started. Source/test
  hashes, not the base commit alone, identify this uncommitted snapshot. Serializer
  SHA-256 is bcbcdf9d1aa4bbe87e4b1193744216c4c98be8a89f931a3c4bed70938d3f1f0d;
  wire tests are f67ff759080dbc7e22706fa8110df306bcb9598966627a4f276ae3f1a71bcdba;
  ingress tests are 904288fae4526c03e66509a44cc31ee8d755a9a03e6a9d1227c5c9f00adba53e.
  Inventory is not a score; no candidate window, source exclusions, equivalence
  waivers or lower gates were introduced.
- Gemma/GLM/Qwen advice was independently checked. The top-level scanner loop
  cannot silently stop after fewer elements, and Python JSONDecodeError is a
  ValueError subclass. Existing missing-file errors already fail closed; they
  are not a new security regression. Additional runtime checks and final
  verification remain required before committing and pushing this increment.

### Configured File Conditional Requests

- VM65 identified router_binding.dart as the largest measured library gap:
  699 uncovered lines. New synthetic-runtime file-response regressions cover
  conditional requests, exact byte ranges, empty files, unsafe/decoded paths,
  content types, directory errors and symlink containment. Windows symlink
  creation is explicitly skipped; do not claim platform coverage from macOS.
- The initial 51 tests record 16 failures: HEAD honored Range, If-Range was
  ignored, If-None-Match did not use weak comparison, and malformed percent
  escapes left requests unanswered. Those fixes pass all 51. The expanded
  matrix then reproduces invalid HTTP-date requests hanging because the parser
  throws HttpException. Corrected imports and error handling pass all 81 cases;
  the full runtime/metrics pair passes 214. Preserve initial fixture compilation
  errors and the missing HttpException import as authoring failures, not kills.
- Protocol basis: [RFC 9110 sections 13.1.2, 13.1.5 and 14.2](https://www.rfc-editor.org/rfc/rfc9110.html#section-13.1.5)
  require weak If-None-Match comparison, strong If-Range validation and GET-only
  Range handling. Existing size/mtime ETags are weak, and file mtime alone cannot
  establish Last-Modified strongness under section 8.8.2.2. Thus If-Range selects
  the complete representation, even for a matching date. No validator format or
  WAMP behavior changes. Full-file replies remain NativeHttpResponseFile.
- Slice66c covers 429/3,636 binding lines, not the whole router; its full-scope
  checker correctly fails for missing other components. Fresh package-wide
  coverage66 and serial verify66 pass, including native and JavaScript/WASM
  suites. VM66 measures 36,799/42,501 lines (86.58%); router is 16,290/19,287
  (84.46%), and binding is 2,965/3,636 (81.55%). The explicit 98% target check
  fails; 59 unmeasured library sources remain visible. Separate packaging
  coverage remains client 391/402 and router 374/385, with 12 unmeasured sources.
  Do not merge old LCOV
  line numbers across this source change. Reports remain under router-files66,
  router-files66b and router-files66c, with the failed runs retained separately.
- router-binding-vm inventories the whole binding file (2,379 candidates), with
  the runtime/metrics suites, explicit native artifact provenance, complete test
  file cleanup and 30-second per-test deadlines. Campaign66 has started against
  d44d3ea7 after verification, with baseline exit zero. Inventory66 and partial
  outcomes are not a completed mutation score. No candidate range or denominator
  is excluded to manufacture a pass.
- Exact-head package publishing dry runs 35084904972/35084901145 and router-image
  dry run 35084941801 pass; image MCP smoke and multi-platform builds pass with
  publication disabled. PR CI 35084904963 passes all 14 jobs and push CI
  35084901062 passes. Strict audit66 confirms clean jobs/logs and relevant
  publishing/image evidence, but still fails the unprotected feature-branch and
  mutation workflow absent from master findings. All seven latest beta.5 package
  publications and native artifacts were rechecked as successful. No merge,
  version bump or publication was performed; heavy diagnostics remain red.
- Gemma and GLM reviews were checked against source and executable assertions.
  Their suggested openRead length argument and HEAD range behavior contradict
  the Dart exclusive-end API and the protocol/GET-only guard, respectively.
  Existing GET range buffering remains a separate large-file memory/performance
  risk; this change does not claim to fix it or the hosted WAMP throughput gates.

### Router Metrics Contracts And Hosted Confirmation

- 748ddf21 PR CI 35079233511 passes all 14 expected jobs; push CI 35079229883
  and publishing dry runs 35079233562/35079229726 also pass. Strict audit65
  confirms exact-head clean jobs/logs and publishing evidence but still fails
  the same two structural findings below. No merge, release or protection change
  was performed. The last native-artifact and all seven pub.dev publication
  workflows separately confirm successful beta.5 releases; these do not publish
  or validate a new release of the coverage branch.
- 0ca81adf PR CI 35068960263 and publishing dry-run 35068960262 pass. Strict
  audit63 confirms clean exact-head jobs/logs and publishing evidence; its two
  structural findings remain the unprotected feature branch and mutation workflow
  absent from master. Do not merge or weaken protection to remove them.
- Diagnostics 35068969747 reduces fragmentation findings from 24 to two: only
  TLS/CBOR lifecycle rates at 1.874/1.946 Gbit/s remain below 2 Gbit/s. All data
  floors pass. The independent JSON WebSocket 64 MiB buffered file gate remains
  red at 1.194/1.147 Gbit/s data/lifecycle. All eight scenarios complete, six pass;
  evidence is retained under deployment63. The diagnostic chain is not green.
  A five-round local AOT probe found ascii.encode(substring) slower than the
  existing validated copy loop; no speculative serializer change was applied.
- Ten new metrics-model tests assert exact JSON keys and distinct counter values,
  copy preservation/replacements, optional omission versus zero, large process
  byte counts, all HTTP telemetry fields, per-listener counts, active-throttle
  filtering/order and default inactivity. No native runtime is needed for these
  model tests; service/native integration coverage remains separate.
- Metrics65 VM collection measures 249/249 lines; retry65b Chrome JS measures
  173/174 (constructor instrumentation differs). Both and Chrome WASM pass ten
  tests. WASM test success is not measured WASM coverage. Full-scope checkers
  correctly reject these isolated reports for missing other components; no
  component inventory or denominator was narrowed to manufacture a full pass.
- Complete Metrics64 has 62 kills/four survivors (93.94%). The final default-flag
  assertion raises Metrics65 to 63 kills/three survivors (95.45% raw/adjusted).
  Both inventory all 66 candidates and have passing clean/restored baselines,
  with no compile failures, errors, timeouts or equivalence waivers. The remaining
  boolean mutations change fixed-length result lists to growable lists; retain
  those outcomes rather than overfitting a behavioral oracle to allocation details.
- The new router-metrics-vm target runs at the existing 95% floor in CI, with
  always-retained reports/logs; the VM coverage policy now enforces a 98% file
  floor without removing the model from router/package totals. Deployment
  auditing requires the job, and fixture
  tests explicitly reject its omission. Fast64 passes. Full VM coverage65 then
  verify65 pass serially against the final production/test snapshot, including
  native checks, the real LLVM fixture and JavaScript/WASM suites. Focused
  analysis and formatting pass. Hosted metrics CI also reports 63 kills/three
  survivors from all 66 candidates (95.45%), clean/restored baseline exits zero;
  source/test hashes match locally. Retain its synthetic PR merge c06dfe24
  provenance under deployment65/router-metrics-ci rather than substituting the
  feature-branch SHA in the raw artifact.
- Fresh library VM65 reports 36,772/42,496 lines (86.53%). Auth is 100%, core
  90.22%, client 85.10%, router 84.34%, MCP 95.40% and bench 81.20%. Existing
  floors pass; --require-target correctly fails the 98% objective. All 59
  unmeasured library sources remain explicit. This refresh supersedes VM28 for
  the library snapshot, not standalone applications or native/browser coverage.
- Separate VM65 packaging coverage reports client 391/402 (97.26%) and router
  374/385 (97.14%), with 12 unmeasured packaging sources. The collection exits
  zero against existing floors, not against the whole-milestone 98% objective.
- Preserve browser65's pre-output exit 137 as infrastructure/invocation failure,
  not a product regression or mutation kill. Retry65b passes. Local companion
  suggestions were checked against source and tests; the suggestion to include
  backpressure in transportAlerts contradicted the contract and was rejected.

### Lazy Event Throughput Regression

- Hosted diagnostics 35065981089 on 6a8a2bf7 now completes all eight scenarios,
  uploads evidence and publishes the status table even when gates fail. Six
  scenarios pass; WebSocket fragmentation and file transfer fail. The separate
  JSON WebSocket 64 MiB Dart-buffered transfer fails at 1.235/1.181 Gbit/s
  data/lifecycle against 2 Gbit/s. Evidence remains under deployment59; do not
  call the diagnostic chain green or relax its policy.
- fe562ea1 routed plain LazyEventPayload getters through a combined decoded
  view. Keyword-only worker/iteration checks consequently decoded each 4 MiB
  positional body. Eight fail-first assertions establish the regression across
  JSON/MessagePack/CBOR read orders and independently invalid fields. Plain
  getters now use the underlying independent lazy fields. Wrapped/custom PPT,
  runtime/fallback E2EE and already-decoded payloads retain cached shared decode;
  full materialization still validates both fields.
- Complete matched local matrices use isolated ports, one router worker and one
  native runtime thread, identical native/scenario hashes, and fresh AOT workers.
  Before: 16 gate findings. After: all 24 workload gates pass. CBOR pub/sub data
  improves from 0.577-0.618 to 2.372-4.065 Gbit/s, JSON from 1.485-1.519 to
  3.604-7.011, MessagePack from 3.075-3.327 to 4.123-10.604. Evidence and provenance
  are under deployment60/websocket-isolated and deployment61/websocket-after.
  This single local comparison is not hosted proof or a variance study; peak RSS
  remains substantial. The initial default-port run was deliberately interrupted
  and is not comparison evidence. No workload or throughput gate changed.
- Final focused VM/Chrome JS/Chrome WASM suites each pass 90 tests. Tests cover
  independent decode counts, encoded byte identity, shared packed decoding,
  deferred invalid-field errors, one-time E2EE/custom PPT unwrap, metadata/anchor
  preservation and absent/empty/populated payload conversion with copy isolation.
- Complete Event61: seven kills, twelve survivors and three compile errors,
  36.84% raw/adjusted. Complete Event63 after metadata/conversion tests: 18 kills,
  one survivor and three compile errors, 94.74% raw/adjusted. Each inventories all
  22 source mutations, has passing clean/restored baselines, and no errors,
  timeouts or equivalence waivers. The remaining decoded-flag mutation delegates
  to a helper with the same check; retain it visibly until individually reviewed.
  This library target is not whole-core mutation evidence.
- Fast61 and full verification62 pass. Eleven final tests were added during
  verification62 and pass separately on all three runtimes; full verification63
  rechecks the final source/test snapshot. Focused analysis/formatting pass. Preserve wrong-root browser
  asset timeouts and initial invalid test-constructor compilation separately from
  the corrected fail-first assertions and successful runtime tests.
- Publishing dry-run 35065965825 and app artifacts 35065961167 pass on 6a8a2bf7;
  PR CI 35065965580 is pending. Re-run diagnostics and the strict deployment audit
  after pushing the lazy-getter fix. No master merge, publication or version bump.

### Deployment Diagnostics And Message Persistence

- A5e6515b exact-head PR CI 35062393342, publishing dry-run 35062393273 and
  application artifacts 35062390211 pass. Strict audit56 confirms clean CI jobs
  and logs but retains the unprotected feature branch and checked-in mutation
  workflow absent from master findings. Master itself is protected and its latest
  CI/publishing/profile-benchmark runs pass. No merge/publication is authorized.
- Fresh diagnostic run 35063947294 reproduces a current performance blocker:
  24 checks fail across twelve 4 MiB native WebSocket pub/sub variants. Data-window
  rates span 0.34-1.63 Gbit/s, below the unchanged 2 Gbit/s floor. Retain both this
  artifact and historical failed run 32707969763 under
  out/regression-coverage-2026-09-15/deployment57. Different runner hosts and Dart
  3.13.1/3.13.4 plus Rust 1.98.0/1.98.1 versions make causality unresolved.
- The failing fragmentation gate stopped four later diagnostic scenarios from
  executing. The launcher's new fail-first harness proves premature termination
  after workload/gate failures. It now completes remaining scenarios, records
  per-scenario workload/gate exit codes, skips a failed workload's gate and keeps
  a nonzero aggregate result. CPU information is optional evidence, never a gate;
  GitHub always publishes the status table and uploads artifacts. Seven isolated
  failure/success cases and all 39 launcher tests pass. No throughput policy or
  required gate is relaxed. Re-run the hosted diagnostics after pushing this fix
  to expose the remaining transfer scenarios; performance is still unresolved.
- Historical CI 35041876161 failed before mutation execution because Ubuntu
  Chrome had no usable sandbox; dd8cb16d's canonical launcher fix and later green
  CI cover that issue. CI 35037800535 instead failed fetching the hosted beta.5
  router release asset with a connection reset. Keep the published-consumer
  path intact; do not conceal this download-resilience gap with local overrides.
- Server58's final snapshot passes 205 tests at 3,298/3,531 VM lines (93.40%).
  Server RPC code is 773/868 (89.06%); mailbox storage is 248/252 (98.41%). Six
  loopback-router tests cover authenticated sending, private cursor notifications,
  receipt/device/account boundaries, one-time consume/retry, malformed calls and
  durable attachment/storage failures. A later eligible notification provides a
  causal barrier for the unauthorized-notification assertion, rather than sleep.
- Two direct and one real RPC regression fail before the mailbox fix: directories
  and dangling links are not missing stores despite File.exists() returning false.
  The new no-follow type check rejects them, preserves genuine missing-file
  compatibility and retains messages/cursors through failure recovery. Public
  RPC errors redact paths. The link regression explicitly skips Windows.
- Message57 completes: 236 candidates, 140 kills, 68 survivors, 28 compile errors,
  no errors/timeouts/equivalences, 67.31% raw/adjusted and passing clean/restored
  baselines. Sources are mailbox_store.dart and message_service.dart; only their
  unit suites are mutation oracles. Do not attribute RPC coverage to that run.
  Push56 completes with 229 kills, 24 survivors, 44 compile errors, no errors/
  timeouts/equivalences, 90.51% raw/adjusted across 297 candidates and both
  baselines passing. Both targets remain below 95%; inventory scope is explicit.
- Fast56 and full verification58 pass, including the real LLVM fixture and core
  JS/WASM suites. Server58 coverage, focused analysis and formatting pass. Preserve
  the initial wrong-library-path test invocation as infrastructure failure, not
  product evidence. Verification59 follows the launcher/workflow changes.

### Application Push Lifecycle Follow-Up

- Server56 passes 196 tests at 3,225/3,528 VM lines (91.41%), compared with
  server44's 89.70%. FCM gateway is 96/96, push service 90/90, and subscription
  storage 182/184 (98.91%). The server-wide 98% gate remains unmet; 81 unmeasured
  application files, including executable coverage gaps, remain explicit.
- Three fail-first initialization tests reproduce leaked caller-owned HTTP
  clients on successful shutdown and failed gateway construction. The
  googleapis_auth nonClosingClient ownership contract requires closing the
  underlying client separately. Late authentication wrappers are also closed
  after initialization timeout. Fixtures use an offline-only BaseClient,
  synthetic RSA credentials and temporary files, with no external account access.
- Stalled and slow-drip response-body tests both time out before the fix.
  Delivery now shares one elapsed deadline across headers and body, and cancels
  the StreamIterator on expiry, oversize response, failure and completion.
  Additional regressions cover exact credential/response limits, malformed
  persisted fields, account/device-bound unregister and revocation, dispatcher
  lifecycle, transient store failures and status/name response validation.
- Fast54 and full verification54 pass. The final body fix follows verification54;
  full verification55 then passes serially after server55 collection, including
  native HTTP/3, the real LLVM fixture and JavaScript/WASM browser suites. Later
  server56 tests, analysis and formatting pass. Preserve the earlier test compilation failure, bad runner
  module invocation and premature LCOV check as tooling/test-development failures.
  Correct direct runner invocation passes all 35 tests (one platform skip).
- New app-server-push-vm inventory covers all three push production files and
  four test files. Complete push54 records 176 kills, 61 survivors, 44 compile
  errors and seven timeouts across 288 candidates (72.13% raw/adjusted), with
  passing clean/restored baselines and no equivalences. Its original snapshot
  precedes the later body deadline and endpoint/status/lifecycle regressions.
  Complete push55 uses the newer body/lifecycle snapshot: 200 kills, 53 survivors,
  44 compile errors and zero errors/timeouts/equivalences across 297 candidates,
  79.05% raw/adjusted, both baselines passing. Preserve earlier unclean evidence.
  Its operator inventory is 116 binary, 142 condition, 25 boolean, ten negation
  and four null-fallback candidates. It predates the additional server56 tests.
  Timeouts are not kills; no exclusions or weakened thresholds are introduced.
- Server56 adds independently invalid persisted schemas/entries, duplicate keys
  versus duplicate provider tokens, account-isolated deletion, atomic failed
  token transfer, compare-and-delete results, and same-length mute-policy changes.
  Typed FCM errors cannot be confused with generic errors; malformed details do
  not hide a later valid typed error. Dispatcher tests exercise exact presentation
  ID/queue bounds, blank account inputs and older queued cursors. A child process
  with an isolated fake chmod validates permission failure without modifying the
  parent PATH. Child execution is not counted in parent LCOV, and Windows remains
  an explicitly separate gap. These later tests await fresh mutation evidence.
- Full shared51 is complete: 1,314 candidates, 986 kills, 83 survivors, 245
  compile errors, zero errors/timeouts/equivalences, 92.24% raw/adjusted, with both
  baselines passing. It improves on shared41's 83.63% but remains below 95%.
  Operators: 697 binary, 538 condition, 30 boolean, 46 negation, three null-fallback.
  It uses 135 tests and predates the 136th Base64url regression. Do not relabel its
  snapshot or use passing individual slices as whole-application evidence.
- The 3742159b full PR CI is green. Latest pushed 2f089b70 publishing dry-run
  35059122690 and application artifacts 35059120216 pass; PR CI 35059122706 is
  still running. Audit47 observed that newer incomplete head, not a regression
  in the completed 3742159b run. Latest-head audit53 remains pending.

### Latest Consumer And Browser Checkpoint

- App-shared52 passes all 136 tests on VM and Chrome JavaScript; WASM53 passes
  the same suite. VM measures 1,537/1,540 (99.81%), JavaScript 1,768/1,792
  (98.66%); WASM line coverage remains unclaimed and the 94 unmeasured application
  sources remain explicit. Tests independently invalidate MCP capabilities/types,
  distinguish unsafe routes, exercise exact attachment/message/push limits,
  preserve legacy receipts and aggregate latest receipt time in both recipient
  orders. Persisted call ciphertext distinguishes URL-safe from standard Base64.
  WASM51 failed due to an incorrect manually supplied Chrome path, not product
  behavior; retain its log. WASM53 passes with the repository browser launcher.
  Fast49 and serial full verification51 pass, including the real LLVM fixture,
  native HTTP/3, 528 core WASM tests and two WebSocket WASM tests. Shared analysis,
  formatting and git diff whitespace checks pass. Local companion suggestions
  were checked against source: the tests already exercise exact 64-chunk bounds,
  successful non-voice descriptors without duration and both padding variants;
  no exclusions or exception-message-only assertions were added.
- Complete app-shared41: 1,314 candidates, 894 kills, 175 survivors, 245 compile
  errors, zero errors/timeouts/equivalences, 83.63% raw/adjusted. Both baselines
  pass. Operator inventory: 697 binary, 538 condition, 30 boolean, 46 negation,
  three null-fallback candidates. This is the 112-test snapshot, not the latest
  oracle. Full app-shared51 uses 135 tests and is now complete as recorded above;
  it predates the final Base64url regression.
- Complete app-call48: all 214 candidates, 174 kills, nine survivors, 31 compile
  errors, zero errors/timeouts/equivalences, 95.08% raw/adjusted, with both
  baselines passing. Operators: 105 binary, 90 condition, eight boolean, eight
  negation, three null-fallback. Removing alphabet validation can admit standard
  Base64 through Dart's normalizer: a new distinguishing persisted-ciphertext
  test now rejects '+' and '/'. Complete app-call52 validates the 136-test oracle:
  175 kills, eight survivors, 31 compile errors, zero errors/timeouts/equivalences,
  both baselines passing, 95.63% raw/adjusted. Alphabet-validation mutant
  016877bb31d79bafabca produces the expected assertion failure, not a crash.
  This passing call slice is not a passing whole-application mutation score.
- Pushed 3742159b publishing dry-run 35057163119 and application artifacts
  35057159987 pass. Its PR CI 35057163344 remains in progress; the new shared
  JavaScript gate passes. Strict audit47 awaits completion of that chain.

### Prior Consumer Checkpoint

- Canonical app-shared47 passes all 115 tests on VM/Chrome JavaScript/WASM.
  VM remains 1,536/1,540 (99.74%); JavaScript is 1,760/1,788 (98.43%). No WASM
  line-coverage claim is made. Additional tests distinguish direct ICE credential
  and URL limits, exactly sixteen offers, and independently inconsistent offers.
  The collector explicitly selects vm/chrome, keeps Bash 3 option arrays nonempty,
  rejects missing Chrome/unsupported runtimes, and omits VM ignore processing for
  JavaScript. Both use the same 98% floor/source inventory. Behavioral launcher
  tests pass; the new separate CI browser gate/artifact awaits hosted execution.
- Complete app-shared35: 1,314 candidates, 798 kills, 272 survivors, 244 compile
  errors, zero errors/timeouts/equivalences, 74.58% raw/adjusted. Clean/restored
  baselines pass. Full app-shared41 runs the 112-test snapshot; later 115-test
  boundary improvements must be validated separately, not relabeled into it.
  The full 214-candidate app-call46 slice runs the newer boundary oracle but
  predates the final independent version/algorithm rejection assertions.
- Application server44 passes all 148 tests at 3,154/3,516 VM lines (89.70%),
  up 77 covered lines; server.dart rises to 706/868. Public signed call RPC and
  pub/sub tests cover lifecycle, duplicates, pagination, account/device isolation,
  rejection/error mapping and redacted filesystem failure/recovery. The 98% gate
  remains unmet and the executable unmeasured. Preserve the focused native-lock
  collision from overlapping fast42; the complete server collection passes only
  after fast42 exits successfully. Full verification45 passes serially afterward,
  including the real LLVM fixture and both core/browser compiler paths.
- f4ae80b0 PR CI 35053842965, publishing dry-run and application artifacts pass.
  Strict audit35 confirms clean/relevant jobs and logs, but still fails feature
  branch protection and mutation-diagnostics.yml absent from master. No merge,
  publication, branch-policy weakening or blanket exclusion is performed.

### Earlier Checkpoints

- Follow-up app-shared40 passes 112 tests at 1,536/1,540 VM lines (99.74%).
  Separate JavaScript collection initially measured only 1,671/1,762 (94.83%).
  Additional cross-runtime endpoint, backup, envelope, receipt, device, call,
  attachment and consent rejection tests raise app-shared40-browser to
  1,757/1,787 (98.32%), without exclusions. Both full collections pass; keep
  their denominators distinct. Canonical shared browser collection/CI enforcement
  remain pending; JavaScript results are not WASM line-coverage evidence.
- Server baseline app-server38 passes 145 tests at 3,077/3,516 VM lines (87.51%).
  server.dart accounts for 233 uncovered lines. Its executable and export facade
  remain unmeasured, as do the unrelated application components listed separately.
  An initial summary ran before the formatter completed; preserve it as
  summary-before-format-complete.json, not as valid coverage. The final summary
  follows the formatter's successful exit and remains below the 98% target.
- Full bin/test-fast35 and bin/verify35 pass, including the real LLVM fixture and
  both core browser compilers. f4ae80b0 is pushed; its publishing dry-run and
  shared VM gate pass, with the hosted artifact confirming 99.74%. Remaining CI
  and the strict audit are watched. The prior runtime image dry-run passes.
- Complete profile37 verifies both baselines and all 150 candidates: 125 kills,
  six survivors, 19 compile errors, no errors/timeouts/equivalences, 95.42% raw
  and adjusted. This verifies the constructor and typed-avatar boundary oracles,
  not the entire shared protocol. Full app-shared35 still uses the earlier
  97-test snapshot and must not be relabeled as the newer 112-test oracle.

- Pushed 8872ad3e carries the HTTP-body lost-wakeup fix and configuration/tooling
  regressions after bin/test-fast and bin/verify pass. Its package dry-run passes;
  candidate CI remains pending. Complete native30 retains 93 assertion kills,
  19 survivors, five compile errors, ten errors and two timeouts: 75.00%
  raw/adjusted, unclean evidence. Keep all 129 candidates and logs.
- Shared consumer protocol app-shared37 passes 100 tests at 1,536/1,540 executable
  VM lines (99.74%). New regressions first fail for out-of-range avatar integer
  lists silently narrowed to bytes and non-string receipt timestamps throwing
  TypeError. Strict range/type checks fix those cases without changing valid
  wire values. Independent receipt fields, image signatures/copy isolation,
  call configuration/state, message expiry and malformed backup/push data are
  exercised. This is shared-protocol VM evidence, not Flutter/server coverage.
- Application-aware LCOV parsing separates shared/server/client production
  lib/bin paths, rejects test/path-traversal inflation, and retains all unmeasured
  application sources. Sixteen report tests pass. The new canonical shared
  collector passes its 98% policy with all eleven measured sources required;
  94 other application source files remain listed. Behavioral launcher tests
  cover resolution/test/format/floor failures, output paths with spaces and
  refusal to overwrite evidence. CI retains raw, LCOV and JSON artifacts.
- Hosted core-lazy-web job 104634266890 reaches its 90-minute budget, retaining
  an incomplete 272/289 inventory: 208 kills, 15 survivors, 49 compile errors,
  no recorded errors/timeouts. Routine ~23-second browser test commands, not a
  proven per-mutant hang, dominate runtime. Preserve the downloaded artifact.
  A grouped entrypoint imports all three unchanged suites and hashes those
  dependencies. Exact named-test comparison is identical (84 tests), and both
  baselines pass: local 12.76 seconds becomes 5.60 seconds. The full lazy33
  campaign completes all 289 candidates with clean/restored baselines passing:
  223 kills, 16 survivors, 50 compile errors, zero errors/timeouts. Raw score is
  93.31%, adjusted 96.54% with eight existing source-hash-pinned equivalences.
  Source/operator inventory, thresholds and timeout policies are unchanged.
  No replacement hosted pass is claimed yet.
- Local review's proposed missing-lib/path-resolution findings are disproved
  by the actual scope tuple, Windows/Unix parser fixtures, exact test-name
  comparison and canonical 99.74% collection. Retaining failed coverage artifacts
  is intentional; do not delete them based on the companion's cleanup suggestion.
  No broad exclusions are added. Verification33 and standalone consumer33 pass,
  including Flutter/browser tests and release web compilation. Fast35 passes;
  full35 runs serially for the new mutation tooling. Hosted CI/audit remain required.
- The runner now supports standalone application Dart roots: scoped snapshots,
  ignored lockfile copying with symlink rejection, offline resolution in the
  package directory and dependency hashes/logs. All 35 runner tests pass, with
  one Linux-only skip on macOS. app-shared-vm inventories all thirteen production
  sources, including declaration-only facades. Its complete 1,314-candidate
  app-shared35 campaign passes the clean baseline and remains running.
  It does not establish a mutation score yet. Later constructor/typed-avatar
  and signal-ciphertext boundary tests address observed survivors; profile36
  confirms the constructor size-limit mutant is killed. Its complete 150-candidate
  result has 124 kills, seven survivors and 19 compile errors: 94.66% raw/adjusted,
  no errors/timeouts, both baselines passing. Profile37 checks the newer typed
  boundary oracle; neither slice replaces the full inventory. Keep the original
  campaign because it predates these newer test oracles. Flutter client and
  application server mutation execution/coverage remain separate pending work.

Evidence: app-shared31/32/33/34/36/37, app-shared35-mutations,
app-profile36-mutations, native30-rawsocket, coverage33-browser-timeout,
lazy33-combined-browser and coverage31/32/33/35/36/37 logs. The original goal stays active.

Initial pre-change `bin/test-fast` failed an existing launcher timing assertion
(15.05 seconds against a 10-second bound). The unchanged isolated test passes in
5.51 seconds and full confirmation passed. A later VM coverage run encountered
an intermittent native-ticket benchmark failure; its isolated recheck and the
next complete coverage/verification runs pass. An initial full verification
also failed the existing benchmark CLI smoke without diagnostic output; its
traced recheck and next complete verification pass. Causes remain unproven.

A final verification overlapped VM coverage collection and exhausted the native
test runtime's shared-lock admission wait; keep those full commands serialized.
A subsequent serialized verification hit a 30-second protected MCP HTTP/3
handshake timeout. The isolated test and all five HTTP/3 tests pass with the
test-enabled native library. Twenty further diagnostic group repetitions pass
(100 test executions); the intermittent handshake failure's cause remains
unproven. Do not treat rechecks as a fix or increase the timeout to hide it.
The ordinary release native library lacks these test-client helpers and skips
the HTTP/3 cases; reproductions must use `target/ffi-test/release`.

The final full `bin/verify` confirmation passes, including native integration,
297 core tests on each Chrome JavaScript/WASM compiler and browser WebSocket
checks. A final mutation-runner regression separately reproduced an empty target
configuration incorrectly passing without tests; the guard now rejects empty or
non-mapping configurations before creating evidence. All 11 runner tests pass.
Retained local evidence is under `out/regression-coverage-2026-09-15/`, including
complete mutation inventories, VM/browser LCOV and summaries, raw native data,
the earlier HTTP/3 failure, diagnostic repetitions and final verification log.
This confirms the first slice, not completion of the repository-wide target.

### Completed First Slice

- VM coverage now measures 33,767/40,031 (84.35%) after adding five omitted client
  suites and new regressions. The source inventory and accurate, unrounded
  package floors are enforced locally and configured in CI. Router results vary
  by 11 lines across complete runs because HTTP stream-close error handling and
  pending-call shutdown branches are timing-dependent. Retain the pre-change
  hosted router floor (82.18%) rather than treating the best observed run as a
  deterministic ratchet; enforce the new authorization-file floor separately.
  Deterministic stream-close failure injection remains required router work.
- Authentication-server measures 455/455 lines (100%). Transaction handling,
  authenticator selection, the WAMP RPC adapter and `auth_server.dart` each
  measure 100%. The defensive missing-challenge branch is exercised through a
  malformed third-party implementation of the public `AuthResult` interface.
  Added tests cover owner isolation, all response envelopes, service admission,
  late callbacks, malformed RPC payloads, cancellation and deadline behavior.
  Mutation-guided cases independently check duplicate admission when capacity
  remains, closed-server admission, explicit/disabled deadline overrides,
  retained masked failures, invalid auth-method entries and inconsistent plugin
  outcomes. Three initially plausible equivalent status/payload mutants were
  distinguished through malformed public plugin implementations, not waived.
- Expanding core serializer tests to Chrome reproduced a dart2js Base64 invalid
  sentinel bug. Portable bit checks fix it without changing VM wire output.
  Browser Base64 measures 144/144 (100%); the complete measured browser slice
  is 4,291/5,201 (82.50%), separately reported from the VM badge.
- Authorization mutation inventory: 102 generated, 69 killed, 28 compile errors,
  five survivors, three individually justified source-hash-pinned equivalents.
  Raw score 93.24%, adjusted 97.18%. Forced provider-decision conditions remain
  unwaived because skipping an overridable getter need not be equivalent.
  Clean and restored baselines pass. This is only the
  authorization file and the declared AST operator set, not all router behavior.
- Full authentication-server mutation inventory: 294 generated, 181 killed,
  105 compile errors, eight survivors, no timeouts/errors and passing clean and
  restored baselines. Raw score 95.77%, no equivalent exclusions. CI runs this
  whole-package inventory as a gate. Remaining survivors cover cleanup guards,
  empty method-list guards and reserved RPC options; retain them for review.
- Base64 VM inventory: 269 generated, 218 killed, three compile errors and 48
  survivors (81.95%). Chrome inventory before the final short-input test:
  216 killed, three compile errors and 50 survivors (81.20%). The final short-input
  test also passes Chrome. SDK-fallback/performance-path equivalents need proof,
  not blanket waivers. Both inventories remain below the mutation target.
- RawSocket regression additions cover all serializer/size negotiation pairs,
  malformed and truncated handshakes, file offsets and backpressure. The complete
  macOS mutation pass reports 82 caught, 26 missed, five unviable and ten timed out
  of 123 mutants. Linux-only branches remain visible; no exclusions or passing
  native mutation claim are made. LLVM transport-workspace tests pass, but the
  raw report includes inline unit-test bodies and is not a production percentage.
- Coverage-tool regression tests reject missing measured files, non-library
  coverage inflation, empty reports and rounded-up floors. Mutation-runner tests
  cover baseline failures, restoration, process-group cleanup, compiler/runtime
  error classification, empty target configuration, UTF-16 offsets and
  equivalent-mutation validation.

The next independent source slices are MCP/Streamable HTTP, client session and
native-runtime boundaries, router state/FFI/configuration, and benchmark tools.
More than 6,200 measured VM lines remain uncovered, besides unmeasured scopes.
Keep this plan active; reaching the complete target requires substantially more
regression and mutation work. No new release or hosted evidence is claimed.

### MCP And MessagePack Follow-Up

- Hosted master `f3323e48` has green CI `34962388214`, publish dry-run
  `34962388215`, and WAMP benchmarks `34962388212`. These verify the merged
  baseline, not the current uncommitted coverage changes.
- A silent UDP peer regression proves the native HTTP/3 test client previously
  outlived an eight-second observation window. Its ffi-test-only handshake now
  has a five-second deadline, before the outer Dart timeout destroys the
  listener. The regression fails before and passes after the change; all five
  native HTTP/3 integration cases pass. Diagnostics identify method, path
  without query, and port. This fixes the unbounded test-client diagnostic gap,
  not the still-unproven original intermittent handshake cause.
- MessagePack regression coverage now exercises scalar wire types, every
  truncated prefix, bounded subviews, collection header transitions, exact
  integer limits, nonminimal encodings and JavaScript fallback diagnostics.
  Core browser coverage is 4,345/5,201 (83.54%) with 381 passing tests; the
  MessagePack codec is 180/185 (97.30%). Native/WASM versus JavaScript error
  behavior is explicitly tested rather than hidden behind broad assertions.
- The first complete MessagePack Chrome inventory has 234 mutations: 173
  killed, nine compile errors and 52 survivors (76.89% viable kill rate).
  Clean and restored baselines pass; no equivalences are waived. A fresh full
  inventory with distinguishing boundary tests completed with 193 kills,
  nine compile errors and 32 survivors (85.78%), zero timeouts/errors and
  passing clean/restored baselines. Twenty additional kills are verified;
  no passing 95% claim is made.
- Real-Session MCP tests cover RPC options/results, acknowledged and
  unacknowledged publishing, retained event metadata, final-owner cleanup and
  shared subscription ownership. A queued RPC reply provides deterministic
  event-delivery synchronization without sleeps. They exposed WAMP errors
  rendered as `Instance of 'Error'`: the delegate now returns the error URI
  only, never private error payloads. Immediate/asynchronous failures, null
  URIs, timeouts and non-WAMP failures have distinguishing tests.
- All 154 MCP package tests pass. Their measured VM library slice is now
  1,586/1,615 (98.20%), with registry replacement/cursor invalidation, malformed
  public requests, handler non-dispatch, metadata and capability consistency
  assertions. The large `src/cli/router_hosted_client.dart` executable is still
  unmeasured; this percentage is not whole-component completion. The full MCP
  mutation target includes that file and has 2,274 mutations. Its initial
  inventory is running; CLI survivors already confirm this scope needs tests.
- Fresh `bin/test-fast`, MCP analysis and full `bin/verify` pass, including
  native HTTP/3, 374 WASM core tests and two WASM WebSocket tests. The separate
  browser coverage command passes 381 JavaScript core tests. Local full
  verification selects WASM; hosted Linux selects JavaScript. A new full VM
  coverage collection started only after verification completed and passed:
  33,891/40,033 (84.66%), with 6,142 uncovered measured lines and 61 unmeasured
  library files. Package counts: core 6,359/7,211; client 7,843/9,234;
  router 15,862/19,268; MCP 1,586/1,615; authentication-server 455/455;
  benchmark tools 1,786/2,250. The MCP measured floor is now enforced at 98%.
- The strict deployment audit's exact job contract now includes browser
  coverage and both mutation gates. A regression fails before the contract
  update and passes after it; all 24 deployment-audit tests pass.
- A local review identified signal-terminated mutation processes incorrectly
  counted as kills when they emitted failure JSON before crashing. A regression
  reproduces the flaw; the runner now classifies negative process exit codes
  as infrastructure errors and retains baseline/mutant/restored exit codes.
  All 12 runner regressions pass. Live inventories started before this guard;
  preserve them as diagnostic evidence rather than final gate certification.

Evidence is retained in `out/regression-coverage-2026-09-15/vm-follow-up/`,
`mcp-slice/`, `browser-msgpack-slice/`, and both MessagePack mutation directories.
Next: complete the live MCP inventory, test the CLI and surviving MCP paths,
investigate MessagePack survivors, and obtain hosted evidence for this candidate.
The near-complete repository-wide goal remains active and unmet.

### Hosted Mutation Gate Repair

- Coverage commit `d5ecb305` is pushed in draft PR #93. CI `34982430544`
  exposes a platform-dependent authentication mutation failure: 163 kills,
  105 compile errors, 18 timeouts and eight survivors (86.24%). Its clean and
  restored baselines pass. Linux discovers the lifecycle suite first, while
  macOS discovers a different first suite; fail-fast exposed callback-entry
  waits after mutations had already returned a failed authentication result.
- Callback-entry waits now race the operation and explicitly fail on premature
  completion or error. Four helper regressions cover early result/error and
  late losing-future settlement. An isolated replay of hosted timeout mutant
  `91fe47c65d6b4db125ff` now reports an assertion kill, not a timeout.
- Mutation commands expand directory targets into sorted `*_test.dart` paths
  and retain `resolvedTests`/`testCommand`. Supporting Dart helpers remain
  hashed. A reproduced-before runner regression checks stable execution order;
  another preserves timeout classification even alongside an assertion failure.
  No timeout increase, retry, scope reduction or timeout-to-kill conversion is
  involved. All 14 runner tests pass.
- Reentrant abort/close cleanup and transaction-ID reuse regressions assert
  single cleanup and capacity ownership. Custom service-admission validation
  receives options only, never HELLO/AUTHENTICATE/abort envelope fields. This
  distinguishes reserved-key filter mutant `c6b2da97818fe62e5d41`. All 84
  authentication tests pass; the complete fresh 294-mutant inventory records
  182 kills, seven survivors and 105 compile errors, with clean/restored
  baselines, zero timeouts/errors and 96.30% raw/adjusted score. No new
  equivalences were added. Remaining cleanup/selection guards stay unwaived;
  the added reentrancy tests do not distinguish those redundant-looking guards.
- MessagePack JavaScript tests now assert precise errors at minimal incomplete
  collection and 64-bit integer boundaries. All eight JS fallback tests pass;
  the complete 234-mutant browser inventory has 197 kills, 28 survivors and nine
  compile errors (87.56% raw/adjusted), with clean/restored baselines and zero
  timeouts/errors. Four new kills are verified, but the target remains unmet.
  This inventory started before deterministic test ordering; retain it as
  diagnostic evidence. The larger MCP inventory remains live and diagnostic.
- `bin/test-fast` passes after correcting an initially wrong expected abort
  URI in a new test; full `bin/verify` also passes, including native HTTP/3,
  all 84 auth tests, 374 Chrome WASM core tests and two WASM WebSocket tests.
  Repair `e2f488f7` is pushed to PR #93. New CI `34985212120` is running with
  green browser coverage, both mutation gates and package dry-run
  `34985212069`. The hosted authentication artifact confirms 182 kills, seven
  survivors, 105 compile errors, zero timeouts/errors and 96.30% raw/adjusted,
  with passing baselines. Full hosted verification and strict candidate audit
  remain pending. The HTTP/3 reliability
  issue is not claimed fixed by successful repetitions or this CI repair.

Evidence: `out/regression-coverage-2026-09-15/auth-gate-repair/` retains the
hosted failing inventory, local inventories, exact-mutant replay and runner
before/after logs. `msgpack-web-boundary-mutations/` retains the new complete
browser inventory. The full coverage goal remains active.

### Public MCP CLI Measurement

- Added 199 no-network option regressions and 26 real HTTP CLI tests. They use
  the public entrypoint, never private parser calls. Exact transcripts cover
  optional payload defaults, auth combinations, Unicode/control boundaries,
  secret non-disclosure, discovery, two-page tool/resource/template/prompt
  catalogs, exhausted/repeated cursors, malformed raw method catalogs, tool
  errors, explicit/discovered ticket grants and mismatched grant identities.
  Only the option suite owns process-wide `exitCode`, avoiding interference
  between independently scheduled test files. All 379 package tests pass.
- The previously unmeasured CLI has 2,291 executable lines. These tests cover
  463 (20.21%); whole measured MCP is 2,049/3,906 (52.46%). The existing
  1,586/1,615 library slice still measures 98.20%. Preserve its 98% floor as an
  explicit exact-source cohort instead of claiming that the old percentage
  covers the CLI. The CLI now has a 20.2% floor and required-source entry.
  All lines remain in package/overall totals; no library or CLI lines are
  excluded. Every measured MCP source must belong to exactly one component;
  omitted new files and duplicate ownership fail closed. Cohort regressions
  reproduce missing-source/invalid-policy/unassigned-source false passes
  before the checker updates; all eleven checker tests pass afterward.
- The union of the last completed full VM report and this new MCP slice is
  34,354/42,324 (81.17%), with 7,970 uncovered measured lines and 60 unmeasured
  library files. The lower percentage exposes new scope rather than lost
  coverage. The subsequent fresh, serialized full VM run passes at
  34,337/42,324 (81.13%), with 7,987 uncovered measured lines. That fresh
  single-run result supersedes the union. Client session/socket error paths
  and router native HTTP stream cleanup differ between passing collections;
  add deterministic regressions rather than treating merged hits as stable
  execution. Fresh package counts: core 6,359/7,211; client 7,835/9,234;
  router 15,853/19,268; MCP 2,049/3,906; auth 455/455; bench 1,786/2,250.
- Replayed twelve individually selected CLI survivors in an isolated current
  workspace. Eleven now fail tests; one is a compile error after the CLI is
  actually imported. Clean/restored baselines pass; no timeouts/errors or
  equivalences. Retain the full definitions, source/test hashes and logs.
  This is diagnostic survivor investigation, not a full-scope mutation score.
  Do not restart the older live 2,274-mutant inventory merely because it is slow.
  After it finished its CLI portion, started the separate complete `mcp-cli`
  target (1,179 mutants) against the new tests. Its clean baseline passes;
  the complete CLI score remains pending, with no sampled-score substitution.
- CI `34985212120` and package dry-run `34985212069` pass for prior candidate
  `e2f488f7`. Its required CI/log/publish-dry-run audit passes. The non-release
  branch remains unprotected, and the new manual diagnostic workflow is not
  yet discoverable on the default branch; no strict release readiness claim.
  These hosted results do not cover the new CLI tests.
- Fresh `bin/test-fast` and `bin/verify` pass, including native HTTP/3 and
  Chrome WASM. The final five auth tests and test-helper isolation adjustment
  also pass in the focused 379-test package run. Native HTTP/3's original
  handshake cause remains unproven; package test configuration already uses
  concurrency one, so overlapping package test files do not explain it.
- CLI checkpoint `5fa96e89` is pushed to PR #93. Final-state `bin/verify`
  started only after full VM collection finished. It and hosted CI
  `34990192211` plus package dry-run `34990192207` are running. Required
  candidate audit for this commit remains pending; no merge/publication.

Evidence is retained under `out/regression-coverage-2026-09-15/mcp-cli-entrypoints/`.
Next: finish the diagnostic MCP inventories, verify this candidate in hosted
CI, and extend CLI coverage to compatibility sessions,
metadata, pub/sub and auth lifecycle operations. Continue the remaining native,
browser, client/router and consumer scopes; neither target is complete.

### HTTP/3 Cleanup And Early Closure Regressions

- Final-state verification for `5fa96e89` reproduced the intermittent native
  handshake failure on POST `/mcp/secure` in the protected direct JSON test.
  This happened without an overlapping full native verification/coverage run.
  Do not attribute it to shared-runtime contention or call passing retries a fix.
- A new FFI regression first failed waiting for a peer close event after a
  successful response. The per-request Tokio runtime was dropped before QUIC
  could notify its server. The helper now sends H3_NO_ERROR and awaits endpoint
  draining, bounded at two seconds, before runtime destruction, on success and
  error paths. It preserves the original request error and never reports success
  when successful-request draining exceeds its bound. The existing five-second
  handshake deadline and silent-peer eight-second observation bound are unchanged.
- Cleanup exposed a production classification bug: a normal peer close during
  HTTP/3 builder setup was always recorded as ProtocolError. The early return
  now uses the typed H3_NO_ERROR predicate. Deterministic native tests close the
  QUIC peer before invoking HTTP/3 setup, then assert Graceful for H3_NO_ERROR
  and ProtocolError for H3_INTERNAL_ERROR, zero requests/timeouts, exactly one
  close event, and released registry ownership. Disabling the new predicate
  reproduces the assertion failure; the error control still passes.
- These choices follow [RFC 9114 section 8.1](https://www.rfc-editor.org/rfc/rfc9114.html#section-8.1)
  and [Quinn's endpoint drain contract](https://docs.rs/quinn/0.11.11/quinn/struct.Endpoint.html#method.wait_idle).
  This is a lifecycle/observability fix, not proof of the original intermittent
  handshake cause. Conditional ffi-test traces now correlate local/remote
  endpoint addresses, handshake timing, and pending admission counts, without
  headers or payloads in the new diagnostics.
- Both deterministic setup tests and both FFI deadline/cleanup tests pass.
  All 77 native router integration tests pass with debug traces. Fresh
  `bin/test-fast` and final `bin/verify` pass, including 671 router tests,
  isolated remote-auth integration and Chrome WASM checks. The previous
  candidate's CI `34990192211` and package dry-run both pass. Its Linux VM
  artifact measures 34,345/42,324 (81.15%), with 60 unmeasured library files;
  retain it separately from the local 34,337/42,324 measurement.
- The separate full 1,179-mutant CLI inventory has now completed with 221 kills,
  631 survivors, 327 compile errors, zero timeouts/errors, and passing clean and
  restored baselines. Raw/adjusted score is 25.94% over 852 viable mutants, with
  no equivalences. The five operator families are binary, nullFallback, boolean,
  negation and condition. Source and both test hashes match the worktree; the
  report retains its actual pre-commit provenance rather than rewriting it.
  The complete report and per-mutant logs are retained under the preceding
  MCP CLI evidence directory. This does not replace the still-running older
  full MCP diagnostic snapshot or establish a passing CLI mutation gate.
- Native fixes are pushed as `d097afaf` to draft PR #93. Package dry-run
  `34992820507` passes; current CI `34992820252` is running, so the required
  candidate CI/log/publish-dry-run audit remains pending. No merge/publication.

Evidence: `out/regression-coverage-2026-09-15/http3-cleanup/` retains the failing
verification, reproduced assertions, focused passing tests, and router traces.
The complete coverage goal remains active; no new whole-component score is
claimed from these focused regressions.

### Public CLI Integration And Signal Cleanup

- Nine new Dart integration tests run the public CLI in the coverage process
  against the real public router example in a child. They cover 2025-03-26 and
  2025-06-18 compatibility, protected SSE and JSON-response routes, authenticated
  session deletion, WAMP metadata, pub/sub and resource notifications. Modern
  ticket/WAMP-CRA/SCRAM flows verify refresh, request-scoped resource updates,
  revocation and sessionlessness; wrong-realm/unprotected auth discovery fails
  closed. The standalone MCP package tests remain native-independent.
- Initial teardown required SIGKILL after a successful SIGTERM request. An
  independent stuck example exited immediately when subsequently sent SIGINT:
  Future.any did not cancel the untriggered signal stream. The example now
  registers both listeners before readiness and explicitly cancels them on
  shutdown. Both normal SIGTERM and SIGINT exit-zero tests pass. The fixture
  registers idempotent cleanup before awaiting readiness, bounds termination,
  and serializes children because NativeTransportRuntime uses an OS-wide lock.
- The integration-only coverage run measures 1,932/2,291 CLI lines (84.33%).
  The subsequent fresh combined 234-test CLI run passes at 2,060/2,291 lines
  (89.92%), leaving 231 uncovered lines and raising its regression floor to
  89.9%. This is not a fresh whole-workspace score; full collection remains
  required to validate the candidate before push.
- `mcp-cli-native` declares all 1,179 CLI mutants, both CLI unit-test files and
  the router integration test. It records support-file and native-artifact
  hashes; missing native inputs fail instead of skipping. Native bytes must
  remain unchanged through the restored baseline. Run it with
  `CONNECTANUM_MUTATIONS_NATIVE=1 bin/test-mutations --target mcp-cli-native --output <fresh-directory>`.
  The manual diagnostic workflow includes this target. Its complete execution
  is pending; the inventory alone establishes no score. Keep it serialized
  with full native verification and coverage collection.
  The example-only SIGINT regression lives in a separate lifecycle test file:
  full verification includes it, but CLI mutation scoring does not credit
  failures in unrelated example code. The shared child fixture is hash-recorded
  as a support file. Repeat combined collection after this helper extraction.
- Mutation-runner tests reproduced suite setup/teardown failures classified as
  kills. Such failures now remain infrastructure errors. Eighteen runner tests
  pass, including support hashes, native input validation, configured test
  deadlines and changed-artifact rejection with incomplete evidence.
- The older complete MCP diagnostic run finished at 659 killed, 1,349 survived,
  262 compile errors and four timeouts (2,012 viable; 32.75% raw/adjusted; no
  equivalences). Its clean/restored baselines pass. This snapshot predates the
  latest CLI tests and runner guards. The four timeout mutants force the null
  validation guards at wamp_api.dart lines 1766, 1777, 1790 and 1813 false;
  the publish test awaited a message even after an error result. Assert success
  before a same-stream WAMP barrier and inspect the recorded publish instead.
  All six session bridge tests pass; isolated replay of those four exact
  mutants produces four assertion kills, no timeouts/errors, and passing
  clean/restored baselines. The replay records its four-mutant diagnostic scope
  explicitly; it is not a new complete MCP score.
- Prior candidate d097afaf passes all seven hosted CI jobs (34992820252),
  package dry-run 34992820507, and the required candidate audit. The new code is
  not yet covered by that hosted result. Fresh `bin/test-fast` passes and final
  `bin/verify` is running. Full VM collection and the native CLI mutation target
  must follow serially, not overlap the native runtime lock.

Evidence is retained under `out/regression-coverage-2026-09-15/mcp-cli-live/`.
Continue toward the full original coverage and mutation targets; no completion
or release readiness claim is made from this checkpoint.

### HTTP/3 Address-Family Collision

- The previous full verification failed again at the protected MCP HTTP/3 GET.
  A 50-attempt diagnostic group stopped at its first failure, attempt 16;
  the server received the client's Initial with zero pending admissions. A
  second instrumented group also stopped at attempt 16: server replies were
  successfully sent but the dual-stack client received no datagrams. Another
  IPv4 socket owned the same local port. Neither increased timeouts nor passing
  retries establish a fix for this failure.
- An independent, test-owned socket probe reproduces the macOS collision:
  an IPv4 wildcard bind and a dual-stack IPv6 bind can share a port, but IPv4
  replies reach the original IPv4 owner. Binding the client in the destination's
  address family rejects that occupied port with AddrInUse instead.
- `http3_test_client_bind_addr` now selects IPv4/IPv6 unspecified addresses from
  the peer address. The FFI test request client and all eight Rust HTTP/3 test
  clients use it. The deterministic family-selection and occupied-port tests
  both fail before and pass after the change. All four focused FFI tests pass,
  including the unchanged silent-peer deadline and endpoint-draining regressions.
  This helper matrix does not claim complete FFI IPv6 host-parser coverage.
- Temporary UDP instrumentation is removed and the optimized ffi-test artifact
  rebuilt from the fixed source. Fresh `bin/test-fast` and `bin/verify` pass.
  Full verification includes 152 ffi-test cases, 680 router tests, isolated
  remote auth, zero-copy, 374 core WASM tests and two WebSocket WASM tests.
- Fresh full VM collection, serialized after verification, passes at
  35,930/42,324 lines (84.89%), leaving 6,394 uncovered measured lines and 60
  unmeasured library files. MCP is 3,646/3,906 (93.34%); CLI coverage remains
  2,060/2,291 (89.92%) after fixture extraction and validates the 89.9% floor.
  Authentication is 455/455; core 6,359/7,211; client 7,843/9,234; router
  15,841/19,268; bench 1,786/2,250. No favorable union with older runs is used.
  The original per-component/runtime and mutation targets remain unmet.
- A new runner regression launches actual Dart reporter fixtures rather than
  relying solely on synthetic events. Healthy tests survive, assertion failures
  kill, suite setup/teardown failures and abrupt exits remain infrastructure
  errors, and test timeouts remain timeouts. A teardown failure overrides an
  earlier assertion kill. All 19 runner regressions pass; the local companion's
  speculative fixture-misattribution concern did not reproduce on this reporter.

Evidence: `out/regression-coverage-2026-09-15/http3-address-family/`, including
both stopped diagnostic groups, temporary instrumentation source, the standalone
socket repro and before/after regression logs. Never stop another application
or alter its sockets to work around this failure.

Next: push this verified checkpoint, run the complete `mcp-cli-native` target
into `out/regression-coverage-2026-09-15/mcp-cli-native/`, and inspect hosted
CI/audit evidence. Do not rebuild or replace its hash-pinned native library
while mutations run. Client `test/hook` is another concrete coverage gap:
existing installer/build-hook tests are omitted from the root test and VM
coverage commands. Measure and integrate them next, retaining hook/tool entry
points separately from the current library-only collector scope.

### Mutation Cleanup And Packaging Coverage

- The native CLI inventory at 129c2eda was stopped at 24/1,179 outcomes (16
  kills, eight infrastructure errors). Dart fail-fast skipped fixture teardown
  and orphaned a router holding the shared native runtime lock. Only that
  verified, test-owned orphan was terminated. Keep the incomplete inventory as
  diagnostics, not a score. A real subprocess regression fails before the runner
  cleanup fix: apparent success/failure leaves a live listening child. The runner
  now reaps owned process groups on ordinary exit and flags descendants as
  infrastructure errors. Native suites run per file without internal fail-fast,
  with independent reporter IDs and one unchanged whole-mutant deadline.
- Four formerly problematic mutants replay with three kills and one survivor,
  clean/restored baselines, unchanged native artifact and no timeouts/errors.
  All 23 runner regressions pass, including explicit packaging source validation
  without admitting test paths or traversal. The full native CLI rerun remains
  pending until full verification/VM coverage finish; no native rebuild may
  overlap its pinned-artifact campaign.
- Full verification exposed an unguarded JSON binary-buffer test accessing the
  global message store while neighboring tests shut it down. The observed -14
  invalid-handle failure is not accepted as fixed by the script's automatic
  retry. Add the shared test_guard, and use CONNECTANUM_CARGO_RETRY_ATTEMPTS=1
  for the next full confirmation. An intermediate verification was also
  invalidated by editing its shell script while it was executing; rerun on a
  stable tree, never report that interrupted command as passing.
- Existing test/hook was absent from test-fast/test-all/test-coverage. A script
  regression fails before and passes after integrating those suites. Coverage
  now has separate library and packaging source scopes; tests, traversal and
  nested test/lib paths cannot enter either metric. The packaging inventory
  retains absent bin/hook/tool files. Policy-scope mismatch and omitted measured
  entry points fail closed. All 14 coverage-checker tests pass.
- Eighteen new tests exercise both release installers. A real loopback HTTP
  truncation reproduces partially downloaded archives left at the final cache
  path. Stage each transfer in a unique sibling directory, close the complete
  stream, then rename. Both archive and checksum interruption now preserve the
  prior installed library, clean temporary state, close clients, and allow retry.
  Checksum rejection, corrupt tar, missing library and interrupted extraction
  also have independent expected errors and output-preservation assertions.
- All 52 hook/installer tests pass. Focused library installer coverage is
  116/122 (95.08%), versus 84/117 (71.79%) before new tests. Packaging coverage
  is separately 297/400 (74.25%): build hook 245/348 (70.40%) and install CLI
  52/52 (100%), with 14 missing packaging entry points. Fifteen CLI regressions
  distinguish help/usage output, exact exit codes, environment/argument
  precedence, output paths and cached success without network access. Floors
  are 95%, 70.4% and 98% respectively, not whole-goal completion. The collector and
  hosted artifact upload retain separate packaging LCOV and JSON summaries.
- The complete 105-mutant client-installer target includes the library installer
  and install CLI, not the duplicated build-hook implementation. Its first run
  reports 58 kills, 43 survivors and four compile errors, 57.43% raw/adjusted,
  no equivalences/timeouts/errors and passing clean/restored baselines. CLI
  survivors guided the fifteen additional tests. The complete rerun has 97
  kills, four survivors and four compile errors: 96.04% raw/adjusted, no
  equivalence exclusions, no timeouts/errors and passing clean/restored baselines.
  Operator scope remains binary, nullFallback, boolean, negation and condition;
  this is not a claim about ungenerated statement-deletion mutations. All four
  survivors are in the library, not the CLI: recursive create flags at lines
  117/128/201 and the arm64 host condition at 162. Parent creation earlier in the
  flow explains the directory flags' ordinary-path survival, but unusual
  filesystem/provider interleavings have not been proved equivalent. The host
  condition requires other-platform evidence. Keep all four unwaived. Checksum,
  HTTP-status and CLI-input guard mutants are killed in this declared inventory.
  CI and the candidate audit now require the client-installer mutation gate.
- Both router installers contain the same duplicated HTTP downloader. Mirrored
  regressions fail before their fix and all 30 router hook/installer tests pass
  after it. Library coverage is 105/111 (94.59%); packaging-only hook coverage is
  228/331 (68.88%) and router install CLI 22/52 (42.31%). Preserve these independent
  counts; router installer mutation evidence is still missing. Focused analysis
  of both packages' changed code/tests passes. The collector protects each
  measured installer/hook/CLI with a separate floor, and the final full report
  must retain the newly measured sources rather than union favorable checkpoints.
- CI 35003806341 and publish dry-run 35003806383 pass for 129c2eda. They do not
  cover this follow-up. Fresh bin/test-fast passes with Cargo retries disabled.
  Final bin/verify also passes with the same no-retry setting: 698 router tests,
  isolated remote auth, zero-copy, 374 core WASM tests and two WebSocket WASM
  tests. All 24 updated deployment-audit regressions pass separately. The fresh
  full VM/packaging collector passes after verification completed: 36,084/42,451
  VM lines (85.00%), 6,367 uncovered measured lines and 59 unmeasured library
  files. Separate packaging coverage is 547/783 (69.86%), with 12 unmeasured
  entry points; client is 297/400 and router is 250/383. Reports are retained in
  out/regression-coverage-2026-09-15/vm-current9. Branch push and candidate hosted
  audit remain required; the complete-scope coverage goal remains unmet.

### Linux Mutation Process-State Regression

- CI 35010146390 for 3f87906e fails all three mutation gates at clean baseline.
  Their retained JSON logs end with success=true followed by the runner's orphan
  marker. Linux killpg succeeds even when only unreaped zombies remain. A
  Linux-only child-subreaper test retains a confirmed Z-state descendant and
  reproduces the false error without sleeps or Dart-specific assumptions.
- The runner now records live process-group members before signaling; Z/X states
  are already terminated, while sleeping, running, blocked and stopped fixtures
  still invalidate the result. Census failures remain infrastructure errors.
  Four deterministic Linux regressions pass, including killing a real listening
  orphan and preserving failed-test versus successful-test classification for
  zombie-only groups. CI must validate the repaired runner before starting new
  native mutation evidence. No timeout or coverage threshold was relaxed.

### Build-Hook Execution And Router Installer

- Extract each hook's native operation into buildNativeAssets without changing
  its body. runBuildHook still uses the SDK build wrapper for error reporting and
  process exit; tests can now assert operational BuildError behavior directly.
- Thirty-one new tests per package check supported artifact names, unsupported
  targets, no-code-asset builds, numeric/string/bool skip settings and precedence,
  dependency inventory, optional source directories, cache timestamps including
  equal-mtime rebuilds, missing native input/workspace/output, Cargo errors and
  preservation of installed bytes. An owned shell fixture verifies the default
  POSIX Cargo invocation and environment, not a real Rust build. Windows execution
  is not established by that smoke. Existing SDK-wrapper tests still pass.
- Fifteen router install CLI tests cover 52/52 executable lines. Focused packaging
  collection passes the raised floors: client 381/402 (94.78%) and router 364/385
  (94.55%); hooks are 329/350 and 312/333, each CLI 52/52. Twelve other packaging
  sources remain unmeasured. Keep these per-package results separate from full VM
  coverage. A combined concurrent diagnostic fails due to existing process-wide
  cwd and exitCode tests; canonical per-package collection succeeds.
- Add a complete router-installer mutation target. First inventory: 93 killed,
  six survivors, four compile errors out of 103. A real-tar success test with
  spaced paths kills the unconditional extraction-error mutation. Complete rerun:
  94 killed, five survivors, four compile errors, 94.95% raw/adjusted, passing
  clean/restored baselines and no timeouts/errors. No equivalences are waived.
  Remaining IDs: f4b38e0eaca32083e0c9, d96fb05dfb182a9081db, 667cec0ca8602056d235
  (recursive directory creation), d506118233042e426142 (arm64 host condition),
  3a8c9e037148ff700121 (shell invocation). Linux x64 evidence is still pending.
  Do not round 94.95% into a passing result or require this gate without evidence.
- bin/test-fast and final bin/verify pass with Cargo retries disabled, including
  745 router tests, isolated remote authentication, zero-copy, 374 core WASM and
  two WebSocket WASM tests, before any native campaign. Focused analysis, formatting, 14 coverage
  checker tests and 26 mutation-runner tests pass (Linux-specific case tested in
  an owned container). Reports/logs are retained under packaging10 and complete
  router-installer10 / router-installer10b directories.
- For repair 0c1170ea, CI 35010985044 has passing Fast Checks, browser coverage,
  consumer app and all three mutation gates; Full Verify / VM Coverage are still
  running. Package dry-run 35010994084 passes. Final follow-up hosted evidence and
  a fresh native CLI inventory remain required. The overall goal is still unmet.

### Packaging Isolation And Linux Evidence

- Reproduce concurrent hook fixtures sharing a real package root, and concurrent
  CLI tests swapping exit codes (observed [64, 0] instead of [0, 64]). Use owned
  temporary package roots and zone-local cwd; remove deletion of real checkout
  caches. Separate command status from main's process-global exitCode. Keep real
  subprocess checks for exit codes 0/64/1 and stdout/stderr, with an on-disk
  verified archive/extraction cache and no external download dependency.
- Add failed-rename staging cleanup, default installation location, unsupported
  target and source-deletion-before-Cargo-launch regressions. The latter checks
  InfraError, its ProcessException cause/trace, no emitted assets and preservation
  of installed bytes. Mark the POSIX Cargo fixture explicitly non-Windows instead
  of silently passing there. An initial entrypoint test incorrectly assumed skip
  overrides a configured native library; reproduce with canonical native env and
  correct the test to use a no-code-assets input, without changing precedence.
- The earlier Linux x64 router inventory completes below target: 93 killed,
  six survivors, four compile errors / 103, 93.94%, passing baselines. Merely
  changing hosts swaps architecture survivors. Extract the unchanged version
  string decision into a pure helper and test x64, arm64 and aarch64 independently
  in both installers and hooks. No survivor is waived or rounded into a pass.
- Fresh complete macOS inventories: client 98 killed, three survivors, four
  compile errors / 105 (97.03%); router 95 killed, four survivors, four compile
  errors / 103 (95.96%). Fresh Linux router independently matches 95/4/4. Raw and
  adjusted scores are identical, no equivalences, timeouts or infrastructure
  errors, clean/restored baselines pass. Add router-installer to the CI matrix
  and exact deployment-audit job contract. Retain complete per-mutant/operator
  records in installers11-macos and router-installer11b-linux.
- The new nine-job audit contract fails before the audit recognizes the router
  installer job, then all 24 deployment-audit regressions pass after the change.
  All 14 coverage-checker regressions, focused static analysis and formatting pass.
- 184 focused tests pass on both macOS arm64 and Linux x64; macOS also passes
  with the canonical native-library environment. Focused packaging reports:
  macOS client 391/402 and router 374/385; Linux client 388/402 and router 371/385.
  Each CLI covers 53/53 lines. Hook floors increase to Linux-proven 95.9% / 95.7%,
  below the unchanged 98% goal. Twelve other packaging sources are unmeasured.
  Do not combine per-platform coverage to conceal platform gaps or replace the
  full VM report with these focused measurements. Reports/logs are retained in
  packaging11-macos and packaging11c-linux.
- CI 35010985044 for 0c1170ea passes Full Verify but fails its packaging floors:
  Linux executes different OS/architecture branches from the original macOS
  measurement. The new Linux reports pass stronger floors; do not lower them.
  For e8a697bc, CI 35012835384 passes Full Verify and existing mutation gates;
  VM Coverage is still running, package dry-run 35012835188 passes.
- The native CLI inventory mcp-cli-native10 remains live with its original
  hash-pinned native library. Latest full bin/test-fast/bin/verify passed before
  these edits; fresh full local verification, candidate hosted CI and deployment
  audit remain pending. Serialize them after that inventory; never rebuild the
  library or start a duplicate campaign just because observation times out.
  The complete regression/mutation goal remains unmet.

### Native Production Coverage Accounting

- Add a standalone, locked syn/proc-macro2 analyzer in tool/rust_coverage_scope,
  with its own Cargo target outside the native transport build. Parse Rust AST
  scopes rather than matching braces or test filenames. Treat test and ffi-test
  as disabled for the release scope; unknown platform/feature predicates remain
  candidates, not exclusions. Keep each exclusion's source range and reason.
- Resolve external modules through the parsed graph, including inline modules,
  explicit paths and files reachable from both test and production contexts.
  Refuse orphaned/ambiguous modules, opaque source generation, unsupported inner
  scope attributes and measured lines shared between test and production tokens.
  Parse tokio::select futures/guards/handlers as Rust expressions instead of
  excluding its entire production macro body. Production macro definitions need
  a local production invocation; test-only invocation cannot establish scope.
- Snapshot source/build-input hashes before collection, check them afterwards,
  and require the same analyzer and reconstructed scopes. Preserve raw LCOV;
  filtered output recalculates executable-line totals and does not carry stale
  function/branch percentages. Report per-crate totals, exclusion lines and every
  unmeasured candidate source separately. Current graph: 35 Rust sources,
  22 production candidates / 13 test-only, 39 hashed source/build inputs.
- Adversarial tests found and fixed three accounting errors during development:
  statement semicolons outside expression spans, blank/comment LLVM regions
  inside excluded bodies, and #[path] modules resolving children relative to the
  containing directory rather than an inferred file-stem directory. A rustc
  regression proves the path rule. Real cargo-llvm-cov on an owned fixture leaves
  only its three production lines, excluding inline/external test bodies and its
  ffi-test-only helper. This fixture does not touch the transport runtime.
- Eleven Rust tests, 13 Python tests including the real LLVM fixture, and 28 script
  contract tests pass. Clippy with warnings denied, rustfmt, shell syntax and
  Python compilation pass. The tool regression gate is in bin/test-fast and
  bin/test-all; bin/test-native-coverage runs the real LLVM fixture before its
  source snapshot, transport collection and production filtering.
- No fresh native component percentage or completed mutation score is claimed.
  The earlier raw native report lacks matching source hashes and is not reused.
  mcp-cli-native10 is still live with its unchanged hash-pinned ct_ffi artifact.
  Full local test-fast, verify and fresh native collection are queued in that
  order after it; evidence will be retained under native-scope12. New tooling
  changes stay uncommitted until verification is available. For pushed 9954fc32,
  CI 35016060507 is now fully green, including VM Coverage and all four mutation
  gates; publish dry-run 35016060485 and the relevant clean-CI/logs/package audit
  pass. These do not verify the uncommitted candidate. The complete coverage and
  mutation goal remains open.

### E2EE Payload And Benchmark Configuration

- Pure-Dart E2EE regressions reproduce out-of-range key/ciphertext integers
  silently narrowed by Uint8List conversion, key-array retention in invalid-length
  errors, and raw parser exceptions escaping authenticated malformed CBOR.
  Validate and copy each list byte once, retain only key length in diagnostics,
  and normalize invalid plaintext envelopes without retaining parser exceptions.
  Valid formats remain covered by both ciphers' roundtrips and independent
  OpenSSL-backed AES-GCM fixtures, including authenticated empty plaintext at
  exactly the nonce-plus-tag boundary. Narrowing is invalid-input acceptance,
  not evidence of a cryptographic authentication bypass.
- Add field-by-field context copy/clear tests, policy precedence/short-circuit
  checks, trust/URI/auth-identity constraints, malformed input, nonce/tag/data
  tampering, wrong-key failures, ownership and helper forwarding. Defer context
  factories to test bodies so mutations do not abort suite registration.
- Fresh focused line reports: VM 292/295 (98.98%), JavaScript 341/344 (99.13%).
  Seventy tests pass independently on VM, JavaScript and WASM; WASM runtime test
  success is not a measured WASM line-coverage claim. The complete core VM suite
  passes 665 tests. No production lines are removed from the denominator.
- The first 269-mutant VM inventory passes at 209 kills / 214 viable (97.66%),
  five survivors and 55 compile errors. Investigate the missing-identity guard:
  a public List can override contains(null), so its removal is distinguishable,
  not equivalent. Add the adversarial role-list test. The fresh full inventory
  e2ee14c-vm-mutations has 210 kills, four survivors, 55 compile errors, no
  timeouts/errors, clean/restored baselines and raw/adjusted 98.13% scores.
  Remaining survivors are the empty-context fast path, two private-list
  growability flags and the Uint8List fast path; none is waived as equivalent.
  Per-operator outcomes and input hashes are retained in the complete reports.
- The separate full e2ee14-js-mutations campaign is still live on the 69-test
  snapshot. Preserve it, retain its test/source hashes and inspect the completed
  report before claiming a browser mutation score. The added missing-role test
  independently passes on both browser compilers. Browser mutation remains a
  diagnostics target rather than an unproven required CI gate.
- Benchmark configuration regressions cover invalid document shapes and map
  keys at every tested depth, required-field types, numeric coercion, duration
  parsing/formatting boundaries, optional-field omission, shallow extra-map
  ownership, declaration order and JSON/YAML roundtrips. No parser policy change
  is made. All 86 tests pass at 88/89 lines (98.88%); the remaining private
  missing-integer/default branch stays measured, not excluded. Complete inventory
  bench-config14b-mutations: 72 generated, 42 kills, two survivors, 28 compile
  errors, no timeouts/errors, passing baselines; raw/adjusted 95.45%. The two
  list-growability survivors stay unwaived.
- Add 98% VM file floors for E2EE/configuration, the E2EE browser floor, and
  required VM mutation jobs for both targets. Expand the exact deployment-audit
  contract to eleven jobs; its regression fails before the contract update, then
  all 24 audit tests pass. All 29 verification-script tests and 14 coverage-checker
  tests pass. Browser collectors and full verification now include both E2EE
  files; a full collector run passes 451 tests and measures 4,693/5,526 core
  browser lines (84.93%). This is not the 98% core-wide goal.
- Focused analysis, formatting, shell syntax, diff checks and local advisory
  reviews complete. Reproductions, coverage, test logs and complete VM inventories
  are retained under e2ee14*, bench-config14b* and native-scope12. Native CLI
  campaign mcp-cli-native10 remains live with its unchanged pinned artifact;
  the existing verification queue remains live and will run bin/test-fast,
  bin/verify and fresh native production coverage in order after it. Do not
  rebuild ct_ffi or start duplicate campaigns. Commit/push/PR updates and the
  current candidate's hosted CI/audit remain pending those checks; keep the
  complete goal active.

### Lazy Payload Ownership And Mutation Follow-Up

- Regressions independently reproduce empty packed envelopes being decoded
  repeatedly, generic byte-list narrowing ahead of E2EE validation, and nested
  mutable payload values remaining aliased after toOwned/copyPayloadTo. Clear
  the packed callback only after success, retain wire bytes, validate each byte
  before narrowing, and copy WAMP container/binary graphs with an iterative
  identity memo. Preserve internal aliases/cycles, lazy decoding and shared
  providers/contexts/callbacks; no native use-after-free or cryptographic forgery
  is claimed by these Dart-level reproductions.
- Eighty-four focused tests pass on VM, JavaScript and WASM. The file measures
  412/413 VM lines (99.76%) and 482/488 JS lines (98.77%), with 98% file floors.
  Test owned subviews, partially cached state, packed failure/retry, both cipher
  byte bounds, provider/context precedence, runtime capability gating, wire-first
  decoding, in-place PPT serializer detection and repeated access. Browser
  collection/full verification now include the lazy, invocation and result
  suites. Fresh full browser collection passes 536 tests at 5,291/6,089 measured
  core lines (86.89%), with 185 other library files explicitly unmeasured by this
  browser slice; it is not component completion.
- The first full lazy VM inventory has 289 generated, 189 killed, 50 survivors,
  50 compile errors (79.08%); distinguishing tests produce 216 kills and 23
  survivors (90.38%) in the next full inventory. Both have passing baselines,
  no timeouts/errors and no equivalence exclusions. More tests distinguish valid
  byte boundaries, explicit provider/context overrides, required runtime data,
  decoded-state resets, retained metadata, serializer paths and empty shapes.
- Record eight individual source-hash-pinned equivalences only after inspecting
  all state writes: two packed-cache guards are redundant after clearing the
  successful decoder, and six predicates compare private message byte/decoder
  fields whose nullness is always paired. Public factory mismatches cannot break
  the message's guarded setter invariant. The owned copier preserves nullness;
  packed factories accept no pre-materialized fields. Forced whole branches and
  public provider/context guards are not waived. The local judge's hypothetical
  counterexamples were checked against these actual constructors/writes.
- A JS baseline failed before mutation because Dart 3.13.1 dart2js emitted
  expect(0, 1) for a scalar spy-field read after an indirect provider call that
  really incremented it. Keep the minimal repro and generated JS diagnostic;
  replacing scalar spy storage with a complete event log preserves the exact
  assertions and passes VM/JS/WASM, rather than skipping a platform or weakening
  expectations. The failed baseline has no mutation-score claim. New full
  lazy17-vm-mutations and lazy17-js-mutations use the event-log tests. The complete
  VM report has 223 killed, 16 survivors and 50 compile errors (289 generated),
  passing baselines and no timeouts/errors. Raw score 93.31%, adjusted 96.54%
  after the eight individual equivalences. Eight further survivors remain
  unwaived, including public provider/factory/restore predicates. Add the VM CI
  gate and twelve-job deployment-audit contract; a failing-before regression
  verifies the new contract and all 24 audit tests pass afterwards. Browser
  mutation remains live and diagnostics-only, not a passing score.
- Browser E2EE inventory e2ee14-js-mutations has now completed: 269 generated,
  209 killed, five survived, 55 compile errors, passing clean/restored baselines,
  raw/adjusted 97.66%, no waivers/timeouts/errors. It uses the original 69 tests;
  the later identity test passes both browser compilers separately.
- The original mcp-cli-native10 inventory also completed without replacing its
  pinned library: 1,179 generated, 560 killed, 292 survivors, 327 compile errors,
  raw/adjusted 65.73%, passing baselines and no equivalences/timeouts/errors.
  Security/error-validation survivors and CLI line gaps still require work.
  The existing queue then passed bin/test-fast, bin/verify and fresh native
  production collection, in that order. Never overlap those native commands.
  Native macOS arm64 production report: ct_core 8,348/10,045 (83.11%), ct_ffi
  4,589/5,808 (79.01%); exclude 4,084 and 3,396 test/helper lines with explicit
  AST ranges/reasons, preserve raw LCOV and hashes, and retain four unmeasured
  candidate files. This is not a Linux or native benchmark-crate measurement.
  The source-scope tool now has real-workspace evidence, not just fixture tests.
  Candidate commit/push, PR update and hosted CI/audit remain pending. Preserve
  raw evidence under lazy15*, lazy16*, lazy17*,
  mcp-cli-native10 and native-scope12. The overall goal remains incomplete.

### MCP CLI Adversarial Responses And Cleanup

- Add public HTTP regressions for malformed session counts/lists/details,
  registration and subscription lookup/match/list inconsistencies, wrong entity
  URIs, unexpected live members and malformed member counts. Assert the exact
  diagnostic category and that no later network action occurs. Keep positive
  integral-double and both session-detail ID field cases; do not invoke private
  validators just to increase coverage.
- Exercise acknowledged publication, method calls, notifications and event
  polling with nested payloads. Reject incorrect handles/topics, missing
  acknowledgements/IDs, dropped or remaining events and absent/wrong payloads.
  The rejected response may be followed only by cleanup.
- Three HTTP regressions fail before the production change: returned subscription
  topic/queue-limit validation was outside try/finally and leaked the valid
  returned handle. Move validation inside the existing unsubscribe boundary for
  direct, active-direct and Streamable subscriptions. Six real-router tests
  corrupt one otherwise valid response and require a successful unsubscribe
  acknowledgement plus active-session DELETE. Requests that fail before a usable
  handle is parsed are not covered by this cleanup claim.
- The router fault proxy preserves Content-Length instead of inadvertently using
  unsupported chunked request framing, passes empty SSE priming data, and waits
  for its handlers before checking teardown failures. These are fixture repairs,
  not claims of new transport support. All 329 CLI tests and 14 router CLI tests
  pass. Fresh combined CLI line coverage is 2,111/2,291 (92.14%); raise the floor
  from 89.9% to 92.1%, leaving the 98% target explicit.
- bin/test-fast exposed a separate intermittent workflow regression: piping
  dart pub token list into grep -q under pipefail can give the producer SIGPIPE,
  making the conditional silently skip removal. A deterministic fake producer
  exceeds pipe capacity after the matching line and also exercises exit 17;
  both cases fail before the fix. Capture the output first, preserving producer
  failure, then match the complete line. All 31 verification-script tests pass,
  including real-Dart isolated token cleanup preserving unrelated registries.
- The completed full vm-current17 report at aff93292 is 36,296/42,478 (85.45%),
  with 59 unmeasured library sources. Its per-package values are auth 100%, bench
  81.20%, client 85.10%, core 90.15%, MCP 93.34% and router 82.40%. Keep this
  earlier whole-workspace snapshot distinct from the newer focused CLI report.
- The serialized bin/test-fast, final-snapshot CLI collection and bin/verify
  queue passed. Hosted aff93292 CI passed all twelve jobs and publishing dry run
  passed, but strict log audit rejected the skipped real LLVM fixture. Configure
  Fast Checks and Full Verify with llvm-tools-preview, pinned cargo-llvm-cov
  0.9.1 and CONNECTANUM_TEST_LLVM_COVERAGE=1. The new workflow regression fails
  before that configuration; all 31 script tests and the real 13-test native
  coverage integration suite pass after it. These late workflow changes have
  focused validation; new candidate hosted CI/audit evidence remains required.
- The complete lazy17-js-mutations inventory has 289 generated mutants: 222
  kills, 16 survivors, 50 compile errors and one infrastructure error. Both
  baselines pass. Raw score is 92.89%, adjusted 96.10%, but the campaign fails
  closed because a live descendant remained after test exit. The assertion
  failure for 3c9eef1f979b85a272f7 must not be relabeled as a kill. Investigate
  browser fail-fast/queued-compilation lifecycle before another complete run.
- A fresh complete native CLI mutation inventory must follow successful full
  verification; never replace its pinned library while it runs. No new CLI
  mutation score or complete-goal claim is established by these regression tests.

Evidence: cli18*, vm-current17 and the preserved earlier inventories under
out/regression-coverage-2026-09-15. The full component/runtime and mutation target
remains open; no merge or publication is authorized by this checkpoint.

### Batch Metadata And Browser Runner Cleanup

- Extend the real-router fault proxy to one response within a batch, preserving
  siblings and JSON/SSE framing. Rejections cover malformed/inconsistent session
  counts/details, registration/subscription discovery and member statistics,
  omitted catalog entries and tool errors. Require no HTTP request after the
  rejected direct batch. Keep existing subscription cleanup evidence intact.
- Three regressions reproduce acceptance of a mismatched procedure identity on
  session count/list/get batch results. Apply the existing optional identity
  guard used by registration/subscription metadata. Positive cases retain wrapped
  responses with/without procedure and named flat response compatibility.
- All 69 real-router CLI tests and 329 focused CLI tests pass. Fresh cli19d
  coverage is 2,146/2,297 executable CLI lines (93.43%); enforce a 93.4% floor,
  keeping the 98% target and whole-workspace denominator separate.
- A real Chrome fixture demonstrates that fail-fast skips tearDownAll and later
  tests after an assertion failure. Chrome mutation commands now finish suites
  before shutdown; no grace period, retry or relaxed leak classification is
  introduced. The process census adds executable identity (ps comm, not argv).
  All 27 runner tests pass locally except the explicitly Linux-only zombie case.
  The lazy17-js error remains an error; the identity/cause of that historical
  descendant is still unproven. The independent complete lazy19-js inventory is
  running with the revised command, not yet passing evidence.
- The live browser inventory correctly classifies the cycle-detection mutant
  308d9f46d9ca2de88fcf as an error: the ordinary cyclic fixture hangs until the
  browser disconnects. Add a bounded cyclic-map input before the original
  ordinary-container case so repeated traversal fails an assertion rather than
  blocking the event loop. All 55 focused regressions pass on VM, JavaScript and
  WASM. An isolated exact-mutant replay has passing clean/restored baselines and
  a bounded assertion kill. Preserve the old inventory unchanged; diagnostic
  replay is not a replacement score or a complete new campaign.
- bin/test-fast passed before the new batch/runner changes. Focused collection
  and bin/verify with CONNECTANUM_TEST_LLVM_COVERAGE=1 passed.
  e051650b is pushed with its hosted CI still in progress; current uncommitted
  changes require new candidate hosted evidence. No native mutation campaign
  pins ct_ffi at this checkpoint.

Evidence: cli19*, browser19*, lazy19-js-mutations and the earlier preserved
inventories under out/regression-coverage-2026-09-15. The full goal remains open.

### RawSocket Probe Cancellation

- A paused-time regression fails before the fix: a standard frame's first byte
  is consumed by read_exact and discarded when the optional upgrade probe times
  out. Retain the lookahead buffer/count outside the timed future, use read's
  cancellation-safe partial operation and restore the consumed prefix on timeout.
- All 20 RawSocket tests pass after the fix. Additional cases preserve immediate
  EOF rejection with zero/one probe byte and successful upgrade with a buffered
  magic byte plus socket suffix. Existing file-range/backpressure tests still
  pass. Add Tokio test-util only as a dev dependency for deterministic time.
- bin/test-fast finished successfully. Full bin/verify with the real LLVM
  fixture is running before the serialized native20-rawsocket campaign. Preserve
  all cargo-mutants outcomes; its caught count is not sufficient to prove an
  assertion kill. cfg-inactive mutants require separate platform accounting.
- Discovery lists 3,356 transport and 1,289 benchmark candidates. These include
  inactive platform code and do not establish a viable production denominator or
  meet the complete native mutation target. No broad equivalence is justified.

Evidence: native20-before/after logs, native20-rawsocket snapshot and campaign
output, and coverage20 verification logs. The full goal remains active.

### Native Mutation Evidence And Wire Assertions

- Full coverage20 verification passed at ab4511a6. Native20 failed its clean
  baseline because cargo-mutants omitted sibling public TLS fixtures; native21
  failed setup because --in-place cannot be combined with --jobs. Preserve both
  failures rather than labeling either a mutation campaign pass.
- The complete isolated native22 RawSocket campaign contains 129 candidates.
  Strict audit confirms 17 assertion kills, 72 errors, 22 survivors, five compile
  errors and 13 timeouts, despite Cargo reporting 89 caught. Both baselines pass.
  Raw/adjusted candidate score is 13.71%, no equivalences. Runtime panics,
  unwrap/expect failures and hangs are not explicit assertion kills. Inactive
  platform bodies remain visible; no active-platform denominator is claimed.
- Add the canonical collector and auditor with input/tool/log hashes, complete
  inventory correspondence, test-only panic locations, multiline replacement
  offsets and identical clean/restored test inventories. Materialize symlinks;
  the new isolation regression fails against preserved links. Include sibling
  public TLS fixtures and isolate build output. Never mutate the live checkout.
- All 21 tooling tests and 33 verification-script tests pass, including real
  rustc/libtest, cargo-mutants and sibling-include fixtures. Fast/Verify install
  pinned cargo-mutants 27.1.0. Linux/macOS diagnostics collect audited evidence,
  retain artifacts on failure and continue to fail on survivors or dirty evidence.
- Strengthen RawSocket response-byte assertions and half-close cases for peers
  ineligible for an upgrade. Check negotiation results before awaiting response
  bytes; half-close completed inputs so truncated data cannot leave peers waiting
  forever. Do not relabel the old timeouts. A proposed below-minimum endpoint
  test was rejected by configuration validation before negotiation; remove that
  invalid fixture rather than bypass validation to increase coverage.
- bin/test-fast and bin/verify pass, including the real LLVM fixture and both
  browser compilers. The subsequent native23 production collection passes at
  macOS arm64 ct_core 8,357/10,051 (83.15%), ct_ffi 4,589/5,808 (79.01%) and
  RawSocket 254/267 (95.13%), with four unmeasured candidate sources retained.
  Native23's complete mutation inventory is now running after those serialized
  checks; do not substitute new assertions for its pending measured result.
- Hosted ab4511a6 CI passed all twelve jobs and publishing dry-run passed.
  Strict audit retains the known feature-branch/default-workflow constraints.
  The complete lazy19 inventory retained one cycle-related error; lazy20 is a
  separate running inventory, not a replacement classification for lazy19.

Evidence: native20/21/22-rawsocket, native23-current/native23-rawsocket when
completed, and native23 verification/tooling logs. The full goal remains active.

### FastCGI Response Regressions And Browser Mutation Gate

- The complete lazy20 JavaScript inventory contains 289 candidates: 223 kills,
  16 survivors and 50 compile errors. Clean/restored baselines pass, with no
  timeouts/errors. Raw score is 93.31%; the eight existing individually justified,
  source-hash-pinned equivalences yield 96.54% adjusted. Preserve the earlier
  errored inventories rather than replacing their results. Require a separate
  core-lazy-web CI job, with complete logs/inventory artifacts and a 90-minute
  campaign budget; individual test timeouts and error classification are unchanged.
  All 24 deployment-audit tests pass with thirteen required jobs.
- FastCGI's public route plus a real TCP upstream reproduces comma-folded cookies.
  The parser now retains independent fields, and NativeHttpResponse has an
  immutable additionalHeaders list appended to its scalar header map at FFI
  marshaling. The existing CtHttpHeader array ABI already supports this; no
  native ABI change is needed. A native HTTP wire test checks three separate
  Set-Cookie lines, including an Expires comma and mixed-case input names.
  This follows [RFC 6265 section 3](https://www.rfc-editor.org/rfc/rfc6265#section-3),
  which warns that folding Set-Cookie fields changes their semantics.
- Inspection beyond HTTP/1 exposed native HTTP/2 and HTTP/3 header-map overwrites.
  Six real-protocol tests fail independently at the cookie assertion for plain,
  buffered and streaming replies. All six pass after appending caller fields,
  without folding, in each response builder. The tests also assert complete body
  bytes and repeated non-cookie fields. Conflicting Content-Length fixtures are
  replaced by one computed value for plain/buffered replies and removed for
  streaming replies. The new HTTP/2 plain fixture independently failed with
  three lengths; inserting the computed length last fixes that framing defect.
  Tests run in an independent Cargo target directory, not the shared FFI build.
  The initial verify ran its native phase before these changes and was not
  final-snapshot evidence; the subsequent coverage25 full verify includes all
  six native header tests and passes.
- Case-insensitive repeated Connection fields contribute all hop-by-hop tokens,
  and upstream Content-Length is removed before native framing. Separate
  regressions reproduce acceptance of 600/999 statuses; the parser now rejects
  them before dispatch, matching native validation and the 100..599 range in
  [RFC 9110 section 15](https://www.rfc-editor.org/rfc/rfc9110.html#section-15).
- Thirty focused regressions pass. Cases cover CRLF/LF, valid status boundaries,
  padded/fragmented records, binary bodies, stderr isolation, invalid version/ID,
  truncated headers/content/padding, failed END_REQUEST, malformed CGI headers,
  cumulative stdout limits, incomplete-response timeout and invalid UTF-8.
  The fixture waits for upstream EOF on success/error/timeout rather than merely
  destroying the socket in teardown. Header snapshots are immutable.
- Local companion review's casing concern is disproved by the existing
  _nativeHttpResponseHeaderEntries lowercasing; its Connection concern is
  disproved by source inspection and exact header-set assertions. The RFC-backed
  status tightening is intentional. Pre-change bin/test-fast and analysis pass;
  initial bin/verify with the real LLVM fixture and both browser compilers passes.
  Full VM collection vm-current24 subsequently failed the legacy ABI fixture,
  without a valid new total. Cargo succeeded but the test helper's broad mtime
  check rejected its artifact after a cfg(test)-only source change. A fake-Cargo
  regression reproduces both normal and legacy failures. Trust Cargo freshness
  after success, but still reject failed builds and absent outputs; all six
  fixture cases pass. Local review proposed requiring a relink after no-op Cargo
  success, which would reinstate the reproduced bug; reject that recommendation.
  Fresh bin/test-fast and final-snapshot bin/verify pass, including the real
  legacy ABI regression, 34 verification-script tests, the real LLVM fixture
  and both browser compilers. Full VM collection vm-current25 is running;
  native25-current is queued serially afterward.
  Candidate hosted evidence remains required;
  no whole-router percentage or
  new FastCGI mutation score is claimed from these focused tests.
- Native23 completed all 129 RawSocket candidates, but strict auditing reports
  12 kills, 91 errors, 19 survivors, five compile errors and two timeouts.
  Preserve the failed evidence. Several logs combine genuine assertion failures
  with test unwrap/expect panics, which cannot be reported as assertion-only kills.
  Remaining native test quality, platform-specific survivors and complete native
  scope remain open; do not weaken the auditor to manufacture a passing score.
- Hosted 7984160 CI (35037801775) and publishing dry-run (35037801711) passed.
  The locally updated thirteen-job audit reports the browser gate missing from
  the older twelve-job run, not a failed browser campaign. Unprotected feature
  branch and diagnostic workflow absent from master remain strict findings.
  Do not weaken those checks or merge/publish to remove them without authorization.

Evidence: lazy20-js-mutations and native23-rawsocket under
out/regression-coverage-2026-09-15, plus coverage24/25 regression/verification logs.
The original per-component/runtime coverage and mutation goal remains active.

### Hosted Browser Launcher And Full Coverage Checkpoint

- Commit 4b551b78 is pushed to PR #93 after final-snapshot bin/test-fast and
  bin/verify pass. Hosted core-lazy-web fails its unmutated baseline with Chrome's
  No usable sandbox error, before executing any mutant. Preserve its incomplete
  inventory and failure artifact; this is not a failed mutation score.
- bin/test-mutations bypassed the canonical browser launcher used by other
  browser checks. A behavioral entrypoint fixture reproduces the missing hosted
  Linux flag, then passes after optional browser preparation. Seven cases verify
  Linux/Darwin, CI/local operation, arguments containing spaces, and VM operation
  without Chrome, native-build opt-in, and failure before the runner when browser
  setup fails. Only the existing CI=true Linux policy is reused; local browser
  launches and strict mutation classifications/thresholds are unchanged.
  All 36 verification-script tests, fresh bin/test-fast and final bin/verify
  pass, including the real LLVM fixture and both browser compilers. Replacement
  hosted evidence remains required.
- Complete vm-current25 and native25-current collections pass, serialized after
  final-snapshot verification. VM libraries: 36,428/42,494 (85.73%), with 59
  unmeasured sources. Auth server is 100%, core 90.15%, client 85.10%, router
  82.60%, bench 81.20%, MCP package 95.40%; MCP library 98.20% and CLI 93.43%
  retain separate denominators. Packaging is client 391/402 (97.26%) and router
  374/385 (97.14%), with twelve unmeasured sources.
- macOS arm64 native production coverage: ct_core 8,373/10,051 (83.31%), ct_ffi
  4,585/5,808 (78.94%). Four unmeasured candidate sources remain explicit.
  These results do not establish Linux/native benchmark workspace coverage or
  a passing native mutation score. Native23's errors/survivors remain open.

Evidence: vm-current25, native25-current, coverage25-browser-ci-failure, and
coverage25/26 regression logs under out/regression-coverage-2026-09-15.

### RawSocket Behavioral Oracle Checkpoint

- Native23's complete inventory exposed mixed assertion/unwrap failures, not a
  passing mutation score. Retain that failed evidence and the strict auditor.
- Handshake regressions assert explicit success/error variants and full wire
  responses. Success matrices independently check serializer, exponent, upgrade,
  file-sender availability and both payload directions. Interleaved handshake
  fixtures remain alongside deterministic prequeued wire cases.
- Seven file-range cases cover zero lengths, off_t overflow, exact/end/past EOF
  and partial prefixes. The socket write half is shut down only after the send
  returns, including the duplicated sender descriptor. Bounded reads through
  EOF distinguish missing/extra bytes without indefinite read_exact waits.
  The slow-reader test retains exact payload assertions. Repeated file segments
  interleaved with ordinary writes share one socket and preserve the file cursor.
- Genuine infrastructure errors, production panics and timeouts remain errors
  or timeouts, never mutation kills. No production logic or mutation policy
  changes. Local companion concerns about extra bytes escaping the read bound
  and shutdown racing an awaited send are disproved by source inspection;
  global metric counters retain conservative lower bounds for parallel tests.
- bin/test-fast and all 21 focused RawSocket tests pass. Final bin/verify passes,
  including the real LLVM fixture and both browser compilers. The complete
  isolated native27-rawsocket inventory is running serially after verification;
  retain all outcomes and audit it before claiming a new score. The complete
  cross-runtime goal remains open. Production RawSocket bytes before cfg(test)
  are unchanged (SHA-256 f7a9dfe10ab6272cb44aab39796bfd19194bafd8ae4ae6b643bcfd7dfad4b0c1).

Evidence: coverage27-checkpoint under out/regression-coverage-2026-09-15.

### Configuration Contracts And Isolated Fixture Coverage

- Full vm-current28 passes serially after bin/verify: 36,650/42,494 executable
  library lines (86.25%), up 222. Router is 16,148/19,282 (83.75%);
  router_settings.dart is 480/480 (100%) and now has a 98% file floor.
  Other package totals and the 59 unmeasured library sources are unchanged.
  Packaging remains client 391/402 and router 374/385, with twelve unmeasured
  sources. Keep these VM measurements separate from browser/native/app scope.
- New settings regressions exercise field-by-field equality and copy behavior,
  independent map keys without assuming collision-free hashes, nested options,
  collection snapshots, route enrichment/idempotence, exact versus prefix route
  precedence, listener-field preservation and legacy/explicit protocols.
- The first settings28 mutation baseline failed because its isolated workspace
  omitted examples/quickstart/router.yaml, required by the retained config-loader
  suite. Reproduce with a snapshot regression, then copy explicitly declared
  git-listed supportFiles and record their hashes. Reject missing/unlisted files,
  absolute/parent escapes and symlink files/ancestors. Thirty runner tests pass,
  with one Linux-only process regression skipped locally. Do not remove the
  integration suite or count the failed baseline as a mutation score.
- Complete settings29: 337 candidates, 182 kills, 37 survivors, 118 compile
  errors, no timeouts/errors; clean/restored baselines pass. Raw/adjusted score
  is 83.11%, with no exclusions. Mutation survivors exposed absent tests for
  default realm creation/disclosure, HTTP3 opt-in and positive capacity limits.
  Add those tests plus nonnegative threshold boundaries and explicit protocol
  precedence; all 157 settings/loader tests and analysis pass.
- Seven private-helper equivalences are individually pinned to source hash
  2e9661f379ae78c06a70f83c225c431eda518d79e5bced4e81de448ec13a20ad:
  unexposed list growability, set-deduplicated appended protocol values, guards
  unreachable for owned normalized route paths, and redundant normalization
  branches. Do not blanket-exclude public identical fast paths: settings classes
  are subclassable and getters may be overridden. The complete settings30
  campaign is running; no passing score or required mutation gate is claimed.
- Native27 retains eight audited kills, 95 errors, 19 survivors, five compile
  errors and two timeouts across all 129 candidates. Custom assert messages lack
  the standard marker; keep the strict auditor and preserve predicates while
  using normal diagnostics. A real rustc fixture verifies custom versus standard
  assertions and production panics remain distinct. All 21 tooling and 21
  RawSocket tests pass. Production Rust bytes remain unchanged. Native28 runs
  serially after VM collection; audit the complete result before claiming a score.
- Separate app-shared29 VM baseline passes 56 tests at 1,396/1,537 (90.83%).
  Its export facade and protocol constants have no executable records. The
  Flutter client and application server remain separate, unmeasured scopes;
  application-aware reporting/gates and full mutation inventories remain open.
- bin/test-fast and bin/verify passed before the latest snapshot-tool/boundary
  edits. Final-snapshot verification and candidate hosted evidence remain pending.
  Local companions supplied test ideas/review and confirmed that public getter
  overrides defeat an unconditional identity-fast-path equivalence proof.

Evidence: vm-current28, settings28-mutations (failed baseline), settings29-mutations,
settings30-mutations, app-shared29 and native28-rawsocket under
out/regression-coverage-2026-09-15. The original full goal remains active.

### Hosted HTTP Body Hang And Native Audit Parser

- PR Full Verify job 104636405479 in run 35045484401 reached its 45-minute limit
  while http1_stream_reader_reclaims_after_completion waited indefinitely. The
  same-commit push job passed; that is not a fix or a reason to ignore this run.
  Source inspection identifies an actual lost-wakeup window: mark_finished
  writes the predicate and notifies without the chunks mutex held by take_slice
  between its predicate check and Condvar.wait.
- A coordinated test holds that condition-check mutex while a started finisher
  calls normal/error completion. It fails before the fix because completion
  overtakes the protected interval. mark_finished now holds the same mutex for
  the predicate update and notification. All six HTTP-body tests pass afterward,
  including reclamation and stalled-client errors. No network or CI timeout is
  increased. Local review confirms mark_error releases its error lock before
  entering mark_finished, so the fix introduces no reverse nested-lock order.
- Native28's first audit records 21 kills, 82 errors, 19 survivors, five compile
  errors and two timeouts. Valid multi-assertion logs reveal a second evidence
  problem: FAILURE used a greedy DOTALL .+ for header names and swallowed whole
  intervening blocks. A regression fails with two valid failure blocks merged
  into one name. Restrict header names/lookaheads to a single line; real rustc
  now verifies two-test assertion failures too. All 23 tooling tests pass;
  extra/duplicate printed headers and actual panics/crashes/timeouts still fail
  closed. This corrects parsing, not the rules for what counts as a kill.
- Preserve native28's original report. Separate parser-recheck-audited-results
  plus parser-recheck-tools.sha256 record the corrected grader's 92 kills,
  eleven errors, 19 survivors, five compile errors and two timeouts. Score is
  74.19% raw/adjusted and evidence remains unclean. The remaining errors are not
  relabeled. A fresh native30 campaign is queued after final verification.
- Complete settings30 passes both baselines: 193 kills, 26 survivors and 118
  compile errors, no timeouts/errors. Raw score 88.13%, adjusted 91.04% using
  exactly seven pinned private-helper equivalences. Nineteen other survivors
  remain unresolved; do not add a passing required gate or claim 95%.
- Fresh bin/test-fast and final bin/verify pass, including the real LLVM fixture
  and both browser compilers. Native30 is running serially afterward; candidate
  hosted CI and strict audit evidence remain required.

Evidence: coverage30 HTTP-body before/after logs, native parser before/after
fixtures, hosted timeout log and triage, plus the retained native28 re-audit and
settings30 full inventory. The whole coverage goal remains active.
