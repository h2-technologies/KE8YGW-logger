# Project State

Verified state of the v1 build. Update it in the same pull request as the work.
The plan and every decision are in [the design spec](docs/V1_DESIGN_SPEC.md).

As of Dec 23, 2026. Version `1.0.0-alpha.0`.

## Milestones

Winter Field Day 2027 is a side-by-side trial: N3FJP keeps the official log and
ours reads from it. See section 2 of the spec.

| Milestone | For the January trial | Status |
| --- | --- | --- |
| 0 Reset and skeleton | Yes | Done, merged into `dev` Dec 23 |
| 1 Core log and clock | Yes, first | Not started |
| 2 WFD engine and exports | Yes, second | Not started |
| 4 (part) N3FJP inbound, read-only | Yes, third | Not started |
| 3 Sync, accounts, join | Only if the above are solid | Not started |
| 4 GUI, iOS, FLRig, N3FJP inbound | Desktop screens and FLRig only if the above are solid | Not started |
| 5 N3FJP outbound, TUI, relay | No | Not started |
| 6 Hardening, packaging | No | Not started |

Fixed dates: club dress rehearsal Sat Jan 9; feature freeze Sun Jan 10;
Winter Field Day Jan 23-24, 2027; logs due at winterfieldday.org by 23:59 UTC
on March 1, 2027.

## What exists

- The 19-crate workspace from section 3 of the spec. Library crates hold only
  their responsibility docs.
- Binaries `ke8ygw`, `ke8ygw-node`, `ke8ygw-tui` and `ke8ygw-relay` answer
  `--version` and `--help`, with tests that run each binary.
- `crates/ke8ygw-testkit/tests/layering.rs` enforces the allowed edges between
  crates and that only `ke8ygw-netsetup` and `ke8ygw-ios-ffi` may use `unsafe`.
- The iOS app in `ios/KE8YGWLogger` is at Milestone 0 with everything else: it
  embeds the Rust core and shows its version. It cannot log yet. The v0.5.1 app
  and its open fixes stay on `archive/v0` and pull request #158.
- CI runs format, Clippy and tests on Linux, Windows and macOS, plus an
  aarch64 Linux check for the Raspberry Pi. Security scanning (cargo-audit,
  cargo-deny, Semgrep, actionlint) and Scorecard carry over from v0.

## Open follow-ups

- Push the archive tag. The v0.5.1 code is on the `archive/v0` branch, but the
  session that did the reset could not push tags. The owner runs:
  `git tag -a archive/v0.5.1-final 1bee7803b0c4021b6b74926b7d174573e9c84737 -m "Final v0.5.1 code before the v1 restart" && git push origin archive/v0.5.1-final`.
  The name avoids the `v*.*.*` pattern that would have triggered the old
  release workflow.
- Point DNS for `ke8ygw.h2tech.dev` at the Vultr VPS and get a Let's Encrypt
  certificate before Milestone 5. `.dev` domains are HTTPS-only.
- Start Windows code-signing identity verification (Azure Artifact Signing or
  an OV certificate) in November so it is ready for Milestone 6.
- Before Milestone 3, confirm whether the Apple team holds the multicast
  networking entitlement the v0 app declared. Bonjour discovery does not need it.
- Build `sections.toml` from the official ARRL and RAC lists and cross-check it
  against the LOCATION choices on WFDA's submission form (Milestone 2).
- Confirm the N3FJP Winter Field Day Contest Log class field follows the 2027
  naming, and whether its API announces contacts logged at other networked PCs
  (before the Jan 9 rehearsal).
- Run the N3FJP network protocol test in section 10 of the spec on a copied log
  before building outbound.
- Branch protection: if `dev` or `main` require the old CI job names, switch
  the required check to `CI result`, which this CI still reports.

## Porting candidates from archive/v0

Porting is allowed when the code fits the v1 design, with new tests. Worth
reviewing before writing from scratch:

| v0 path on `archive/v0` | Could help with |
| --- | --- |
| `crates/ham-core/src/adif.rs` | ADIF import/export (Milestone 2) |
| `crates/ham-core/src/event.rs`, `crates/ham-core/src/store.rs` | Hash chain and JSONL append/verify (Milestone 1) |
| `crates/ham-server/src/projector.rs` | JSONL to SurrealDB projection (Milestone 1) |
| `crates/ham-core/src/contest.rs` | Versioned contest definitions (Milestone 2); v1 uses TOML plus rule kinds |
| `crates/ham-core/src/rig.rs` | Rig state model for FLRig (Milestone 4) |
