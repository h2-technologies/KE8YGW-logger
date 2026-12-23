//! The C functions Swift calls, declared in `include/ke8ygw_ios_ffi.h`.
//!
//! The only module in this crate allowed `unsafe`. Keep logic out of it.
#![allow(unsafe_code)]

use std::ffi::{CString, c_char};
use std::panic::catch_unwind;

/// The version of this C interface.
#[unsafe(no_mangle)]
pub extern "C" fn ke8ygw_abi_version() -> u32 {
    crate::ABI_VERSION
}

/// Answers one JSON-RPC request with a NUL-terminated UTF-8 reply, which the
/// caller frees with [`ke8ygw_free_string`]. Never returns null.
///
/// # Safety
///
/// `request` must point to `len` readable bytes that do not change during the
/// call, or be null.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn ke8ygw_call(request: *const u8, len: usize) -> *mut c_char {
    let bytes = if request.is_null() {
        &[]
    } else {
        // SAFETY: the caller promises `len` readable, unchanging bytes, and the
        // null case is handled above.
        unsafe { std::slice::from_raw_parts(request, len) }
    };
    // A panic must not unwind into Swift.
    let reply = catch_unwind(|| crate::handle(bytes)).unwrap_or_else(|_| crate::internal_error());
    // JSON escapes NUL, so a reply never holds one.
    CString::new(reply).unwrap_or_default().into_raw()
}

/// Frees a reply from [`ke8ygw_call`].
///
/// # Safety
///
/// `reply` must come from [`ke8ygw_call`] and not have been freed, or be null.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn ke8ygw_free_string(reply: *mut c_char) {
    if !reply.is_null() {
        // SAFETY: the caller promises an unfreed pointer from `into_raw`.
        drop(unsafe { CString::from_raw(reply) });
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::ffi::CStr;

    fn call(request: *const u8, len: usize) -> String {
        // SAFETY: each test passes a live slice or null, and the reply is read
        // before it is freed once.
        unsafe {
            let reply = ke8ygw_call(request, len);
            let text = CStr::from_ptr(reply).to_str().unwrap().to_owned();
            ke8ygw_free_string(reply);
            text
        }
    }

    #[test]
    fn a_call_round_trips() {
        let request = br#"{"jsonrpc":"2.0","id":1,"method":"node.version"}"#;
        assert!(call(request.as_ptr(), request.len()).contains(env!("CARGO_PKG_VERSION")));
    }

    #[test]
    fn a_nul_in_the_request_is_still_answered() {
        let request = b"{\"jsonrpc\":\"2.0\",\"id\":\"a\\u0000b\",\"method\":\"x\"}";
        assert!(call(request.as_ptr(), request.len()).contains("no such method"));
    }

    #[test]
    fn null_is_answered_and_safe_to_free() {
        assert!(call(std::ptr::null(), 0).contains("not valid JSON"));
        // SAFETY: null is allowed.
        unsafe { ke8ygw_free_string(std::ptr::null_mut()) };
    }
}
