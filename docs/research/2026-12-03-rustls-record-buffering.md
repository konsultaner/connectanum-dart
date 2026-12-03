# Bounded TLS record buffering

The December diagnostic repair adds functional read-buffer changes to the pinned
Rustls 0.23.45 fork. The October copy-observer reports describe their original
source checkpoints; they do not establish that the current fork is observer-only.
The upstream commit/checksums and modified-file inventory stay unchanged. The
current source digest is regenerated from the actual patched file and checked by
`tool/check_rustls_source.py`.

## Behavior and bounds

The first read still offers 4,096 bytes. Once at least that many bytes of an
application-data record with outer version 3.3 are buffered, its two-byte length
can guide the next allocation. The existing application buffer maximum remains
18,437 bytes; joined handshake buffering remains capped at 65,535 bytes. These
are allocation bounds, not changes to TLS validation or negotiated algorithms.
The normal Rustls record validator remains authoritative.

An active connection can reuse an already grown buffer between records. If its
underlying reader reports EOF or an error, including WouldBlock, an empty buffer
shrinks back to the original 4 KiB. Partial records are never discarded. Oversized
handshake storage still shrinks through the original transition to the normal
read bound. The Tokio adapter translates Pending into WouldBlock. Neither the old
nor the new implementation shrinks merely because the application stops calling
read after consuming a record; the next read is the relevant boundary.

Four direct buffer regressions cover active reuse, idle/error/EOF shrink, pending
bytes and handshake limits. The active-reuse assertion fails before repair while
the other three pass. All four pass afterward, alongside 247 Rustls, 14 Tokio-
Rustls, 446 Core, 318 FFI and four integration tests. Earlier public-API controls
also retain first/short reads, oversized-length rejection and corrupt-record
rejection. No new allocator, GC, queue, compiler or runner setting is introduced.

## Performance evidence and limits

The fixed-bundle ABBA investigation is run
[47130742665](https://github.com/konsultaner/connectanum-dart/actions/runs/47130742665),
source `4e70c11c`, on an unselected AMD EPYC 9V45 hosted runner. Both versions use
byte-identical Dart AOT shared objects. Each round verifies loaded native-library
hashes in 25 descendant processes; bundle/library/driver/source inputs stay frozen.
Every round passes the original 24-workload policy. The same run's separate,
unchanged canonical command automatically builds its AOT workers and passes all
eight scenarios / 117 workloads on its first attempt.

Paired rates are mixed: TLS RPC lifecycle medians improve 1.8–6.5%, while TLS
pub/sub medians range from -11.3% to +7.2%; unchanged cleartext controls also vary
from -7.6% to +15.4%. This establishes no uniform causal throughput gain. The
complete gate pass qualifies the measured source/host, not every hosted CPU or
whole-component production readiness. Earlier Intel/AMD failures are retained;
no host is selected and no original floor, repetition or workload is changed.

Artifact 15739195047 has SHA256
`51c5586d875c2862029adedf3fa1ab5bb6a6d35d552e958c43465e2d6f6a680c`.
Final PR verification remains separate and uses the complete original workflows.

That subsequent integrated-source run
[47138306675](https://github.com/konsultaner/connectanum-dart/actions/runs/47138306675)
on AMD EPYC 7763 executes all 117 workloads but fails eleven fragmentation
throughput findings. Native TLS JSON contiguous lifecycle is 1,340.502 Mbps
against the original 2,000-Mbps floor. The earlier different-host pass does
not override this result or qualify the PR. Artifact 15744701894 SHA256 is
`4fd3ca18f563eb1aacfd5512d554da12bf3df2ab88f8a41746954cf21a8adfc0`.
The source improvements retain their measured allocation/read regressions;
further source work is needed to satisfy the complete performance gate.
