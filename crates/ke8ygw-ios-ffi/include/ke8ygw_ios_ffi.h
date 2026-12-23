// C interface of crates/ke8ygw-ios-ffi. Keep in step with src/abi.rs.
#ifndef KE8YGW_IOS_FFI_H
#define KE8YGW_IOS_FFI_H

#include <stddef.h>
#include <stdint.h>

/// The version of this C interface.
uint32_t ke8ygw_abi_version(void);

/// Answers one JSON-RPC request with a NUL-terminated UTF-8 reply. Free it with
/// ke8ygw_free_string. Never returns NULL.
char *_Nonnull ke8ygw_call(const uint8_t *_Nullable request, size_t len);

/// Frees a reply from ke8ygw_call.
void ke8ygw_free_string(char *_Nullable reply);

#endif
