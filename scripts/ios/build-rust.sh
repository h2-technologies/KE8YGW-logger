#!/usr/bin/env bash
# Builds ke8ygw-ios-ffi for the platform and architectures Xcode asks for, and
# puts one static library where the Xcode project links it. The project's
# "Build Rust core" phase runs this on every build; Cargo decides what changed.
#
# Outside Xcode it builds the Apple Silicon simulator in Debug. Override with
# PLATFORM_NAME (iphoneos or iphonesimulator), ARCHS and CONFIGURATION.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# Xcode does not load a shell profile, so Cargo may not be on PATH yet.
# shellcheck source=rust-env.sh
. "$SCRIPT_DIR/rust-env.sh"
require_tool cargo "Install Rust from https://rustup.rs."
require_tool rustup "Install Rust from https://rustup.rs."

PLATFORM_NAME="${PLATFORM_NAME:-iphonesimulator}"
CONFIGURATION="${CONFIGURATION:-Debug}"
ARCHS="${ARCHS:-arm64}"

profile_args=()
profile_dir="debug"
if [[ "$CONFIGURATION" != "Debug" ]]; then
  profile_args=(--release)
  profile_dir="release"
fi
# CI and Xcode Cloud must build exactly what Cargo.lock says.
if [[ -n "${CI:-}" ]]; then
  profile_args+=(--locked)
fi

cd "$REPO_ROOT"
libraries=()
for arch in $ARCHS; do
  case "$PLATFORM_NAME-$arch" in
    iphoneos-arm64) target="aarch64-apple-ios" ;;
    iphonesimulator-arm64) target="aarch64-apple-ios-sim" ;;
    iphonesimulator-x86_64) target="x86_64-apple-ios" ;;
    *)
      echo "error: no Rust target for $PLATFORM_NAME on $arch." >&2
      exit 1
      ;;
  esac
  rustup target add "$target"
  # Xcode's SDKROOT points at iOS, which breaks build scripts that run on the
  # Mac. Cargo finds the right SDK for each target without it. The `+` form
  # keeps the empty array safe in macOS's old bash.
  env -u SDKROOT cargo build -p ke8ygw-ios-ffi --target "$target" \
    ${profile_args[@]+"${profile_args[@]}"}
  libraries+=("target/$target/$profile_dir/libke8ygw_ios_ffi.a")
done

out="artifacts/ios/$CONFIGURATION-$PLATFORM_NAME"
mkdir -p "$out"
xcrun lipo -create "${libraries[@]}" -output "$out/libke8ygw_ios_ffi.a"
echo "Rust core ready: $out/libke8ygw_ios_ffi.a"
