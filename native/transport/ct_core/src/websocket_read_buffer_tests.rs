use super::*;
use std::pin::Pin;
use std::sync::atomic::AtomicUsize;
use std::task::{Context, Poll};
use tokio::io::ReadBuf;

struct BurstReadProbe {
    wire: Bytes,
    reads: Arc<AtomicUsize>,
}

impl AsyncRead for BurstReadProbe {
    fn poll_read(
        self: Pin<&mut Self>,
        _: &mut Context<'_>,
        buffer: &mut ReadBuf<'_>,
    ) -> Poll<io::Result<()>> {
        let this = self.get_mut();
        this.reads.fetch_add(1, Ordering::Relaxed);
        let len = buffer.remaining().min(this.wire.len());
        buffer.put_slice(&this.wire.split_to(len));
        Poll::Ready(Ok(()))
    }
}

#[tokio::test]
async fn websocket_fragment_burst_amortizes_transport_reads_without_changing_retained_frames() {
    for masked in [false, true] {
        let mut wire = Vec::new();
        for value in 0..16u8 {
            wire.extend(frame(&vec![value; 4096], masked).0);
        }
        let reads = Arc::new(AtomicUsize::new(0));
        let mut reader = websocket_frame_reader(BurstReadProbe {
            wire: Bytes::from(wire),
            reads: Arc::clone(&reads),
        });
        let pool = Arc::new(WebSocketBufferPool::default());
        let mut retained = Vec::new();
        for _ in 0..16 {
            let WebSocketFrame::Data { payload, .. } =
                read_websocket_frame_mode(&mut reader, &pool, masked)
                    .await
                    .unwrap()
            else {
                panic!("expected data frame")
            };
            retained.push(payload);
        }
        for (value, payload) in retained.iter().enumerate() {
            assert_eq!(payload.as_ref(), vec![value as u8; 4096]);
        }
        // 16 * (4096 payload + 4/8 header) bytes fit in five 16-KiB
        // reads from this deterministic source; payload reads are capped at 4 KiB.
        assert!(
            reads.load(Ordering::Relaxed) <= 5,
            "one transport read per header field prevents burst amortization: {} reads",
            reads.load(Ordering::Relaxed)
        );
    }
}

#[tokio::test]
async fn buffered_websocket_reader_preserves_pending_controls_and_truncated_frames() {
    for masked in [false, true] {
        let payload = vec![0x73; 65_537];
        let (mut wire, payload_start) = frame(&payload, masked);
        wire[0] = 0x02;
        let (mut ping, _) = frame(b"ping", masked);
        ping[0] = 0x89;
        wire.extend(ping);
        let (mut continuation, _) = frame(&vec![0x74; 4095], masked);
        continuation[0] = 0x80;
        wire.extend(continuation);
        let (mut pong, _) = frame(b"pong", masked);
        pong[0] = 0x8a;
        wire.extend(pong);
        let (mut truncated, start) = frame(&vec![0xee; 8193], masked);
        truncated.truncate(start + 17);
        wire.extend(truncated);
        let mut reader = websocket_frame_reader(FrameReadProbe {
            wire,
            offset: 0,
            payload_start,
            initialized_payload_bytes: None,
            yielded: false,
        });
        let pool = Arc::new(WebSocketBufferPool::default());
        let WebSocketFrame::Data {
            opcode,
            fin,
            payload: retained,
        } = read_websocket_frame_mode(&mut reader, &pool, masked)
            .await
            .unwrap()
        else {
            panic!("expected data")
        };
        let mut accumulator = WebSocketMessageAccumulator::new(Arc::clone(&pool));
        accumulator.push(opcode, fin, retained.clone()).unwrap();
        assert!(accumulator.take_complete().is_none());
        let WebSocketFrame::Ping(ping) = read_websocket_frame_mode(&mut reader, &pool, masked)
            .await
            .unwrap()
        else {
            panic!("expected ping")
        };
        assert_eq!(ping.as_ref(), b"ping");
        let WebSocketFrame::Data {
            opcode,
            fin,
            payload: continuation,
        } = read_websocket_frame_mode(&mut reader, &pool, masked)
            .await
            .unwrap()
        else {
            panic!("expected continuation")
        };
        accumulator.push(opcode, fin, continuation).unwrap();
        let complete = accumulator.take_complete().unwrap().into_bytes(&pool);
        let mut expected = payload.clone();
        expected.extend(vec![0x74; 4095]);
        assert_eq!(complete.as_ref(), expected);
        let WebSocketFrame::Pong(pong) = read_websocket_frame_mode(&mut reader, &pool, masked)
            .await
            .unwrap()
        else {
            panic!("expected pong")
        };
        assert_eq!(pong.as_ref(), b"pong");
        assert!(read_websocket_frame_mode(&mut reader, &pool, masked)
            .await
            .is_err());
        assert!(
            reader.get_ref().yielded,
            "partial read must have yielded Pending"
        );
        assert_eq!(retained.as_ref(), payload);
    }
}

#[tokio::test]
async fn websocket_json_delivery_retains_large_aligned_arguments() {
    let args = Bytes::from(format!("[\"{}\"]", "a".repeat(65_532)));
    let data = CompletedWebSocketMessage::Segmented {
        segments: vec![
            Bytes::from_static(b"[36,7,9,{},"),
            args.clone(),
            Bytes::from_static(b",{\"worker\":7}]"),
        ],
        len: args.len() + b"[36,7,9,{},,{\"worker\":7}]".len(),
    };
    let pool = Arc::new(WebSocketBufferPool::default());
    let (tx, mut rx) = mpsc::channel(1);
    handle_websocket_message(rawsocket::Serializer::Json, data, &pool, &tx)
        .await
        .unwrap();
    let parsed = rx.recv().await.unwrap();
    let wamp::WampMessage::Event { payload, .. } = parsed.message else {
        panic!("expected EVENT");
    };
    assert_eq!(payload.args.unwrap().as_ptr(), args.as_ptr());
    assert_eq!(payload.kwargs.unwrap().as_ref(), b"{\"worker\":7}");
    assert!(matches!(parsed.raw, wamp::RawFrame::Segmented { .. }));
}

struct FrameReadProbe {
    wire: Vec<u8>,
    offset: usize,
    payload_start: usize,
    initialized_payload_bytes: Option<usize>,
    yielded: bool,
}

impl AsyncRead for FrameReadProbe {
    fn poll_read(
        self: Pin<&mut Self>,
        cx: &mut Context<'_>,
        buffer: &mut ReadBuf<'_>,
    ) -> Poll<io::Result<()>> {
        let this = self.get_mut();
        if this.offset >= this.payload_start {
            this.initialized_payload_bytes
                .get_or_insert(buffer.initialized().len());
            if !this.yielded {
                this.yielded = true;
                cx.waker().wake_by_ref();
                return Poll::Pending;
            }
        }
        let end = this
            .wire
            .len()
            .min(this.offset + buffer.remaining().min(4093));
        buffer.put_slice(&this.wire[this.offset..end]);
        this.offset = end;
        Poll::Ready(Ok(()))
    }
}

fn frame(payload: &[u8], masked: bool) -> (Vec<u8>, usize) {
    let mut wire = vec![0x82];
    let flag = if masked { 0x80 } else { 0 };
    match payload.len() {
        0..=125 => wire.push(flag | payload.len() as u8),
        126..=65535 => {
            wire.push(flag | 126);
            wire.extend_from_slice(&(payload.len() as u16).to_be_bytes());
        }
        _ => {
            wire.push(flag | 127);
            wire.extend_from_slice(&(payload.len() as u64).to_be_bytes());
        }
    }
    let mask = [0x13, 0x57, 0x9b, 0xdf];
    if masked {
        wire.extend_from_slice(&mask);
    }
    let start = wire.len();
    wire.extend(payload.iter().enumerate().map(
        |(i, value)| {
            if masked {
                value ^ mask[i & 3]
            } else {
                *value
            }
        },
    ));
    (wire, start)
}

#[tokio::test]
async fn fresh_websocket_payload_avoids_full_buffer_initialization_and_next_frame_read() {
    for masked in [false, true] {
        for len in [1, 125, 126, 4097, 131071] {
            let payload: Vec<u8> = (0..len).map(|i| (i % 251) as u8).collect();
            let (mut wire, payload_start) = frame(&payload, masked);
            let frame_end = wire.len();
            let (next, _) = frame(b"next", masked);
            wire.extend(next);
            let mut reader = FrameReadProbe {
                wire,
                offset: 0,
                payload_start,
                initialized_payload_bytes: None,
                yielded: false,
            };
            let pool = Arc::new(WebSocketBufferPool::default());
            let received = read_websocket_frame_mode(&mut reader, &pool, masked)
                .await
                .unwrap();
            let WebSocketFrame::Data { payload: first, .. } = received else {
                panic!("expected data frame");
            };
            assert_eq!(first.as_ref(), payload, "len={len} masked={masked}");
            assert_eq!(reader.offset, frame_end, "read consumed the next frame");
            assert_eq!(
                reader.initialized_payload_bytes,
                Some(0),
                "the full payload buffer was initialized before being overwritten"
            );
            let next = read_websocket_frame_mode(&mut reader, &pool, masked)
                .await
                .unwrap();
            let WebSocketFrame::Data {
                payload: second, ..
            } = next
            else {
                panic!("expected next data frame");
            };
            assert_eq!(second.as_ref(), b"next");
            assert_eq!(first.as_ref(), payload, "retained bytes changed");
        }
    }
}

#[tokio::test]
async fn truncated_websocket_payload_never_exposes_or_reuses_stale_bytes() {
    for masked in [false, true] {
        let pool = Arc::new(WebSocketBufferPool::default());
        let mut stale = pool.acquire(131071);
        stale.as_mut_slice().fill(0xee);
        drop(stale);
        let (mut wire, start) = frame(&vec![0x5a; 8193], masked);
        wire.truncate(start + 17);
        let error = read_websocket_frame_mode(&mut wire.as_slice(), &pool, masked)
            .await
            .expect_err("truncated payload accepted");
        assert!(error.is_peer_disconnect());
        assert_eq!(pool.available_buffers(), 1, "partial read leaked its owner");
        let (wire, _) = frame(b"new", masked);
        let received = read_websocket_frame_mode(&mut wire.as_slice(), &pool, masked)
            .await
            .unwrap();
        let WebSocketFrame::Data { payload, .. } = received else {
            panic!("expected fresh data frame");
        };
        assert_eq!(payload.as_ref(), b"new");
        assert_eq!(pool.available_buffers(), 0);
        drop(payload);
        assert_eq!(pool.available_buffers(), 1);
    }
}

#[tokio::test]
async fn websocket_json_validates_utf8_before_parsing_for_single_and_fragmented_input() {
    let pool = Arc::new(WebSocketBufferPool::default());
    let (sender, mut receiver) = mpsc::channel(1);
    for invalid in [vec![0xc0, 0xaf], vec![0xed, 0xa0, 0x80], vec![0xc3]] {
        let mut wire = b"[36,7,9,{},[\"".to_vec();
        wire.extend_from_slice(&invalid);
        wire.extend_from_slice(b"\"]]");
        for fragmented in [false, true] {
            let data = Bytes::copy_from_slice(&wire);
            let frame = if fragmented {
                CompletedWebSocketMessage::Segmented {
                    segments: vec![data.slice(..7), data.slice(7..)],
                    len: data.len(),
                }
            } else {
                CompletedWebSocketMessage::Single(data)
            };
            let result =
                handle_websocket_message(rawsocket::Serializer::Json, frame, &pool, &sender).await;
            assert_eq!(
                result,
                Err("websocket text frame payload is not valid UTF-8".into())
            );
            assert!(receiver.try_recv().is_err());
        }
    }
    let wire = Bytes::from_static("[36,7,9,{},[\"é🙂\"]]".as_bytes());
    let split = wire.iter().position(|byte| *byte == 0xc3).unwrap() + 1;
    handle_websocket_message(
        rawsocket::Serializer::Json,
        CompletedWebSocketMessage::Segmented {
            segments: vec![wire.slice(..split), wire.slice(split..)],
            len: wire.len(),
        },
        &pool,
        &sender,
    )
    .await
    .unwrap();
    let message = receiver.recv().await.unwrap();
    assert_eq!(message.raw.into_bytes(), wire);
}

#[tokio::test]
async fn websocket_json_utf8_matches_scalar_validation_at_vector_boundaries() {
    let pool = Arc::new(WebSocketBufferPool::default());
    let (sender, mut receiver) = mpsc::channel(1);
    let scalars: &[&[u8]] = &[
        b"ascii",
        "é".as_bytes(),
        "€".as_bytes(),
        "🙂".as_bytes(),
        &[0x7f],
        &[0xc2, 0x80],
        &[0xf4, 0x8f, 0xbf, 0xbf],
        &[0xed, 0x9f, 0xbf],
        &[0xee, 0x80, 0x80],
        &[0x80],
        &[0xc0, 0xaf],
        &[0xe0, 0x80, 0x80],
        &[0xed, 0xa0, 0x80],
        &[0xf0, 0x80, 0x80, 0x80],
        &[0xf4, 0x90, 0x80, 0x80],
        &[0xff],
        &[0xc3],
        &[0xe2, 0x82],
    ];
    for boundary in [16usize, 32, 64, 128, 4096] {
        for offset in boundary - 3..=boundary + 1 {
            for scalar in scalars {
                let mut wire = b"[36,7,9,{},[\"".to_vec();
                wire.resize(offset, b'a');
                wire.extend_from_slice(scalar);
                wire.extend_from_slice(b"\"]]");
                let valid = std::str::from_utf8(&wire).is_ok();
                for fragmented in [false, true] {
                    let bytes = Bytes::copy_from_slice(&wire);
                    let frame = if fragmented {
                        CompletedWebSocketMessage::Segmented {
                            segments: vec![bytes.slice(..offset + 1), bytes.slice(offset + 1..)],
                            len: bytes.len(),
                        }
                    } else {
                        CompletedWebSocketMessage::Single(bytes.clone())
                    };
                    let result = handle_websocket_message(
                        rawsocket::Serializer::Json,
                        frame,
                        &pool,
                        &sender,
                    )
                    .await;
                    if valid {
                        result.unwrap();
                        let parsed = receiver.try_recv().unwrap();
                        assert_eq!(parsed.raw.into_bytes(), bytes);
                    } else {
                        assert_eq!(
                            result,
                            Err("websocket text frame payload is not valid UTF-8".into())
                        );
                        assert!(receiver.try_recv().is_err());
                    }
                }
            }
        }
    }
}
