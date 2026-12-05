use super::test_support::AssertSuccess;
use super::*;

fn assert_matches_contiguous(segments: Vec<Bytes>) {
    let wire = RawFrame::from_segments(segments.clone()).into_bytes();
    let expected = parse_message(Serializer::Json, wire.clone())
        .map(|parsed| parsed.message)
        .map_err(|error| format!("{error:?}"));
    let actual = parse_message_segments(Serializer::Json, segments)
        .map(|parsed| {
            assert_eq!(parsed.raw.into_bytes(), wire);
            parsed.message
        })
        .map_err(|error| format!("{error:?}"));
    assert_eq!(actual, expected);
}

fn array(len: usize) -> Bytes {
    Bytes::from(format!("[\"{}\"]", "a".repeat(len - 4)))
}

#[test]
fn aligned_json_arguments_borrow_their_segment_without_payload_allocation() {
    let args = Bytes::from(format!("[\"{}\"]", "a".repeat(65_532)));
    assert_eq!(args.len(), 65_536);
    let segments = vec![
        Bytes::from_static(b"[16,7,{},\"com.example.topic\","),
        args.clone(),
        Bytes::from_static(b",{\"worker\":7}]"),
    ];
    let (parsed, allocated) = test_allocations::allocated_bytes(|| {
        parse_message_segments(Serializer::Json, segments.clone())
    });
    let parsed = parsed.assert_success();
    assert_eq!(
        allocated < 16 * 1024,
        true,
        "aligned JSON allocated {allocated} bytes"
    );
    assert!(matches!(&parsed.message, WampMessage::Publish { .. }));
    let WampMessage::Publish { payload, .. } = parsed.message else {
        unreachable!("PUBLISH variant asserted above");
    };
    let actual = payload.args.assert_success();
    assert_eq!(actual.as_ptr(), args.as_ptr());
    assert_eq!(actual.as_ref(), args.as_ref());
    assert!(matches!(parsed.raw, RawFrame::Segmented { .. }));
}

#[test]
fn every_json_payload_kind_preserves_split_metadata_and_wire_bytes() {
    let args = Bytes::from(
        serde_json::to_vec(&serde_json::json!([
            "x".repeat(65_536), "é🙂", "\\\"\n\u{0000}", {"nested": [true, null]}
        ]))
        .assert_success(),
    );
    for prefix in [
        "[3,{},\"wamp.error.test\",",
        "[6,{},\"wamp.close.normal\",",
        "[8,48,7,{},\"wamp.error.test\",",
        "[16,7,{},\"com.example.topic\",",
        "[36,7,9,{},",
        "[48,7,{},\"com.example.procedure\",",
        "[50,7,{},",
        "[68,7,9,{},",
        "[70,7,{},",
    ] {
        for split in [0, 1, prefix.len() / 2, prefix.len()] {
            let segments = vec![
                Bytes::copy_from_slice(&prefix.as_bytes()[..split]),
                Bytes::copy_from_slice(&prefix.as_bytes()[split..]),
                args.clone(),
                Bytes::from_static(b",{\"worker\":"),
                Bytes::from_static(b"7,\"custom\":[true,null]}]"),
            ];
            let parsed = try_parse_segmented_json(&segments).assert_success();
            assert!(parsed.raw.contains_slice(&args));
            assert_matches_contiguous(segments);
        }
    }
}

#[test]
fn json_keyword_offsets_preserve_whitespace_after_aligned_arguments() {
    let args = array(65_536);
    let padded = Bytes::from(format!(" \n{} \t", std::str::from_utf8(&args).unwrap()));
    let kwargs = "{ \"k\" \t : [ \"é🙂\", 7 ] }";
    let suffix = format!(" \r\n, \t {kwargs} \r\n]");
    for split in [0, 1, suffix.len() / 2, suffix.len()] {
        let segments = vec![
            Bytes::from_static(b"[16,7,{},\"topic\", "),
            padded.clone(),
            Bytes::copy_from_slice(&suffix.as_bytes()[..split]),
            Bytes::copy_from_slice(&suffix.as_bytes()[split..]),
        ];
        let parsed = try_parse_segmented_json(&segments).assert_success();
        assert!(matches!(&parsed.message, WampMessage::Publish { .. }));
        let WampMessage::Publish { payload, .. } = parsed.message else {
            unreachable!("PUBLISH variant asserted above");
        };
        assert_eq!(payload.args.assert_success().as_ref(), args.as_ref());
        assert_eq!(payload.kwargs.assert_success().as_ref(), kwargs.as_bytes());
        assert_matches_contiguous(segments);
    }
}

#[test]
fn json_borrowing_bounds_are_exact_and_fallback_stays_compatible() {
    for len in [65_535, 65_536, 65_537] {
        let segments = vec![
            Bytes::from_static(b"[16,7,{},\"topic\","),
            array(len),
            Bytes::from_static(b"]"),
        ];
        assert_eq!(try_parse_segmented_json(&segments).is_some(), len >= 65_536);
        assert_matches_contiguous(segments);
    }
    let empty_prefix = "[16,7,{\"padding\":\"\"},\"topic\",";
    for len in [65_535, 65_536, 65_537] {
        let padding = "x".repeat(len - empty_prefix.len() - 5);
        let prefix = format!("[16,7,{{\"padding\":\"{padding}\"}},\"topic\",");
        assert_eq!(prefix.len() + 5, len);
        let segments = vec![
            Bytes::from(prefix),
            array(131_072),
            Bytes::from_static(b"]"),
        ];
        assert_eq!(try_parse_segmented_json(&segments).is_some(), len <= 65_536);
        assert_matches_contiguous(segments);
    }
}

#[test]
fn json_array_must_be_the_whole_arguments_field() {
    let candidate = array(65_536);
    for (prefix, suffix) in [
        ("[16,7,{\"shadow\":", "},\"topic\",[\"real\"]]"),
        ("[16,7,{},\"topic\",[", "]]"),
        ("[16,7,{},\"topic\",[\"real\"],null,", "]"),
        ("[999,", "]"),
    ] {
        let segments = vec![Bytes::from(prefix), candidate.clone(), Bytes::from(suffix)];
        assert!(try_parse_segmented_json(&segments).is_none());
        assert_matches_contiguous(segments);
    }
    let segments = vec![
        Bytes::from_static(b"[16,7,{},\"topic\","),
        Bytes::from(format!("{{\"object\":\"{}\"}}", "x".repeat(65_536))),
        Bytes::from_static(b"]"),
    ];
    assert!(try_parse_segmented_json(&segments).is_none());
    assert_matches_contiguous(segments);
}

#[test]
fn empty_json_fragments_cannot_exceed_the_owner_copy_budget() {
    let maximum = 65_536 / std::mem::size_of::<Bytes>();
    for count in [maximum - 1, maximum, maximum + 1] {
        let mut segments = vec![Bytes::new(); count - 3];
        segments.extend([
            Bytes::from_static(b"[16,7,{},\"topic\","),
            array(131_072),
            Bytes::from_static(b"]"),
        ]);
        assert_eq!(segments.len(), count);
        assert_eq!(
            try_parse_segmented_json(&segments).is_some(),
            count <= maximum
        );
        assert_matches_contiguous(segments);
    }
}

#[test]
fn json_validation_and_whitespace_match_the_contiguous_parser() {
    let valid = format!("  [\"{}\",\"\\uD800\"] \n", "x".repeat(65_536));
    let segments = vec![
        Bytes::from_static(b"[16,7,{},\"topic\","),
        Bytes::from(valid.clone()),
        Bytes::from_static(b",{\"k\":1,\"k\":2}]"),
    ];
    assert!(try_parse_segmented_json(&segments).is_some());
    assert_matches_contiguous(segments);
    for candidate in [
        format!("{valid},{{}}"),
        format!("{valid} trailing"),
        format!("[\"{}\\q\"]", "x".repeat(65_536)),
        format!("[\"{}\"", "x".repeat(65_536)),
    ] {
        assert_matches_contiguous(vec![
            Bytes::from_static(b"[16,7,{},\"topic\","),
            Bytes::from(candidate),
            Bytes::from_static(b"]"),
        ]);
    }
    for depth in [1, 126, 127, 128, 129, 256] {
        let candidate = format!(
            "{}\"{}\"{}",
            "[".repeat(depth),
            "x".repeat(65_536),
            "]".repeat(depth)
        );
        assert_matches_contiguous(vec![
            Bytes::from_static(b"[16,7,{},\"topic\","),
            Bytes::from(candidate),
            Bytes::from_static(b"]"),
        ]);
    }
    let wire = Bytes::from(format!("[16,7,{{}},\"topic\",{valid},{{\"worker\":7}}]"));
    for size in [1, 7, 4096, 65_536] {
        assert_matches_contiguous(wire.chunks(size).map(Bytes::copy_from_slice).collect());
    }
    for location in 0..3 {
        let mut segments = vec![
            Bytes::from_static(b"[16,7,{},\"topic\","),
            array(65_536),
            Bytes::from_static(b",{\"worker\":7}]"),
        ];
        let mut bytes = segments[location].to_vec();
        let index = bytes.len() / 2;
        bytes[index] = 0xff;
        segments[location] = Bytes::from(bytes);
        assert!(try_parse_segmented_json(&segments).is_none());
        assert_matches_contiguous(segments);
    }
}
