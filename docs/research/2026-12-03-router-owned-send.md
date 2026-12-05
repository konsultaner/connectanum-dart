# Router snapshot ownership

The router's generic send path copied Dart fragments into a calloc buffer and
then called ct_send_message, which copied the complete buffer again in Rust.
The native client already uses ct_outbound_buffer_alloc/free and
ct_send_message_owned. The router now resolves that same optional ABI and
transfers one contiguous snapshot, retaining its original WebSocket framing.
It does not use the segmented-send ABI to change continuation boundaries.

A real RawSocket regression sends a 4-MiB EVENT both whole and in fragments,
then overwrites the caller's Dart arrays immediately. Both wire bodies stay
exact. A counter enabled only in ffi-test records the actual borrowed-send
Rust copy: 8,388,676 additional bytes before the change, zero after it.
All 41 runtime contracts and 5,418 router tests pass. The original 64-MiB
fragment limit, synchronous snapshot semantics, Dart copy metric, queue/error
behavior and empty sends remain. Missing any of the three optional symbols
keeps the existing borrowed-send fallback. Before ownership transfer, failures
free the allocation; the native send consumes it on rejection as well as success.

The persistent WAMP reader also gains a bounded 16-KiB BufReader per connection.
A deterministic 16-frame burst requires 48 transport reads before buffering and
at most five afterward. Retained payloads, masks, split/Pending reads,
continuations, interleaved controls and truncation remain covered. This adds
16 KiB of read-ahead storage per WAMP connection; it does not change a configured
queue, message-size limit, frame deadline or the separate TLS buffer bounds.

The unselected AMD EPYC 9V74 host in
[run 47153421881](https://github.com/konsultaner/connectanum-dart/actions/runs/47153421881)
compares only the two router server files in ABBA order. Every round holds the
native library, driver, scenarios, policies, locks and one original-source AOT
client constant. Loaded native-library hashes match in 25 processes per round.
Both candidate rounds pass all 24 original policies. The final baseline round
fails; that negative control is retained. TLS JSON lifecycle medians improve
7.78% contiguous and 15.69% fragmented, while TLS MessagePack medians regress
7.33% and 6.35%. These mixed results establish no uniform throughput gain.

The separate canonical command builds the candidate's own default AOT worker
and passes all eight scenarios / 117 workloads on its first measured attempt.
No workload, repetition, concurrency, timeout, runner choice, runtime flag,
assertion rule or numeric gate is changed. Absolute rates are not compared
against older different-host failures. Artifact 15751641699 SHA256 is
`00ec1c53113a0dff463fc6f59bb689cf2cd47a4b580f77561b3df2737738d42e`.

An earlier comparison preparation stopped before any workload when separately
built worker snapshots differed. The corrected comparison fixes one original
AOT client across server variants; it does not qualify a hybrid product build.
The original cold-start workflow and complete current-source CI/mutation/local
verification remain separate requirements for PR readiness.
