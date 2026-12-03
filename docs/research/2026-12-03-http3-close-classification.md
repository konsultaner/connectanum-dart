# HTTP/3 peer closure during setup

The Linux coverage job in [run 47142676776](https://github.com/konsultaner/connectanum-dart/actions/runs/47142676776)
fails the existing connection-churn assertion: a peer application close with
code zero is reported as ProtocolError rather than Graceful. Artifact
15744374091 has SHA256
`b7954838745aac294ea8d4c2d459b2ffa5a3aa48b80cc333e79a3fd31393d051`.
All new WAMP buffered-reader tests pass in that same job.

The two HTTP/3 phases previously disagree. The request-accept loop accepts
zero by inspecting an error-message suffix, while setup accepts only the h3
crate's is_h3_no_error result, which recognizes 0x100. A peer can close after
QUIC admission but before HTTP/3 setup completes, making the result depend
on task ordering. This is separate from WebSocket buffering.

[RFC 9114 section 8](https://www.rfc-editor.org/rfc/rfc9114.html#section-8)
requires unknown peer application error codes to be treated as equivalent to
H3_NO_ERROR; section 8.1 defines H3_NO_ERROR as 0x100. The repair preserves
the existing peer-zero policy consistently across both phases using the typed
Remote/ApplicationClose error. It removes error-string parsing. This narrow
repair does not change general handling of other unknown application codes.
Local, timeout and transport error variants do not match the peer-zero arm;
the existing real H3_INTERNAL_ERROR negative case still requires ProtocolError.

A deterministic regression closes a real QUIC peer with zero before the server
starts HTTP/3 setup. It fails before the repair with ProtocolError/Graceful and
passes after it. All ten admission tests pass, including the original four
bursts of eight churn clients, weak-owner cleanup, exact request/event counts,
and the unchanged three-second operation and six-second drain deadlines.
The original churn fixture and all its assertions remain intact.

Fresh full native coverage and final integrated CI are required before this
source change is qualified. Earlier source-bound receipts cannot be retagged.
