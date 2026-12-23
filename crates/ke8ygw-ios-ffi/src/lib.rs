//! C interface that embeds a node in the iOS app.
//!
//! Swift sends the same JSON-RPC 2.0 messages as the other UIs, in process
//! instead of over a WebSocket. See section 12 of docs/V1_DESIGN_SPEC.md.
//!
//! Milestone 0 skeleton: `node.version` is the only method. The Node API's
//! methods arrive with `ke8ygw-node`, and this crate only passes them through.

mod abi;

use serde_json::{Value, json};

/// Changes only when the C functions themselves change, never for new methods.
pub const ABI_VERSION: u32 = 1;

const PARSE_ERROR: i64 = -32700;
const INVALID_REQUEST: i64 = -32600;
const METHOD_NOT_FOUND: i64 = -32601;
const INTERNAL_ERROR: i64 = -32603;

/// Answers one JSON-RPC request. Bad input gets an error reply, never a panic.
///
/// Notifications and batches are refused: Swift always waits for one reply.
pub fn handle(request: &[u8]) -> String {
    let Ok(request) = serde_json::from_slice::<Value>(request) else {
        return error(&Value::Null, PARSE_ERROR, "The request is not valid JSON.");
    };
    let id = match request.get("id") {
        Some(id @ (Value::String(_) | Value::Number(_))) => id.clone(),
        _ => {
            return error(
                &Value::Null,
                INVALID_REQUEST,
                "The request needs a string or number id.",
            );
        }
    };
    if request.get("jsonrpc").and_then(Value::as_str) != Some("2.0") {
        return error(&id, INVALID_REQUEST, "The request is not JSON-RPC 2.0.");
    }
    match request.get("method").and_then(Value::as_str) {
        Some("node.version") => json!({
            "jsonrpc": "2.0",
            "id": id,
            "result": { "version": env!("CARGO_PKG_VERSION"), "abi": ABI_VERSION },
        })
        .to_string(),
        Some(_) => error(&id, METHOD_NOT_FOUND, "The node has no such method."),
        None => error(&id, INVALID_REQUEST, "The request has no method."),
    }
}

fn error(id: &Value, code: i64, message: &str) -> String {
    json!({
        "jsonrpc": "2.0",
        "id": id,
        "error": { "code": code, "message": message },
    })
    .to_string()
}

/// The reply when handling a request panicked.
fn internal_error() -> String {
    error(
        &Value::Null,
        INTERNAL_ERROR,
        "The node failed unexpectedly.",
    )
}

#[cfg(test)]
mod tests {
    use super::*;

    fn reply(request: &str) -> Value {
        serde_json::from_str(&handle(request.as_bytes())).expect("replies are JSON")
    }

    #[test]
    fn version_matches_the_workspace() {
        let reply = reply(r#"{"jsonrpc":"2.0","id":7,"method":"node.version"}"#);
        assert_eq!(reply["id"], 7);
        assert_eq!(reply["result"]["version"], env!("CARGO_PKG_VERSION"));
        assert_eq!(reply["result"]["abi"], ABI_VERSION);
    }

    #[test]
    fn unknown_method_keeps_the_id() {
        let reply = reply(r#"{"jsonrpc":"2.0","id":"a","method":"qso.log"}"#);
        assert_eq!(reply["id"], "a");
        assert_eq!(reply["error"]["code"], METHOD_NOT_FOUND);
    }

    #[test]
    fn bad_input_is_an_error_reply() {
        assert_eq!(reply("{")["error"]["code"], PARSE_ERROR);
        assert_eq!(
            serde_json::from_str::<Value>(&handle(&[0xff, 0x00])).unwrap()["error"]["code"],
            PARSE_ERROR
        );
        for request in [
            "[]",
            "null",
            r#"{"jsonrpc":"2.0","method":"node.version"}"#,
            r#"{"id":1,"method":"node.version"}"#,
            r#"{"jsonrpc":"2.0","id":1}"#,
        ] {
            assert_eq!(
                reply(request)["error"]["code"],
                INVALID_REQUEST,
                "{request}"
            );
        }
    }
}
