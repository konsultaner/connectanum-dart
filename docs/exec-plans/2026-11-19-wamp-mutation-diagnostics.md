# WAMP and Mutation Diagnostic Repair

Status: complete — implementation and frozen-source qualification; publication checks live on PR #139.
Qualification audited: 2026-12-03.
Started: 2026-11-19.
Base: `0a3d96e663363e8d1830baeb127cf4e33c6bbf41` (`github/master`, merged PR #138).
Branch: `codex/fix-wamp-mutation-diagnostics`.

## Qualified runtime — native MQTT heap buffers

Runtime `9968bd8f` completes the WAMP/Mutation diagnostic repair. Large MQTT
receive bodies and encoded packets use the existing Rust heap owner instead of
per-packet mappings. The native ABI, legacy allocator fallback, mapped CBOR
copies, 16-KiB boundary, queue bounds and all numerical policies are unchanged.
The preceding CBOR repair avoids repeated large managed byte-string copies while
preserving complex-value fallback and independently writable decoded arguments.

Frozen `bin/verify` passes on all 3231 captured inputs, with unchanged HEAD and
a clean tree before/after, including real Chrome/Wasm. All 2545 focused native,
MQTT and worker tests pass with zero skips. The actual-GC packet-subview witness
also passes in hosted VM-coverage job `145489091675`; its wrapper verifies the
last native owner is released after runtime disposal. External accounting covers
all 2097152 rooted bytes without forced GC; its one-sided coverage observation
is separate from the exact native-owner release assertions.

Complete CI `47461287198` passes all 55 jobs. Full Mutation `47461291309`
passes all 101 jobs. Independent final audits verify all 12 complete reports,
all 24 native batches, 5040 Dart candidates and 916 configured native candidates
across Linux and Intel macOS, with original inventories, thresholds, baselines,
source/support/tool pins and strict assertion evidence. Native WAMP results on
each host are 273 assertion kills plus 93 compile errors; RawSocket results are
87 assertion kills plus five compile errors. Native scope remains the original
configured inventories, not a universal whole-component readiness claim.

Every original performance and memory gate passes independently recomputed raw
samples: all 16 canonical gateway shards, 32 profiles, two overloads and 2148
numerical rules, plus all 20 MQTT QoS0 profiles and 192 matched rows. The formerly
failing native 64-KiB profile now achieves throughput 0.91875567 >= 0.75 and
CPU ratio 3.07692308 <= 4.0. On original N2 hardware (`03a218dc…`), CBOR
WAMP→MQTT peaks at 72196096 bytes against 95420416 and JSON MQTT→WAMP
drains at 51736576 against 61865984. Exact-V3 run `47461594329` passes all
nine jobs: four hosts admitted before metrics pass each complete original shard
7, and four nonmatching hosts are excluded before metrics. The largest target
peak is 81555456 against the unchanged 95420416 cap. The probe adds only one
workflow; all 2538 runtime/policy pins, 967 native pins and exact dependencies
match `9968bd8f` on every admitted host. No numerical retry selects a pass.

Actual native WAMP-117, profile-102 and three mandatory kTLS measurements retain
their qualified source `938448b9`. All 967 current native inputs and actual
Linux/ARM library bytes match the corrected-oracle component qualification.
This bridge concerns unchanged native components; it does not substitute for
the fresh Dart/MQTT/gateway results above.

All counterexamples remain retained: the original `05aac166` N2 RSS failures,
`509f42d7` V3 failure and both failed N2 candidate rounds, and `2311e859` native
64-KiB QoS0 failure. Its old CI finishes 52 successful and three failed jobs
(including the consequence in Full Verify), although all 16 gateway shards pass.
The separate C2 N2 A/B/B/A experiment `47455350804` passes all four complete
rounds and both workflow jobs; its earlier baseline counterexamples remain.
All measurements keep their actual sources. Superseded nonnumeric Mutation
campaign artifacts are preserved. No budget, workload, deadline, GC setting,
operator, equivalence proof or mutation classifier is relaxed.

The complete receipt is `docs/benchmarks/mqtt-native-heap-9968bd8f-repair.json`;
related failure and source-scoped qualification receipts remain alongside it.
The publication contains this qualified runtime plus documentation/evidence.
[PR #139 checks](https://github.com/konsultaner/connectanum-dart/pull/139/checks)
are the live integration receipt for the published branch. This static checkpoint
records the actual frozen-source qualification, not an outcome of future runs.
`master` remains `0a3d96e6`; no merge of PR #139 is authorized or performed.

## Historical measurement record

The checkpoints below preserve earlier investigations and their actual source
scope. Their then-current pending/failure statements are superseded by the
current qualification above; none establishes acceptance of `9968bd8f`.

## New hosted blocker — JSON gateway drained RSS

Fresh CI `47428549575` fails ARM64 gateway shard 11 (job `145398473619`)
on the original qualified N2 signature `03a218dc…`. All original samples,
workload controls and gate calculations are independently verified. For
`tls-3.1.1-json-65536-4-16` / MQTT→WAMP, normal broker drained RSS reaches
76201984 bytes against the unchanged 61865984-byte cap. Its first three cycles
drain at 37.3–40.8 MB, then the last two at 75.3–76.2 MB. Throughput, latency,
peak RSS, integrity, zero drained queues/connections and separate collected-RSS
retention checks pass. The retention result does not establish a normal-memory
root cause. This is a genuine remaining budget failure, not infrastructure or
a hardware mismatch; preserve it rather than selecting a passing retry.

A second real failure is now independently confirmed in shard 7 (job
`145398473577`), also on original-qualified N2 hardware: for
`wss-3.1.1-cbor-65536-4-16` / WAMP→MQTT, broker peak RSS is 100012032 bytes
against the unchanged 95420416-byte cap. All other rules and the separate
retention phase pass. The earlier exact V3 pass retains its actual hardware
and does not waive this N2 counterexample. Both failures remain preserved.
`gateway-wss-cbor-05aac166-peak-rss-failure.json` records the second failure.

The allocation path is under investigation in isolated worktree/branch
`codex/fix-gateway-json-drain-20261203`, initially identical to `05aac166`.
No candidate is integrated yet. Fresh full Mutation `47428534428` is still
running without reported failures; it retains its actual source `05aac166`.
`gateway-tls-json-05aac166-drained-rss-failure.json` records the failure.

An isolated owned-storage candidate is committed as `509f42d7`. It connects
the existing native MQTT allocator to large incoming decoder bodies and outgoing
PUBLISH packets, preserving small managed packets, portable fallback, packet
limits and all queue/batch bounds. All 61 focused codec/broker tests and 336
proper package-root native/MQTT/worker tests pass, including Paho and actual GC,
with zero skips in the latter run. No native Rust or benchmark policy changes.
Frozen `bin/verify` passes on all 3230 captured inputs, with unchanged HEAD
and a clean tree before/after. However, the candidate fails actual admitted V3
qualification `47448703440`: WSS/CBOR WAMP→MQTT peaks at 105377792 bytes
against the unchanged 95420416-byte cap. All four admissions and the complete
original shard 7 samples are preserved and independently recomputed; other
rules and separate retention checks pass. This candidate remains isolated and
unintegrated. `gateway-owned-mqtt-509f42d7-v3-failure.json` records its failure.

The N2 A/B/B/A comparison `47449563112` / `024e9edc` is still running on
complete original shards 7 and 11. Its predecessor failed before any metrics
because Ubuntu installs Mosquitto under `/usr/sbin`; the probe now resolves
its existing executable through `PATH`. No workload or numerical policy changes.
Even a passing N2 result cannot waive the V3 counterexample. A further isolated
repair targets the three large managed copies inside the pinned CBOR decoder;
it must preserve owned writable values and the complete complex-value fallback.
Numerical qualification and final hosted checks remain mandatory.

## Corrected WAMP assertion evidence — final hosted checks pending

The test-only repair is pushed as `05aac166`. Full local WAMP mutation coverage
passes on all 366 original candidates: 273 assertion-backed kills, 93 compile
errors and no survivors, timeouts or evidence errors. All 81 original and
restored baseline tests pass. Both previously failing mutants now produce clean
assertion evidence. The 16384-byte allocation budget, test inventory, classifiers,
operators, equivalences and deadlines are unchanged.

The original full Mutation run `47411950418` / `938448b9` failed Linux WAMP
batches 6/8 and 7/8: deleting Event arm 36 or replacing `json_u64` with `Ok(0)`
reaches the large-payload test's custom panic message. Both original failed
artifacts are retained. The corrected test uses the existing `assert_condition!`
and `unexpected_message` helpers. A single-mutant reproduction first confirms
the original evidence error, then the corrected assertion kill. The superseded
run was cancelled only after this real repair and complete local qualification;
its 46 available artifacts remain preserved.

Frozen `bin/verify` on `05aac166` passes, 21:05:55–21:31:04 UTC: all 3229
captured inputs and HEAD remain unchanged, clean before/after, including real
Chrome/Dart2Wasm. The corrected same-run Linux and ARM native artifacts match
the previously qualified runtime byte for byte (`e7b1656d…` / `fd931366…`),
with all 967 native input hashes verified. All three captured local release
libraries are also unchanged. Earlier WAMP/profile/kTLS/V3 measurements retain
their actual source identities; they are not relabeled as this test commit.

Fresh regular CI `47428549575` and the complete Mutation campaign `47428534428`
are still running on `05aac166`. Publication `47428549720` and all three
ObjectBox platforms (`47428549596`) pass. Complete hosted mutation reports and
all native batches still require independent audit before the all-green handoff.
`wamp-json-event-assertion-oracle-repair.json` records the repair and provenance.
Production behavior and every numerical policy remain unchanged.

## Closing qualification on `938448b9`

Frozen `bin/verify` passes, 19:47:18–20:10:25 UTC: all 3224 captured inputs
and HEAD remain unchanged, clean before/after, including real Chrome/Dart2Wasm.
The full canonical WAMP diagnostics `47412097800` pass independent raw audits:
eight original scenarios, 117 cases, 1053 strict transport checks and all 147
original numeric rules. The actual hosted CPU is EPYC 9V74; this result retains
its real identity and does not replace the earlier EPYC-7763 ABBA misses.
`wamp-native-tls-json-938448-qualification.json` preserves the full audit.

Exact V3 qualification `47411444211` / `3e840406` passes on one admitted host;
three other slots are excluded before metrics. Every recorded runtime/policy input matches
the PR runtime on `938448b9`, and the actual native library is the exact
967-input ARM CI build (`fd931366…`). The captured Dart graph is the pinned
CBOR 6.5.2 graph (`a4c83bb8…`), not the earlier floated graph. Every original
normal, control and retention rule passes independently; the original failing
case peaks at 93773824 bytes against the unchanged 95420416-byte cap. All five GitHub jobs, including its aggregate, now pass. `v3-owned-cbor-pinned-967-qualification.json`
retains the actual source, graph, hardware, samples and caps.

The separate SIMD experiment `47408362873` / `e6da2f71` is rejected: both
candidate rounds miss four original floors, with all original cases and strict
counters intact. All eight admissions and every A/B/B/A round are retained in
`wamp-simd-utf8-7763-rejected.json`; no SIMD dependency or patch is integrated.
The existing focused 7763 evidence remains a recorded performance limit; the
canonical 9V74 pass does not claim uniform margin across hosted CPU classes.

Publication, all three ObjectBox OS jobs, full WAMP diagnostics, WAMP profiles
and kTLS are green on `938448b9`. The regular CI and complete 101-check Mutation
Diagnostics campaign on this older source were superseded by `05aac166` after
the assertion-oracle repair described above. Independent inventories retain all 5040
Dart candidates plus the complete native targets (RawSocket 92 / WAMP 366 per
OS), original operators/equivalences, assertion-backed evidence and thresholds.
Final handoff remains open until the remaining complete checks pass.

## Fresh exact MQTT proof — closing verification

The complete macOS and Linux Cargo and Dart FFI coverage commands pass on the
actual 967-input TLS/JSON native source. Linux evidence is `47408448764` /
`68b35e91`; macOS frozen source is `3edc2516`. The proof refresh retains all
979 original MQTT statements, exact unchanged source-block mappings, both real
coverage channels and every original archive provenance. All publication-tooling
contracts pass after this refresh. No measured count is relabeled or fabricated.

Independent raw audits of `3edc2516` confirm all nine WAMP-profile scenarios,
102 cases, 918 strict transport checks and 108 original throughput/p95 rules.
All three original kTLS smoke cases pass with enable/require flags both one.
The source-scoped evidence is retained in
`wamp-tls-json-profile-ktls-qualification.json`. Full final verification and
remaining diagnostic qualification are still required; no all-green claim yet.

## Closing validation — MQTT proof and hosted capacity

Frozen `bin/verify` on `3edc2516` fails the publication-tooling contract because
the unchanged original MQTT statements after the WebSocket caller move by four
lines. All 3222 captured inputs and HEAD remain unchanged; this is a real failed
verification, not a pass. Fresh complete macOS Cargo and Dart FFI coverage on
that exact native source passes (19:23:38–19:27:20 UTC); the corresponding Linux
collection is `47408448764` / `68b35e91`. Preserve all 979 statements and original
coverage channels when refreshing the checksum-bound proof.

Independent recomputation of JSON ABBA `47403994870` / `944c6968` retains all
eight admissions and all four measured rounds on its sole EPYC-7763 host. All
24 original cases, 3072 samples and 216 strict counters per round are intact.
The candidate's first round has four numerical misses; its second passes. Both
baseline rounds also miss floors. `wamp-json-utf8-7763-abba.json` preserves the
actual results; the parser reuse alone is not sufficient qualification.

A separate safe SIMD UTF-8 candidate (`dc62153c`, `fd0dd6ba`) passes 457 Core
tests and four integrations, including scalar-oracle vector/fragment boundary
checks; local review finds no concrete defect. It stays outside this PR until
the original 24-case ABBA comparison `47408362873` / `e6da2f71` is audited.
Both sides use the same TLS selector, pinned graph and original gates.

Publication `47405227383`, ObjectBox `47405227046`, WAMP profiles `47406584555`
and kTLS `47406590443` pass on actual `3edc2516`. Old Mutation `47370190212`
is at 100/101 successful checks; the remaining macOS aggregate is queued with
no runner/steps, following the retained prior capacity cancellation. The
workflow now retains both OSes and all 24 batches on `macos-15-intel` instead
of the unavailable ARM pool; 22 execution and 87 verification contracts pass.
The superseded `3edc2516` full Mutation run `47406579025` is cancelled with a
recorded reason and partial outcomes preserved, freeing runners for repairs.
A fresh complete final-source Mutation campaign is required; no score is waived.

## Native TLS/JSON candidate — closing validation required

Frozen `bin/verify` passes on locked base `9c7eeb4a`, 18:18:56–18:41:24 UTC:
all 3220 captured inputs and HEAD unchanged, clean before/after, with real
Chromium/Dart2Wasm. Current ObjectBox and strict publication checks also pass.

The native candidate adds two independently committed changes: reuse the exact
validated WebSocket UTF-8 span for JSON `RawValue` parsing, and retain Ring's
TLS13 AES128/256-GCM implementations only on AES/PCLMUL/AVX2 x86 hosts without
AVX512F. Cipher-suite order, algorithms, versions, KEX, verifiers, RNG and key
provider remain unchanged; ARM/AVX512 and other suite mappings retain their
existing behavior. Both capability choices have deterministic policy and
bidirectional record/corrupt-tag controls. Validated text preserves grammar,
errors, original storage ownership and every existing limit. The combined local
candidate passes 456 Core tests and four integrations; focused TLS tests pass.

Actual provider ABBA evidence is retained in
`docs/benchmarks/wamp-tls-7763-provider-abba.json`: all four AWS rounds miss
original numeric floors; three of four Ring rounds pass, while one still misses
native JSON fragmented data/lifecycle. No host/round is selected away. The next
private experiment `47403994870` / `944c6968` holds the actual TLS selector common
on both sides and changes only the JSON parser/caller and its test fixture.
Every admitted host runs all 24 original cases and gates A/B/B/A. Closing
performance qualification remains open; no numerical pass is claimed yet.

The new native regression file increases the captured native source inventory
from 966 to 967. Final mutation inventories and source/library fingerprints must
be regenerated and checked against this actual source; previous reports retain
their real identities. No classifier, operator, equivalence, count, timing/GC,
queue/buffer or numerical policy is loosened. Fresh final `bin/verify` and all
selected workflow families remain required before handoff.

## Locked-source validation in progress

The root lock pin is `2e242a40`, retaining the exact dependency graph from the
passing frozen `37ec7f4f` verification. `dart pub get --enforce-lockfile` and
fresh `bin/test-fast` both pass. The one-line ObjectBox runner repair is also
integrated locally (`2db4998d`); its separate three-OS run passes unchanged tests.
Fresh frozen `bin/verify` and closing CI on the locked source remain required.

The TLS A/B/B/A experiment is now `58f4d37e` / `47395305115`, with the exact root
Dart lock checked and captured before either build. Eight earlier admission
slots produced no numerical samples. Two EPYC-7763 hosts are admitted in this
new campaign; all results on both hosts must be retained. No provider change
has been integrated. Exact-V3 qualification is now `7ab7b009` / `47394063948`,
against the same locked runtime base; hardware/measurement receipts are audited
separately from the earlier pass on the different fresh dependency graph.

Mutation Diagnostics `47370190212` encountered one macOS ARM capacity
cancellation (`145199563942`): no runner was acquired and no test steps ran.
The original annotations are retained. GitHub only permits its targeted retry
after the other jobs finish, so one infrastructure-only retry is queued for
that completion. No mutant outcome or numeric failure is replaced by a retry.

## Dart dependency reproducibility — pinned qualification pending

Exact-V3 shard 7 in `47389175658` passes the original numerical rules, but
artifact inspection finds a different Dart graph: CBOR 6.5.4 instead of the
6.5.2 captured by frozen `bin/verify`, plus five tooling/transitive updates.
This real pass remains attached to its actual graph; it does not qualify the
old verified graph. The native library and all 966 native inputs match exactly.

Track only the root workspace `pubspec.lock`, SHA-256
`a4c83bb8a2fc13ab0310c00408aa34b8435ed71abd20e755a1b09decdd441b35`,
which is byte-identical to frozen verified `37ec7f4f`. Other library lockfiles
stay ignored. Manifest constraints, source behavior, workloads, mutation
inventories/classifiers and every original numerical cap remain unchanged.
The checked-in `docs/benchmarks/dart-lock-drift-and-pin.json` preserves both
actual graphs. Fresh qualification on this locked graph remains required.

## Fresh regular CI completed

CI `47370152624` succeeds on actual PR source `37ec7f4f`: all 55 jobs,
including every complete-inventory mutation gate, all 16 gateway shards and
`Full Verify`. All 32 gateway profiles and both overload profiles also pass
independent recomputation from raw samples. The separate full Mutation
Diagnostics campaign `47370190212` remains in progress; WAMP diagnostics
failures below are not waived by regular CI success.

## Native TLS failure reproduced on EPYC 7763

The frozen AOT investigation `47387848385` / `acc6077e` reproduces native TLS
Pub/Sub floor misses in both 24-workload rounds: five numeric misses plain,
eight sampled. Their exact case sets differ, including one sampled MessagePack
lifecycle miss; these are not the identical eight misses from the earlier full
trace. No transport-counter violation is reported, and captured inputs remain
unchanged. Actual measurements and artifact digest are retained in
`docs/benchmarks/wamp-epyc7763-37ec-cpu-failure.json`. Sampling shows native TLS
AES-GCM and socket-read costs, with unresolved runtime symbols; no individual
root cause or performance repair is yet established.
A separate private A/B/B/A experiment `47390907442` / `948924d4` compares the two
already-linked bulk implementations using exactly the same ordered suites,
security policy, source graph, frozen AOT worker, workloads and numerical rules.
It is not a production change or qualification.

The V3 probes found two matching hosts with the exact native build. They stopped
before metrics because Dart dependency bootstrap had not yet created the ignored
lockfile for capture. The private workflow now invokes the canonical bootstrap
helper first (`5d12e606`, run `47389175658`). Earlier setup failures remain retained.

## Current qualification and TLS investigation

The complete fresh gateway matrix on `37ec7f4f` passes independent raw
recomputation: all 16 shards, 32 original profiles, two overload profiles and
all original numeric/control/retention rules. V3 hosts were present on shards
6, 11, 13 and 15; the originally failing shard 7 used N2. Exact V3 shard-7
qualification remains separate. Four earlier hardware probes admitted only N2
and produced no numerical measurements; a second hardware-only admission
request is `47388101388`. No failed numerical sample is replaced by a retry.

Full-sequence phase trace `47376863182` on `8cc5f81c` completes all 117 workloads
and 1675 file phase records. Heavy file lifecycle cases pass on that
instrumented run, so the earlier 50.807-second outlier remains unexplained.
It instead reproduces eight 2000-Mbit/s data/lifecycle misses on AMD EPYC 7763:
TLS WebSocket 4-MiB native Pub/Sub JSON and CBOR, contiguous and 4-KiB fragmented.
The private fixed-AOT CPU investigation `47387848385` / `acc6077e` admits this CPU
before metrics and retains all original 24 workload blocks, gates and failures.
It changes no production code and cannot substitute for qualification.

The native binary-payload decoder candidate `e437a4e4` is held on a separate
local branch. Its regression, ownership/isolate and boundary tests pass, but
these Pub/Sub workloads carry strings and do not read binary arguments. It is
therefore not integrated or claimed as their repair.

The ObjectBox macOS ARM capacity error recurred before any test step ran.
The standard Intel macOS runner alternative passes all three OS jobs in
`47383174475` on `2aa28c0b`; the identical one-line runner change is integrated
as `2db4998d`. Native ARM checks elsewhere and all ObjectBox tests remain intact.
Regular CI on `37ec7f4f` passes all 55 jobs; the full mutation campaign continues.

## Current blocker — heavy native file lifecycle

Fresh WAMP diagnostics `47370213209` on `37ec7f4f` complete all eight scenarios
and 117 workloads but miss three unchanged 2000-Mbit/s lifecycle floors:
CBOR 1-GiB, MessagePack 256-MiB concurrent and CBOR 256-MiB pipelined native
file transfers. Independent raw recomputation confirms 1053 strict transport
checks and all 147 numeric checks; only those three lifecycle rules fail.
Transfer-window throughput passes. The first case takes 50.807 seconds total
versus 1.787 seconds in the data window. No cause has yet been established.
Preserve the [failed measurements and exact source](../benchmarks/wamp-file-lifecycle-37ec-failure.json).

The isolated heavy-only trace `8cee9677` / `47373871300` captures all 323 phase
records on AMD EPYC 9V74 but does not reproduce the long outlier: 1-GiB total
5.321 seconds, preparation 2.709 seconds including flush 2.351 seconds, data
window 2.441 seconds. Startup/shutdown and cleanup are short. This does not
establish the cause of the earlier miss. Follow-up trace `8cc5f81c`, workflow
`47376863182`, retains the full original eight-scenario / 117-workload sequence
and captures storage/mount context alongside the same phases. It retains all eight original heavy-file workloads, every cap and the original
lifecycle/data measurement boundaries. Instrumented numbers cannot substitute
for production qualification. No retry is selected as a numeric pass.

Frozen `bin/verify` passes on repaired source `37ec7f4f`, 15:54:58–16:17:48 UTC:
HEAD and all 3216 captured inputs unchanged, clean before/after, including real
Chromium/Dart2Wasm. `bin/test-ci-fast` also passes. A fresh pre-change `bin/test-fast` also passes
on the same repaired production source before the file-lifecycle investigation.
The new CI reproduces both
qualified x64/ARM libraries and the exact native lock byte-for-byte; all 966
native input hashes and compiler/profile/feature pins match. WAMP profiles,
kTLS and strict publication checks pass on `37ec7f4f`. Complete CI/gateway and
mutation campaigns continue; handoff remains blocked on the actual failures.

## Current blocker — V3 WSS/CBOR gateway peak memory

Final CI `47355301691`, gateway shard 7 (`145130007727`), fails the original
broker peak-RSS rules for `wss-3.1.1-cbor-65536-4-16`, WAMP→MQTT, on the exact
qualified V3 signature. Peak RSS is 101,281,792 bytes against 95,420,416 bytes.
Normal drained RSS and the separate bounded-nursery retention phase pass; every
other check for this profile passes. The native library and resolved dependency
graph are byte-identical to qualification, so the lock repair remains confirmed.
The earlier complete `150ba5e3` matrix ran this shard on N2; that result does not
waive this actual V3 miss. Preserve the [failed measurement](../benchmarks/wss-cbor-gateway-2f096-peak-failure.json).

Investigate and reproduce the allocation/ownership path, retain all five normal
and five separate retention cycles, controls, messages, windows, queues, timing,
GC protocol and every original numerical cap. No numeric retry is selected.
Earlier complete reports below retain their actual source scope; current final
handoff is blocked on this memory failure and the resulting complete validation.

## Owned CBOR byte-string repair — validation pending

The fresh CBOR fragment decoder accumulated each byte string in its own mutable
`Uint8Buffer`, then copied the entire payload again during conversion to Dart
application arguments. Internal conversion now consumes that owned tree and
returns a mutable `Uint8List` view limited to the used bytes. Ordinary and
read-only list inputs retain the independent copying fallback. Recursive
list/map/scalar behavior and encoded-input isolation remain unchanged. The
internal helper is not exported from the package API; `typed_data` is now an
explicit dependency at its already-resolved version.

The allocation regression fails with the original conversion and passes with
the owned view. Seven focused cases pass on VM and real Chromium/Dart2Wasm,
including exact used length after growth, separate decode ownership, mutable
fallback, nested maps and indefinite byte strings. Existing 198 worker/live
MQTT gateway and 35 internal-call lifecycle cases pass, including an explicit 64-KiB encoded
CBOR CALL with nested keyword bytes, in-place mutation, reply transfer and
argument survival after both internal sessions close. A first browser command
from the workspace root failed to load the suite; the canonical package-root
command runs all seven successfully. These functional results do not establish
an RSS pass. Fresh complete CI and diagnostic campaigns plus frozen `bin/verify`
remain required on the repaired source. All original caps and protocols stay
unchanged; the failed V3 measurement above remains retained.

## Native dependency reproducibility

Documentation-only head `2dbf98f2` exposed an actual build-input drift in CI
`47341057294`: all 965 native source hashes and recorded compiler/profile/feature
inputs match qualified `150ba5e3`, but the ignored Cargo.lock resolves `cc`
1.12.0 → 1.13.0 and `find-msvc-tools` 0.1.16 → 0.1.17. Both native libraries
therefore differ from the artifacts used by the complete mutation qualification.
This was found through provenance checks, before selecting any new numerical
result; no floating-library result is substituted for the qualified builds.

The native workspace now tracks the exact qualified lockfile, SHA-256
`5371dede4aa23ae3a6962d9319f777b35ba10aabaa0c540afe54e9a82e6f3541`,
from actual CI artifact `15832653735`. The existing Cargo metadata/build commands
respect this lock; same-run artifact verification also binds it to the native
source snapshot. Only the exact workspace lock is unignored. Cargo.toml, runtime/
test source, compiler pins, mutation operators/classifiers and every numerical/
workload gate remain unchanged. The [drift and pin evidence](../benchmarks/native-lock-drift-and-pin.json) retains
both actual dependency graphs, sources and library digests.

The unchanged `2dbf98f2` baseline passes `bin/test-fast`. Frozen `bin/verify`
passes on pinned source `c0ea7962` from 13:48:00 to 14:11:49 UTC, including real
Chromium/Dart2Wasm: all 3213 captured inputs and HEAD remain unchanged, with a
clean tree before/after and the exact pinned lock preserved. The native source
snapshot now has 966 tracked entries: the original 965 unchanged entries plus
the same Cargo.lock already captured separately by the qualified builds.
This makes the normalized native source/dependency input map exactly equal.

The complete qualification below retains its real `150ba5e3`/`67d62347`/
`ad72e842` identities. Subsequent verification notes change documentation only
relative to tested pin `c0ea7962`. Closing integration checks in [PR #139](https://github.com/konsultaner/connectanum-dart/pull/139)
compare actual fresh x64/ARM library and lock fingerprints with the qualified
graph and require every current CI check to succeed. Historical results remain
attached to their actual sources.

## Verified diagnostic repair

All seven diagnostic/CI workflow families pass on the repaired runtime. Runtime
checkpoint `150ba5e3` passes all 58 PR checks: 55 regular CI jobs,
one publication dry-run job and two Codecov checks. The [qualification evidence](../benchmarks/wamp-mutation-150-qualification.json) records actual
campaign sources, artifact digests, full inventories and independent raw audits.
No numerical, workload, queue, timing, GC, mutation-inventory, operator,
assertion-classifier or equivalence policy is relaxed.

Canonical WAMP diagnostics `47312730340` passes all eight original scenarios and
117 workloads on `ad72e842`. Independent recomputation verifies all 1053 strict
transport-counter checks and all 147 numeric rules, including the unchanged
2000-Mbit/s data/lifecycle floors. Artifact `15830491375` has SHA-256
`413d86ef0a471e0392f4af846b32c415a31af5e5b14c8a02bf8c6009afb842b0`.
The earlier `9c30572c` native TLS misses remain preserved. Native publications can
bypass the optimized Dart fallback; this pass does not establish a causal
native-TLS speedup or identical performance across hosted CPUs.

The runtime combines owned Socket reads, one transferred immutable JSON body
per batch and direct owned transfer of compatible encoded lazy JSON/CBOR Events.
JSON avoids its String conversion; CBOR avoids the managed full-frame gather.
The original JSON Event fragment API retains its unsupported-lazy contract.
Snapshot semantics, ACK metadata, codec/PPT fallbacks and existing batch bounds
remain covered. Focused checks pass 208 Core/worker VM cases, 293 worker/live
MQTT/Paho cases with zero skips, 74 real Chromium/Dart2Wasm JSON cases and analysis.

Regular CI `47316856416` on `150ba5e3` passes all 55 jobs. All 32 original gateway
profiles, both directions, five normal/five separate retention cycles, every
control and both original overload profiles pass independent recomputation:
960 normal, 320 retention, 12 overload and 12 overload-retention samples, with
2148 original numerical checks. The original failing N2 TLS/JSON/64-KiB profile
now records MQTT→WAMP broker drained RSS of 43,343,872 bytes against the unchanged
61,865,984-byte limit. Actual N2/V3 hardware signatures are retained per shard;
the separately qualified exact V3 signature does not admit unknown hardware.
The failed first fan-out ABBA remains preserved.

Fresh Mutation Diagnostics `47315705911` passes all 101 jobs on actual source
`67d62347`. All twelve final reports, 24 native batch archives and four aggregate
links pass independent inventory/source/tool/dependency/log/assertion audits.
Every Dart target passes its original 95% floor. Both configured native targets
(`core-rawsocket` and `core-wamp`) score 100% on each of Linux and macOS:
718 viable mutants are killed and 192 compile errors
are recorded separately. Native reports certify the configured target inventories;
they do not claim whole-component or production-readiness certification.

Frozen `bin/verify` passes on `67d62347` from 10:23:58 to 10:50:18 UTC, with all
3211 inputs and HEAD unchanged, clean before/after and actual Chromium/Dart2Wasm.
Regular WAMP profiles `47315715029` pass all nine scenarios and 102 workloads;
strict kTLS `47315720695`, all three ObjectBox hosts `47315725649` and strict
package publication dry runs `47316856315` also pass. The ordinary WAMP profile
campaign intentionally leaves its mutually exclusive paired FlatBuffers job
unselected; no selected workload is skipped.

Source identities are preserved: `ad72e842` → `67d62347` adds documentation and
one cross-codec fallback test; `67d62347` → `150ba5e3` adds documentation and the
exact public client TLS fixture declaration. All runtime/test source and SDK/
dependency fields are unchanged in the latter step. The fixture is byte-identical
to the already-declared router test key; other secret validation stays active.
The merge tree in CI `47316856416` equals `150ba5e3`; both CI native artifacts verify all
965 current native inputs, Rust/Cargo pins, features and actual library/lock
digests. The mutation build matches the actual CI x64 library and Cargo.lock.
No historical result is retagged as a new campaign.

PR #139 contains the repair and remains a draft for review; it is not merged.
The subsequent native lock pin preserves this qualified dependency graph; its
reproducibility checks are recorded above.

## Historical checkpoints

The checkpoints below retain their original source scope and historical failures.
The verified qualification above supersedes their former pending-status notes.

## Complete current ARM qualification — 2026-12-03

All 32 original profiles of runtime `3764ab21` pass independent recomputation
on exact V3 signature `a5b37f4c56129e12aa4cdd3185be47b1d04f6488210487086d874b3d3a76d5d9`,
including both directions, all normal/control/retention checks and both original
overload profiles. Four complete selected artifacts retain all 32 current and
reference phases and all historical failures; source, native-library, dependency,
workload and per-file digests are checked. See the [portable evidence](../benchmarks/mqtt-gateway-arm64-v3-3764-qualification.json).

Admit only this additional exact signature. The original N2 primary and every
numeric/workload/evidence policy remain unchanged; all production gate AST
outside `check_hardware` is unchanged. Strict registry tests retain malformed,
unknown, wrong-model, wrong-core and wrong-architecture rejection. This is a
current-runtime qualification, not historical-program or N2/V3 equivalence.
The known Intel WAMP file misses and final current CI remain open.

## Latest checkpoint — 2026-12-03

Frozen `bin/verify` on `fcd2cf0c` passes (04:35:19–04:57:48 UTC), including
real Chromium/Dart2Wasm; HEAD, captured inputs and clean status are unchanged.
Fresh canonical WAMP `47267753535` fails three unchanged metrics on two Dart
64-MiB JSON file cases (RawSocket lifecycle 1852.8763, WebSocket data 1843.2782
and lifecycle 1704.3521, each versus 2000 Mbit/s), actual Xeon Platinum 8370C.
The earlier EPYC lifecycle failure remains retained. Private timing-only phase
diagnostics preserve complete workloads, flush and cleanup; they do not count
as canonical qualification. Complete CBOR-only ARM audit `99e5ee6a` passes
shards 0–11 and fails JSON CPU shards 12/14; no hardware admission. Composite
`3764ab21` is being measured separately across the full original inventory.

Private Intel run `47271589568` on actual 8370C reproduces the file miss in
fixed-order original-count measurements: WebSocket baseline lifecycle
1109/1230ms and data 1012.241/1131.769ms. Native DSO bytes match the AMD phase
run `47270435081` exactly, while mandatory flush is 13–16ms versus 223–286ms.
CPU samples include outside-window startup; reject unsupported JIT/GC/TLS
attribution. Source shows a real SDK socket-read builder copy, but no speculative
SDK/socket rewrite or benchmark execution-mode change is adopted. All failures,
limits and timing rules remain intact; canonical WAMP qualification is still open.

## Objective and acceptance

Repair the WAMP and mutation diagnostic failures and prove the complete final
workflow inventory green. Preserve all numeric thresholds, 95% assertion gates,
complete mutation inventories/operators, existing tests, workload sizes,
repetitions, deadlines, queue bounds, warm-up/drain intervals and evidence rules.
Do not hide failures by disabling diagnostics, filtering survivors, or adding
unproven equivalence/exclusion entries. Production GC/allocator tuning is outside
this repair. Preserve unrelated work on `codex/mutation-runner-speed`.

- [x] Complete fresh-master `bin/test-fast` baseline.
- [x] Reproduce each failure with a focused regression or minimal matched case.
- [x] Fix native restored-baseline failure and demonstrate complete clean inventories.
- [x] Fix full MessagePack VM/web and MCP/CLI diagnostic assertion failures.
- [x] Qualify all 117 canonical WAMP cases against their original numerical floors.
- [x] Run focused validation, local companion review and complete `bin/verify`.
- [x] Publish a reviewable branch/PR and run all diagnostic and regular workflows.
- [x] Repair the h2 0.4.21 fixture precondition; retain the 100-strike cap.
- [x] Re-run frozen verification and qualify current hosted workflows.
- [x] Audit every final source-qualification workflow/job; published integration checks are tracked live on PR #139.
- [x] Repair new JSON tests' non-assertion failure paths without changing the classifier.
- [x] Reproduce and repair MQTT complete-frame waits without changing runtime or deadlines.
- [x] Qualify a fresh-current-source kernel fixture within the original MCP budgets.
- [x] Reproduce and synchronize MCP overflow delivery before the first destructive poll.
- [x] Qualify the mixed ARM64 gateway runner hardware with the original numerical budgets.

## Complete serializer corpus integration and remaining WAMP floor

Frozen `8ee526eb` verification fails five subcases of the existing complete
serializer-inventory oracle, with every input/HEAD unchanged and clean status
before/after. The standalone new contract file was absent from explicit wrapper
imports/support lists. Move all five cases into the already inventoried JSON
serializer suite; retain all old tests, classifier rules and inventory assertions.
All 87 script checks, 94 JSON VM cases and four portable Chrome/Dart2Wasm
contracts now pass, with clean analysis. No configured full Mutation target
source/test/support paths change; shipping runtime stays exactly `3764ab21`.
Rerun complete frozen verification after this test-only integration.

Actual WAMP `47265452920` has one original numerical failure: buffered Dart
WebSocket JSON 64-MiB file lifecycle throughput 1981.0735 versus the unchanged
2000-Mbit/s minimum on actual EPYC 9V74. All eight workload commands finish.
Keep the failure and original counts/chunks/worker limits/deadlines. Its data
window is 778.024ms, compared with prior passing 842.364ms; lifecycle instead
is 1084ms versus 926ms. Setup/teardown, including the complete mandatory source
file write/flush and session cleanup, needs evidence if the floor fails again.
Do not move work outside timing, remove flushes, lower the floor, or claim a
performance regression solely from this single lifecycle observation. The other
four fresh canonical runtime families pass; current WAMP qualification remains open.

## Owned JSON event encoding candidate

Runtime `3764ab21` combines the reviewed CBOR copy removal with binary JSON
Event byte encoding. Reuse the existing Event-details and single-binary encoder
only after checking the ordinary-event payload shape; unsupported lazy/PPT/
keyword/multiple/untyped arguments return to the original path before touching
one-shot metadata. Transfer encoded JSON fragments directly into one owned
frame. Keep the original JSON frame representation and flush order, CBOR
batching/scratch and every old assertion; the exploratory fragment-batch shape
failed three observability cases and was narrowed before publication.

The original exact-slice/UTF8/metadata/binary/padding/ownership tests plus all
276 focused cases pass. Five VM contracts and four real Chrome/Dart2Wasm
portable contracts pass; the VM-only transferred-metadata case follows the
existing platform convention. Analyzer and source-verified local review pass.
A fair same-event owned-frame AOT ABBA measures 2.546/2.533s on the old string
path and 0.3032/0.3031s on the byte path at 5,000×64 KiB. No numerical budget
or acceptance claim follows from this microbenchmark.

Four fresh identity-selected full ARM groups and five canonical runtime-family
runs now bind this actual source. The complete original inventory, controls,
overload, retention, workload sizes, deadlines and limits remain mandatory.
Keep all earlier 7e/99e outcomes and source provenance. The published PR head
remains `9fc4bd47`; no CPU admission or final regular-CI pass is claimed yet.
New complete local verification is required before handoff.

## Current V3 blocker and reviewed decoder candidate

Actual regular CI gateway shards 7, 10 and 14 reject the unregistered V3 CPU
before measurement. Private `47236420082` completes all six predetermined
reference/current pairs (shards 2–7); independent auditing recomputes all raw
normal, overload and retention metrics exactly. Current shard 2 fails only
`tcp-5-cbor-65536-1-1` WAMP→MQTT relative CPU: 8.125 exceeds the original
7.185 cap. Every other current check passes; reference shard 2 CPU and shard 5
CPU/throughput failures remain recorded. This CPU is not qualified.

Candidate `99e5ee6a` removes only `bytes.toList()` before the existing internal
CBOR decoder, whose pinned Reader already copies into its own Uint8Buffer.
Decoded application bytes retain their existing owned Uint8List copy. Fresh
prechange `bin/test-fast`, all 184 MQTT/worker integration cases, focused
analysis and mutable/read-only slice, ownership and malformed-CBOR checks pass.
The fixed AOT 5,000×64-KiB ABBA records original 3.905/3.854s and candidate
1.096/1.093s; this is a decoder diagnostic, not full gateway qualification.

Fresh private candidate collection splits the complete original inventory into
shards 0–3, 4–7, 8–11 and 12–15, selecting hosts solely by exact CPU identity
before any outcome. Both original reference and candidate use the same frozen
current harness. Every original count, deadline, numerical gate, overload and
retention rule remains. No failed numerical measurement is retried to select
a pass, no historical failure is discarded, and no CPU is admitted until all
32 current profiles and both directions independently pass. The private driver,
workflow and registry-parser prototype remain outside the shipping branch.

## Complete Mutation campaign and independent evidence audit

Actual `b1ef578e` run `47228676059` completes all 101 checks successfully.
All twelve final reports, 24 native archives and four aggregate links independently
pass exact configured-inventory, source/tool/dependency pin, original/restored
baseline, outcome-log digest and unchanged assertion-evidence audits. Original
Dart 95% floors pass: MCP 96.2366%, native CLI 95.0898%, MessagePack web 95.2880%
and E2EE web 96.4567%; all four Linux/macOS native targets score 100%. The Native
reports certify configured targets, not whole-component production readiness.
No threshold, inventory, operator, equivalence or classifier is relaxed.

Every configured target source/test/support input and actual compiled native
DLL/lock is byte-identical on `9fc4bd47`; the campaign's real `b1ef578e` provenance
is retained without report retagging. Complete local verification and all five
other canonical families pass. Final regular CI `47245995067` and Codecov remain.

## Complete local and canonical WAMP qualification

Frozen `bin/verify` on `9fc4bd47` succeeds from 01:44:00 to 02:06:04 UTC with
real Chromium/Dart2Wasm, all 3,204 captured inputs and HEAD unchanged and clean
status before/after. The prior six-oracle `3e44d72b` failure remains recorded;
all 89 focused ownership/runner/buffer cases and full verification now pass.

Actual runtime `3e44d72b` WAMP run `47244493040` succeeds on every original
case and all eight commands/gates. Artifact 15791934815 SHA256 is
`4305bb6c07a5bd7545e4707fb8c1939457014421ea1303dbba72164087217185`.
Independent auditing reproduces every original worker/iteration/sample inventory,
all 147 numerical rules and all 1,053 strict transport-counter checks from raw
samples/metrics with no findings. All shipping library/native/workload/workflow/
gate inputs are byte-identical on `9fc4bd47`; reports retain the actual source.
Profiles, strict kTLS, all three ObjectBox platforms and package dry runs pass.
Final CI `47245995067`, Codecov and all 101 Mutation checks remain required.

All 24 native archives and all four complete aggregate links independently pass;
eight of twelve final reports are audited. The actual current CI native artifact
15795060701 reproduces the mutation campaign's real DLL/lock, all 965 source pins
and Rust/Cargo 1.99/release/ffi-test flags. Its real synthetic merge `7811dd14`
has parents master `0a3d96e6` and `9fc4bd47` and exactly the repair head's tree.
Every configured Dart source/test/support input is unchanged as well. Retain the
actual `b1ef578e` complete campaign and provenance; do not restart unchanged work,
retag reports or infer a pass before all twelve reports and 101 checks complete.

## ACK/peer cleanup oracle completion

Frozen verification on `3e44d72b` fails six pre-existing ACK/peer cases at their
old matched-only release count (2 versus 3 actual distinct deliveries). Preserve
the failure and frozen-input receipt. Strengthen the tests to require the known
foreign-worker payload immediately, then both matching peer payloads exactly
once, excluding the invalid-metadata delivery. All original ACK ordering, every
peer, sample/byte identity, cleanup/error and deadline assertions remain unchanged.
All 89 combined ownership/runner/buffer regressions and focused analysis pass.
The shipping runner, native library, workload files and gates do not change.
Fresh full frozen verification and automatic CI are required; existing canonical
runtime runs retain their real source provenance and byte-identical runtime inputs.

## Pub/Sub payload lifetime correction

After a fresh passing `bin/test-fast`, integrate only the benchmark runner and
its regression tests. Shared-topic fan-out delivers foreign worker IDs to every
receiver; these payloads previously remained in a queue that could never match
them. Untransformed receivers release known foreign-worker payloads before
insertion. Own-worker iterations, malformed-metadata failures, generic replay
semantics and all original traffic/counts/deadlines/in-flight bounds are preserved.
PPT delivery paths remain unchanged. The final controlled fixture fails against
the published original and passes with the repair; all 77 runner/buffer tests
pass, analyzer is clean, and local companion review findings are verified.

A private native TLS-CBOR probe retains 128 original samples and lowers maximum
client RSS from 1,833,517,056 to 248,135,680 bytes. Single-pair data/lifecycle times
822.711/939 ms versus 762.464/855 ms are diagnostic, not throughput qualification.
Fixed same-host Linux ABBA `47242351180` covers all six prior failing cases.
Private instrumentation, workflows, scripts and prefetch are excluded from this
repair. Fresh frozen `bin/verify` and actual hosted workflows remain required.
Published `b1ef578e` now passes VM Coverage and both Codecov checks; preserve their
exact provenance rather than attributing them to this new benchmark revision.

Upper V3 cohorts independently audit all nine available phases: reference/current
8–11 pass; reference 12 fails relative CPU on `ws-5-json-65536-1-1-paho` /
`mqtt_to_wamp`. Current 12–15 remain unmeasured. Preserve the reference failure
and complete only those fixed missing groups under the checked-in current-environment
protocol. No numerical budget changes or additional CPU admission are made.

## Native mutation audit and real CPU sampling

All 24 actual native mutation batch archives on `b1ef578e` independently pass
complete inventory, source/tool/dependency pins, original/restored baseline logs,
all outcome digests and unchanged strict assertion evidence. Five of twelve final
reports are audited, including native macOS WAMP at 100%; the other reports,
all four aggregate links, CI and Codecov remain pending. No complete workflow
qualification is claimed from these partial final reports.

Actual private CPU run `47237061621` records all three unchanged workloads.
AOT-client PID filtering excludes the separate compiler process; router PID
samples still include JIT startup. UTF-8 validation, JSON parsing, memory access
and unresolved kernel samples remain leads. Keyword decoding already excludes
the positional payload. Event fan-out explains the approximate 3:1 received-byte
ratio; aggregate copy totals do not prove avoidable amplification. Private run
`47240620721` attributes the eight original record-copy sites and retains actual
SDK ELF binaries. The original C ABI guard and all 247 Rustls tests pass locally.
No profiler, prefetch prototype, threshold change or unqualified CPU is ported.

## Current indexed-scan checkpoint and new native TLS findings

Actual `b1ef578e` complete frozen verification succeeds from 23:30:11 to
23:52:44 UTC, including Chromium/Dart2Wasm, all 3,203 captured inputs and HEAD
unchanged, clean before and after. Fresh Publish 47228688065, Profiles
47228708753, strict kTLS 47228744667 and all three ObjectBox platforms
47228748921 pass. CI 47228688069 and full Mutation 47228676059 remain active.
The preceding incomplete mutation run is preserved as cancelled after the
production code changed; its partial reports are not complete qualification.

Fresh WAMP 47228702967 completes all 117 workloads on AMD EPYC 7763, but records
eleven findings across six native WebSocket workloads, predominantly TLS.
Seven scenario gates, including the complete file-transfer set, pass. Artifact
15784658371 SHA256 is
`56b1ad83418c3519260e173e09681e994c70494f6c7c27fc5f184bee3695d0ec`.
The indexed Dart-client scan does not run in these native-client profiles.
Preserve all original floors, worker counts, transfers and timing boundaries.
Native TLS CPU and actual observed copy boundaries require focused profiling.

Private controlled Linux ABBA 47227605803 completes original/candidate/candidate/
original file cases at 2,101 / 1,945 / 2,312 / 2,270 Mbit/s, respectively. All
cases retain four original 64-MiB transfers and 4-MiB chunks. Its complete original
117-workload suite passes, and its isolated scan improves from 152–158 ms to
12.8–13.9 ms. Preserve the candidate's below-floor counterexample: these data do
not establish a reliable whole-file throughput repair. Artifact 15785869370
SHA256 is `332ffb0b6ad8ff61ef5172dc5f5ce1822b9aabd2ff02e7a6399471263b71d055`.
Private stage/CPU profiling is diagnostic only and never qualifies thresholds.
The exact native byte-frame APIs and ordinary/readonly/file-buffer envelope
paths work in actual Linux JIT/executable/AOT-snapshot probes and macOS CLI
bundles; do not invent an API-availability repair. No extra CPU is admitted.

## Indexed ASCII scan candidate

The original `_ascii` Uint64 iterator stores each unsigned word in its generic
object field. A private differential probe retains the exact original predicate,
compares indexed reads over every high-bit position for lengths 0–95 and view
offsets 0–15, then measures symmetric original/indexed/unrolled orders over
64 scans of the actual 5,592,461-byte native file payload size. Local AOT original
is 118,808–120,802 us; indexed is 19,285–19,539 us. Select the smaller indexed
change, preserving mask/alignment/tail and all framing/UTF-8/error semantics.
The original case remains 4 x 64 MiB with 4-MiB chunks and the unchanged 2,000
Mbit/s lifecycle floor. Private run 47227605803 compares original/candidate/
candidate/original on one Linux host and then executes the entire original
diagnostic suite; do not treat a subset or microbenchmark as qualification.

New native-frame regression probes every word lane and final-byte/tail placement
with exact original bytes, provenance and opcode expectations. It passes before
and after the optimization; all 62 transport tests pass afterward. Existing
strict SDK UTF-8/close/error and fragmented/alignment tests remain unchanged.
Completed local companion test planning/review found no concrete behavior bug;
its nonzero-start concern is inapplicable because every actual caller uses zero.
Fresh full verification and complete hosted workflow qualification are pending.

V3 cohort 47212283056 is failed/incomplete: both programs pass partitions 0–1,
but historical reference partition 2 exceeds the original relative CPU budget
for `tcp-5-cbor-65536-1-1` / `wamp_to_mqtt`. Its actual artifact 15781019887
SHA256 is `d07080cf9b8882d2c7a730edb54cb81e7511a15779fde7fb6d20207433556676`.
No current partition-2 measurement followed the reference failure. Do not retry
or discard that failure, claim complete paired qualification, or admit V3 from
these partial results. The fixed upper cohort is independent and still running.

## Fresh buffered JSON/WebSocket file-throughput blocker — 2026-12-03

WAMP diagnostics 47215070339 / job 144642324991 on `6396224e` fails the original
`websocket_file_json_64m_dart_buffered` lifecycle floor: 1,943.424 < 2,000 Mbit/s.
All eight scenario commands exit zero; seven scenario gates pass and this file
scenario has one finding among its 38 checked workloads. All four 64-MiB
transfers complete correctly, with the original 4-MiB chunk size and concurrency
one. Artifact 15781121232 SHA256 is
`9986df822f08cc41cbce28bbc438333281ff28f55fb4ef921fe4efa928a388d8`.
The complete actual job log SHA256 is
`12fda3bfa2b2a3183f2cd18b6bb4ece8a2613055d18b929939f712e6fb1eb0c6`.

Preserve the 2,000 floor and every workload/timing/evidence rule. Reproduce the
shipped buffered path before changing behavior. Old source `28379388` reports
956 ms lifecycle / 649.006 ms data time; this run reports 1,105 / 811.998 ms.
Both report exactly 357,925,804 client WebSocket fragment-coalescing copy bytes.
This identifies a concrete optimization lead; it does not prove a cross-host
regression or justify selecting a warmer/higher-throughput retry. Local log
triage correctly identifies one performance finding; its suggested warm retry
is not accepted as a repair. Fresh complete canonical evidence remains required.

## Current verification checkpoint — 2026-12-03

Complete frozen `bin/verify` succeeds on actual source `6396224e` from 22:06:39
to 22:28:59 UTC, including Chromium/Dart2Wasm, all 3,204 captured inputs and HEAD
unchanged, with clean status before and after. Fresh same-source package dry
runs 47213894487, WAMP profiles 47215068987, strict kTLS 47215068793 and all three
ObjectBox platforms 47215069375 succeed. Fresh WAMP diagnostics 47215070339 fails as recorded above;
CI 47213894661, Codecov and the complete 101-job mutation campaign 47213895453
remain pending. The optional paired FlatBuffers condition is unchanged; its
skipped job is not an executed campaign. Fresh runtime runs close the missing
resolved-dependency provenance in the earlier tracked-input carry proof.

The fresh complete Base64 VM report passes at 99.54955% and MessagePack VM at
95.81152%, both against the unchanged 95% floor. Independent Dart inventories
retain all eight original candidate sets and match every actual current source,
test and support pin. Independent native AST scopes and complete inventories
retain 92 RawSocket / 363 WAMP production candidates and zero helper exclusions.
The actual same-run Rust dependency lock matches; the different ignored local
lock is preserved. The first native macOS WAMP batch has all 46 outcomes
independently recomputed (37 canonical assertion kills, nine compile errors),
with successful original/restored baselines and exact partition/tool/input pins.
These partial reports do not replace all 12 final reports and 24 native archives.

Private V3 cohort 47212283056 passes both strict historical artifact checks and
all 45 Linux native-runtime/ownership cases before measuring paired programs.
Observed canonical phases take about 16 minutes, so the complete 32-phase pair
campaign may exceed a single private job's outer window. A fixed second-half
cohort for original partitions 8–15 is assigned before its measurements. Every
profile still requires reference/current measurements on the same actual host,
the exact four-CPU V3 signature and identical benchmark/peer/program/native pins.
All numerical limits, workload counts and original phase budgets remain fixed.
Preserve every overlapping failure; do not select successful outcomes from
unresolved failed measurements. Only the complete independently audited union
of all 16 partitions / 32 profiles can support the additional hardware entry.
No CPU identity is admitted yet, and no private driver/workflow is ported.

## MCP overflow baseline repair — 2026-12-03

Complete mutation run 47183702767 on `7e941941` has 101 jobs: 92 success,
four failure and five cancelled. MCP shard 31/32 fails the unmutated public
example with `Direct JSON-RPC pub/sub queue overflow did not retain only the
newest event`; no mutants run in that shard. Its MCP aggregate and two incomplete
native macOS aggregates fail. Five macOS batches cancel with no allocated runner
or executed steps; GitHub annotations confirm hosted macOS ARM64 capacity exhaustion and failure to acquire a runner. Preserve this failed campaign.
Artifact 15773601661 SHA256 is
`4061c4e68b9d22838ab9a8107c3ac4845790deb5e9bfc9071a4567a8a816f34a`.
The first reporter failure occurs at 6.576 seconds; this is not a deadline repair.

A publisher ACK does not imply delivery to the separate receiving MCP session.
Controlled tests with the real MCP bounded queue/server and HTTP client hold the
third event until a non-publishing resource read, reproducing the intermediate
queue observed by the original first destructive poll. The repair awaits that
WAMP-backed read through the same MCP endpoint/session before polling. Retain all
three publications, queue capacity one, exact original newest-event/drop/remaining
and session assertions, twenty 25-ms polling intervals, fixture and command
budgets. Do not retry destructive polls until the desired event appears.

All four direct/Streamable positive/negative regressions pass after the repair;
negative cases still reject an incorrect queue. Unsubscribe disconnects the test
publisher and clears pending events on both paths. The canonical real-native
public smoke, six lifecycle/kernel regressions and analyzer pass. Complete MCP
and native CLI clean/restored baselines pass with original inventories 2,263 and
1,162 and the original 45-second command budget. Local companion findings were
reviewed against source and these checks. Production libraries, native programs,
benchmarks, numerical budgets and mutation configuration/classifier are unchanged.
The public example is a mutation support input: this change invalidates previous
MCP/CLI evidence and requires a fresh complete hosted mutation campaign.

Frozen full `bin/verify` on previous test-only source `9f493f5f` passes from
20:57:37 to 21:20:34 UTC, including Chromium/Dart2Wasm, all 3,203 captured inputs,
unchanged HEAD and clean status before/after. It does not qualify subsequent
example changes. Fresh complete verification and hosted checks remain required;
PR #139 stays draft and no additional CPU identity is admitted without complete
original-reference/current paired evidence for every profile.

## Mixed ARM64 gateway runner blocker — 2026-12-03

Fresh CI 47183610627 on `7e941941` fails gateway shards 13/16 and 14/16 at
the exact CPU-signature guard, before workload execution. Actual shard-14
artifact 15769231026 SHA256 is
`4d0f361d02ba028e15abf0a9b37748637142fb39cd49b57b4c40abad76551157`.
It identifies Neoverse V3 (`0x41/0xd84`, revision 1), signature
`a5b37f4c56129e12aa4cdd3185be47b1d04f6488210487086d874b3d3a76d5d9`.
Successful same-run shard 1 artifact 15768633978 SHA256 is
`b55f0009064dfc8d5a61937c8d6327df99ce829ad9fb9bb3bff9e979e8023a50`.
It identifies Neoverse N2 (`0x41/0xd49`, revision 0), signature
`03a218dc0d9f90ee217690880d00cdb172a76718f0b3cdc92ffeee6622601e3f`,
matching the committed hardware reference. Both have four ARM64 CPUs. Replaying
the original hardware check with the actual failing environment reproduces the
same exception. No throughput/latency/CPU/memory result exists for the failed
shards; this is not evidence that either CPU meets the other's budgets.

Keep the hardware guard and every original numerical/workload/deadline setting.
Investigate explicit original-reference-bound qualification on the actual host;
do not normalize away real CPU changes or add unproven acceptable signatures.
The separate full mutation campaign was still running during this initial hardware investigation; its completed failed result is recorded above.
All six regular MCP-library shards and their aggregate are green, but they are
library tests without the native router fixture. Only the native MCP/CLI
diagnostic campaign can qualify that repaired fixture. The original frozen
local `bin/verify` pass remains valid for `7e941941`; new source changes require
new verification.

The VM coverage job 144530658235 separately fails at 851/853 gateway lines:
`NativeTransportRuntime._trySendOwnedMessage` allocation failure (4108) and
pre-transfer fill-failure release (4125). Keep its original complete-line gate.
A private C shim links to the real native library, replacing only the owned
allocator/free/send ABI and retaining every other actual binding. Four passing
tests verify NULL allocation, exact original fill exception, exact-once cleanup,
and successful/rejected send consumption with pointer/length, byte and copy
counters. The real runtime code is unchanged; focused LCOV records one hit on
each original missing line. This focused local result is not the final hosted
coverage qualification.

After a fresh passing `bin/test-fast`, the two reviewed test-only files are
integrated. The C fixture matches every original Int32 ABI signature exactly;
all 45 combined native-runtime/error-path cases pass. New complete frozen
verification and hosted Linux coverage remain required.

The private V3 qualification retains the original numerical budget unchanged
and compares fixed original server/native source `de06a4d1` against current
programs. Control `6f02182f` overlays only the current benchmark harness; its
original dependency manifest and all server/native sources are retained. Both
normal and retention executables compile with SDK 3.14. The same current Python
peers and compiler function code serve both phases; only the compiler's source
workspace changes. Record the actual harness identity separately from the
compiled program identity and preserve both native artifacts' original manifests
and dependency locks. The controller freezes tracked sources, package graphs and
locks, verifies every original metric and preserves partial/error records.

Identity-only host selection happens before any workload. An unavailable V3
host provides no qualification, and neither does a partial profile subset. All
16 original partitions / 32 profiles require complete reference/current pairs.
The private effective CPU identity and outer investigation deadline are never
ported; original production budgets/deadlines and unknown-CPU rejection stay in
force. A static separate V3 qualification is conditional on complete audited
evidence; no new CPU is admitted yet.

## Further MCP baseline deadline — 2026-12-03

Source `5ad88298` passes quiet complete verification from 18:19:55 to
18:42:28 UTC, with actual Chromium/Dart2Wasm and all 3,198 captured inputs/HEAD
unchanged and clean status. Hosted MQTT QoS-0 now passes the integration and
unchanged benchmark gates. The next complete `bin/test-fast` baseline also passes.

Mutation run 47168801606 nevertheless fails MCP shard 12/32, job 144477613942,
at its unchanged 45-second unmutated baseline deadline, before any mutant.
Artifact 15757839584 SHA256 is
`d74159cd512315e32f021edf285d7d0bf320c72c86cbe0e91db7aee85fc4217c`.
All 1,268 completed reporter tests succeed; its final event is at 36.813 seconds,
while command startup also consumes the original overall budget. Public-example
setup alone takes 12.906 seconds. No survivor or score result is inferred.

Keep every original test, all 2,263 candidates, test concurrency two, the
20-second fixture deadline and 45-second command deadline. A local same-source
ABBA startup probe measures 4.10/4.12 seconds from source versus 2.65/2.67 seconds
with fresh kernel compilation included. This is local evidence only. Direct
FrontendServerClient ownership avoids the public compiler command's extra
process; each fixture receives a new compiler/output and current mutated source.
Actual MCP source-stack failure matching, fresh-source A/B, compiler failure and
late-start cancellation are verified by four real-process regressions. All
309 router CLI/evidence/canonical lifecycle cases pass; both full local MCP
baselines pass, with terminal reporter times 18.030 and 16.820 seconds (excluding
outer command startup). The original command budgets remain enforced.

Private same-Linux-runner comparison 47181463529 compares source/kernel/kernel/
source with the same actual shared native library, dependency graph and original
baseline harness. Its private diagnostic workflow override is not the original
WAMP qualification and must never be ported to the repair branch. Preserve all
negative controls, verify artifacts and require fresh complete campaigns after
any helper change. The stopped old mutation campaign is not a pass and cannot be
carried across its now-changed test/support inputs.

The Linux comparison now succeeds on private candidate `1813739c`. All four
source and four kernel clean/restored phases have terminal successful reporters;
all 2,263 inventory identities and original test hash sets are identical. The
native library and resolved dependency graph are shared. Source controls also
pass on this host; this does not erase the earlier timeout or imply a universal
host guarantee. Median reporter times are 25.009 seconds from source and 23.260
with fresh kernels, with compilation still inside the original budgets.
Artifact 15764240734 SHA256 is
`f309f24101f1bc5b4d302c8717bb49c729eaee184a545f03e87a4ec27d2d1d67`.
The exact reviewed implementation is integrated after a passing complete
`bin/test-fast` baseline. Only the helper, its four regressions, caller, explicit
development dependency and declared mutation support file are ported. The private
profiler and diagnostic-workflow override are excluded. [Research notes](../research/2026-12-03-mcp-fixture-kernel.md)
record the API, process ownership, controls and error provenance. Fresh complete
verification now passes on `7e941941` from 19:19:21 to 19:41:46 UTC with actual
Chromium/Dart2Wasm, all 3,201 inputs and HEAD unchanged, and clean status before
and after. Main CI/Codecov and the full 101-job mutation campaign still require
completion. No runtime, original test, inventory operator or limit changes.

## MQTT complete-frame synchronization — 2026-12-03

Fresh CI on `8c45be1d` fails MQTT QoS-0 job 144479150249 before any benchmark:
the native interleaved/fragmented ownership test uses `connect.single` after a
non-null read that contains zero complete MQTT frames. The native runtime
correctly returns `decoder.add(chunk)`; a partial CONNECT may return `[]`.
The same test already requires an empty result for a partial PUBLISH. Preserve
that behavior and all original payload, frame-count, shutdown and ownership
checks. Only the two complete-frame waits must continue for null or empty lists.
The original five-second timeout and two-millisecond polling interval stay exact.

A real socket CONNECT with its final byte withheld reproduces `No element`
before the patch. The same negative control after it fails at the original
five-second timeout, proving incomplete packets cannot satisfy completion.
A positive controlled case releases the final byte only after the actual empty
native read; both connections then complete and all original ownership/wire
assertions pass. The local MQTT suite passes 156 tests, with seven existing
Paho-dependent skips when PAHO_PYTHON is absent. GLM test planning/review finds
no concrete defect; its claim that the benchmark gate was already green is
rejected against the actual job trace and two-LCOV-only artifact. The benchmark
never starts in this failed job, so no budget result is inferred.

The obsolete quiet `8c45be1d` verification is intentionally interrupted with
unchanged inputs/HEAD and clean status, not qualified as a pass. Fresh complete
CI and quiet verification are required. Keep its full mutation campaign running;
verify every configured source, test, support, tool and native-fixture input
unchanged before carrying any successful result to the next test-only head.

That input-equivalence check now passes: all 68 unique configured Dart
source/test/support files across eight targets, all 965 shared native source
pins, every native fixture/tool and every other tracked input outside this one
unreferenced MQTT test and the two status documents match `8c45be1d` exactly.
Keep Mutation run 47168801606 and its original commit provenance; audit every
complete artifact against the eventual head. No mutation input is changed or
omitted. Fresh full CI and quiet verification exercise the repaired MQTT test.

## Strict native JSON assertion evidence — 2026-12-03

Exact source `28379388` passes the original cold-start WAMP diagnosis (all eight
scenarios / 117 workloads), package dry runs and quiet frozen-input `bin/verify`
from 17:04:02 to 17:26:50 UTC, including actual Chromium/Dart2Wasm. All 3,198
captured inputs and HEAD remain unchanged; status is clean before and after.

Full Mutation Diagnostics 47160002253 then fails native macOS core-wamp batch
0/8, job 144445745498. Both clean and restored baselines pass. Its 46 candidates
produce 33 assertion kills, nine compile errors and four strict evidence errors.
New JSON tests emit a custom allocation panic message or naked PUBLISH-variant
panics alongside other real assertions. The unchanged native audit correctly
rejects those mixed failure sets. Failed artifact 15756167606 SHA256 is
`87f0ad72a494b7e1c58706c216f6eb0c8f7a3ca7ce8a7fe9220b74ee37878825`.

Reproduce the four actual mutants in an isolated checkout with the same-run
Cargo.lock. Replace the tests' failure forms with explicit canonical assertions,
preserving the exact allocation predicate, every variant/ownership check and the
original strict classifier, thresholds and complete inventories. Prove all four
before-errors become assertion-backed kills, with passing unmutated/restored
suites, then run fresh complete verification and hosted campaigns. The stopped
incomplete campaign is not a pass. Production program bytes are unchanged by
this prospective test-only repair; retain source-qualified runtime evidence.

The isolated before/after check now succeeds with actual failed-run lock SHA256
`5371dede4aa23ae3a6962d9319f777b35ba10aabaa0c540afe54e9a82e6f3541`.
The same four complete WAMP mutant suites classify as error/error/error/error
before and killed/killed/killed/killed after. All post-change failures are
`testAssertion`, with no crash or classifier change. The allocation check uses
`assert_eq!(allocated < 16 * 1024, true, ...)`; message variants are asserted
before destructuring, so the remaining unreachable branch cannot replace the
assertion. All original field, ownership and wire checks remain. Unmutated
Core (449) and FFI (318) suites pass after restoring production sources.
The changed module is AST-classified test-only. Local GLM test planning and
review complete; source/tests reject its suggestion to add a custom message
to the new matches assertion, which would recreate the original problem.

The exact test patch is integrated after a complete successful `bin/test-fast`
baseline. All six production files covered by the exact original 979-statement
receipt are unchanged; preserve its actual report/source-scope provenance and
counts. Likewise the original cold WAMP pass remains on identical production
program inputs, scenarios, workflow and gates. Fresh full CI, Mutation Diagnostics
and quiet frozen-input `bin/verify` are still required for the repaired tests.

## Reopened follow-up — 2026-12-03

The documentation-only final head `9a130607` has a new CI failure in both
paused-body empty-DATA flood fixtures, repeated in all three attempts of
Dart VM Coverage (job 144235184374, run 47100886204). The local unchanged
fixture passes with h2 0.4.20 and fails identically with only h2 updated to
0.4.21 in an isolated ignored lockfile. Three other wire-security cases pass.
This dependency was released after the historical source qualification below.

[Upstream 0.4.21 release notes](https://raw.githubusercontent.com/hyperium/h2/v0.4.21/CHANGELOG.md)
and `recv.rs` explicitly allow one initial empty DATA frame and reset this
allowance after nonempty DATA. `proto/mod.rs` still caps penalized empty frames
at 100, with `counts.rs` rejecting the next strike. The existing 101-frame
fixture now supplies only 100 strikes. Consume the legitimate first-frame
allowance before the original 101-frame attack, keep the 49-frame positive
cases, timeout, paused body, PING processing barrier, GOAWAY code/message and
all production limits unchanged. Prove the original exact strike cap with an
isolated upstream 100-to-101 mutation, and test both dependency versions.
Do not modify the global Cargo cache or infer current passes from old runs.

The stopped 2026-12-03 frozen verify did pass the two cases with local h2
0.4.20 but was interrupted for this diagnosis; it is not complete evidence.
Focused validation now confirms the correction: all five HTTP/2 wire-security
cases pass with h2 0.4.20 and 0.4.21. A private copy of h2 0.4.21 with only
`MAX_RECV_EMPTY_DATA_FRAMES` changed from 100 to 101 makes exactly the two
flood cases fail again (3 pass / 2 fail), proving the original cap remains
observable. The upstream registry source is untouched; the attack still has
101 penalized frames, the positive cases still have 49 total frames, and the
original five-second timeout and exact GOAWAY code/message remain intact.
The minimum supported h2 version is now 0.4.21, matching the CI resolution
and the fixture's precise accounting. The companion review correctly notes
that the extra frame could mask a 100-to-101 cap change on older h2 0.4.20;
raising the dependency minimum removes that unsupported accounting mode rather
than weakening the current gate. The existing .20 compatibility check is
recorded as historical behavior, not proof of its exact boundary. Other review
hypotheses are rejected by the actual paused-body PING/GOAWAY tests and source.
No production Rust statement or benchmark/gate configuration changes.

Fresh complete local/hosted qualification remains required. The November
results below remain historical, source-qualified evidence.


Fresh WAMP diagnosis on `d536b1d3` exposes a separate remaining performance
blocker ([run 47105036092](https://github.com/konsultaner/connectanum-dart/actions/runs/47105036092),
job 144248479550). All 117 workloads execute successfully; seven scenario gates
pass. The fragmentation gate rejects only
`websocket_tls_pubsub_json_4m_native_contiguous`: data 1,974.9482 Mbps and
lifecycle 1,874.7129 Mbps against the original 2,000-Mbps floors. The verified
artifact digest is `649d5f85e0bed84750ea11cd09039fc4ff4b58b33fb205be97a0dbfb368afaf7`.
The failure is retained, with no faster-host retries or gate changes.
`bin/test-fast` now completes successfully. Fresh complete `bin/verify` is
held until this repair is concrete; the other source workflows continue.
Regular WAMP benchmarks, strict kTLS, package checks and all three ObjectBox
platforms already pass on `d536b1d3`. A separate investigation worktree starts
from that exact source; it does not qualify the original full scenarios.

## Original evidence

Merge `0a3d96e6` passes all 55 mandatory CI jobs, all sixteen gateway shards,
ObjectBox, package dry runs, kTLS validation and the standard WAMP benchmark.
Its diagnostic workflows remain red:

- WAMP run 44530794223: fragmentation and file-transfer gates each report five
  findings against unchanged 2,000-Mbps floors. Payload-mode throughput also
  crashes at the large CBOR PPT RPC (`NativeByteSnapshot.toCbor`), then times
  out. Both heavy file-transfer and RawSocket gates pass.
  Artifact 14533488631 digest:
  `31f8796d855f6d190cd6eaa62743a8563dd841862de31306e7683e01fb7a02e2`.
- Mutation run 44530794131: four native jobs fail restored-baseline validation;
  MessagePack VM/web scores are 3.1111%/88.4444% against 95%; native MCP CLI
  adjusted score is 68.9773% against 95%. E2EE web is cancelled and the full MCP
  job is still running at initial inspection. No incomplete result is accepted.
- Read-only audit: `/tmp/connectanum-master138-ci-audit-20261119.json`.
  Bounded GLM triage: `/tmp/connectanum-master138-compact-triage-20261119-result.txt`.
  These logs establish failure signatures, not an SDK regression or matched
  performance cause. Ollama's first broad triage timed out; the independent GLM
  triage completes and is checked against raw logs.

## Final source qualification — audited 2026-12-03

Qualified source: `aaabf8e75c59f1044ce361d395c7f1444aaf2f0c`.
The recorded runs completed on 2026-11-20 and were checked again on 2026-12-03.
All seven relevant workflow families succeed on their first attempts. Main CI
has 55 successful jobs and the complete mutation campaign has 101, including
all four Dart and four native aggregate gates; neither has skipped jobs.

| Workflow | Qualified source | Evidence |
|---|---|---|
| [Main CI](https://github.com/konsultaner/connectanum-dart/actions/runs/44747140624) | `aaabf8e7` | 55/55 jobs |
| [Mutation Diagnostics](https://github.com/konsultaner/connectanum-dart/actions/runs/44747157495) | `aaabf8e7` | 101/101 jobs |
| [Package dry runs](https://github.com/konsultaner/connectanum-dart/actions/runs/44747140580) | `aaabf8e7` | 1/1 job |
| [WAMP diagnostics](https://github.com/konsultaner/connectanum-dart/actions/runs/44727980355) | `8a9fbc0c` | 8 scenarios / 117 workloads |
| [WAMP benchmarks](https://github.com/konsultaner/connectanum-dart/actions/runs/44727976477) | `8a9fbc0c` | Default profiles pass; original optional campaign condition unchanged |
| [kTLS validation](https://github.com/konsultaner/connectanum-dart/actions/runs/44727983950) | `8a9fbc0c` | Strict flags and kernel validation pass |
| [ObjectBox](https://github.com/konsultaner/connectanum-dart/actions/runs/44727988866) | `8a9fbc0c` | All three platforms pass |

Both external Codecov checks pass: patch coverage is 936/963 executable changed
lines (97.1963%, displayed as 97.19%) against the unchanged 94.20% target;
project coverage is 94.83%. Check IDs are 136375557373 (patch) and 136375547989
(project). This confirms the measured SDK-adapter coverage improvement rather
than an estimated or partial upload. The regular WAMP workflow's optional
1,440-case campaign retains its original condition; its skipped optional job
is not presented as an executed campaign.

| Target | Candidates | Killed | Compile errors | Survived (equivalent) | Assertion-backed score |
|---|---:|---:|---:|---:|---:|
| `core-msgpack-vm` | 204 | 183 | 9 | 12 (4) | 95.8115% |
| `core-msgpack-web` | 204 | 182 | 9 | 13 (4) | 95.2880% |
| `core-e2ee-web` | 313 | 245 | 59 | 9 (0) | 96.4567% |
| `mcp` | 2263 | 1611 | 589 | 63 (0) | 96.2366% |
| `mcp-cli-native` | 1162 | 794 | 327 | 41 (0) | 95.0898% |

All five scores exceed the original 95% gate. Complete outcome identities match
the independently regenerated inventories; every Dart outcome log and all 130
clean/restored baseline logs have matching hashes and successful baseline
completion. All selected source/test/support pins and runner/config/equivalence
hashes match the qualified source. MCP and CLI use the same verified native
binary from this run. No shards from another commit contribute to these totals.

The original classifier counts assertion and mixed detections backed by at
least one assertion. That classifier and score calculation are byte-identical
to the PR #138 merge. Pure test-error and unknown detections do not become
assertion-backed kills. The four MessagePack functional equivalences are the
separately proven, source-bound classes recorded below; the invalid virtual
`toList` growability waiver remains removed. The browser's current 204-candidate
score is qualified by its current proof and logs, irrespective of similar
numbers in the superseded 205-candidate campaign.

Native RawSocket inventories contain 92 candidates per platform: 87 assertion
kills and five compile errors. Native WAMP inventories contain 350: 260
assertion kills and 90 compile errors. macOS and Linux both have zero survivors,
timeouts, crashes or unclassified errors, with no native equivalence waiver.
The reports certify their complete configured target inventories; they
explicitly do not certify every Rust component or overall production readiness.
Tracked native inputs and tools match the checkout. The per-run native
Cargo.lock hash is `e669ff77735db1c1bf5d8167313bf11741b05b65884c49d9fe1e65fa2a1c7631`;
the separate ignored local lock is not retagged as that CI input.

| Artifact | ID | Verified archive SHA256 |
|---|---:|---|
| `mutations-mcp-complete` | 14648147235 | `77e7d2f2c43816eb718a83ff703a403f084ad996c3f851aa091e7b5d95d40209` |
| `mutations-core-msgpack-web-complete` | 14646634742 | `9a97c25cc1b066abca86f6e529cdddfd6233bba73f592d4d1fde47e61caf2e99` |
| `mutations-core-e2ee-web-complete` | 14647542823 | `55cae679acc58c4a87d7dd5b29d9881d9765a3fed76a18516e117c8c6b97ffd1` |
| `mutations-core-rawsocket-macos-latest-complete` | 14643981407 | `22866a722419cfaca4eb09aaee23e91ef43dd81634d11e64ae6bbdfaf6b33a71` |
| `mutations-core-wamp-macos-latest-complete` | 14645565164 | `b7b6b4a6899b70e0559d24d5df7a6c871584da0ea442c6e73d16710629b7f73c` |
| `mutations-core-rawsocket-ubuntu-latest-complete` | 14644724467 | `8fcc6793af4e9599a4304a3a1df21bba204e39fe91cc42faa692b2e5199cb6c7` |
| `mutations-core-wamp-ubuntu-latest-complete` | 14645517068 | `88b4e67286cbfe6bf798f2bb0f51f2c91b224351e1786a3fb53ae65ed1dbaf09` |
| `mutations-mcp-cli-native-complete` | 14649005446 | `98beedae14fb6f0b33d9cc2e7c4c0a669d8e1b0ea6217284b1d91cbf776e98b0` |
| `mutations-core-msgpack-vm` | 14633967343 | `d00b5432ad1c874918f57b99c022a0f278f61b528dfc8201aa71574a73ce9bd5` |

The four manual workflow families retain the verified `8a9fbc0c` results:
subsequent changes affect only SDK contract tests, the MCP example smoke and
its CLI tests, and documentation. No library/native source, benchmark scenario,
gate policy or manual workflow changes between those refs. These WAMP, kTLS
and ObjectBox entry points do not execute the changed MCP example. New main CI,
package dry runs and the full same-commit mutation campaign qualify the changed
example/test support. Documentation-only follow-ups retain these source pins;
the current PR checks provide their automatic CI and package validation.

Frozen `aaabf8e7` passes complete local `bin/verify` on 2026-11-20 from
13:45:43 to 14:08:17 UTC, including real Chrome/Dart2Wasm. All 3,192 tracked/lock
inputs and HEAD remain unchanged, with clean status before and after the run.
No numeric floor, workload size, repetition, timeout, queue bound, operator/test
scope, runner label, allocator/GC/compiler default or evidence rule is relaxed.
The separate paired Linux experiment's native TLS JSON lifecycle near-miss
(1,925.994 versus 2,000 Mbps) remains in the historical record; successful
normal workflow qualification is not a universal host-performance claim.

## Working record

### Restored MCP smoke requires its service event, not any nonempty batch

Main CI run 44727893379 at `8a9fbc0c` completes all 55 jobs successfully.
Both WAMP workflows, strict kTLS, three-platform ObjectBox and package dry runs
also pass. Complete WAMP diagnostics run 44727980355 passes all eight original
scenarios / 117 workloads on its first attempt. Full MessagePack VM artifact
14625411583 has verified ZIP SHA256
`b31ecf81e2067cc80650fec761ef069f3e2c943270c4e3f1d10cb4e960db7c9a`;
all 204 outcome log hashes and input pins match the independent frozen campaign.
Its 183 assertion-only kills, nine compile errors and four separately proven
functional equivalences produce 95.8115183246% against the unchanged 95% gate.

Complete mutation run 44727972644 exposes one further failure in MCP shard 17,
job 136260932691: the clean baseline passes and all 71 assigned mutants execute,
but the restored baseline fails. Its original artifact 14632161670 has ZIP
SHA256 `96fd9c55baf2d8a3dd1a88c681ed68c1667ba510fd79711b93c5426afa2cf8b3`.
All 122 failure messages derive from one shared public-router smoke reporting
that the Streamable pub/sub batch lacks the expected service event.

The helper returns its first nonempty batch, although the four callers require
a specific service publication after independent MCP and service publishes.
The publisher batch can arrive first. Extracting the unchanged original loop
and injecting those two batches deterministically fails the new regression.
The corrected predicate waits for exactly the task ID already required by each
caller's unchanged postcondition. The original twenty polls, 25-ms delay,
request IDs, SDK deadlines, headers and direct/Streamable routing are preserved.
The overflow caller retains its original nonempty-batch behavior and every
queue/drop/remaining/newest-event assertion. No mutation-runner retry is added.

Four focused tests cover split batches, exhaustion after exactly twenty polls,
success on the twentieth poll and preservation of a transport error. All four
and all 129 real native CLI integration tests pass; focused analysis and diff
checks are clean. The small callback seam belongs to the example executable,
with no package-library API or dependency change. MCP/CLI test/support hashes
change, so a new complete same-commit campaign is required; old shard results
will not be mixed into its aggregate.

Frozen `580a599a` completes `bin/verify` at 13:25:01 UTC after starting at
13:02:09, with all 3,192 source/lock hashes and HEAD unchanged and clean status
before/after, including real Chrome/Dart2Wasm. Its complete `bin/test-fast`
also passes before the repair is transferred from an isolated checkout.
The new smoke repair postdates that frozen proof and requires a fresh one.
Local Qwen debugging/test planning/review resumes once the separate native
campaign releases its resource lease; advisory findings are verified against
complete source and actual test outcomes.

### Codecov patch coverage reproduces an SDK forwarding test gap

All local verification and the five completed current workflow families pass,
but external Codecov check 136284507056 reports 77.67% patch coverage against
the unchanged 94.20% target. This is not a pending partial upload: the workflow
uploads exactly its Dart VM LCOV; browser/application reports are retained as
artifacts. The official Codecov report API and the exact merge-base diff
independently reproduce 748/963 (77.6739356179%). Overall reported coverage is
94.47%; the patch denominator identifies the narrower issue.

Of 215 changed executable-line misses, 188 are in
`byte_frame_http_client_io.dart` (37/225 lines hit). The native receive coalescer
already has 135/135 hits. Original CI artifact 14628007728 has verified ZIP
SHA256 `9be882f2f608bac09c634b8cd21a36e4f0a03aa30b0360960575f1c3a3b5ec78`.

Seven additional contract tests exercise all fourteen real HTTP verb/URI
entry points with headers, cookies and bodies, client timeout/connection
configuration, authentication/proxy/TLS callbacks, actual sink encoding and
error events, request abort/completion, response metadata and redirect wrapping,
compression bypass and detached socket options/endpoints/close lifecycle.
They register through the existing VM WebSocket test entry point, so the
unchanged explicit fast/full/coverage launchers execute them. All 61 combined
WebSocket cases pass and focused analysis reports no issues.

The actual new LCOV hits all 225 adapter lines. Merging measured hits into the
unmodified original CI line inventory adds exactly 188 hits, estimating 936/963
(97.1962616822%), above the unchanged Codecov target. This is an estimate until
the fresh hosted upload; no threshold, ignore rule, production source or
denominator is changed. Existing mutation-selected sources/tests/support and
native source pins remain unchanged by this additional contract coverage.
That coverage-only change preserves the campaign's inputs. The subsequent
smoke correction above changes MCP/CLI support and requires a new full campaign.

Local summarization and GLM test-planning initially refuse inference while
another native mutation campaign holds the resource lease. The lease is
respected; direct source/SDK inspection and executable contracts provide the
initial review, with local companion review resumed after the lease ends. The public SDK `ConnectionTask.fromSocket` is used, preserving its
socket future and cancellation callback without mocking its final type.

### Public iterable counterexample corrects an equivalence proof

The additional audit finds a genuine counterexample to the growability waiver.
`Iterable.toList` is virtual: a valid override records its `growable` argument
and delegates to the standard conversion, preserving elements and order. A
nested readonly Map exposes this public state. Original versus boolean-mutant
encodings differ in actual wire bytes (`mode: false` versus `mode: true`), so
the earlier claim that this list/options were necessarily private is invalid.
The portable public regression fails before repair (byte 194 versus expected
192) and passes after repair. The old MessagePack 95.288% calculation is an
algorithmic result under that rejected proof, not accepted qualification.

Non-List iterables now materialize with a direct collection-for snapshot. It
consumes the iterator once and exposes neither a conversion callback nor an
allocation option to input objects. List inputs retain their existing live
iteration behavior. The unnecessary growability flag and its invalid waiver
are removed together with the virtual conversion. All 204 current generated
candidates remain inventoried; the four remaining functional-equivalence
classes are re-pinned to the current source. No operators, tests or source
locations are filtered, and the 95% gate is unchanged.

All 191 VM, 191 real Chrome/Dart2Wasm and 206 Chrome/Dart2JS codec cases pass,
including the new wire/one-traversal regression. The bounded local semantic
review confirms the callback hole and private fresh-buffer copy proofs. Its
negative-private-offset concern is rejected by actual caller induction: public
decode starts at zero, private next offsets advance through positive headers
and unsigned lengths, and every availability-guard call has positive offset
and nonnegative length. The two existing private-boundary proofs still apply.

Obsolete `9a304a08` CI 44717335301 and mutation 44717614622 are cancelled;
the `52b103c0` campaign's four queued aggregate jobs are also cancelled.
Completed raw evidence is retained. Fresh complete current-source campaigns
and frozen `bin/verify` remain required; no cancelled run is treated as green.

### Complete earlier mutation unions independently audited

All 97 execution jobs at `52b103c0` pass; four final GitHub aggregate jobs
were queued before the later correction superseded the run. A separate checkout independently
regenerates each complete inventory. The unmodified checked-in merger audits
every downloaded original shard, raw outcome log, assertion classification,
baseline/restored-baseline digest and source/test/support/config identity.
Every ZIP digest matches its GitHub artifact metadata. The original same-run
Linux library is only hashed locally; its manifest, full Rust source pins,
build features/defaults and dependency-lock digest are verified. Its unchanged
SHA256 is `bc1c121766d97a2d5e1e068c7446961c6a31e014c6ddd3446f10c9539cefa7fa`.
These portable evidence audits do not rerun Linux native code on macOS or replace
the required current-commit GitHub qualification.

- Native CLI: all 16 shards / 1,162 candidates; 794 assertion-bearing kills,
  327 compile errors, 41 survivors and no equivalences. The 835 viable mutations
  yield 95.0898203593% against the original 95% gate. No kill is a pure test error
  or unknown failure. Audited report SHA256:
  `2c1c49134930778457f19d29f1ded8ca731619b423bd89953bf254301f8ab830`.
- Full MCP: all 32 shards / 2,263 candidates; 1,611 assertion-bearing kills,
  589 compile errors, 63 survivors and no equivalences. The 1,674 viable mutations
  yield 96.2365591398% against 95%, with no pure-error/unknown kills. Report SHA256:
  `04f25fa4e21bd09c330f66fc20a41299c09601c1afdc942f20b32010785f5830`.
- MessagePack browser: all eight shards / 205 candidates; 182 assertion kills,
  nine compile errors and 14 survivors, including five then-configured
  equivalences. The adjusted assertion calculation yields 95.2879581152% against
  95%; one equivalence is later disproved above, invalidating its qualification.
  No error/mixed/unknown kills occur.
- E2EE browser: all eight shards / 313 candidates; 245 assertion-bearing kills,
  59 compile errors, nine survivors and no equivalences. The unchanged metric
  yields 96.4566929134% against 95%, with no pure-error/unknown kills.

All 14 CLI and 49 MCP source/test/support pins match current `9a304a08` bytes.
Its changed native library and full workflow conclusions still require their
actual fresh campaign. No inventory, gate, classifier, equivalence justification
or original evidence is changed by these additional read-only audits.

### Frozen 9a304a08 verification and complete WAMP gates

The actual complete `bin/verify` passes from 10:13:17.762264 to
10:38:14.125746 UTC. All 3,191 input hashes, HEAD and clean status remain
unchanged, including real Chrome/Dart2Wasm. The normal WAMP diagnostic workflow
[44717600688](https://github.com/konsultaner/connectanum-dart/actions/runs/44717600688)
passes all eight original scenarios and 117 workloads on its first attempt.
Artifact 14620707462 has verified ZIP SHA256
`078b608da3a6190ac5edbf8cd25887353ac86f2de8a18d8ba9ff20d013f41d5c`.
Every summary row has workload and gate exit code zero. All 36 checked-in WAMP
scenario and policy files are byte-identical to merge `0a3d96e6`.
Regular WAMP 44717596346, strict kTLS 44717604963, all three ObjectBox platforms
44717609881 and package dry run 44717335495 also pass on the same commit.
Main CI 44717335301 and complete Mutation Diagnostics 44717614622 remain
pending; no incomplete aggregate score is accepted.

The initial paired investigation 44716920600 fails before measurement because
the detached baseline checkout lacks the ignored workspace lock. The corrected
helper copies the exact bootstrapped lock and enforces it for both workers.
Run [44717987869](https://github.com/konsultaner/connectanum-dart/actions/runs/44717987869)
then completes all four alternating baseline/candidate campaigns with frozen
sources, executables, locks, workloads and policies. Mean WebSocket file lifecycle
Mbps improves 2,636.24 to 3,035.94 CBOR (+15.16%), 2,705.07 to 3,028.69 MessagePack
(+11.96%) and 2,222.18 to 2,511.73 JSON (+13.03%). RawSocket controls vary -5.00%,
-8.93% and +0.25%. The six profiles retain every original byte count, iteration,
concurrency and chunk size; no runtime/compiler defaults change.

Its subsequent complete diagnostic run passes seven gates and retains one
native TLS JSON contiguous lifecycle finding, 1,925.994 below the original
2,000-Mbps floor. All eight workload commands complete successfully. Artifact
14620289257 has verified ZIP SHA256
`ceaca5cd4d1d86f4008de4cc1834ca2add868645a45f3e5568a9c0039424377b`.
Both this investigation and the normal passing PR workflow use Xeon 6975P-C-class
hosts. This residual additional measurement remains recorded; the normal run's
first-attempt success is not a claim that every hosted measurement will exceed
the floor. No faster-host retry, changed gate or host selection is used.

### Fresh Linux coverage and bounded SDK receive buffers

All 55 main CI jobs pass at `52b103c0`; its full mutation campaign remains
incomplete with no failed jobs at the latest inspection. Fresh native coverage
run [44705776522](https://github.com/konsultaner/connectanum-dart/actions/runs/44705776522)
passes the original Cargo and all 23 Dart FFI groups against frozen production
sources. Artifact 14615519326 has verified ZIP SHA256
`1e4c9fe984a8f6ce078b1d0b2c191147ab4569217ab5ec6b02dc0e9f2abf73c0`.
Combined actual macOS/Linux counts cover all 979 original MQTT statements.
Changed Rust sources use exclusively fresh counts. Four wholly byte-identical
sources retain their historical measured reports. The original 781 Core-lib
statement keys, original source archive and exact unchanged statement bytes
remain verified, with an independent unchanged-block mapping check.

The complete ReadBuf/alphabet candidate still fails 11 metrics on Xeon 8573C
in run 44706039812. Artifact 14615258699 has verified ZIP SHA256
`61cb4af865cab33a32cbe4aab5b0a90abf58400ace30491f040a03abeae5e33f`.
All eight workload commands complete; five gates pass. Fragmentation, file and
heavy file lifecycle/throughput findings remain actual failures.

The [SDK receive path](https://github.com/dart-lang/sdk/blob/3.14.0/sdk/lib/_http/websocket_impl.dart)
copies multi-part message bytes at FIN. A new synchronous bounded adapter gives
the SDK one privately owned native frame for eligible complete messages. It
retains original headers/payload slices and flushes exact originals for controls,
invalid headers, EOF, errors, oversized inputs and bookkeeping limits. Existing
SDK validation and original JSON provenance remain authoritative. Already
contiguous binary messages bypass the allocation. All 54 focused tests pass,
including real SDK backing-pointer identity, invalid-text close ordering,
fragment/header splits, pause/cancel, compression and subprotocol behavior.

The focused VM coverage report executes all 135 coalescer source lines. Client
analysis exits successfully with its existing 15 informational lints; all 29
package-publishing/proof controls pass. The bounded local review's proposed
stale-header issue is unreachable: every `flushPending` sets permanent
passthrough, so parsing never resumes with that state. Original malformed-header
split and prompt-forwarding tests cover this path. Native finalizer ownership
belongs to the backing buffer, independently of the metadata Expando.

Frozen alternating local comparisons retain the six exact original 64-MiB Dart
file profiles. The final candidate's mean WebSocket lifecycle Mbps increases
4.24% CBOR, 1.63% MessagePack and 1.93% JSON; RawSocket controls vary between
-3.04% and +1.76%. These small local changes are not hosted qualification.
An intermediate synchronous-hashing integration regresses and is removed;
its failed comparison remains available. No hashing dispatch or buffer-retention
change from that experiment is included.

Investigation run [44716920600](https://github.com/konsultaner/connectanum-dart/actions/runs/44716920600)
alternates baseline/candidate on the original six file profiles, then executes
all eight original diagnostic scenarios on the same default hosted runner.
All workloads, gates, timers and production runtime/compiler defaults remain
unchanged. This investigation branch is separate from PR #139; final current-ref
verification and the complete seven-workflow inventory remain required.

### Remaining EPYC findings and measured buffer costs

Frozen `52b103c0` completes `bin/verify` at 08:29:55 UTC with all 3,185
input hashes, HEAD and clean status unchanged. Its regular WAMP, kTLS,
three-platform ObjectBox and package dry runs pass. Complete WAMP diagnostics
44699790883 on EPYC 7763 report 15 findings: twelve fragmentation metrics,
one JSON file lifecycle metric and two 256-MiB RawSocket lifecycle metrics.
Artifact 14612946770 has verified ZIP SHA256
`6d998815262b56e1b1d02ded5b5d166ede3ba39a5b4747966cb963c842a46f53`.
The failed measurements remain distinct from the earlier passing hosts.

Unqualified user-space profiling run 44702026411 uses original workload
parameters, separate plain/sampled runs and frozen bundles/sources. Its
artifact 14613602977 has verified SHA256
`67f4e7d9a20f96033df1fe44db4ee40508439e0016604a89b04e3e5f288ac25a`.
On Intel Xeon 8573C, the fragmentation profile includes 1.56 seconds under
buffer acquisition's initialization; RawSocket payload construction consumes
4.18 seconds inclusive. These are measured costs, not a matched EPYC speedup
or qualification result. GNU gprofng uses clock sampling with hardware events
disabled, following children without compiler or kernel-security changes:
[primary manual](https://www.sourceware.org/binutils/docs/gprofng.html).

WebSocket payload reads now fill an empty pooled Vec through safe public Tokio
`take(len).read_buf` APIs, rather than zeroing the entire destination before
overwriting it. The original frame length, timeout scope, mask/control handling
and retained ownership remain. A regression fails before and passes after;
Pending, exact frame boundaries, masked sizes and partial/stale reads are covered.
All 435 Core tests pass. The alphabet fixture uses native String repetition
with identical bytes, sizes and timing boundaries; all 66 runner tests pass,
as do independent exact 4/64/256-MiB comparisons.

Qwen reviews and GLM judgment are advisory. GLM's oversized-buffer overread
claim is rejected against Tokio 1.54.1's bounded `Take::poll_read` implementation
and fourteen independent oversized-capacity cases retaining the next frame.
Its EOF owner-leak concern is covered by the existing Drop implementation and
the new partial-read recycle test. No unnecessary zeroing is restored.

Fresh complete Cargo and 23-group Dart FFI coverage measurements pass on macOS;
the instrumented library SHA256 is
`65b734f367673bda5c727ed51a4d3a34421763987cfd18d567ad4984de8aa37e`.
Fifteen original Linux-only MQTT statements require a fresh Linux measurement,
currently pending. The proof retains all 979 original statements; original Core
statement locations are checked byte-for-byte against a checksum-pinned archived
source with a monotonic one-to-one map. Changed source files receive only fresh
counts, and historical records apply solely to wholly byte-identical sources.
Do not qualify the new implementation until this proof and all workflows pass.

### Complete local verification and coverage ownership

The quiet frozen `bin/verify` at `840e144c` passes completely from
06:40:45 to 07:05:03 UTC: all 3,185 source/lock hashes, HEAD and clean status
remain unchanged. Real Chrome/Dart2Wasm also passes (Client 2,844 tests and the
20 existing native-only skips). All five additional workflow families on that
same commit pass: both WAMP workflows, kTLS, three-platform ObjectBox and package
dry runs. Main CI and the complete mutation aggregate remain unqualified.

Main CI's VM coverage job 136136750515 fails only component ownership: the
new shared validator is present in both MCP components, while the existing
checker requires exactly one owner. Its required-source entry and every
mutation scope remain. Coverage assigns it solely to the stricter 98% library
component, keeping the CLI entrypoint at its unchanged 93.4% floor. No floor,
required source, operator or test is removed; the exact-one-owner checker is
unchanged. A real-policy regression fails before and passes after the fix.

The checksum-verified CI artifact 14611972292 has ZIP SHA256
`9b99a99fbd3867516ba57130dd37ad5b20247b62e3259b1b3c7b400b32c73176`.
Replaying its identical LCOV bytes with the corrected policy passes all gates:
library 1,692/1,703 = 99.354%; CLI 2,188/2,217 = 98.692%. The production sources
and measured hit counts are unchanged. All 26 coverage-tool, 95 mutation-runner,
87 script-contract and 24 package-boundary tests pass (one existing host skip).
A fresh final CI run is required; the old red job is preserved as evidence.

### Complete component manifests and full WAMP pass

The next frozen verification at `7d918b38` keeps all 3,185 inputs unchanged
and detects a missing component assignment: `mcp-library` intentionally covers
all MCP library sources except the CLI entrypoint, so it must also contain the
new shared validator. The module is added to both its mutation source list and
matching coverage component; existing CLI/full-MCP scopes remain intact.
No source exclusion, floor, operator or test is removed. The inventory guard
also retains the newly added router smoke-evidence test in both full suites.
All 95 mutation-runner tests now pass (one existing host-specific skip), as do
the remaining six tooling suites. Earlier tooling suites passed in the full
run; the current complete frozen verification still remains outstanding.

Complete WAMP diagnostics run 44685867822 at `f25b8de9` passes all eight
original scenarios, including every fragmentation, buffered/heavy file and
large RawSocket floor. It runs on an AMD EPYC 9V45 host, distinct from both the
older EPYC 7763 failure and Intel matched study. Its artifact 14607200587 ZIP
SHA256 is verified as
`3bbae2a3cb05070abbd84e9a77eb57bdb03b30c4da19cafc29134b70c7e43dbe`.
The regular WAMP workflow, kTLS, all three ObjectBox platforms and package dry
runs also pass at that revision. Preserve the older hardware observations;
main CI, complete final mutation scores and final local verification remain
pending. The global component-config hash changes, so final mutation receipts
must be collected again rather than reusing an old aggregate.

### Frozen verification and heterogeneous-runner findings

The quiet frozen `bin/verify` at `f25b8de9` fails in one package-boundary test
with 13 subcase failures. All 3,185 tracked/source/lock hashes and HEAD remain
unchanged; the rejected receipt is
`/tmp/connectanum-diag-frozen-verify-f25b8de9-20261120/receipt.json`.
The static test still searches for validators and messages in their previous
CLI file. It now preserves each original invariant in its actual source file,
asserts the module import, definitions and CLI delegation, and retains public
package-boundary checks for the shared module. All 24 boundary tests pass.
The token-audited production validators and their mutation scope do not change.

Complete WAMP run 44684683569 at `760bcc9a` remains red: ten native TLS
fragmentation findings, WebSocket JSON file lifecycle 1,895.396 Mbps, and native
256-MiB RawSocket JSON/CBOR lifecycle 1,781.405 / 1,706.214 Mbps. Five complete
scenarios pass, including heavy file transfer. Artifact 14606561889 ZIP SHA256
is verified as `c3700f179867dc6095a740804fccaf4e01b91acc1c7bdd4e368ae65f68456378`.

This runner is AMD EPYC 7763 (Azure), whereas the passing matched file study is
Intel Xeon 6975P-C (KVM). The library's production Rust sources match apart from
test-only changes, and both use the original AOT worker. The earlier matched
study therefore establishes an optimization on its host, not universal hosted
qualification. Preserve the AMD failures and investigate their hot paths;
do not select faster runners, relax floors or change the canonical loads.
Final verification and all workflow families remain pending.

### Final receive-order regression

The local architecture audit identifies the abort/Close ordering as worth an
additional SDK comparison. A real raw-server reproduction shows the baseline
SDK sends 1002 for an incomplete malformed text followed by Close, whereas the
candidate sends 1007 early. The adapter now remembers the first UTF-8 validation
failure and raises it only before complete message delivery, at the SDK's
original text-validation boundary. Close, invalid headers and EOF before FIN
retain their own SDK handling; complete invalid text still closes with 1007.
The paired real SDK regression passes, as do all 39 focused WebSocket cases.
This is a Dart-only change: the freshly measured six Rust coverage source pins
and all original MQTT statement identities remain unchanged.

Two additional real transport probes pause before receipt / after the first
message, then close the peer with three large messages pending. Both preserve
all three eager payloads in order. Their source and output are retained under
`/tmp/connectanum-diag-json-byte-paused-close-repro-20261120.*`.

### Complete large-JSON receive path

The actual native WebSocket writer emits two small metadata fragments before
its large argument continuation. Early prototypes missed that path and are
retained as rejected/incomplete measurements. The final candidate stages bounded
metadata, retains the original SDK framing/control/HTTP/compression code, and
uses its byte accumulator only for eligible uncompressed JSON. Standard strict
UTF-8 validation retains SDK close 1007; original wire text/binary provenance,
custom decoder behavior and eager text-payload ownership have regressions.
See [the ownership/design record](../wamp_json_byte_transport.md).

All 37 focused WebSocket cases and 77 codec/ownership cases pass. The new native
borrow API has release-on-success/error tests and public SDK ABI tests. The first
broad client invocation was rejected: native runtime-reset suites require their
existing per-file isolation. The first development `bin/test-fast` also exposes
an App-Lab supervision fixture failure during concurrent builds; no final
verification is claimed from either run. A quiet final `bin/verify` is pending.

Linux investigation run 44682963542 compares three full AOT bundles on one
runner with the same frozen native library and original four 64-MiB file loads.
Baseline/borrowed/full-receive WebSocket JSON lifecycle medians are
1,504.5 / 1,213 / 944.5 ms. All four full-receive samples clear the original
2,000-Mbps floor (2,263--2,368 Mbps); RawSocket JSON, CBOR and MessagePack also
clear it in every sample. This is matched investigative evidence, not the final
complete diagnostic workflow. Artifact 14605223270 has verified ZIP SHA256
`c2356cd0cffdfb2065a8093f8018f4029acba9e5f5fc378f7ae9b4b14eb7276d`.

Fresh current-source Cargo coverage and all 23 separate real Dart FFI
test groups plus the build step complete successfully with frozen inputs. The changed FFI
source's MQTT pin is refreshed from those measurements; all 58 original FFI
statements and all 979 original MQTT statements remain covered. All 89 native
transport/profile cases also pass with their required per-file isolation.
The App-Lab case passes three direct repeats without a deadline change; the
initial failure remains rejected evidence, and no production fix is inferred. Local Qwen/GLM review proposals are checked against actual SDK contracts:
acquire errors do not establish a borrow, release is called exactly once,
encoded lengths use checked arithmetic, and empty complete messages require
their own provenance entry. Unadapted text stays under SDK UTF-8 validation.
The proposed double-callback path is precluded by the fragmented-header guard
and empty payload loop; no unverified finding changes the protocol.
Final frozen verification and all seven workflow families must
still qualify one final source revision.

### Complete-inventory feedback on 2026-11-20

The old `0095bf40` artifacts are downloaded for all 32 MCP and 16 native CLI
shards, with every archive checked against its GitHub digest. MCP records
1,614 kills / 589 compile errors / 102 survivors / three errors; native CLI
records 800 kills / 327 compile errors / 80 survivors. Six CLI kills have only
test-error evidence and earn no assertion credit. The original 95% policy
remains unchanged. Local copies are retained under
`/tmp/connectanum-diag-0095-mcp-all-artifacts-20261120`.

Shared CLI validators now live in `src/cli/router_hosted_client_validation.dart`.
An analyzer-token audit verifies ten moved functions differ only in their
names. Thirteen duplicated state checks call the same invariant, preserving
their original diagnostics. The original production files remain in every
source scope and the new module is added to all affected mutation/coverage
lists. Complete current CLI generation is 1,162, including every operator;
the reduction from 1,207 comes from those repeated checks. Its full aggregate
score is not yet claimed. The new module's complete 73-mutant campaign passes:
50 assertion kills, 23 compile errors, no other outcomes, clean/restored tests.
Evidence: `/tmp/connectanum-diag-cli-validation-module-complete-mutations-20261120`.

The positive option oracle now asserts that argv boundary violations are CLI
failures rather than uncaught RangeErrors. Successful real HTTP exchanges
assert against unexpected MCP protocol/format rejections; transport, process,
native and deadline errors retain their original behavior. Three previously
error-only stateless-factory replays now have strict assertion evidence. The
three argv replays also pass with strict assertion evidence against the full
1,162 inventory. Each uses clean/restored baselines and an unchanged native
library. The earlier missing-value replay is retained as a rejected error-only
result: `completes` propagates its Future error, so the final oracle explicitly
asserts the public argv-boundary contract instead.
The standalone declaration/evidence tests are also added to both complete
MCP/native-CLI inventories. A real compatibility template expansion and an
unconfigured compatibility session add missing public-path coverage. All
1,253 focused MCP/CLI/evidence cases pass after correcting the new template
test to use the public resource-content List shape.

The complete local native WAMP campaign at `5ec2288e` inventories all 350
mutants: 259 assertion kills, 90 compile errors and one unclean result, with
zero survivors/timeouts. Deleting Publish dispatch reaches the two allocation
regressions' generic variant panics. Their exact expected variants now use
assertion oracles, with storage/pointer/allocation assertions retained. The
strict selected replay passes and all 433 Core tests pass. Preserve the red
full receipt at `/tmp/connectanum-diag-cbor-bounded-native-complete-20261120`;
the corrected replay is `/tmp/connectanum-diag-cbor-publish-variant-native-strict-replay-20261120`.
A complete final hosted campaign is still required.

Linux studies use a separate unqualified investigation branch, full executable
bundle fingerprints (including the AOT shared object), unchanged canonical
4x64-MiB workloads and alternating comparisons on one runner. Run 44675290073
confirms the borrowed-encoding/private-envelope path reduces JSON coalescing
from 357,918,020 to 3,908 copied bytes, but gives only about 9% throughput gain.
Run 44675950598 combines that path with private binary coalescing: CBOR/Msgpack
lifecycle medians are 1,060/1,028 ms, compared with 1,181.5/1,122 ms controls;
WebSocket JSON remains 1,441 ms. Run 44676815245 compares both controls with a
public Latin-1 String decoder; its extra WebSocket gain is only about 1%, so
that decoder is not adopted. All original final workloads and budgets remain
unchanged. The remaining JSON receive cost is being investigated in isolation.

`bin/test-fast` completes successfully during this development interval. Its
inputs were not frozen while the CLI changes were being developed, so it is
not the final qualification receipt. The final quiet, frozen `bin/verify` and
all relevant hosted workflows still remain outstanding.

A fresh isolated worktree starts at fetched `github/master`; the user's original
worktree and unrelated mutation-runner history are unchanged. Initial bootstrap
and `bin/test-fast` complete successfully (43 passing suite markers, final
zero-copy worker suite 11/11). Native isolation omitted both schema JSON files
and 42 binary FlatBuffers fixtures; compile-time and runtime fail-first tests
now cover copying and tamper detection. A real lazy echo handler reproduces the
WAMP PPT crash before carrier materialization; all eight new transport/mode/codec
cases pass afterward. The first native campaign is retained as a rejected
missing-binary-fixture run. Full native and MessagePack inventories are running. Qualifying source/test/tool files and original
policies will be fingerprinted for each accepted run; rejected/interrupted
experiments retain their separate evidence.

### First repair evidence

- Native fixture v2 now compiles and restores all 60 WAMP baseline tests. Its
  complete 402-mutant inventory remains red: 207 assertion kills, 117 errors,
  69 compile errors, six survivors and three timeouts. The audit remains strict;
  crashes/timeouts do not earn assertion credit. Raw evidence is retained at
  `/tmp/connectanum-diag-native-wamp-v2-20261119`.
- The six survivors comprise a redundant empty-slice copy guard, eager CBOR
  payload decoding guards, an OR/XOR-equivalent integer assembly loop and two
  unreachable null match arms already precluded by map admission checks.
  Reader timeouts come from corrupt progress/index updates. Standard checked
  slice/byte readers and explicit allocation/progress assertions are next.
- WAMP regression now uses the actual lazy benchmark echo handler. Original
  CBOR PPT fails with `NativeByteSnapshot.toCbor` then RPC timeout. Materializing
  internal carriers before PPT/wire conversion passes eight workload cases and
  four additional byte-exact RPC cases with nested 64-KiB binary values whose
  results remain independent after input mutation and session closure.
- MessagePack has a real stateless portable backend shared with production
  fallback and VM/Chrome tests. A one-shot iterable fails on the original JS
  delegate-then-retry path; selecting portable encoding before consumption fixes
  it. All 202 Chrome cases pass. A BigInt reference checks signed/unsigned word
  pairs around +/-2^53 and representative high/low boundaries on both runtimes.
  Complete VM v4 inventory: 205 selected, 196 viable, 182 assertion kills and
  14 survivors, raw assertion score 92.8571%, still below the unchanged gate.
  Candidate equivalence proofs are reviewed separately; no unproved waiver or
  changed kill classifier is accepted.
- MCP CLI positive tests assert completion. The real-router response proxy now
  exercises wrong status, session-header and body diagnostics; all 404 HTTP and
  option cases plus 118 native-router cases pass. A bounded protocol oracle
  asserts one resource-notification poll and aborts unexpected repeat requests,
  so corrupt filter mutants cannot hide behind a five-second polling timeout.
- Original full MCP job finally completes at 18:55 UTC: 2,308 selected, 1,719
  viable, 1,227 conventional kills, 492 survivors (470 CLI), raw strict score
  70.8551%. Complete artifact 14564173801, SHA256
  `e0dab1634d60f1cfadc8a7838bcf0990cfcfc6618fba281f8ab449e587790957`.
  Its existing test scope omits native CLI integration; add those tests without
  removing any existing source/operator/test or relaxing deadlines.
- File IO profiling alternates both methods over identical 64-MiB inputs, four
  reads each, six measured rounds: readInto median 109,015.5 us versus owned
  read buffers 52,962 us (individual ratios 1.83--2.18). This is exploratory,
  not hosted throughput qualification. The owned-buffer regression fails on
  original code, then all 98 file-transfer cases pass after eliminating the
  extra destination copy. Partial-read assembly, reopens, EOF, cancellation and
  error cleanup preserve the original chunk and backpressure contracts.
- Local GLM review completes. Its proposed negative-boundary correction is
  rejected: -2^53 + low is inside the range for low >= 0, independently proved
  by BigInt tests on VM/JS. Its map-cast warning is precluded by the marker/type
  guard, glob on a missing directory returns an empty iterator, and decode input
  is a buffered Uint8List rather than a consumable stream. Broad local-model
  requests timed out or hit output limits; bounded tests/arithmetic reviews work.

No source is pushed and no final workflow qualification is claimed yet.

### Reviewable checkpoint

The full local MessagePack VM v5 run completes all 205 mutants and passes the
unchanged adjusted 95% gate at 95.2880%, preserving raw score 92.8571%, all 14
observed survivors and five independently checked source-hash-pinned functional
proofs. See [the proof record](../msgpack_mutation_evidence.md). No crash/timeout
classifier, numeric budget, operator scope or source range changes.

The full MCP target retains all existing sources/tests and adds the native CLI
integration it previously omitted. Existing MCP cases retain the five-second
per-test default; the added integration file declares its existing native CLI
20-second timeout. Clean/restored full MCP baselines pass with all 2,308 mutants
still inventoried and the native binary unchanged. CLI-native deadlines stay
20 seconds per test and 45 seconds per complete command sequence.

Slow diagnostics now partition complete inventories: eight web shards each,
sixteen full MCP shards and eight native CLI shards. Original 60/360-minute
job deadlines and 45-minute Rust deadlines remain unchanged. One same-run
ffi-test artifact is checked against source, toolchain, dependency lock and
binary identity in every native shard and its independent aggregate. Tests
reject missing/replaced native artifacts and missing unchanged receipts, along
with existing duplicate/incomplete/tampered inventory/log/source/test cases.

Focused checkpoint checks: 62 native WAMP tests, 99 file-transfer tests, 202
Chrome codec cases, 404 CLI HTTP/options cases, 118 native CLI cases, complete
MCP baselines, native mutation tooling and 114 mutation-runner/CI execution
contracts (one existing host-specific skip). Final full bin/verify and hosted
all-workflow qualification are still outstanding. The first hosted checkpoint
is an explicit draft, not a claim that all diagnostic targets are green.

### Hosted checkpoint findings

Draft PR #139 at `2fe7337a` retains the complete diagnostic scope. MessagePack
VM and all eight browser shards pass. WAMP run 44598752416 completes all eight
scenarios: the PPT crash is gone, but fragmentation (nine findings), buffered
file transfer (four) and heavy RawSocket lifecycle (one) still miss unchanged
2,000-Mbps floors. Artifact 14568525535 SHA256:
`78fd8a8afcda067373345b104bcdd46e6f7d3165973c1b0c4f08c5a2bd75cd88`.

The hosted full MCP baseline exceeds its original 45-second command deadline.
The full native integration is now scheduled first and independent Dart test
file isolates overlap at concurrency two. A local matched complete run is
27.26 seconds serial, 21.86 seconds at concurrency two, and 19.46 seconds with
the native file first. All files, assertions, mutation inventories, five- and
20-second per-test timeouts and the total 45-second deadline remain unchanged.
This timing is exploratory until hosted qualification completes.

Two frozen-input full verification attempts are retained: the first reveals
four missing serializer helper manifests and obsolete exact workflow-upload
counts; the second passes those and detects the test-only allocator module
changing a historically coverage-pinned MQTT source. Move that observer under
WAMP's test module and restore `ct_core/src/lib.rs` byte for byte. The exact
historical coverage-hash assertion remains intact. No final green claim yet.

The CLI-native baseline also times out in the checkpoint: its separate HTTP,
option and native processes consume 11.44, 2.13 and the remaining 31.43 seconds.
Use the existing single Dart test-command mode for this target, with two
independent test-file isolates and native first. Preserve all three files and
20-second per-test / 45-second whole-command limits. The original assertion,
load/error/timeout classification code is untouched; concurrent test-file
reporter evidence uses the same fully completed command classifier as full MCP.

Overlapped clean/restored baselines pass locally for full MCP (2,308 selected)
and CLI-native (1,207 selected), both with unchanged native binary receipts.
The concurrent real-reporter regression confirms assertion/mixed failures,
error-only failures, elapsed test deadlines and abrupt process exit retain their
original strict classifications. The focused local review identifies no verified
correctness defect: every execution/listing path builds the validated command;
config bytes and recorded commands already bind independent shard auditing.

### Native progress, strict batching and JSON input ownership

The complete local RawSocket repair run preserves all source/test/tool inputs
through clean, mutant and restored phases: 92 generated, 87 strict assertion
kills, five compile errors, zero survivors/errors/timeouts. Shared portable
sendfile result/progress handling replaces duplicated host-specific loops;
only the actual syscall signature remains platform-specific. Kernel counts,
EOF, explicit file offsets, interruption and permanent error identities retain
coverage. The existing zero-survivor gate remains per host; no cross-host OR
waiver is introduced.

Complete WAMP v3 records 241 assertion kills, 76 compile errors, 12 errors and
two survivors (331 total). The failures identify unchecked header slicing,
a pointer-derived test offset lacking a preceding ownership assertion and a
custom UNREGISTERED test panic. Safe range access and standard assertion
oracles address those cases; a populated generic payload test checks the last
unexercised helper against independent wire encoders. All 426 native Core tests
pass afterward; complete post-fix mutation evidence is still required.

Three hosted native jobs exceed their original 45-minute deadlines. Complete
inventories are now distributed across four RawSocket/eight WAMP batches per
host with unchanged 30-second mutant/180-second build limits. Every batch
retains clean/restored full test inventories and its complete pinned candidate
inventory. The independent aggregate regenerates that inventory, rejects
missing/duplicate/tampered evidence, reclassifies raw logs and requires zero
survivors with no errors/timeouts. Original whole-component users retain their
95% API; diagnostics explicitly use `--require-all-killed`. One same-run Cargo
lock is shared across batches and their per-host aggregates. Dynamic binary
fixtures are hash-bound alongside the schema/TLS fixtures. Real tiny Rust
fixtures verify both narrow target batches and all original test deadlines.

New E2EE tests preserve preflight-validated plaintext/ciphertext when an
application key policy replaces arguments, and authenticate a typed XSalsa
payload above the legacy wrapper's one-MiB cap. All 169 browser cases pass;
focused, explicitly partial counterexample replay kills three former survivors
with assertion evidence. Full-inventory browser qualification remains required.

Actual JSON file CPU samples identify the String-to-byte conversion. The
native String accelerator fills one native ASCII input allocation and reuses
the existing owned-output decoder; explicit app byte/String decoders and the
generic fallback stay authoritative. All 65 browser JSON / three native
boundary tests pass, including Unicode outside the encoded span, malformed
canonical input, independent mutable results and explicit release. Four
alternating matched canonical local runs improve WebSocket data median
1,068.733 to 980.729 ms and lifecycle 1,146 to 1,071 ms; these are exploratory
Mac observations, not hosted floor qualification. A separate event-loop pacing
candidate is rejected after poorer measurements and is not shipped. Temporary
VM CPU instrumentation and profiling subsets remain outside the branch.

The superseded hosted checkpoint is cancelled after its completed artifacts
are retained, freeing runners for the current source. PR #139 remains draft;
no merge or release is authorized for it. All numeric policy JSON files,
workloads, serializer/security matrices, queue bounds and GC defaults remain
unchanged. Final quiet `bin/verify`, review and complete final-head workflow
qualification remain outstanding.

### Checkpoint f604 hosted results and ordinary MCP success oracles

Checkpoint `f604a27e` publishes the native repair and complete native batching.
Its WAMP run 44615131514 still fails fragmentation, buffered file transfer and
heavy RawSocket lifecycle floors. Artifact 14574519151 SHA256:
`2ca9dedffe4cf7a761289396e94ee2104389dd7ff2d3f1e20a6e245692852190`.
All eight workloads execute; the same 2,000-Mbps floors are retained. The native
String adapter alone does not qualify the affected paths. Final optimization
and hosted proof remain outstanding; no successful WAMP claim is made.

Core browser coverage at `a4d6dd92` reports 177/182 MessagePack codec lines,
97.253%, below its unchanged 97.29% floor. Pairing each legal width and exact
byte-data reader removes the unreachable invalid-width branch. A real Chrome
probe now covers 178/182 (97.8022%). A complete 205-candidate VM mutation run
passes again at 95.288%, including clean/restored baselines and the same five
revalidated hash-bound functional equivalences. Final hosted coverage is pending.

MCP partial results reveal a test-oracle gap: the standard `completes` matcher
forwards deliberate CLI `StateError` validation rejections as test errors. The
success helper now explicitly asserts that a valid exchange is not rejected by
that product validator. Other exception classes and deadlines retain their
original classification. A completed child exit 255 is treated as a public smoke
rejection only with explicit unhandled MCP/example-smoke stack evidence; compiler
exits, signals, missing assets, unclassified failures and any nested timeout still
fail setup. All 20 classification-boundary tests pass. Focused replay detects the
former WAMP-metadata setup failure with ordinary assertion evidence, while the
strict runner classifier is unchanged. This is a partial counterexample replay,
not full-target qualification.

A SHA256-pinned fixture retains all 208 real public-router HTTP exchanges and
exact CLI output. Fast protocol regressions check every baseline request/output,
single-response faults, exact rejection diagnostics and cleanup-only behavior.
The native integration cases remain intact; every target executing the new CLI
suite explicitly snapshots/hashes the compressed fixture. The full current CLI
inventory is being replayed independently to identify remaining negative cases.
Complete final-head MCP/native/browser campaigns and quiet bin/verify remain
required; PR #139 stays draft.

The hosted RawSocket batches expose colored compiler diagnostics rather than a
new native survivor: three actual `error[E0277]` build failures on each host
contain ANSI escapes from GitHub's `CARGO_TERM_COLOR=always`. Every native
campaign and restored command now explicitly requests `CARGO_TERM_COLOR=never`
before capturing raw evidence. The strict classifier, phase/status checks and
zero-survivor policy are unchanged. All 57 native tool tests pass; a current
raw batch under an inherited `always` environment remains to be replayed.

The first complete fast CLI replay is diagnostic only: all 1,207 disjoint
candidates are retained (697 detections, 327 compile failures, 183 survivors).
This configured CLI-only target omits no test from its own inventory but does
not replace the mandatory native/full MCP aggregates. Of the 148 previously
non-assertion/undetected partial native cases, 71 now have fast-test detections.
Further regressions observe actual owned HTTP clients even when idle, retain
original infrastructure exceptions and reap leaks after recording the failure.
They add the existing 1,024-page catalog boundary and procedure-only/topic-only
metadata cases. No source/operator or native suite is removed and no deadline
is extended. Final complete-native/full-MCP scores remain unqualified.

The complete MCP/CLI inventories now use 32/16 disjoint hosted shards rather
than 16/8. This preserves every configured test, source and operator and each
original 60-minute job / 45-second command / five- or 20-second test deadline;
full native sessions are still exercised for every assigned mutant. The same
independent full-inventory aggregates require all shards, reclassify raw logs
and enforce the original 95% threshold. Partitioning reduces total per-job work
instead of extending any execution deadline. No release workflow is dispatched.

Current local controls pass: 451 fast CLI tests, 20 child-smoke classification
boundaries, clean/restored full MCP and native CLI baselines (2,308 / 1,207
inventoried mutants), and 117 mutation-runner/CI contracts (one existing skip).
The RawSocket batch replay under inherited `CARGO_TERM_COLOR=always` now has
20 assertion kills, three compile failures, no errors/timeouts, clean evidence.
The proxy enforces its existing one-poll oracle before forwarding, so an
unexpected empty upstream SSE wait cannot masquerade as mutation evidence.

Native full-frame and deferred JSON binding now use the SDK's fused UTF-8/JSON
decoder, retaining normalization, strict malformed-input handling and ownership.
All 1,895 binding cases pass on VM and real Chrome/Wasm, including BOM/nonzero
offset views, large strings, Unicode/surrogates, binary markers, malformed UTF-8,
trailing data and retained decoded values after input mutation. A matched AOT
microcomparison reduces 16 four-MiB decodes from about 80 to 31 ms; this is not
hosted throughput qualification. Canonical native JSON pub/sub comparisons and
a separate file-write backpressure experiment remain exploratory. The earlier
fused JSON encoder prototype was slower and is not shipped. No temporary CPU
profiling code, pacing timer, allocator setting or GC override is included.


### 20 November: completed-product oracles and measured native candidates

The b6 checkpoint's WAMP diagnostic run 44628365501 completes all eight scenarios;
six pass, including both heavy cases. File-transfer RawSocket JSON lifecycle,
WebSocket CBOR/MessagePack lifecycle and WebSocket JSON data/lifecycle still miss
the unchanged 2,000-Mbps floors. TLS JSON fragmented pub/sub lifecycle and TLS
CBOR contiguous pub/sub data/lifecycle also remain below that floor. Retained
artifact 14581311683 SHA256:
`b2fd5b6a00b845dbb69c714555d49846731ea192dc4884640ef69e885dd9bb0f`.
This is a failed checkpoint, not final qualification.

Hosted MCP shard 26 times out its clean baseline without test failures. Ten
new positive metadata cases repeated complete native CLI sessions. Preserve all
ten names and operation assertions, but lazily capture four completed transcripts
by response shape; each non-wrapped capture rewrites count/list/get together and
asserts all three responses and final session deletion. Sessions remain sequential,
with original test concurrency and deadlines. Clean/restored full-MCP baselines
pass locally with all 2,308 source/operator candidates inventoried. That baseline
predates the final extra declaration/header controls and must be repeated.

Compatibility proxies preserve discovery/nested paths and assert initialization,
negotiated subscription/poll session identity and consumption of a delivered
resource update before forwarding another SSE poll. Completed exit-255 public
smoke errors have narrow product/frame oracles; nested infrastructure exceptions,
signals, compiler failures and ambiguous HTTP 500 responses retain setup-error
classification. An eligible HTTP 500 needs a separate pure, valid catalog/server
construction to fail with ArgumentError/FormatException. No network callback is
invoked or operation retried. The runner's strict classifier is untouched.
All 146 boundary controls pass. Six selected product counterexamples pass
full-native replay with clean/restored controls and unchanged native artifact
receipts: empty event-buffer removal, form elicitation rejection, default/explicit
completion capability validation, generic API pagination and request-state type
validation. All 2,308 candidates are inventoried per replay; these partial
replays do not qualify the complete target score.

Recorded real-protocol tests also preserve existing content when a resource adds
an entry or annotations, reject structurally unchanged rereads and reject invalid
publication topic/acknowledgement/id fields. All 47 recorded protocol cases pass.
Four former CLI survivors (`a3c82f7a61103289efa6`, `c7007c2ac721df42cd3f`,
`ffdfa55db8119f918cb9`, `8315b0addef074d0785e`) now have strict assertion kills
with clean/restored controls, complete 1,207-candidate inventories and one selected
counterexample per replay. These are partial replays, not whole-target scores.

The b6 main CI VM coverage job reports a test casting an already decoded public
PPT Event argument to TransferableTypedData. The regression now inspects owned
binary wire arguments, retains packed-byte equality before and after public
access, and checks both decoded positional/keyword values. The focused case
passes. No production PPT behavior is changed.

`bin/test-fast` completes successfully before the native production change.
A new segmented CBOR allocation regression fails beforehand with a 131,072-byte
scratch allocation. Standard serde borrowing from a complete current segment
removes that allocation; split values retain the standard IO-reader path. Reader
position, bounds, malformed/all-split and pointer/encoding checks remain in scope.
All 429 Core tests then pass. No custom CBOR validator or frame flattening is added.

The FFI's canonical base64 engine uses pinned base64 0.23.1 SIMD with runtime CPU
dispatch and the same padded standard alphabet/strict decoding configuration;
other architectures retain its scalar standard engine. The official
[SIMD engine documentation](https://docs.rs/base64/0.23.1/base64/engine/simd/struct.Simd.html)
was checked. An exact dev-only 0.21.7 reference independently checks every length
through 1,024, large inputs, vector/tail boundaries, invalid bytes in every lane,
padding/discarded bits and independent mutable FFI ownership. All six base64-filtered
FFI tests pass. Earlier four-round canonical local comparisons show RawSocket JSON
file data median 377.344 to 292.8 ms, WebSocket JSON 830.581 to 751.803 ms;
borrowed-only TLS CBOR contiguous pub/sub data 1,376.458 to 858.45 ms. These Mac
observations select candidates; final-source Linux/hosted qualification is pending.
TLS read-ahead, extra drain barriers and other slower prototypes are rejected.

Local advisory review finds no verified production defect after checking its
suggestions against the actual split-value tests, outer progress guard and strict
base64 differential controls. Five of six historically pinned MQTT source files
remain byte-identical; the FFI import changes the sixth. Fresh actual FFI coverage
retains all 979 covered MQTT statements. The first collection is invalidated by
a concurrent MCP test edit and explicitly discarded. A second frozen-input
Dart FFI collection and the complete instrumented Cargo workspace pass, including
all 429 Core / 310 FFI unit cases. The changed FFI file's 58 original statements
are covered exclusively by fresh measurements; source-record extracts for five
byte-identical files retain the historical Linux evidence. The original proof
and archives stay immutable. The new current-source inventory and regression
require exactly the same six files, the exact original statement mapping and
979/979 coverage, verify byte-for-byte extraction and recompute both measurement
channel counts. No historical hashes, statements or thresholds are waived.

Before readiness: complete current-source native/MCP/browser diagnostic campaigns,
run quiet frozen-input `bin/verify`, and
require every workflow family on the final head to pass. PR #139 remains draft;
no merge or release is authorized.

All 67 checked-in budget/scenario files are byte-identical to freshly fetched
`github/master` (`0a3d96e6`), which is contained in this branch. Local current
coverage-receipt validation passes, with all 29 packaging/tooling tests also
passing before the final additional scope/channel assertions. The final focused
receipt audit passes those stricter assertions. Complete hosted qualification
and quiet `bin/verify` are still pending; publishing this checkpoint is not a
readiness or all-green claim.


### Follow-up checkpoint: remaining current-source diagnostics

Checkpoint `e3bbb70a` passes three ObjectBox hosts, publishing dry runs and the
regular WAMP profile workflow. WAMP diagnostics run 44644466139 still fails;
artifact 14588213397 SHA256
`5067160ba2c9b3e14e465db494cd96554a8de0a2f56ad48c4eef153ad6f2db1a`
retains all eight scenarios. RawSocket JSON file lifecycle and native contiguous
CBOR now pass. Remaining file lifecycle rates are WebSocket CBOR 1,986.57 and
MessagePack 1,774.78 Mbps; WebSocket JSON data/lifecycle are 1,468.78/1,216.70.
TLS native JSON contiguous lifecycle is 1,954.92; fragmented JSON data/lifecycle
are 1,610.98/1,475.43 and fragmented CBOR lifecycle is 1,820.67 Mbps. Every floor
remains 2,000 Mbps. This checkpoint is not qualified for readiness.

The local frozen `bin/verify` at e3 is explicitly interrupted after 3m38s when
newly completed b6 artifacts reveal two further product-oracle classes. No file,
head or clean-worktree status changes during that attempt, but termination with
SIGTERM is not a passing verification. The e3 mutation run is cancelled as
superseded; useful completed b6 diagnostics remain available. Repeat complete
verification after the remaining changes are selected.

Completed valid example calls now recognize the specific input-response object
validation and missing generic API-list tool errors, with the same private smoke
frame and nested-infrastructure exclusions. Pure declarations cover both default
and positive limits, auto/explicit capabilities and valid resource templates.
All 166 classification boundary controls pass. Three additional full-MCP selected
replays (2,308 inventoried each) detect input-response validation, missing API-list
tool and positive event-buffer limit rejection; a fourth detects template-registry
rejection. All clean/restored baselines pass and native binary receipts stay
unchanged. These are partial counterexample replays, not complete campaign scores.

Rejected metadata batches now enforce the existing no-following-request assertion
before forwarding another native exchange. Both forwarding modes have mock
upstream coverage; all ten positive metadata cases remain and pass. The original
slow b6 metadata counterexample times out. At e3 it is assertion-killed locally
in 37.776 seconds; early enforcement reduces that to 25.432 with the same full
native CLI test scope, 1,207-candidate inventory, original 45-second command
limit and clean/restored controls. No test case or native exchange before the
injected rejection is removed.

Strict kTLS run 44644478764 fails because the Azure Linux 7.0.0-1020 kernel
advertises `espintcp mptcp` but no `tls` ULP. Artifact 14588500788 SHA256
`058cd76fd88f6978f93c69f8eab1e8bf6699e800d379bed55202997e6cdbe2f6`
confirms both require/enable flags remain 1. The runner now loads the TLS module
when absent and verifies that it is advertised before executing the same strict
HTTP/2 workload. There is no userspace fallback or skipped kTLS qualification.
The [kernel TLS interface](https://docs.kernel.org/networking/tls.html) requires
setting the TLS ULP on an established TCP socket; runner preparation precedes
that unchanged production handoff. Hosted confirmation is still required.

Remaining work is WAMP WebSocket file/TLS-fragmentation throughput, complete
current-source MCP/native/browser campaigns and final quiet `bin/verify`.
All numeric policy, workload, source/operator inventories and original deadlines
remain unchanged. No merge or release is made.


### Further diagnostic evidence (20 November)

Strict kTLS run [44649902504](https://github.com/konsultaner/connectanum-dart/actions/runs/44649902504)
passes at `0095bf40` after loading the runner's TLS kernel module. Both strict
flags, the workload and its gates remain unchanged.

The completed b6 mutation run has 101 jobs: 62 pass and 39 fail. Both native
complete gates pass on Linux/macOS. MCP/native CLI aggregates reject incomplete
or incompatible shard evidence and do not establish a full campaign score.
MessagePack browser aggregation is complete but reports 181 assertion kills,
15 survivors and nine compiler rejections, with the same five historical
functional proofs: adjusted assertion score 94.7644%, below the unchanged 95%.
Artifact 14589479693 SHA256
`19956d39ebafd775c989b9b31ed0b7d6f64b29de4b2319bd14f1ffe2f22b4acb`
is retained locally with its checksum verified.

A new public serialization regression covers a nested iterator updating a later
entry in its enclosing List. The original encoder visits live List entries;
an unnecessary List snapshot loses that update. Independent expected wire bytes,
decoded values and one traversal are asserted. All 204 MessagePack browser tests
pass. Selected browser replay `61e6321a7eaf430d5d53` inventories all 205 original
mutants, assertion-kills this counterexample and passes clean/restored baselines.
This is a selected replay; the full new browser score remains pending. Local
advisory review was checked against the actual assertion/log: its claim that a
snapshot could pass contradicts the observed `updated`/`before` failure.

Additional exploratory performance candidates are rejected: unmasked vectored
continuation writes do not improve JSON file throughput and regress cleartext
fragmented scenarios; copying JSON String input through Utf8Encoder is slower.
A Sonic parser prototype also shows no macro gain and is not shipped. Its
[checked APIs and UTF-8 policy](https://github.com/cloudwego/sonic-rs) and
[borrowing contract](https://docs.rs/sonic-rs/0.5.11/sonic_rs/struct.LazyValue.html)
were inspected; no alternate JSON parser, compiler CPU flag or new dependency
is added to the production change. Original budgets/workloads stay identical.


### Current native and protocol repair checkpoint

The `0095bf40` WAMP mutation batches on both hosts expose the same remaining
non-assertion failure: replacing `Read::read` with `Ok(1)` makes `read_to_end`
report false progress forever. The regression now asserts the zero-length read
contract immediately before the original drain, retaining every earlier assertion
and the original 30-second native deadline. The full 358-candidate inventory is
retained; the selected counterexample is assertion-killed, with clean/restored
baselines and frozen source receipts. Linux artifact 14593751223 has SHA256
`ba080efbca3b7acfc5af8ab916b3cdfa155c8e947ee7318bbbace820c9ed6dc4`;
macOS artifact 14594276511 has SHA256
`f3f4ec742d75db13eb05a7846374866b80ea804e2124800606b10a6ac347740c`.
This is a selected replay, not a full current-source campaign result.

CBOR cross-segment validation now retains one shared suffix allocation, using
standard serde validation and a 64-byte stack preview for short split metadata.
Payload slices reuse that validation storage; the public raw frame retains its
original segments. A fail-first regression observes 131,072 allocated bytes for
a 65,576-byte wire frame before this repair. The corrected path asserts total
allocation at most wire size plus 16 KiB, exact payload bytes and original raw
segment pointers. Existing aligned borrowing/allocation tests remain unchanged.

TLS preserves Ring's exact ordered cipher-suite IDs, key exchange groups,
signature verifier mappings, RNG and key provider, replacing only each available
cipher-suite implementation with AWS-LC for the same suite ID. Rustls explicitly
supports [mixing provider components](https://docs.rs/rustls/0.23.45/rustls/crypto/struct.CryptoProvider.html).
No TLS version or negotiated algorithm is added or reordered. The first explicit
process provider remains authoritative. HTTP/3-only initialization is tested in
a fresh process; every supported TLS 1.3 suite has bidirectional Ring interop,
record-boundary, ALPN, application-data and corrupt-tag rejection coverage.
All 432 Core tests, the new HTTP/3 process regression and three serializer
integration tests pass. The six pinned MQTT production sources remain unchanged.

The native canonical base64 String path uses public synchronous
`Dart_StringToUTF8`/`Dart_IsError` callbacks inside the documented
[Handle FFI scope](https://api.dart.dev/dart-ffi/Handle-class.html).
The scoped copy is consumed before return; decoded bytes have independent native
ownership. Only entirely ASCII strings take this path; Unicode contexts and older
native libraries retain their tested scalar fallback. Actual UTF-8 bounds are
checked before slicing. All ten focused Rust FFI cases pass, including malformed
canonical forms, vector boundaries, ownership after input changes/free, missing
APIs, invalid ranges, empty storage and missing nonempty API storage. Three Dart
native tests pass with both the new and old native libraries. All 65 recorded CLI
protocol controls pass, including empty and null catalogs and missing responses.

Matched exploratory four-round comparisons select the native candidates:
cleartext CBOR 4-KiB fragmentation data median 665 to 594 ms; TLS JSON/CBOR
medians improve about 10--12 percent. With the same new native library on both
sides, the public-API String worker reduces WebSocket JSON file data median
874.35 to 700.34 ms, while RawSocket JSON remains 391 to 392 ms. These are local
candidate comparisons, not hosted floor qualification. CPU profiling is kept
outside the product and qualifying runs. Local advisory reviews find no verified
new correctness defect: pre-existing SNI fallback is outside this change; serde
rejects incomplete values before advancing, offsets remain original absolute
positions, TLS 1.2 is disabled by the unchanged feature set, and the Dart mutation
fixture is always nonempty. No new waiver or relaxed classifier is introduced.

Remaining work: complete current-source hosted mutation campaigns and all WAMP
floors, finish quiet frozen-source `bin/verify`, then audit every workflow/check
on one final commit. PR #139 remains draft; no merge or release is authorized.


### Frozen verification and remaining hosted failures

Commit `892f19cd` completes local `bin/verify` successfully in a quiet run from
02:30:14 to 02:53:18 UTC. All 3,178 tracked/untracked input and lock hashes,
committed head and clean worktree status remain unchanged throughout. Chrome and
Dart2Wasm run successfully. This qualifies that exact checkpoint; subsequent test
and kTLS fixture repairs require another final frozen verification.

At the same checkpoint package dry runs, all three ObjectBox hosts and regular
WAMP profiles pass. WAMP diagnostics run 44661260682 clears all native TLS
fragmentation floors. Artifact 14596735743 has verified SHA256
`68afa476dd598d6284ada71dd2e65fa459c73e74a40dd350ee72cee17fe3482f`.
File lifecycle rates remain RawSocket JSON 1,833.889, WebSocket CBOR 1,771.851
and MessagePack 1,934.670 Mbps; WebSocket JSON data/lifecycle are
1,397.605/1,170.929. Heavy 256-MiB native RawSocket JSON RPC lifecycle is
1,992.100. Every corresponding floor remains 2,000. The new host is an Intel
Xeon 6973P-C; the previous host was AMD EPYC 9V74. Unmatched hosted rates do not
establish a candidate gain. A separate branch captures explicitly unqualified
Linux CPU profiles; it does not alter any qualifying workload or policy.
The uninitialized coalescing prototype gains only about one percent in matched
MessagePack file data timing and is not adopted.

Isolated kTLS run 44661270856 exposes the dual-provider ambiguity in its Linux-only
test fixture before reaching the unchanged strict workload. The server fixture
now explicitly uses the same Ring provider as its existing client, with the same
safe default protocol versions and every original assertion. Production provider
selection and both strict kTLS flags remain unchanged; hosted confirmation is
required. The HTTP/3-first process regression remains separate.

The full `0095bf40` MCP shards expose two residual non-assertion counterexamples:
`isNotification: !hasId` losing its negation, and the default `includePubSubTools`
selection becoming false. Artifacts 14596036000/14596476233 have verified SHA256
`ffb1a895658d0ce526da13b92e3a3b8d0af9820f43bdbf43dbbe5519695b4688` /
`623e474c237a5e10aa7cc6fa9b0d6e1ef1cc19afd8b36df83fc249e8a9ff6c5f`.
Tests now assert response/error/result Map shapes and required collection
cardinality before their existing casts, matches and selections. Completed child
missing-response/missing-declared-tool signatures additionally require an
independent public in-process server initialization and actual tool-catalog
assertion. Only its explicit TestFailure corroborates the product defect;
unknown parsers/tools, other exits, missing corroboration and nested infrastructure
errors remain unclassified setup errors. No runner kill classifier is changed.
All 1,242 MCP, native CLI and evidence controls pass. Both selected full-inventory
replays retain 2,308 candidates, assertion-kill their counterexample, pass
clean/restored baselines and preserve the same native binary. These are selected
replays rather than final campaign scores.

Four canonical-base64 Dart tests pass with both new and old native libraries.
The new direct ABI control actually invokes the optional native String entry
point and public VM callbacks when present, including an embedded NUL context
and Unicode fallback. The official Dart 3.14.0 Linux SDK's JIT/AOT runtimes both
export Dart_StringToUTF8/Dart_IsError; this proves symbol availability, not which
path a particular benchmark worker used. Local reviews are advisory: suggestions
to loosen exact signatures or widen accepted error types are rejected. The
returned Object preserves its runtime type, and existing dedicated schema tests
cover schema behavior beyond this catalog-presence probe.

Current blockers remain final hosted file/heavy floors, complete current-source
mutation scores, hosted kTLS confirmation and final frozen verification after
these further repairs. PR #139 remains draft; no merge or release is made.


### Bounded CBOR preview and strict counterexample evidence

Strict kTLS passes again at `1cc12182` in run
[44665881303](https://github.com/konsultaner/connectanum-dart/actions/runs/44665881303).
The original kernel-module preparation, both strict flags, workload and gates
remain unchanged. A third full-MCP counterexample, `cb5614cb5c1a0e66c710`
(`request.isNotification` becoming true), has the same missing-response failure
as the earlier negation mutant. The existing new guards assertion-kill it in a
selected 2,308-candidate replay, with clean/restored baselines and the same native
binary. Full campaign scores remain pending.

The CBOR cache's manual preview progress introduced an arithmetic mutation
failure: baseline passes, while `filled += count` becoming `-=` panics with
subtraction overflow. A direct isolated regression reproduces that failure before
repair. The preview now writes into a bounded standard Cursor over its 64-byte
stack buffer; prefix subtraction uses checked arithmetic. Partial writes are
intentional when that concrete slice-backed Cursor reaches capacity; write_all
would incorrectly reject a large input segment. No alternate validator is added.

A new public parse regression uses both complete and byte-split metadata prefixes,
an aligned 64-KiB argument block and 4-KiB-fragmented 64-KiB keyword arguments.
It retains exact raw pointers/bytes and requires the aligned argument pointer to
remain borrowed, with total allocation no greater than kwargs wire size plus
16 KiB. Existing allocation/pointer tests remain unchanged. Both changed early
exit conditions fail this regression through assertions, without arithmetic
panics. All 433 Core tests, fresh-process HTTP/3 and three serializer integration
cases pass in the candidate worktree and the main worktree.

The complete current native WAMP inventory contains 350 mutants after replacing
manual operators with standard bounded IO and checked subtraction. All current
operators/source locations remain inventoried; no filter, waiver, timeout or
threshold changes. Three strict selected campaigns (preview break 17/350, prefix
break 182/350 and false progress 1/350) are assertion-killed with clean/restored
baselines, complete raw/filtered inventories and frozen source receipts. They
are partial counterexample proofs, not a complete native score. Local review's
partial-write concern was checked against the concrete bounded Cursor and the
passing split-prefix/pointer regressions; no hypothetical generic writer is used.

The broad Linux profile is explicitly interrupted after collecting its original
source-mode data; artifact 14599495462 has verified SHA256
`117d9ddcfd2e819c2fe4eb1830d5202d2e03dd1fcf5aeba95123ead19668d3f8`.
A subsequent focused, unqualified profile retains four exact canonical Dart
file workloads, with every original byte count, repetition, concurrency and
chunk size unchanged. Both source and AOT profiling complete in run 44667850793;
artifact 14598164101 has SHA256
`950d510cb95c3fbdbed983e9d24395e8df4d32f2d12e2d6e84f1883ebda1fdea`.
These profiles do not qualify throughput gates; investigation and final full
workflow verification remain outstanding.


### Further December blockers and isolated investigations

The D536 VM coverage job 144260045722 passes both repaired h2 security tests,
then fails the existing HTTP/3 UTF-8 header contract. http 1.6.0, released
1 December, [changes String header-value conversions to ASCII only](https://raw.githubusercontent.com/hyperium/http/v1.6.0/CHANGELOG.md).
Changing only the ignored local lock from 1.5.0 to 1.6.0 reproduces the failure.
The native test helper now supplies existing UTF-8 value bytes to HeaderValue;
the focused real Dart wrapper passes with the same invalid-name/control-byte
checks and original payload cases. No dependency downgrade is used.

MCP shard 5 (144249572171) times out in its unmutated baseline: 1,285 tests start,
1,284 complete without assertion failures, while public-example startup consumes
13.898 seconds and the full CLI suite reaches 38.232 seconds after cold startup.
The global deadline remains 45 seconds. Instrumented private startup diagnostics
will identify the critical path before any production change.

The canonical AOT, same-host ABBA JSON parsing comparison (47111800695) improves
contiguous TLS JSON lifecycle median from 1,391.54 to 1,770.60 Mbps (+27.24%).
The complete 117-workload run still rejects eleven fragmentation metrics on the
AMD EPYC 7763 host. Its original floors, workloads and failures are retained.
The ABBA helper omitted the explicit throughput policy, so its successful default
counter checks are not throughput passes. Further matched runs apply that exact
policy. Artifact 15723558713 has SHA256
48e62e8c607a8d7a2617144b3854ec150d8b4ddc81f539567caa4157d1e4ae1d.
A bounded rustls application-record read hint reproduces five 4-KiB socket reads
before repair and two after, preserving initial reads, handshake behavior and
the 18,437-byte application buffer bound. Three focused regressions pass; actual
throughput and complete final-source coverage remain pending.

The corrected private MCP trace run [47122322244](https://github.com/konsultaner/connectanum-dart/actions/runs/47122322244)
passes both clean and restored baselines within the original deadline, but has
little cold-start margin: clean machine time 37.361 s, public-example setup
13.361 s, of which main and all selfsmokes take 3.007 s. Restored machine time is
31.590 s. Artifact 15730567263 SHA256 is
0c24ace1cfb7cbeae7030ceeb85fb75d67fc1ae36993a9cff4f5abd1ea472967.
The earlier private trace run rejected an invalid baseline-only plus shard
invocation before any tests; it provides no startup evidence and is not qualified.

The SDK's [Dart 3.14 run command](https://raw.githubusercontent.com/dart-lang/sdk/3.14.0/pkg/dartdev/lib/src/commands/run.dart)
performs package and native-hook preparation before executing the source. Its
[command parser](https://raw.githubusercontent.com/dart-lang/sdk/3.14.0/runtime/bin/main_options.cc)
handles disable-dart-dev in the launcher rather than passing it as a VM tuning
option. A candidate test-helper path invokes the same public source directly
with the existing prebuilt native library and explicit workspace package config.
Source compilation, the OS process, every public selfsmoke, readiness, shutdown,
20-second startup guard and 45-second mutation budget remain. The original
canonical dart-run lifecycle path remains an explicit separate regression; both
paths and the full CLI/evidence tests pass all 309 cases locally. A same-host
ABBA comparison is pending. No AOT snapshot, precompilation or shared interpreter
is introduced. Local advisory review is verified against the actual passing
source runs; its package-resolution warning is handled explicitly, and its
claimed 10-second startup guard is incorrect (the original guard is 20 seconds).
The HTTP pooling hypothesis is rejected before production changes: the original
zero-idle client already reuses the observed connection. Its settings stay intact.

The obsolete D536 automatic CI run is cancelled after preserving its real
HTTP/3 failure and confirming the isolated byte-value repair. Its still-running
jobs occupied hosted concurrency needed for the paired MCP investigation.
Cancellation is not a pass; final complete CI remains mandatory on repaired source.

The bounded TLS read-hint comparison [47122667738](https://github.com/konsultaner/connectanum-dart/actions/runs/47122667738)
is complete and not qualified: all 117 workloads execute, six scenario gates pass,
three lifecycle metrics remain below 2,000 Mbps. They are native TLS JSON 4-KiB
fragmentation 1,988.411, native TLS CBOR fragmentation 1,891.223 and buffered Dart
WebSocket JSON file transfer 1,910.573 Mbps. All original policies are applied.
The Intel Xeon Platinum 8370C host's canonical AOT ABBA medians show TLS fragmented
JSON +8.13%, CBOR +3.63%; other cases vary in both directions. No universal gain
or all-green claim follows. Artifact 15732750253 SHA256 is
cd6d9393afa93c1a5f528a1ac7c67a1288af5cb383f1864146cce846b2b84c53.
The next unqualified profile uses the default automatically built AOT worker and only these
three exact original workloads, keeping every parameter. It does not replace the
required subsequent full 117-workload qualification.

The MCP [same-host ABBA run 47124010333](https://github.com/konsultaner/connectanum-dart/actions/runs/47124010333)
completes all four clean/restored baseline pairs. Original invocation clean-machine
median is 23.812 s; direct-source median is 21.875 s (-1.937 s, -8.13%). Warm
restored medians vary 20.174 vs 20.824 s, so no universal speedup is claimed.
All fifteen mutation source hashes, test hashes, runner/config, 2,263 candidates
and the native binary are identical; only the declared startup support hash
changes. The 45-second execution deadline and concurrency two remain. Historical
final AAAB evidence also contains exactly 2,263 MCP candidates; 2,308 belongs to
an earlier checkpoint, not a required current inventory that has been removed.
Artifact 15731784901 SHA256 is
d76cbef31110162dbd2fe44117efec2ec1be745730f583649e73a9ad72bce546.
The helper and explicit canonical lifecycle regression are selected, with no
private tracing or investigation workflow/tool in the PR. Missing-library calls
through both entry paths return the same exit 64 and loader diagnostic. The
full current-source mutation campaign and final quiet verification remain required.

Audit correction: the December WAMP comparison helpers omitted an explicit worker
argument, which selects automatic AOT compilation, not source execution. Actual
logs for all four ABBA rounds and all eight canonical scenarios confirm that
mode. Earlier December source-mode descriptions are corrected above. The default
worker mode and all policies were unchanged; these remain genuine failed
canonical AOT investigations. Each ABBA round rebuilt its worker from identical
Dart sources/default compiler settings. The receipt froze sources, libraries and
driver, but not those temporary generated bundles, so it is advisory performance
evidence rather than an identical-worker-binary proof. Future native comparisons
freeze one common AOT bundle per side and verify the actual embedded libraries
and runtime override as well. The pending three-workload CPU run also uses the
canonical automatically built AOT worker.

The obsolete D536 mutation campaign is cancelled after preserving its known clean
baseline timeout and completed artifacts. The selected startup change has both
paired hosted and real local contract evidence. A subsequent complete 101-job
campaign on repaired source remains required; no score is inferred from cancelled
shards. This also frees hosted concurrency for remaining performance diagnosis.

The refined fixed-AOT CPU profile (47127622588) excludes worker compilation and
keeps its complete bundle frozen. Artifact 15734875463 SHA256 is
262b205047ab2973eedf9a9777e103248df42d4f567f73c877107c1aa34e9429.
The preceding automatically built profile (47126078929, artifact 15732563565,
SHA256 adb7a25c29f60f5730a2c7a15ce81b97975b2ea4a6c50c40b69d3582ed5daade)
includes compiler samples and must not attribute those to the data path. These
are CPU investigations, not green throughput qualification.

A further TLS buffer-reuse regression fails before change (3 pass / 1 fail):
a second active 16-KiB record still receives a 4-KiB destination. The candidate
reuses the existing bounded allocation while reads make progress, then shrinks
to the original 4 KiB on EOF/error when no partial bytes remain. Initial reads,
partial-record preservation, both original buffer caps and post-handshake shrink
remain. All four regressions, 247 Rustls, 14 Tokio-Rustls, 446 Core, 318 FFI and
four integration cases pass. The original source provenance guard passes.
Advisory concerns are checked against source: resize to a smaller length does
not zero data; shrink_to remains necessary to release capacity. The original
code also retained allocation after discard until the next read, so adding
shrink in discard would undo active reuse rather than preserve an old invariant.
The pending/error path is the unchanged Tokio adapter's actual idle signal.
A same-host paired comparison with frozen AOT bundles and observed native-library
map hashes precedes any selection; no idle-memory or workload bound is enlarged.

The integrated local checkpoint now includes the isolated HTTP/3 byte-value fix,
MCP startup helper/canonical lifecycle regression, segmented JSON parsing/tests
and bounded active TLS buffer reuse/tests. Only production sources, regressions
and provenance hashes are copied; private workflows, profiling, trace prints and
matched helpers remain outside the PR. The current checked-in MQTT receipt is
intentionally pending replacement from fresh real macOS/Linux measurements.
Its same six sources and exact original 979 statements remain mandatory. No
old measurement hash will be relabelled; a subsequent receipt-only commit and
quiet complete bin/verify precede publishing this source. Throughput candidate
qualification and all final workflow families are still outstanding.

The active-buffer investigation [47130742665](https://github.com/konsultaner/connectanum-dart/actions/runs/47130742665)
completes successfully on unselected AMD EPYC 9V45. All four explicit original
24-workload policies pass; both AOT shared objects are byte-identical and actual
native map hashes match the respective frozen libraries in 25 processes per
round. The separate canonical command passes all eight scenarios / 117 workloads
on its first attempt. Artifact 15739195047 SHA256 is
51c5586d875c2862029adedf3fa1ab5bb6a6d35d552e958c43465e2d6f6a680c.
Paired rates are mixed, including regressions and substantial variation in
unchanged controls; no uniform speedup or cross-host causal inference is claimed.
The new [record-buffering note](../research/2026-12-03-rustls-record-buffering.md)
documents the functional vendor change and its bounds, separately from historical
observer-only source claims. This is not yet a final-head all-workflows pass.

Integrated macOS Cargo and all original Dart FFI coverage groups pass at frozen
455351b8, from 14:51:54 to 14:55:24 UTC. HEAD, every captured tracked/lock input
and clean status remain unchanged. The matching Linux collection uses the exact
same native/MCP sources and dependency lock; its completion is still pending.
All 781 original Core MQTT statement lines still map byte-for-byte and monotonically.
The final full 979-statement receipt awaits all four actual fresh reports.

Final local advisory concerns are checked rather than accepted as findings: the
kwargs mapping includes marker_start (the complete preceding prefix), and split/
whitespace kwargs tests cover slice_or_copy. A u16 record length cannot be 16 MiB
and the explicit min retains the application cap. Rust String header values are
already UTF-8; as_bytes does not introduce invalid UTF-8. Both real startup modes
and complete baselines already demonstrate that the explicit package map exists.
No verified new correctness defect remains from that review.

The strict receipt dry run refuses two historical Linux Core markers, 2597 and
2605 (the surrounding let-unsafe statement boundaries). Both actual channels
execute setsockopt at 2598–2604 (Cargo 6 / FFI 16); Rust Stable 1.100 omits the
two DA entries entirely. Historical real reports contain both markers with
positive hits. No proof is written, no old count is transplanted and neither
original statement is removed. The follow-up private measurement uses Rust
1.99.0, exactly the already-pinned main-CI toolchain, with the same source, lock,
coverage commands and inventories. WAMP/production compiler settings are not
changed. Its actual fresh exports must satisfy the unchanged 979-line check
before publication. The integrated HTTP/3 and MCP/CLI/lifecycle suite passes
all 310 cases with the newly built release library and http 1.6.0.

The fresh Rust 1.99.0 Linux collection
[47137570284](https://github.com/konsultaner/connectanum-dart/actions/runs/47137570284)
passes Cargo and all original Dart FFI groups at frozen sources and locks,
15:23:15–15:36:00 UTC. Both historical boundary markers are actually emitted
and covered. Its verified artifact 15743646533 SHA256 is
34d05299f8f2f7fc0c93d5b8097b5810885a2cb88467a47f93b52d22ed05fe2c.
Together with the frozen integrated macOS collection it refreshes all four
current full report archives and the exact six-file, 979-statement receipt.
All 781 original Core statements map byte-for-byte; no count is fabricated,
no line is removed and historical unchanged-source channels stay unchanged.

Integrated source 455351b8 passes regular WAMP profiles
[47138326874](https://github.com/konsultaner/connectanum-dart/actions/runs/47138326874),
strict kTLS [47138314436](https://github.com/konsultaner/connectanum-dart/actions/runs/47138314436)
and all three ObjectBox platforms
[47138321065](https://github.com/konsultaner/connectanum-dart/actions/runs/47138321065).
Its canonical WAMP diagnostics
[47138306675](https://github.com/konsultaner/connectanum-dart/actions/runs/47138306675)
execute all 117 workloads but fail eleven fragmentation throughput findings;
the other seven scenario gates pass. Artifact 15744701894 SHA256 is
4fd3ca18f563eb1aacfd5512d554da12bf3df2ab88f8a41746954cf21a8adfc0.
Native TLS JSON contiguous lifecycle is 1,340.502 Mbps against the unchanged
2,000-Mbps floor. Fragmented JSON, MessagePack and CBOR also miss floors.
The earlier different-host full pass does not override this failure. Further
measured source work is needed; no retry-to-green or host selection is used.


The persistent reader experiment passes the complete 448 Core and 318 FFI
regressions on macOS, but its same-host ABBA and canonical 117 do not qualify
performance: fragmentation has ten findings and buffered Dart JSON file transfer
is 1,939.913 Mbps against 2,000. Run 47142676776's artifact 15747510608 SHA256 is
87bfcc0a1dcc4378c464ae031be3c2ff4c3d1317bfc11bd490cc3f824b5179c1.
The positive syscall-count regression is retained without claiming a uniform
throughput gain. Its Linux coverage exposes an independent HTTP/3 setup-versus-
close race. A real deterministic pre-setup peer-zero close fails before the
shared typed classifier. All ten admission cases pass after correction,
including the unchanged 32-connection churn, operation/drain deadlines and
H3_INTERNAL_ERROR negative case. See the [close-classification note](../research/2026-12-03-http3-close-classification.md).

A further source inspection finds a redundant full-frame copy in router sends.
The existing native owned-buffer ABI removes it while preserving one contiguous
snapshot and exact wire framing. The real two-send 4-MiB regression observes
8,388,676 additional Rust bytes before and zero after, with exact bodies after
caller mutation. All 41 runtime contracts and 5,418 router cases pass.
The [ownership note](../research/2026-12-03-router-owned-send.md) records cleanup,
fallback, memory tradeoff and mixed same-host performance evidence.

The corrected server-source ABBA and independent canonical command pass in
[47153421881](https://github.com/konsultaner/connectanum-dart/actions/runs/47153421881)
on unselected AMD EPYC 9V74. All eight original scenarios / 117 workloads pass
on the first actual owned-send measurement. A previous attempt stopped during
AOT preparation before any workload; the corrected comparison holds one original
client binary fixed, while canonical qualification rebuilds its own candidate
worker normally. Archive 15751641699 SHA256 is
00ec1c53113a0dff463fc6f59bb689cf2cd47a4b580f77561b3df2737738d42e.
The staged main worktree matches every tracked package/native program and test
input of fac0d2ef byte-for-byte; no investigation workflow/helper is ported.
Strict kTLS 47154669842 and all three ObjectBox platforms 47154676931 pass.
Regular WAMP profiles 47154682444 are still running.

The complete local bin/verify checkpoint b4765045 passes from 15:41:01 to
16:04:43 UTC with actual Chromium/Dart2Wasm, all 3,196 captured tracked/lock
inputs and HEAD unchanged and clean status before/after. This earlier source
pass does not qualify the new staged code. Its incomplete hosted CI/mutation
campaigns were cancelled to free runners for the known performance blocker.
They are not passes; new complete 55/101 campaigns and frozen verification remain
mandatory. The final native receipt uses actual fresh Linux 1.99.0 and macOS
reports with one dependency lock (http 1.6.0), retaining all original 979 lines.
An earlier real macOS http 1.5.0 report is preserved as history, not relabelled.


Regular WAMP profiles 47154682444 now pass on fac0d2ef as well; the original
optional paired FlatBuffers condition stays unchanged. Final same-lock macOS
Cargo and all 22 Dart FFI groups pass from 16:54:55 to 16:58:20 UTC with frozen
HEAD, tracked/lock inputs and clean status. Linux run 47151807962's coverage
job 144415004208 passes from 16:34:12 to 16:47:34 UTC with the same lock.
Its sibling preparation failure is not misreported as a successful whole run.
Archive 15750723642 SHA256 is
e2449ea53c36eb40d4f82e3785b724e9ede493de0cf22678d4a9d810af510130.
All four full actual report archives refresh the exact original 979-statement
receipt. No original Core statement is deleted: all 781 map byte-for-byte and
monotonically; the original FFI import offset remains one. Four unchanged-source
records remain historical and unchanged. New quiet complete verification and
complete hosted CI/mutation still precede handoff.
