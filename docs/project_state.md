# Project State

Last updated: 2026-12-03.
Current milestone: review the fully qualified diagnostic repair in PR #139.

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
Preserve the [failed measurements and exact source](benchmarks/wamp-file-lifecycle-37ec-failure.json).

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
waive this actual V3 miss. Preserve the [failed measurement](benchmarks/wss-cbor-gateway-2f096-peak-failure.json).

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
workload gate remain unchanged. The [drift and pin evidence](benchmarks/native-lock-drift-and-pin.json) retains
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
one publication dry-run job and two Codecov checks. The [qualification evidence](benchmarks/wamp-mutation-150-qualification.json) records actual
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

Complete independent raw audit of composite runtime `3764ab21` passes all
32 original ARM profiles, both directions, every normal/control/retention check
and both original overload profiles on exact Neoverse V3 signature
`a5b37f4c56129e12aa4cdd3185be47b1d04f6488210487086d874b3d3a76d5d9`.
The [portable qualification evidence](benchmarks/mqtt-gateway-arm64-v3-3764-qualification.json)
retains all four actual run/artifact identities, digests, all current phases and
historical failures. This qualifies the current runtime only; it does not qualify
historical programs or claim N2/V3 performance equivalence. The hardware guard
accepts this one additional exact signature while retaining the original N2
primary, architecture/core/model checks and every numeric/workload/evidence
policy field. Unknown and malformed signatures still fail. Final regular CI,
Codecov, native-build equivalence and canonical WAMP qualification remain open.

Latest frozen `bin/verify` succeeds on `fcd2cf0c` from 04:35:19 to
04:57:48 UTC. HEAD and all captured inputs remain unchanged, with clean status
before and after; real Chromium/Dart2Wasm runs. The previous complete-inventory
failure is repaired by retaining all five new Event contracts inside the existing
JSON serializer suite, preserving every old test and wrapper inventory.

Fresh same-runtime WAMP run `47267753535` on actual Intel Xeon Platinum 8370C
completes all eight workload commands but fails three unchanged 2000-Mbit/s
metrics: RawSocket Dart 64-MiB JSON lifecycle 1852.8763; WebSocket Dart 64-MiB
JSON data 1843.2782 and lifecycle 1704.3521. Preserve this failure and the earlier
EPYC 9V74 run `47265452920`, which failed WebSocket lifecycle at 1981.0735.
All original four iterations, 4-MiB chunks, counts, deadlines, file flush and
cleanup remain required. Private phase instrumentation isolates file setup,
transfers and teardown; no private result qualifies the canonical workflow.
Other four fresh runtime families pass on runtime-equivalent `3764ab21`.

Complete independent audit of the earlier CBOR-only `99e5ee6a` V3 candidate
retains all 32 original profiles: shards 0–11 pass; JSON shards 12/14 fail their
original relative CPU caps. That CBOR-only candidate does not qualify the hardware. The subsequent composite runtime qualification now passes all original gates,
as recorded above. Original numeric gates,
overload/retention rules and all failed historical measurements are preserved.

Private same-source Linux measurements retain all eight fixed baseline /
instrumented / instrumented / baseline phases for the two original Dart file
cases, each four 64-MiB transfers with 4-MiB chunks. The native DSO is byte-
identical on both hosts (`ea2385563ad19aea96d100ffc4812b2d4c81b763577492e75530518d394d2f51`).
AMD 9V45 baseline data windows are 568–617ms (RawSocket) and 556–673ms
(WebSocket); Intel 8370C records 963–993ms and 1012–1132ms. Intel WebSocket
lifecycle is 1109–1230ms, reproducing the original floor miss. Mandatory flush
costs 223–286ms on AMD but only 13–16ms on Intel; close is sub-millisecond.
These diagnostics separate host-dependent data throughput from filesystem
setup variance; they do not qualify a canonical pass or justify changing limits.
Process-wide CPU samples include broker startup outside workload timing, so
unresolved VM/AOT addresses do not establish a JIT or GC cause. Source confirms
an SDK `read(null)` builder copy; no SDK fork or speculative socket rewrite is
adopted. A local same-source JIT/AOT broker ABBA does not show a clear gain.


Current validation runtime is `3764ab21`, published separately as
`codex/gateway-arm64-json-fragments-20261203`. It also encodes ordinary binary
JSON Events through the existing byte encoder into the original owned frame,
avoiding the large intermediate Base64/JSON string. JSON frame shape, batch
ordering, CBOR batching/scratch, all old assertions and every numerical/workload
limit remain unchanged. The earlier reference/current ARM data additionally
records JSON shards 12/14 CPU ratios 4.2544 > 3.927 and 4.7895 > 4.452.
All 276 focused Core JSON, router-worker and MQTT gateway cases pass. Five
contract tests pass on the VM; all four portable contracts pass in real
Chrome/Dart2Wasm. The one-shot transferred-metadata contract uses the existing
VM-only platform convention. Focused analysis is clean and local review reports
no new correctness issue. Same-event owned-frame AOT ABBA records original
2.546/2.533s and byte-path 0.3032/0.3031s for 5,000×64 KiB; this remains a
diagnostic, not hardware qualification. Complete ARM reference/current measurements now pass all current gates. Four
canonical runtime families pass; WAMP diagnostics retains the file misses above.
The additional exact V3 signature is now backed by the complete audit above.
Final combined-source verification and regular CI remain required. The published PR remains on `9fc4bd47` until qualification.


Published `9fc4bd47` regular CI has three gateway preflight failures on exact Neoverse V3
CPU signature `a5b37f4c56129e12aa4cdd3185be47b1d04f6488210487086d874b3d3a76d5d9`.
Independent raw audit of private run `47236420082` confirms current shard 2
(`tcp-5-cbor-65536-1-1`, WAMP→MQTT) fails its original relative CPU cap:
8.125 versus 7.185. Every other current check in its six complete paired shards
passes. Preserve this failure and every historical reference failure; the CPU
remains unregistered. A separately reviewed candidate `99e5ee6a` removes the
extra generic-list copy before the existing internal CBOR decoder. Fresh
prechange `bin/test-fast`, 184 gateway/worker cases and focused analysis pass;
mutable/read-only slice bounds, decoded-byte isolation and malformed-input
rejection also pass against the pinned decoder. Local AOT 5,000×64-KiB ABBA
decode timings improve from 3.905/3.854s to 1.096/1.093s. This is diagnostic
evidence only. Four preselected complete ARM profile groups are now collecting
fresh original-reference/candidate measurements; all 32 candidate profiles and
every unchanged numeric, overload and retention gate remain mandatory. No CPU
registration or numerical budget change has been integrated.

Completed diagnostic plan: [diagnostic repair](exec-plans/2026-11-19-wamp-mutation-diagnostics.md).
Completed plans: [Dart 3.14 upgrade](exec-plans/2026-11-17-dart-3.14-upgrade.md).

Complete Mutation Diagnostics `47228676059` succeeds with all 101 actual checks.
All twelve final reports, all 24 native archives and all four aggregate links pass
independent inventory/source/tool/dependency/log/assertion audits. Original Dart
95% floors pass, including MCP 96.2366%, native CLI 95.0898%, MessagePack web
95.2880%, and E2EE web 96.4567%; both native targets score 100% on Linux/macOS.
No inventory, operator, assertion classifier, equivalence rule or threshold changes.
The real campaign remains on `b1ef578e`; all configured inputs and the actual
compiled native DLL/lock are verified identical on `9fc4bd47`, without retagging.
Only final regular CI `47245995067` and its Codecov checks remain pending.

Latest complete local verification: frozen `bin/verify` passes on `9fc4bd47`
from 01:44:00 to 02:06:04 UTC, including real Chromium/Dart2Wasm. All 3,204
captured inputs and HEAD remain unchanged; status is clean before and after.
The earlier `3e44d72b` run remains a failure of six matched-only cleanup oracles.
Their correction requires the known foreign payload immediately and both matched
peer identities exactly once, excludes invalid metadata, and retains every original
ACK, peer, sample, byte, topic, error, cleanup and deadline assertion. All 89
focused ownership/runner/buffer cases and the complete verification now pass.

Canonical WAMP diagnostics `47244493040` passes all eight commands and all 117
original cases on actual source `3e44d72b`, whose shipping/runtime/workload/gate
inputs are byte-identical on `9fc4bd47`. Artifact 15791934815 SHA256 is
`4305bb6c07a5bd7545e4707fb8c1939457014421ea1303dbba72164087217185`.
Independent raw-data auditing reproduces all 147 original numerical metric checks,
all 1,053 strict transport-counter checks and every original worker/iteration/sample
inventory, with no findings. Canonical WAMP profiles `47244566590`, strict kTLS
`47244566892`, all three ObjectBox platforms `47244566613`, and package dry runs
`47245994308` also pass. Runtime runs retain their actual source provenance.
Final automatic CI `47245995067` and Codecov remain pending; complete Mutation audits pass above.

The actual CI native build uses synthetic merge `7811dd14`, whose parents are
master `0a3d96e6` and `9fc4bd47` and whose tree exactly matches the repair head.
Its real DLL, Cargo.lock, all 965 native source pins, Rust/Cargo 1.99, release
profile and ffi-test features match the actual `b1ef578e` mutation build exactly.
All eight configured Dart targets' source/test/support inputs are also unchanged.
The complete existing campaign is therefore retained without retagging reports or
restarting byte-identical work. All 101 actual checks, twelve final reports, 24 archives and four aggregate links
now pass independently; every report retains its real campaign provenance.

Pub/Sub payload-lifetime repair is integrated after a fresh passing `bin/test-fast`.
Every benchmark worker subscribes to the same topic; its buffer previously kept
large deliveries for other worker IDs even though no waiter could consume them.
For untransformed scenarios and events, release a known foreign worker's payload
before enqueueing it. Keep own-worker iteration matching, every original topic,
publication, fan-out, sample, deadline and in-flight limit. Metadata decoder errors
retain their error identity. PPT paths and the generic replay buffer stay unchanged.
Three controlled regressions and all 77 runner/buffer tests pass; analyzer is clean.
The final fixture fails on original code and passes with this repair. A private
ordinary native TLS-CBOR probe retains all 128 samples and reduces peak client RSS
from 1,833,517,056 to 248,135,680 bytes. Its single timing pair is diagnostic only;
fixed same-host Linux ABBA `47242351180` covers the six prior failing cases.
The private profiler, native counters and file-prefetch prototype are excluded.
Complete local verification passes above; final automatic CI and complete mutation qualification remain required.

On published `b1ef578e`, Dart VM Coverage `144694473132` and both Codecov checks
succeed. This confirms the earlier coverage repair on that exact source; it does
not qualify this newly integrated benchmark change or complete all CI/mutation jobs.

Latest native mutation audit: all 24 actual Linux/macOS batch archives from
`47228676059` independently pass inventory, source/dependency pins, original and
restored baselines, outcome-log digests and the unchanged strict assertion rules.
All twelve final reports and all four aggregate-to-batch links now pass the
independent audit documented above. Regular CI and Codecov remain required.

Private profiling `47237061621` records actual software CPU samples for all three
original-count workloads. Filtered AOT-client PIDs exclude separate compiler
processes; UTF-8 validation, JSON parsing, memory access and unresolved kernel
samples contribute. Router samples still include its own JIT startup. Lazy keyword
payload decoding is already independent of the large positional string. The
roughly threefold received TLS bytes are consistent with original event fan-out;
do not infer redundant copies from the aggregate alone. A separate private run
`47240620721` splits the existing eight record-copy sites, preserves the 48-byte
C ABI, and archives actual SDK binaries for symbol resolution. Its ABI guard and
all 247 Rustls tests pass locally. Instrumentation stays outside this PR; no
additional performance fix or CPU admission is justified by these samples yet.

Latest indexed-scan verification: complete frozen `bin/verify` succeeds on
`b1ef578e` from 23:30:11 to 23:52:44 UTC, including Chromium/Dart2Wasm. All 3,203
captured inputs and HEAD remain unchanged; status is clean before and after.
Fresh package dry runs 47228688065, WAMP profiles 47228708753, strict kTLS
47228744667 and all three ObjectBox platforms 47228748921 succeed. CI
47228688069 and complete Mutation Diagnostics 47228676059 remain in progress.
The older incomplete mutation campaign was cancelled after the production scan
changed; preserve its partial reports as historical evidence.

Fresh WAMP diagnostics 47228702967 on the same `b1ef578e` fails eleven unchanged
gate findings across six native WebSocket workloads, predominantly TLS, on an
AMD EPYC 7763 runner. All 117 workloads complete and the other seven scenario
gates, including all file transfers, pass. Artifact 15784658371 SHA256 is
`56b1ad83418c3519260e173e09681e994c70494f6c7c27fc5f184bee3695d0ec`.
The native profiles do not use the changed Dart ASCII loop. Investigate actual
native TLS CPU and measured multi-gigabyte copy boundaries; do not lower floors,
change worker counts or select a successful unchanged rerun.

Private same-host Linux ABBA 47227605803 also retains a counterexample: original
file-case rates are 2,101 / 2,270 Mbit/s; candidate rates are 1,945 / 2,312. Its
complete 117-workload suite passes, but that does not erase the candidate miss
or establish an end-to-end file-throughput repair. Only the isolated scan shows
a clear improvement. Private stage profiling is in progress; no profiling code
or workflow is included in the PR and no additional CPU identity is admitted.

Indexed ASCII-scan candidate: replacing the Uint64 iterator with direct indexed
reads removes its per-word object-field storage while preserving the original
mask, alignment and tail handling. A controlled local AOT probe scans the same
64 x 5,592,461-byte native payloads in about 19 ms versus 119–121 ms with the
original iterator. Its exhaustive differential check covers view offsets 0–15,
lengths 0–95 and every possible high-bit position. This is diagnostic evidence,
not qualification of the original WAMP throughput gate. The new native-frame
word-lane/tail regression and all 62 WebSocket transport tests pass. Same-host
Linux ABBA measurements with the exact original four-transfer workload and a
complete original 117-workload run are pending (private run 47227605803).

The V3 reference cohort 47212283056 passes partitions 0 and 1 for both historical
reference and current programs, then fails the original relative CPU gate for
reference partition 2, `tcp-5-cbor-65536-1-1` / `wamp_to_mqtt` (7.8535 control
ratio). Preserve artifact 15781019887, SHA256
`d07080cf9b8882d2c7a730edb54cb81e7511a15779fde7fb6d20207433556676`.
This incomplete failed cohort does not qualify V3; no hardware identity has
been admitted. The independently assigned upper cohort remains in progress.

New blocking result: fresh WAMP diagnostics 47215070339 on `6396224e`
completes all eight scenarios but fails one unchanged performance gate.
`websocket_file_json_64m_dart_buffered` reaches lifecycle throughput 1,943.424
Mbit/s against the original 2,000 floor. Its four 64-MiB transfers complete
correctly; runtime and all other scenario gates pass. Artifact 15781121232
SHA256 is `9986df822f08cc41cbce28bbc438333281ff28f55fb4ef921fe4efa928a388d8`.
Investigate and reproduce the shipped buffered JSON/WebSocket path; do not lower
the floor, change timing boundaries, reduce transfers or retry until green.
Both old and new artifacts report 357,925,804 client fragment-coalescing copy
bytes for this case. That observation is a lead, not a proven regression cause.
PR #139 remains draft; the earlier runtime carry does not qualify this failure.

Latest verification: complete quiet `bin/verify` succeeds on `6396224e`
from 22:06:39 to 22:28:59 UTC, including actual Chromium/Dart2Wasm. All 3,204
captured inputs and HEAD remain unchanged; status is clean before and after.
Fresh same-source workflows now pass package dry runs (47213894487), canonical
WAMP profiles (47215068987), strict kTLS (47215068793) and all three ObjectBox
platforms (47215069375). WAMP diagnostics 47215070339 fails as recorded above; CI 47213894661 and full
Mutation Diagnostics 47213895453 remain in progress. These do not yet qualify
all workflows or the additional V3 CPU. The independently audited fresh Base64
and MessagePack VM reports exceed the unchanged 95% threshold; every remaining
configured target and native batch is still required. The native inventories
are independently regenerated as 92 RawSocket and 363 WAMP candidates with zero
helper exclusions and matching actual CI AST/source/build pins.

Current CI on `7e941941` is not qualified. Gateway regression shards 13 and 14
fail their original exact CPU-signature guard before any workload. Actual
artifacts identify Neoverse V3 (`0x41/0xd84`, revision 1), signature
`a5b37f4c56129e12aa4cdd3185be47b1d04f6488210487086d874b3d3a76d5d9`.
The successful same-run shard 1 identifies Neoverse N2 (`0x41/0xd49`, revision 0),
whose signature matches the committed reference. Both expose four ARM64 CPUs.
The guard failure is reproduced from the real artifact; removing CPU fields or
admitting an unmeasured CPU is not a repair. Keep all original numerical limits
and require explicit reference-bound hardware qualification. Full Mutation Diagnostics 47183702767 completes with 92 successful, four failed
and five cancelled jobs (101 total). MCP shard 31 fails its unmutated overflow
smoke; its aggregate and two incomplete macOS native aggregates consequently
fail. Five macOS batches cancel before runner allocation, with no executed
steps; GitHub annotations confirm hosted macOS ARM64 capacity exhaustion and failure to acquire a runner. This campaign is not qualified. All six regular `mcp-library` shards and their
aggregate pass; they do not exercise the native router fixture and cannot
qualify the still-pending native MCP/CLI diagnosis. PR #139 remains draft.

The same CI run also fails the unchanged gateway coverage gate at 851/853 lines:
native runtime lines 4108 and 4125 lack allocation-failure / fill-failure cleanup
coverage. Four isolated real-FFI tests now verify allocation rejection, exact-once
cleanup and successful/rejected ownership transfer without changing production
code. Focused local LCOV hits both original missing lines. The reviewed test-only
change is integrated after a fresh passing `bin/test-fast`; all 45 combined
native-runtime and new error-path tests pass. Full frozen `bin/verify` on `9f493f5f` passes from 20:57:37 to 21:20:34 UTC,
including actual Chromium/Dart2Wasm, all 3,203 captured inputs and HEAD unchanged
and clean status before/after. Hosted coverage remains required. Subsequent
example/support changes require a fresh complete verification.

MCP shard 31/32 (job 144530759809) exposes a separate delivery-order race in
its unmutated public-example overflow smoke, not a 45-second deadline failure.
The publisher ACK can precede delivery of the third event to the separate MCP
session. The first destructive poll then observes an intermediate queue. Four
controlled real-server/queue/HTTP regressions reproduce the original failure
and verify both direct JSON and Streamable positive/negative paths. The repair
awaits a non-publishing WAMP-backed resource read through the same MCP session
before the first poll. All three original publications, queue capacity, exact
newest-event/drop/remaining/session assertions, polling and deadlines remain.
The real native canonical public smoke and lifecycle/kernel tests pass. Both
complete MCP (2,263 candidates) and native CLI (1,162 candidates) clean/restored
baselines pass under the original 45-second command limit. These are local
unmutated checks, not complete mutation qualification. The changed example is
a pinned support input; fresh complete hosted mutation evidence is required.

A private hardware qualification compares the original server/native program
sources from `de06a4d1` with current programs, using the same current benchmark
and Python-peer harness in both phases. Private control `6f02182f` changes only
the benchmark harness and retains the original dependency manifest; both normal
and retention executables compile with SDK 3.14. Actual original/current native
artifacts retain their own source/dependency provenance. All original numerical
budgets, counts and per-phase deadlines stay fixed. The private CPU-identity
override is measurement setup only and is not ported to the repair branch.
Only complete reference/current pairs for all 32 profiles can support a separate
V3 qualification. Partial results, unavailable-host attempts and private workflow
successes cannot qualify canonical CI or admit an unmeasured CPU.

The production program inputs match investigation source `fac0d2ef` exactly;
the subsequent assertion and MQTT synchronization repairs change only test modules.
Its canonical command passes all eight WAMP scenarios / 117 workloads on the
first measured owned-send attempt. Strict kTLS and all three ObjectBox platforms
and regular WAMP profiles also pass on that source. The router
now transfers its contiguous native snapshot instead of copying it again in
Rust. A real two-send 4-MiB regression reduces additional Rust copies from
8,388,676 bytes to zero while retaining exact wire bytes after caller mutation.
All 41 native runtime contracts and 5,418 router tests pass.

Fresh Linux coverage succeeds with frozen inputs and the existing CI Rust
1.99.0 pin. The matching macOS collection succeeds from 16:54:55 to 16:58:20
UTC with the same native dependency lock (http 1.6.0), clean status and unchanged
HEAD/inputs. Four full actual reports refresh all original 979 statements,
including 781 monotonically mapped byte-identical Core lines. No report is
retagged; no statement, threshold, scope, workload or deadline is removed or
weakened. The Linux archive 15750723642 SHA256 is
`e2449ea53c36eb40d4f82e3785b724e9ede493de0cf22678d4a9d810af510130`.

The original cold-start WAMP diagnostic workflow passes all eight scenarios /
117 workloads on exact source `28379388`, first attempt
([run 47158067716](https://github.com/konsultaner/connectanum-dart/actions/runs/47158067716)).
Quiet `bin/verify` passes on that commit from 17:04:02 to 17:26:50 UTC, including
actual Chromium/Dart2Wasm, all 3,198 captured inputs and HEAD unchanged with
clean status before/after. Package dry runs also pass on that exact head.

Fresh Mutation Diagnostics run 47160002253 is not a pass. Native macOS WAMP
batch 0/8 completes clean/restored baselines, but four real mutants are strict
evidence errors: the new JSON allocation assertion uses a custom panic message,
and two message-variant checks use naked panics. The original classifier requires
canonical test assertions for every failure. Preserve that rule and repair the
tests; do not lower limits or accept mixed non-assertion evidence. Failed artifact
15756167606 SHA256 is
`87f0ad72a494b7e1c58706c216f6eb0c8f7a3ca7ce8a7fe9220b74ee37878825`.
The incomplete campaign is stopped for this repair and does not qualify the
branch. Automatic CI/Codecov and a fresh full mutation campaign remain required;
PR #139 stays draft. Earlier incomplete campaigns are retained as failures or
cancellations, not passes. New test changes require new complete verification.

An isolated repair with the actual same-run Cargo.lock reproduces all four
errors before the test-only change and all four assertion-backed kills after it.
Every post-change failure is a test assertion under the unchanged classifier.
The exact `< 16 * 1024` allocation predicate and PUBLISH variant checks remain;
449 unmutated Core and 318 FFI tests pass. No production program byte changes.
This focused proof does not replace the required fresh complete campaigns.
The repair is integrated after a complete passing `bin/test-fast` baseline.
The exact 979-statement receipts from `28379388` retain their original provenance:
all six covered production files remain byte-identical; no count or report is
retagged for this test-only change. Fresh complete CI, mutation and quiet local
verification remain pending on the repaired test inputs.

CI on `8c45be1d` then exposes a separate MQTT fixture error before any benchmark
executes: job 144479150249 fails `connect.single` on an empty decoded-frame list.
A transport read may contain only a partial packet. A real CONNECT with its last
byte withheld reproduces the same `No element` failure; the repaired completion
predicate instead reaches the unchanged five-second timeout. Releasing the last
byte only after observing the empty native read passes both connections and all
original ownership/wire assertions. Only two complete-frame waits now ignore
empty reads; the deliberate partial-PUBLISH empty check remains. The local MQTT
suite passes 156 tests (seven Paho tests skip without PAHO_PYTHON); hosted full
validation remains required. No runtime, budget, deadline or polling interval
changes. Quiet verification on `8c45be1d` is intentionally stopped for this
proven test-only repair with all inputs/HEAD unchanged; it is not a pass. The
full mutation campaign initially continued with unchanged configured inputs:
all 68 unique Dart source/test/support pins, all 965 native source pins and every
other tracked input outside the unrelated MQTT test/status docs match exactly.
No report or commit provenance is retagged; final complete artifacts must still
be audited against these current inputs. Fresh CI exercises the changed test.

Previous source `5ad88298` passes complete quiet `bin/verify` from 18:19:55
to 18:42:28 UTC, including actual Chromium/Dart2Wasm, all 3,198 captured inputs
and HEAD unchanged with clean status before/after. Its hosted MQTT QoS-0 job
passes both the repaired integration test and the unchanged benchmark gate.
The subsequent `bin/test-fast` baseline also passes before further changes.

Full Mutation Diagnostics 47168801606 is not qualified: MCP shard 12/32,
job 144477613942, exceeds the original 45-second unmutated baseline deadline
before any mutant. The verified artifact 15757839584 SHA256 is
`d74159cd512315e32f021edf285d7d0bf320c72c86cbe0e91db7aee85fc4217c`.
All 1,268 completed reporter tests succeed; the last event is at 36.813 seconds,
with additional Dart startup time counted by the original command deadline.
The public-example setup takes 12.906 seconds on that hosted run.
The incomplete campaign is stopped for a source-bound fixture optimization,
not retried unchanged or called a pass. Any helper change requires a fresh full
mutation campaign; the previous input-equivalence carry no longer qualifies it.

A private fresh-kernel candidate retains the actual current public source in
its own VM process, original source-stack error oracles, and all 2,263 mutation
candidates/tests. Compilation and readiness share the original 20-second
fixture budget and remain inside the original 45-second command budget.
Four cleanup/freshness/source-stack regressions, all 309 router CLI/evidence/
lifecycle tests and both complete local MCP baselines pass. Same-Linux-runner
comparison 47181463529 also passes all source/kernel clean and restored
baselines with identical original test hashes, independent inventories, native
binary and resolved package graph. Median reporter times are 25.009 seconds
from source and 23.260 with fresh kernels; every phase still satisfies the
original 45-second command budget. Source controls also pass on this host and
do not override the previous failure. Verified artifact 15764240734 SHA256 is
`f309f24101f1bc5b4d302c8717bb49c729eaee184a545f03e87a4ec27d2d1d67`.
The reviewed helper is integrated; private profiling workflows/scripts are not.
Quiet complete verification on `7e941941` passes from 19:19:21 to 19:41:46 UTC,
including actual Chromium/Dart2Wasm, all 3,201 captured inputs and HEAD unchanged,
with clean status before and after. CI/Codecov and the complete 101-job mutation
campaign remain pending; no partial hosted result qualifies the branch.

Earlier automatic CI on documentation commit `9a130607`
([run 47100886204](https://github.com/konsultaner/connectanum-dart/actions/runs/47100886204))
fails both paused-body empty-DATA flood tests on all three original attempts.
An isolated local reproduction changes only the ignored dependency lock from
h2 0.4.20 to 0.4.21 and reproduces exactly these failures (3 pass / 2 fail).
Upstream 0.4.21 permits one initial empty DATA frame per stream; its abusive
empty-frame strike cap remains 100. The fixture's original 101 total frames
therefore produce only 100 strikes. The fixture now consumes that allowance
before the original 101-strike attack; h2's minimum version is 0.4.21.
All five wire-security cases pass, and a private 100-to-101 upstream cap mutation
is detected by both flood tests. All 435 Core cases pass with the new dependency.
The interrupted local `bin/verify` on that earlier source is not a pass.

Fresh WAMP diagnosis on `d536b1d3` exposed a separate performance
blocker ([run 47105036092](https://github.com/konsultaner/connectanum-dart/actions/runs/47105036092),
job 144248479550). All 117 workloads execute successfully; seven scenario gates
pass. The fragmentation gate rejects only
`websocket_tls_pubsub_json_4m_native_contiguous`: data 1,974.9482 Mbps and
lifecycle 1,874.7129 Mbps against the original 2,000-Mbps floors. The verified
artifact digest is `649d5f85e0bed84750ea11cd09039fc4ff4b58b33fb205be97a0dbfb368afaf7`.
The failure is retained, with no faster-host retries or gate changes.
`bin/test-fast` completed successfully before integration. Earlier package and
platform successes on `d536b1d3` are historical evidence, not final qualification.

The same campaign exposed two further blockers: MCP shard 5 exceeds the
unchanged 45-second clean-baseline deadline before any mutant, and VM coverage
rejects a valid UTF-8 HTTP/3 header value after resolving http 1.6.0. The existing
HTTP/3 wrapper test reproduces this locally with 1.6.0; passing its value as bytes
rather than an ASCII-only String fixes it while preserving header-name and
control-byte validation. The targeted test now passes in the integrated checkout.
The MCP prebuilt-library test path now compiles the full public source directly
in its child process; a separate canonical dart-run lifecycle regression remains.
Same-host ABBA clean-baseline machine median improves from 23.812 to 21.875 s,
with the original 45-second deadline and complete inventory/test set. All 309
local CLI/evidence/lifecycle cases and both full local baselines pass. This does
not qualify the final mutation campaign.
The segmented JSON and bounded active TLS record-buffer candidates are now
integrated locally, with their full throughput qualification still pending.
Fresh macOS/Linux Cargo and all original Dart FFI coverage groups regenerate
the exact original 979-line MQTT receipt. The Linux measurement uses the existing
CI Rust 1.99.0 pin: Stable 1.100 omits two historical executable statement
boundary markers, while 1.99.0 emits and covers both. No count is transplanted,
no line is removed and each current gzip preserves the full actual report.
Both measurements keep HEAD and captured input hashes unchanged. The verified
Linux artifact is 15743646533, SHA256
`34d05299f8f2f7fc0c93d5b8097b5810885a2cb88467a47f93b52d22ed05fe2c`.
A same-host canonical AOT comparison measures a 27.24% JSON contiguous lifecycle
improvement from segmented parsing, but its 1,770.60-Mbps
median still misses the original 2,000-Mbps floor. This is not qualification.

Integrated-source canonical WAMP diagnostics
[47138306675](https://github.com/konsultaner/connectanum-dart/actions/runs/47138306675)
pass seven scenario gates and fail the fragmentation gate with eleven findings.
Native TLS JSON contiguous lifecycle is 1,340.502 Mbps, and fragmented JSON,
MessagePack and CBOR also expose misses. Artifact 15744701894 SHA256 is
`4fd3ca18f563eb1aacfd5512d554da12bf3df2ab88f8a41746954cf21a8adfc0`.
The earlier candidate's full pass on a different host does not override this
failure. Further measured source work is required; no host retry qualifies it.

The following table records the historical November source qualification.

PR [#139](https://github.com/konsultaner/connectanum-dart/pull/139) has qualified
source `aaabf8e7`. All seven relevant workflow families pass on their first
attempts; their completed 2026-11-20 runs were audited again on 2026-12-03.
Main CI passes all 55 jobs; Mutation Diagnostics passes all 101, including every
complete Dart/native aggregate. Both external Codecov checks pass: patch
97.1963% versus the unchanged 94.20% target and project 94.83%.

| Workflow | Qualified source | Evidence |
|---|---|---|
| [Main CI](https://github.com/konsultaner/connectanum-dart/actions/runs/44747140624) | `aaabf8e7` | 55/55 jobs |
| [Mutation Diagnostics](https://github.com/konsultaner/connectanum-dart/actions/runs/44747157495) | `aaabf8e7` | 101/101 jobs |
| [Package dry runs](https://github.com/konsultaner/connectanum-dart/actions/runs/44747140580) | `aaabf8e7` | 1/1 job |
| [WAMP diagnostics](https://github.com/konsultaner/connectanum-dart/actions/runs/44727980355) | `8a9fbc0c` | 8 scenarios / 117 workloads |
| [WAMP benchmarks](https://github.com/konsultaner/connectanum-dart/actions/runs/44727976477) | `8a9fbc0c` | Default profiles pass; original optional campaign condition unchanged |
| [kTLS validation](https://github.com/konsultaner/connectanum-dart/actions/runs/44727983950) | `8a9fbc0c` | Strict flags and kernel validation pass |
| [ObjectBox](https://github.com/konsultaner/connectanum-dart/actions/runs/44727988866) | `8a9fbc0c` | All three platforms pass |

The complete original 95% assertion gates pass: MessagePack VM 95.8115%,
MessagePack browser 95.2880%, E2EE browser 96.4567%, MCP 96.2366%, and native CLI
95.0898%. All candidate inventories, source/test/support pins, outcome-log
hashes and 130 clean/restored baseline logs are verified. The original mixed
assertion policy is unchanged. Four valid source-bound MessagePack functional
equivalences remain; the invalid virtual `toList` growability waiver is removed.
The configured native RawSocket/WAMP inventories have zero survivors, timeouts,
crashes or unclassified errors on both macOS and Linux. Their scope is not
presented as whole-component production certification.

Frozen `aaabf8e7` passes complete `bin/verify` on 2026-11-20 from 13:45:43 to
14:08:17 UTC, including real Chrome/Dart2Wasm, with all 3,192 tracked/lock input
hashes and HEAD unchanged and clean status before/after. The SDK adapter has
225/225 measured executable lines covered; its seven new contract groups bring
the combined WebSocket suite to 61 passing cases. Four deterministic polling
regressions and 129 real native CLI integration cases protect the smoke fix.

The manual WAMP/kTLS/ObjectBox results qualify unchanged library/native sources,
scenario/gate files and entry points. The later follow-up changes SDK contract
tests, the MCP example/CLI support and documentation; new main CI, publishing
dry runs and the complete same-commit mutation campaign cover that support.
Documentation-only follow-ups preserve the qualified executable source and
are checked through the PR's current automatic CI and package checks.

No numeric floor, mutation scope, test set, workload, repetition, deadline,
queue bound, runtime default or evidence rule is relaxed. The separate paired
Linux experiment retains its native TLS JSON lifecycle near-miss (1,925.994
versus the original 2,000-Mbps floor); the normal diagnostic workflow passes all
eight scenarios / 117 workloads. No universal host-performance claim is made.
See the completed plan for full scores, archive hashes and the qualification
boundaries. Historical incomplete/cancelled campaigns remain below as history.

## Historical diagnostic checkpoints

At `8a9fbc0c`, all 55 main CI jobs, both WAMP workflows, strict kTLS,
three-platform ObjectBox and package dry runs pass. Complete WAMP diagnostics
pass all eight original scenarios / 117 workloads on their first attempt.
The complete MessagePack VM artifact independently confirms 204 candidates,
183 assertion-only kills and 95.8115% against the unchanged 95% gate.
Frozen `580a599a` passes `bin/verify` from 13:02:09 to 13:25:01 UTC,
including real Chrome/Dart2Wasm; all 3,192 tracked/lock inputs and HEAD remain
unchanged, with clean status before and after. Its `bin/test-fast` also passes.

The complete mutation run exposes another blocker in MCP shard 17: its restored
baseline returns a nonempty batch without the expected service event, causing one shared example smoke failure and 122 cascading CLI failures.
The polling helper now waits for the caller's original expected event within
exactly the same twenty polls and 25-ms delays. The original queue-overflow
checks, transport routing and postconditions remain intact. A deterministic
split-batch regression fails before the predicate correction; four focused
regressions and all 129 real native CLI integration tests pass afterward, with
clean analysis. Fresh full mutation, automatic CI, external coverage and final
frozen verification are required for this follow-up; PR #139 remains draft.

An external Codecov patch check exposes a remaining SDK-boundary test gap:
748/963 changed executable lines (77.6739%) are covered against the unchanged
94.20% target. Of 215 misses, 188 belong to the HTTP/Socket forwarding adapter.
Seven new contract tests exercise real HTTP verb/URI/body round trips and SDK
configuration, authentication/proxy/TLS callbacks, request completion/errors,
response metadata/redirects/compression and socket options/encoding/lifecycle.
All 61 WebSocket cases pass, with 225/225 adapter lines hit. The union of this
actual measurement and the original CI LCOV estimates 936/963 (97.1963%);
fresh hosted validation is still required. No production source, threshold,
ignore rule, mutation scope or coverage denominator changes. Local companions
initially respect another native campaign's resource lease; after it ends,
focused debugging, test planning and review resume. Review claims are checked
against actual source and executable contracts.

An additional MessagePack audit exposes one invalid functional-equivalence
claim: a public `Iterable.toList` override can observe `growable` and change
nested wire values while preserving its returned elements and order. The exact
counterexample and a failing public regression reproduce this. Non-List inputs
now use a private iterator snapshot, preserving one traversal and List-input
liveness. The invalid growability waiver is removed. The complete current AST
inventory has 204 candidates and four remaining source-bound equivalences;
no source/operator/test filter or numeric gate changes. All 191 VM, 191 real
Chrome/Dart2Wasm and 206 Chrome/Dart2JS codec cases pass. Fresh complete
qualification is required; the obsolete `9a304a08` CI/mutation campaigns and
the earlier campaign's queued audits are cancelled with evidence retained.

Frozen `9a304a08` passes the complete local `bin/verify` from 10:13:17 to
10:38:14 UTC, including real Chrome/Dart2Wasm. All 3,191 source/lock hashes
and HEAD remain unchanged, with a clean worktree before and after the run.
Both WAMP workflows, strict kTLS, ObjectBox on all three platforms and package
dry runs pass on this commit. The complete WAMP diagnostic run
[44717600688](https://github.com/konsultaner/connectanum-dart/actions/runs/44717600688)
passes all eight scenarios and 117 workloads. All 36 WAMP scenario and policy
files remain byte-identical to the PR #138 merge. These are historical results
before the additional iterable repair; PR #139 stays draft pending fresh runs.

All 97 execution jobs from `52b103c0` pass. Independent local audits of the
complete original shard artifacts pass the unchanged 95% assertion gates:
CLI 95.0898% (1,162 candidates, 16 shards), MCP 96.2366% (2,263 candidates,
32 shards), and E2EE browser 96.4567% (313 candidates, eight shards). Each
independently regenerates the full inventory and checks raw-log hashes,
classifications, baseline/restore evidence and provenance. The earlier
MessagePack 95.2880% calculation includes the subsequently rejected virtual
conversion equivalence and is not accepted as qualification. Current source
and native-binary campaigns remain required.

The frozen paired Linux comparison confirms WebSocket file lifecycle gains of
15.16% CBOR, 11.96% MessagePack and 13.03% JSON. Its subsequent complete diagnostic
run retains one native TLS JSON lifecycle near-miss at 1,925.994 versus the
original 2,000-Mbps floor; seven gates pass. Both runs use Xeon 6975P-C-class
hosts. This failed additional measurement is preserved separately from the
successful normal PR workflow's first attempt. No universal host-performance
claim or gate/runtime-default change is made.

Frozen `52b103c0` passes the complete local `bin/verify` from 08:05:25 to
08:29:55 UTC, including real Chrome/Dart2Wasm; all 3,185 input hashes, HEAD
and clean status remain unchanged. Regular WAMP, kTLS, three-platform ObjectBox
and package dry runs pass; all 55 main CI jobs pass. Full mutation aggregates
remain pending, with no failed jobs at the latest inspection.
Complete WAMP diagnostics on EPYC 7763 still report 15 findings in three
scenarios. Those failures are preserved, not replaced by the faster-host runs.

User-space profiles identify WebSocket buffer initialization and large synthetic
payload construction costs. Bounded safe Tokio `read_buf` now avoids pre-zeroing
payloads, with exact next-frame, masking, Pending and truncated-read regressions;
all 435 Core tests pass. The byte-identical alphabet generator passes all 66
workload-runner tests and independent 4/64/256-MiB identity checks. Fresh native
Cargo and all 23 Dart FFI coverage groups pass on macOS and Linux. Fresh counts
cover all 979 original MQTT statements, including the 15 Linux-only statements.
The proof retains the complete original scope and independently verifies each
original statement's unchanged source mapping.

The ReadBuf/alphabet candidate's complete diagnostics still fail 11 metrics on
Xeon 8573C (run 44706039812); that failed evidence is preserved. A bounded Dart
WebSocket receive adapter now avoids the SDK's final managed-array copy, with
54 focused tests passing. A frozen alternating macOS comparison shows small
WebSocket gains; a synchronous-hashing experiment regresses and is rejected.
Matched Linux measurements and all eight original scenarios are running in
investigation run 44716920600. This candidate is not yet qualified. No floor,
workload parameter, timer boundary, allocator/GC/compiler default or inventory
is relaxed.

PR #138 is merged into `master` at `0a3d96e6`. Its mandatory main CI passes all
55 jobs and all sixteen performance/memory shards. Additional WAMP diagnostics
fail fragmentation/file-transfer throughput floors; full mutation diagnostics
show native restored-baseline errors and MessagePack/MCP CLI assertion scores
below the original 95% gates. The new active plan records the exact failures;
the broader diagnostic chain is not qualified. No threshold or inventory is
relaxed. The previous Dart upgrade qualification below remains historical
source evidence rather than a claim that these additional workflows pass.

Frozen `840e144c` local `bin/verify` passes completely with all 3,185 input
hashes, HEAD and clean status unchanged, including real Chrome/Dart2Wasm.
Both complete WAMP workflows, kTLS, ObjectBox on all three platforms and package
dry runs pass on that same commit. Main CI exposes one coverage-ownership
error: the shared validator belongs to two components. It is now assigned only
to the stricter 98% library component, retaining all required sources and
mutation scopes and the original CLI floor. Replaying the unchanged CI LCOV
passes every gate (library 99.354%, CLI 98.692%); a new actual-policy regression
protects unique ownership. Fresh main CI/full-mutation qualification is pending.

Complete WAMP diagnostics at `f25b8de9` pass all eight original scenarios on
AMD EPYC 9V45, with unchanged floors. Regular WAMP, kTLS, all three ObjectBox
platforms and package dry runs also pass. Frozen `7d918b38` verification exposes
one remaining component assignment: the shared validator must also belong to
`mcp-library`. Both mutation and coverage scopes now include it; all 95
mutation-runner tests and the remaining tooling suites pass. Main CI, full
final mutation aggregates and a fresh frozen `bin/verify` are still pending.

Latest frozen verification at `f25b8de9` fails only stale static CLI source
checks after validator extraction; all 3,185 input hashes remain unchanged.
The checks now follow the actual module and assert its public import/delegation;
all 24 package-boundary tests pass. Complete WAMP diagnostics on an AMD EPYC
7763 host still miss native TLS, large native RawSocket and one JSON file floor.
The earlier matched passing study ran on Intel Xeon 6975P-C. Those are separate
host measurements; the diagnostic chain remains unqualified and its floors,
runner labels, workloads and deadlines remain unchanged.

The complete fragmented JSON receive candidate now clears all four original
Linux file-transfer workload floors in a matched investigation. WebSocket JSON
lifecycle improves from 1,504.5 to 944.5 ms; each measured sample exceeds the
unchanged 2,000-Mbps floor. All 39 focused WebSocket tests pass, including strict
UTF-8, controls, original binary provenance, custom decoders and text ownership.
Fresh native coverage and quiet final verification are in progress; the final
complete workflow inventory is still unqualified. Design and evidence:
[large JSON transport](wamp_json_byte_transport.md).

Current local repair evidence: all 1,253 MCP/CLI/evidence tests pass. Ten CLI
validators move without changing their production tokens; thirteen repeated
session checks use the same tested invariants and retain their diagnostics.
The internal module remains in all original CLI mutation and coverage scopes.
Its complete 73-mutant run records 50 assertion kills and 23 compile errors,
with clean and restored baselines. The full CLI inventory is now 1,162 after
deduplicating those checks; no source, operator, test or threshold is excluded.
The full MCP/CLI aggregate scores still require fresh hosted qualification.

The complete 350-mutant native WAMP run has zero survivors/timeouts but one
non-assertion result: deleting Publish dispatch reaches generic panics in two
allocation regressions. Those tests now assert the actual message variant;
the strict selected replay and all 433 Core tests pass. The complete final
native campaign and all final workflows remain pending.

Matched Linux file studies qualify private coalescing as a useful production
candidate: CBOR/MessagePack lifecycle medians clear the original 2,000-Mbps
floors. Borrowed JSON encoding also removes the measured full-frame coalesce
copy, but WebSocket JSON still misses its floor. A public Latin-1 String API
variant gives only about 1% further WebSocket improvement and is not adopted.
These studies remain separate from the unmodified final diagnostic workloads.

[PR #138](https://github.com/konsultaner/connectanum-dart/pull/138) pins standalone
Dart 3.14.0 across `.tool-versions`, CI/cache keys and all eight publishing jobs.
Package SDK lower bounds remain 3.10.0.

The repair keeps MQTT input in the Core decoder's owned managed body. Large
internal binary values use privately owned, VM-immutable native snapshots across
isolate hops; public callbacks receive mutable owned copies. The existing
negotiated, bounded fragment/batch path also handles singleton gateway recipients.
Older native libraries and custom workers retain their capability fallback.
The App-Lab child-exit race has a deterministic regression. Lifecycle, copy/GC
ownership, file-counter and worker-error paths have regression coverage.
Six added normal/lazy RPC cases at 16,383/16,384/65,537 bytes cover the native
snapshot public-copy path, nested keywords and independent mutable results.
Removing that copy fails the regression; original tests stay unchanged.

Implementation `8a70e37c` passes **all 61 PR checks**, without skipped or
cancelled checks: all 55 [main CI jobs](https://github.com/konsultaner/connectanum-dart/actions/runs/44356684316), all sixteen gateway
performance/memory shards, exact gateway coverage, all mutation gates and both
Codecov contexts, three ObjectBox platforms and package dry runs. GuardMalloc
observes and passes 93 native ownership cases. All 20 standalone MQTT QoS
profiles pass. Critical 64-KiB/window-32 result: peak 61.65/96 MiB, CPU ratio
2.467/4, p95 1.116/2, p99 1.096/2.25 and throughput 0.9467/0.75.

Complete current-source local `bin/verify` passes with both the committed head
and all 21 frozen implementation/test/tool hashes unchanged throughout,
including real Chrome/Dart2Wasm (4,814 Core and 2,830 client cases; 20 existing
native-only browser skips). Qualifying cold comparisons match production
Dart/native source hashes and clear both strict standalone QoS and all 40
normal/six overload gateway cycles. Full PR CI independently qualifies the
complete profile/retention/control matrix.

All 19 benchmark-budget JSON files match `master`; measured critical QoS
budgets equal checked-in values. Numeric memory/performance, coverage and
mutation limits, workloads, queue bounds, warm-up/drain/stall durations,
default VM settings and timeout controls remain unchanged. No forced production
GC or global allocator tuning is added. The completed plan preserves original
failures, rejected candidates and checksum-verified evidence. No merge or release
is made.

Latest release: coordinated `3.0.0-beta.9` publication completed on 2026-11-06.
All eight Dart packages are public, with matching signed native assets for five
platforms. [Release and evidence](https://github.com/konsultaner/connectanum-dart/releases/tag/v3.0.0-beta.9).
Completed plan: [beta.9 release](exec-plans/2026-11-06-3.0.0-beta.9-release.md).
[PR #137](https://github.com/konsultaner/connectanum-dart/pull/137) retains normal
GitHub review for the version metadata and release record. Publication used the
fully qualified commit `72c078f1`; no branch protection was bypassed.

Diagnostic repair is published as draft [PR #139](https://github.com/konsultaner/connectanum-dart/pull/139).
Checkpoint `2fe7337a` passes MessagePack VM and all eight MessagePack browser
shards, package publishing dry runs and five of eight WAMP scenarios. WAMP
fragmentation, buffered file transfers and one heavy RawSocket lifecycle floor
remain red. Hosted full MCP baselines exceed the unchanged 45-second command
deadline; independent test-file isolates are now overlapped, with the native
integration scheduled first. Local matched full-suite times are 27.26 seconds
serial versus 19.46 seconds overlapped, with complete test inventory and all
original timeouts intact. This is exploratory timing, not hosted qualification.
Full MCP and CLI-native clean/restored baselines pass locally with all
2,308 / 1,207 mutants inventoried and unchanged native binary receipts.

Frozen-input `bin/verify` exposed four missing serializer helper manifests,
obsolete workflow-upload counts and a historical MQTT coverage source-hash
mismatch caused by a test-only allocator module declaration. The manifests and
exact upload checks are repaired; the allocator now lives under WAMP's test
module, restoring the MQTT source byte for byte. Complete final `bin/verify`
and all hosted workflow gates remain outstanding.

Current repair evidence: all 426 native Core tests pass. A complete frozen-input
RawSocket campaign inventories all 92 current mutants and records 87 assertion
kills / five compile errors, zero survivors/errors/timeouts. WAMP v3 completes
331 candidates but remains unqualified (12 non-assertion failures and two
survivors); checked range access, stronger pointer/variant assertions and a
populated generic-payload regression address the observed cases. The next full
campaign and hosted proof remain pending.

The diagnostic workflow partitions complete native inventories into four
RawSocket/eight WAMP batches per host, preserving each original 45-minute job
and 30-second native test deadline. An independent per-host aggregate regenerates
the complete inventory, reaudits every raw log and requires zero survivors plus
clean evidence. All batches share one same-run Cargo dependency lock. Browser
E2EE regressions detect three formerly surviving mutants; all 169 browser E2EE
cases pass. The direct native JSON String decoder preserves explicit app decoder
choices and owned mutable output; 65 browser JSON and three native boundary
cases pass. Its local matched WebSocket file gain is about eight percent and is
not hosted throughput qualification. No numeric policy, source/operator scope,
workload or queue limit is relaxed. Final quiet `bin/verify` and all seven
hosted workflow families remain required before PR #139 is ready.

Latest local progress (20 November): `bin/test-fast` passes before the native
candidate change; afterward all 429 Core and six canonical-base64 FFI cases pass.
Segmented CBOR borrows complete encoded values using standard serde, and the
canonical FFI base64 engine uses runtime SIMD with strict 0.21.7 differential
controls. Local timing selects these candidates; hosted throughput remains
unqualified. The b6 WAMP checkpoint passes six of eight scenarios, with the
remaining file/fragmentation floors unchanged. MCP completed-product smoke oracles
and four shared metadata-shape captures preserve the full test/candidate inventory
and deadlines; 146 boundary and 47 recorded-protocol cases pass. Four formerly
surviving CLI counterexamples are assertion-killed, but complete current-source
campaigns are still required. A stale PPT test now checks wire bytes and public
decoded content correctly. The fresh native coverage
receipt preserves all six source pins and all original 979/979 MQTT statements;
quiet final `bin/verify` and all seven final-head workflow families remain
outstanding. See the active plan for
discarded coverage evidence and exact partial-replay limits. PR #139 remains draft.

Current checkpoint `e3bbb70a` passes package dry runs, three ObjectBox hosts and
regular WAMP profiles. WAMP diagnostics still miss WebSocket file and native TLS
fragmentation floors; the active plan records exact measured rates and verified
artifacts. kTLS requires explicit runner module preparation while retaining both
strict flags and the original workload. New MCP controls total 166 cases; selected
native replays detect the additional declaration/protocol failures. The local
frozen e3 `bin/verify` is deliberately interrupted after new diagnostic evidence
arrives and is not a pass. Complete final-source verification remains required;
PR #139 stays draft.

Strict kTLS now passes at `0095bf40` with the original flags/workload. The full
b6 native mutation gates pass on both hosts; MCP aggregate evidence remains
unqualified. A missing live-List traversal regression is repaired and all 204
MessagePack browser tests pass, with its formerly surviving counterexample
assertion-killed. The complete new campaign score, remaining WAMP floors and
quiet final `bin/verify` are still pending; PR #139 remains draft.

Latest native/protocol checkpoint: all 432 Core tests, fresh-process HTTP/3
initialization, three serializer integrations, ten focused canonical-base64 FFI
cases and 65 recorded CLI protocol controls pass. The WAMP false-progress mutant
is assertion-killed in a selected full-inventory replay. CBOR validation reuses
one suffix allocation; TLS retains the exact Ring policy with accelerated record
implementations; the optional public Dart UTF-8 API path preserves Unicode and
old-library fallbacks. Local matched timing selects these candidates but does
not qualify hosted floors. Complete final mutation scores, all WAMP scenarios
and quiet frozen-source `bin/verify` remain pending. PR #139 remains draft.

Quiet frozen `bin/verify` passes at `892f19cd`, including Chrome/Dart2Wasm,
with all 3,178 inputs, head and clean worktree unchanged. That checkpoint also
passes package dry runs, three ObjectBox hosts, regular WAMP profiles and native
TLS fragmentation floors. File/heavy diagnostic floors remain red on the new
Intel runner. An isolated Linux kTLS fixture needs explicit provider selection;
the fix retains the existing Ring client/server algorithms and strict workload.
Two remaining full-MCP non-assertion counterexamples are assertion-killed in
selected 2,308-inventory replays after explicit response/catalog guards; all
1,242 focused MCP/native/evidence controls and four new/old-library base64 cases
pass. Full campaign scores and hosted floor qualification remain pending. The
additional repairs require another final frozen `bin/verify`; PR #139 stays draft.

Strict kTLS passes at `1cc12182`. A third missing-response MCP counterexample is
assertion-killed in a selected full-inventory replay. The CBOR preview now uses
bounded standard Cursor IO after reproducing an arithmetic mutation panic;
a new split-metadata/aligned-argument/fragmented-kwargs regression preserves
borrowing and allocation limits. All 433 Core tests plus integrations pass;
three strict selected native replays retain the complete 350-mutant inventory
and clean/restored baselines. Complete campaign scores, remaining file/heavy
floors and final-source frozen verification are still pending. The completed
focused Linux source/AOT profiles are investigative evidence, not gate passes.

## Release scope

All eight Dart packages and three Rust crates are synchronized at beta.9.
All five native production builds and the router image publication pass. Both
native installers download the published bundle successfully. Seven package tags
publish through existing GitHub OIDC; ObjectBox retains its individual ownership
and uses the existing authenticated Dart CLI. See [publishing](dart_package_publishing.md).

The release includes MQTT 5/3.1.1 QoS 0 over TCP/TLS/WS/WSS and an opt-in,
realm-authorized MQTT ↔ WAMP gateway. Binary payloads, trusted caller identity,
bounded queues, cancellation, teardown and bounded asynchronous client receive
batches have live/regression coverage. Ordinary MQTT PPT remains opaque.
See the [MQTT contract](mqtt.md) and completed
[gateway plan](exec-plans/2026-10-14-mqtt-broker-interoperability.md).

## Last-known verification

| Source/check | Verified result |
| --- | --- |
| Managed-input/RPC repair `8a70e37c`, [main CI](https://github.com/konsultaner/connectanum-dart/actions/runs/44356684316) | All 55 jobs pass on attempt 1, including all sixteen performance/memory shards and exact coverage/mutation gates |
| Managed-input/RPC repair `8a70e37c`, complete PR rollup | All 61 checks pass, zero skipped/cancelled checks; both Codecov contexts, three ObjectBox platforms and package dry runs pass |
| Managed-input/RPC repair `8a70e37c`, committed-head `bin/verify` | Pass, head and all 21 source/test/tool hashes unchanged; Rust/native/VM/consumers/real Chrome/Wasm |
| Managed-input repair, [strict standalone QoS](https://github.com/konsultaner/connectanum-dart/actions/runs/44339526524) | Both cold campaigns pass every original CPU/rate/latency/RSS gate; peaks 54.38/55.68 MiB against 96 MiB |
| Managed-input repair, [cold gateway comparison](https://github.com/konsultaner/connectanum-dart/actions/runs/44339531343) | All 40 normal/six overload candidate cycles pass available absolute checks; peaks 31.39/63 MiB and 75.15/126 MiB |
| Managed-input repair, complete local `bin/verify` | Pass, all 20 source/test/tool hashes unchanged; Rust/native/VM/consumers/Chrome/Wasm; complete source-head CI passes at `8a70e37c` |
| Mapped-input singleton repair, [cold comparison](https://github.com/konsultaner/connectanum-dart/actions/runs/44327753894) | All 40 normal and six overload candidate cycles meet available absolute checks; normal 34.14/63 MiB, p99 1,665–1,738/2,437 us |
| Mapped-input singleton repair, complete local `bin/verify` | Pass, all source hashes unchanged; Rust/native, full VM/consumers and real Chrome/Wasm; historical mapped-input source, superseded by the complete managed-input/RPC qualification |
| Dart 3.14 source `9dc7b2d4`, [CI](https://github.com/konsultaner/connectanum-dart/actions/runs/44268728740) | All 55 main jobs pass, including all 16 memory/performance shards |
| Dart 3.14 full PR checks at `9dc7b2d4` | All 61 checks pass, zero skipped/cancelled; Codecov project 94.20% vs 94.16%, patch 100% |
| Earlier Dart 3.14 source `9dc7b2d4`, local `bin/verify` | Pass, Rust/native/Dart/consumers/ObjectBox/Chrome/Wasm; clean worktree at completion |
| Released source `72c078f1`, [CI](https://github.com/konsultaner/connectanum-dart/actions/runs/42228480314) | All 61 PR checks pass, zero skipped checks; all sixteen performance/memory shards pass |
| Published native builds / production profiles | Five platforms pass, 170 cases, zero skips |
| Fresh hosted-only beta.9 consumer | All eight exact versions; MQTT 5/3.1.1 and both gateway directions pass; zero duplicates |
| Published archive/source audit | Eight archive digests and 315 code/hooks/README/changelog/license files match |
| Merged MQTT source `47e06946`, [main CI](https://github.com/konsultaner/connectanum-dart/actions/runs/42204368959) | All 55 jobs pass |
| PR #136 source `e109df94`, [CI](https://github.com/konsultaner/connectanum-dart/actions/runs/41668179162) | All 59 checks pass, zero skipped jobs |
| PR #136 clean-source `bin/verify` | Pass, Rust/Dart/consumers/Chrome/Wasm; all 3,147 tracked files unchanged |
| Complete MQTT client/gateway hosted coverage | 828/828 executable lines, including client 160/160 |
| Gateway tooling, zero exclusions | 1,084/1,084 statements |
| Added native production lines | 979/979, source-hash proof retained |
| MQTT/Paho integration | 150 cases pass, no skips; ten receive regressions, six fail on original client |
| Sixteen gateway performance/memory shards | All pass; 1,304 samples, 64 translation/four overload results |
| Independent secure smoke | All 264 samples pass |
| Exact default-runtime translation deliveries | 3,850,000; zero duplicates/errors |
| Beta.9 stalled MQTT subscriber peak RSS | 35.6 MiB against unchanged 50 MiB cap |
| Release baseline `47e06946`, local `bin/test-fast` | Pass; all tracked source hashes unchanged |

Beta.9 qualification and publication receipts are retained in the completed
release plan and GitHub release. A clean-source beta.9 `bin/verify` passes with
all 3,148 tracked files unchanged; the final runner-label change is independently
verified by Actionlint and all three ObjectBox platforms. All numeric budgets,
default runtime settings and coverage requirements remain intact. Friendly
benchmark tables remain in the [benchmark package README](../packages/connectanum_bench/README.md#mqtt-and-wamp-gateway),
with complete history in the
[checksum-verified archive](https://github.com/konsultaner/connectanum-dart/releases/tag/benchmark-history-mqtt-gateway-retention-2026-11-02).

## Remaining readiness work

The broader MQTT milestone remains open for QoS 1/2, retained messages/wills,
persistence, credential authentication, full properties and release conformance.
#131 controlled-hardware sign-off remains open: no confirmed exclusive Linux
reservation was available; hosted ARM64 regression gates remain on GitHub Actions.
This beta does not claim final MQTT conformance or controlled-hardware sign-off.

Pre-existing auxiliary blockers remain: strict kTLS lacks Linux TLS ULP support;
WAMP diagnostics miss their existing buffered file/heavy RawSocket floors.
FlatBuffers parity, the broader security audit and regression/mutation target
remain prerequisites for final `3.0.0`. No release gate is relaxed for beta.9.

Checkpoint `f604a27e` WAMP diagnostics still fail three scenario families; all
existing 2,000-Mbps floors remain. Core MessagePack browser coverage is repaired
locally to 178/182 lines (97.802% > 97.29%), with its complete 205-mutant VM gate
passing again at 95.288% and only the same five revalidated functional proofs.
MCP success oracles now assert deliberate product validator/smoke rejections as
ordinary behavior failures; 20 boundary controls keep compiler, signal, asset,
unknown and timeout failures in their original infrastructure classes. A complete
208-exchange real-router fixture adds fast adversarial protocol checks without
removing native cases. Complete current CLI replay, performance repair, quiet
bin/verify and final-head hosted qualification are still pending.
The hosted RawSocket compiler-diagnostic errors are reproduced as ANSI-decorated
Rust E0277 failures. Native campaigns/restorations now request undecorated raw
logs before capture; all 57 native tool tests pass and the strict classifier is
unchanged. The full fast CLI replay retains all 1,207 candidates but still has
183 survivors; it does not substitute for the mandatory native aggregate.
Owned HTTP-client lifecycle, the existing 1,024-page boundary, one-sided WAMP
metadata and resource-notification oracles are being strengthened before the
next full hosted run.
The current local diagnostic controls pass 451 fast CLI cases, 20 smoke-boundary
cases, both clean/restored MCP/native CLI baselines, 117 runner/CI contracts
(one existing skip) and the formerly red RawSocket batch with three correctly
classified compiler failures. Complete inventories now use 32/16 MCP/CLI shards
with all original per-job/per-command deadlines intact. Native JSON binding uses
the standard fused UTF-8/JSON decoder; all 1,895 binding cases pass on VM and
Chrome/Wasm, including malformed-input and owned-value controls. The microbench
shows lower decode cost but hosted WAMP budgets remain unqualified. PR #139
remains draft pending full final-head workflows and quiet bin/verify.

The obsolete D536 automatic CI run is cancelled after preserving its real
HTTP/3 failure and confirming the isolated byte-value repair. Its still-running
jobs occupied hosted concurrency needed for the paired MCP investigation.
Cancellation is not a pass; final complete CI remains mandatory on repaired source.
