# Canonical local commands. CI runs the same checks on Linux, Windows and macOS.

set windows-shell := ["powershell.exe", "-NoLogo", "-Command"]

default: ci

fmt:
    cargo fmt --all

fmt-check:
    cargo fmt --all -- --check

clippy:
    cargo clippy --locked --workspace --all-targets -- -D warnings

test:
    cargo test --locked --workspace

# Raspberry Pi target. Needs `rustup target add aarch64-unknown-linux-gnu` once.
pi-check:
    cargo check --locked --workspace --all-targets --target aarch64-unknown-linux-gnu

# iOS app on a simulator. Needs a Mac with Xcode 16 or newer.
ios-test device="iPhone 17":
    xcodebuild test -project ios/KE8YGWLogger/KE8YGWLogger.xcodeproj -scheme KE8YGWLogger -destination "platform=iOS Simulator,name={{device}}" CODE_SIGNING_ALLOWED=NO

ci: fmt-check clippy test pi-check
