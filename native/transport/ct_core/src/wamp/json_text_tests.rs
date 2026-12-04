use super::test_support::{assert_condition, unexpected_message, AssertSuccess};
use super::*;

fn assert_matches_byte_decoder(wire: Bytes) {
    let text = std::str::from_utf8(&wire).assert_success();
    let expected = parse_message(Serializer::Json, wire.clone())
        .map(|parsed| parsed.message)
        .map_err(|error| format!("{error:?}"));
    let actual = parse_json_text_message(&wire, text)
        .map(|parsed| {
            let raw = parsed.raw.into_bytes();
            assert_eq!(raw.as_ptr(), wire.as_ptr());
            assert_eq!(raw, wire);
            parsed.message
        })
        .map_err(|error| format!("{error:?}"));
    assert_eq!(actual, expected);
}

#[test]
fn validated_text_preserves_all_payload_kinds_unicode_and_offset_views() {
    let args = serde_json::to_string(&serde_json::json!([
        "x".repeat(65_536), "é🙂", "\\\"\n\u{0000}", {"nested": [true, null]}
    ]))
    .assert_success();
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
        let wire = format!(" \n{prefix}{args},{{\"worker\":7,\"custom\":[true,null]}}] \t");
        let storage = Bytes::from(format!("bad{wire}bad"));
        assert_matches_byte_decoder(storage.slice(3..storage.len() - 3));
    }
}

#[test]
fn validated_text_retains_original_grammar_errors_and_unknown_messages() {
    for wire in [
        "[]",
        "[",
        "null",
        "{}",
        "[true]",
        "[-1]",
        "[2,7]",
        "[2,7,{}] trailing",
        "[36,7,9,{},null,{}]",
        "[36,7,9,{},true]",
        "[36,7,9,{},[],true]",
        "[36,7,9,{},[\"\\uD800\"]]",
        "[36,7,9,{},[\"\\q\"]]",
        "[999,\"é🙂\",[true,null],{}]",
        "[2,7,{}]",
        "[50,7,{},[]]",
    ] {
        assert_matches_byte_decoder(Bytes::copy_from_slice(wire.as_bytes()));
    }
}

#[test]
fn validated_text_rejects_different_owners_and_inexact_frame_spans() {
    // Metadata-only messages avoid payload slice panics if this guard is mutated;
    // the observable failure is our assertion that mismatched documents reject.
    let original = Bytes::from_static(b"[2,9,{}]");
    let other = Bytes::from_static(b"[2,7,{}]");
    let text = std::str::from_utf8(&other).assert_success();
    assert!(matches!(
        parse_json_text_message(&original, text),
        Err(ParseError::Deserialize(_))
    ));
    let text = std::str::from_utf8(&original).assert_success();
    assert!(matches!(
        parse_json_text_message(&original.slice(..original.len() - 1), text),
        Err(ParseError::Deserialize(_))
    ));
    let same_value_different_owner = Bytes::copy_from_slice(&original);
    assert!(matches!(
        parse_json_text_message(&same_value_different_owner, text),
        Err(ParseError::Deserialize(_))
    ));
}

#[test]
fn validated_text_keeps_large_payload_owned_without_a_frame_copy() {
    let args = format!("[\"{}\"]", "a".repeat(131_072));
    let frame = Bytes::from(format!("[36,7,9,{{}},{args},{{\"worker\":7}}]"));
    let text = std::str::from_utf8(&frame).assert_success();
    let (parsed, allocated) =
        test_allocations::allocated_bytes(|| parse_json_text_message(&frame, text));
    let parsed = parsed.assert_success();
    assert_condition!(
        allocated < 16 * 1024,
        "payload copy allocated {allocated} bytes"
    );
    assert_eq!(parsed.raw.clone().into_bytes().as_ptr(), frame.as_ptr());
    let payload = match parsed.message {
        WampMessage::Event { payload, .. } => payload,
        message => unexpected_message(message),
    };
    let expected_start = frame.as_ptr() as usize + b"[36,7,9,{},".len();
    assert_eq!(
        payload.args.as_ref().assert_success().as_ptr() as usize,
        expected_start
    );
    drop(parsed.raw);
    drop(frame);
    assert_eq!(payload.args.assert_success().as_ref(), args.as_bytes());
    assert_eq!(payload.kwargs.assert_success().as_ref(), br#"{"worker":7}"#);
}
