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
