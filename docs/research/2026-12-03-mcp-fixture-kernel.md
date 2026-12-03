# Fresh current-source kernels for MCP fixtures

The complete MCP baseline can exceed its unchanged 45-second command deadline
on a hosted runner before any mutation. In failed run 47168801606, public router
example setup takes 12.906 seconds. The fixture still needs an independent
process, every public-source behavior check and the original source-stack
failure oracle. Compiling a stale executable outside the deadline is unsuitable.

The test helper now owns a fresh FrontendServerClient and temporary output per
fixture. It compiles the actual entry point and current mutated workspace,
starts the resulting VM kernel in the same independent VM process, and deletes
the output after fixture cleanup. There is no cross-mutant cache. Compilation,
spawn and readiness share the original 20-second fixture budget; the surrounding
45-second baseline budget is unchanged. Canonical `dart run` lifecycle coverage
still executes the original source path.

The checked implementation is the published frontend_server_client 4.2.0,
already present transitively and now declared as a router development dependency.
Its [Dart SDK reference implementation](https://raw.githubusercontent.com/dart-lang/sdk/main/pkg/frontend_server_client/lib/src/frontend_server_client.dart)
documents compiler ownership and the start/compile/shutdown/kill API. We do not
assume unpublished main-branch exit-handling changes. Unsupported compiler flags
were rejected during investigation and are absent from the implementation.
Real-process regressions verify fresh A/B source, compilation failure cleanup,
late-start timeout cleanup and actual MCP source-stack failure matching. The
standalone compiler-command wrapper starts an additional process; direct client
ownership avoids that unowned intermediate hierarchy.

Same-host Linux ABBA comparison
[47181463529](https://github.com/konsultaner/connectanum-dart/actions/runs/47181463529)
uses original source `5ad88298` and candidate `1813739c`, the same native binary
(`a790d64699e5b912dee4bc5b43dc787ab78d4d0917d2cc972aebcf2940b4f848`),
the same resolved package graph and all 2,263 independently inventoried mutations
and original test hashes. All four source and all four kernel clean/restored
baselines pass on this host. Their median reporter times are 25.009 versus
23.260 seconds, approximately 7% lower; outer command startup is additional and
the original harness enforces its 45-second limit for every phase. This measured
improvement does not erase the earlier failing host or certify all host speeds.

Artifact 15764240734 SHA256 is
`f309f24101f1bc5b4d302c8717bb49c729eaee184a545f03e87a4ec27d2d1d67`.
Every phase log hash, full inventory and original test hash set was audited.
The private comparison workflow and profiler are not part of the repair branch.
Fresh complete CI and mutation campaigns remain required after integration.
