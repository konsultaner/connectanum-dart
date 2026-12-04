# Private WAMP CPU profiler setup

Actual Ubuntu26.04 runner package inventories show linux-tools-common and the
versioned7.0.0 tools do not contain perf. Install the separate linux-perf package.
Primary Ubuntu package index: https://packages.ubuntu.com/linux-perf
The index lists linux-perf for resolute26.04 as Linux performance analysis tools.
Resolve its actual ELF from dpkg-L, probe the software cpu-clock event BEFORE
expensive builds, and fail visibly if profiling is unavailable. Never label an
unprofiled diagnostic as CPU evidence. Keep the actual DSO with the raw perf data.

Historical private47231283664/47232957059 lack CPU data. Attempt47234331745
fails before workloads because its exact package inventory contains no perf.
These are retained diagnostics/setup failures and are not qualifications.
No workload, TLS cipher, numerical policy, sampler or canonical workflow is
changed by this private profiling tool. Profiling itself perturbs timing; its
output cannot qualify any throughput/latency gate.


## Private record-buffer site split

This diagnostic commit adds internal counters only, preserving every original
aggregate and the original 48-byte C snapshot ABI. IDs are: 0 owned Payload clone,
1 borrowed Payload into_vec, 2 PayloadU16 clone, 3 PayloadU16 read,
4 PayloadU8 clone, 5 PayloadU8 read, 6 OutboundOpaqueMessage into_plain_message,
7 PrefixedPayload clone. Snapshot stderr lines include the actual process ID.
All eight call sites retain the original copy and aggregate increment. The
private source manifest records the modified actual bytes. The ABI guard test
runs one passing test; all eleven existing Rustls observer tests pass.

Counts are cumulative, process-wide and sampled without pausing IO. Compute
per-process differences around the original workloads; do not infer equality
between a concurrently read site sum and aggregate snapshot. Fan-out already
explains roughly three times the client's outbound bytes in received record
copies. These data identify sites; they do not prove unnecessary amplification.
No profiler, additional counters, prototype prefetch or private workflow is
intended for the repair PR. Original case blocks, counts and floors remain.
