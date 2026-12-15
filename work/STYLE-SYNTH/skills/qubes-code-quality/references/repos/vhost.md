# vhost

| | |
|---|---|
| Family | `tools-misc` ([family guide](../families/tools-misc.md)) |
| Languages | Rust |
| Test | `cargo all-features test` (upstream fork; Qubes work is on branch `xen-frontend`) |
| Lint | `cargo fmt --all -- --check --config format_code_in_doc_comments=true`; `cargo all-features clippy --all-targets -- -D warnings -D clippy::undocumented_unsafe_blocks` |
| Reuse | `VhostUserMsgValidator::is_valid()` for every wire message |
| Fixtures | unit tests beside the code and `vhost-user-backend/tests/vhost-user-server.rs` |

## 1. What it is

`QubesOS/vhost` is Qubes OS's fork of upstream `rust-vmm/vhost`, a Rust workspace containing the `vhost` library (vDPA, vhost-kern, vhost-user) and `vhost-user-backend` framework (`Cargo.toml:1-13`, `README.md:1-8`). Its default branch `main` mirrors upstream with zero Qubes commits, while Qubes' work lives on branch `xen-frontend` (`479090d4`), which adds a `vhost-user-frontend` crate refined by Val Packett. General `vhost` or `vhost-user-backend` fixes belong upstream in `rust-vmm/vhost`.

## 2. Code style

- **Language and layout:** Cargo workspace (`resolver = "2"`, `edition = "2021"` on `main`, `edition = "2018"` in `xen-frontend`'s `vhost-user-frontend/Cargo.toml`). Dual `Apache-2.0 OR BSD-3-Clause` (`vhost`) and `Apache-2.0` (`vhost-user-backend`) with SPDX headers (`vhost/src/lib.rs:1-2`).
- **Formatting and lints:** Standard `rustfmt` (4-space indent, <= 100 columns; median max line length 99 across 31 `.rs` files) and strict `clippy` via `rust-vmm-ci`. `vhost/src/lib.rs:33` enforces `#![deny(missing_docs)]` on all public items, and `[lints.rust] unexpected_cfgs` is enabled (`vhost/Cargo.toml:43-44`).
- **Feature compatibility:** `xen` and `postcopy`/`postcopy-frontend` are mutually exclusive, enforced by `compile_error!` (`vhost/src/lib.rs:57-65`) and listed in `[package.metadata.cargo-all-features]` (`vhost/Cargo.toml:46-54`, `vhost-user-backend/Cargo.toml:38-41`).
- **Unsafe code:** `// SAFETY:` comments are required on almost every `unsafe` block (126 `// SAFETY:` comments across 133 `unsafe` blocks).
- **Error handling and untrusted input:** Typed `Error` enums (`vhost/src/lib.rs:69`, `vhost/src/vhost_user/mod.rs`), `log` macros in `vhost-user-backend`. All untrusted vhost-user wire messages implement `VhostUserMsgValidator::is_valid()` (`vhost/src/vhost_user/message.rs:209-213`) plus `vm_memory::ByteValued` and fixed bounds (`MAX_MSG_SIZE = 0x1000`, `MAX_ATTACHED_FD_ENTRIES = 32`, `VHOST_USER_MAX_VRINGS = 0x8000`, `vhost/src/vhost_user/message.rs:44-61`). Reuse `VhostUserMsgValidator` for any new wire message.

## 3. Tests and CI

- **CI:** Upstream `rust-vmm-ci` submodule (`.gitmodules:1-3`) on Buildkite with `coverage_config_x86_64.json` (`87.76%` line coverage, excluding `vhost/src/vhost_kern/`, features `vhost/vhost-user-frontend,vhost/vhost-user-backend,vhost-user-backend/postcopy`) and `.buildkite/custom-tests.json`.
- **Tests:** 137 `#[test]` functions across 20 source files plus integration tests in `vhost-user-backend/tests/vhost-user-server.rs`. Bug fixes are expected to add unit tests covering both valid and invalid protocol/state cases.
- **Exact local checks matching `rust-vmm-ci`:**
  ```sh
  cargo fmt --all -- --check --config format_code_in_doc_comments=true
  RUSTFLAGS="-D warnings" cargo all-features build --release --all-targets
  cargo all-features test
  cargo all-features clippy --all-targets -- -D warnings -D clippy::undocumented_unsafe_blocks
  RUSTDOCFLAGS="-D warnings" RUSTFLAGS="--cfg RUSTDOC_disable_feature_compat_errors" cargo doc --workspace --all-features --no-deps
  ```

## 4. Packaging

Upstream crates publish to crates.io via `.github/workflows/release-vhost.yml` and `release-vhost-user-backend.yml`, with `vhost/CHANGELOG.md` and `vhost-user-backend/CHANGELOG.md` updated in dedicated release commits (`misc: Prepare for new crates release`). No Qubes RPM/Debian packaging exists; regular PRs must not bump crate versions.

## 5. Commits

From `git log --since=2024-12-14 --no-merges` on `main` (`n = 87` human commits, excluding 24 `dependabot[bot]` commits; Simon Lucido 15, Stefano Garzarella 9, Patrick Roy 7, Albert Esteve 6):

- **Subject length:** median 44 chars, p90 56.8, range 21-72 (98.2% <= 60 chars, 59.5% <= 50 chars, 0% > 72).
- **Prefix and case:** 83.9% prefixed (`vhost:`, `vhost-user-backend:`, `vhost-user:`, `vhost_user:`, `misc:`); 79.4% lowercase after prefix; 0% trailing period.
- **Body and trailers:** 100% (87/87) have commit bodies (median 7 lines) and DCO `Signed-off-by:` (89 tags); `Fixes:` appears on 3 commits.
- **Qubes branch (`origin/xen-frontend`):** 20 commits ahead of `main` (Val Packett's 8 recent commits use `vhost-user-frontend:` prefix and `Signed-off-by:`, stripping unused features, reconnect logic, and copied seccomp code: `479090d`, `a2e5e29`, `cb46caf`).

## 6. PR descriptions

Zero pull requests exist on `QubesOS/vhost` (the PR export is empty). Upstream `rust-vmm/vhost` PRs follow standard rust-vmm practice: concise problem/fix summary, test evidence, and DCO-signed commits.

## 7. What reviewers ask for

No GitHub review history exists in the PR export. From upstream `CODEOWNERS` / CI configs and Val Packett's `xen-frontend` commits:

- Document every public API item (`#![deny(missing_docs)]`) and every `unsafe` block (`clippy::undocumented_unsafe_blocks`).
- Keep feature combinations valid (`xen` vs `postcopy`) and maintain the 87.76% coverage floor.
- On `xen-frontend`, prevent panics on socket hangup and avoid carrying dead or copied boilerplate (`a2e5e29`, `cb46caf`, `479090d`).

## 8. Avoid

- Opening PRs on `QubesOS/vhost` `main` for upstream `vhost` or `vhost-user-backend` bugs (send them to `rust-vmm/vhost`).
- Enabling `xen` together with `postcopy` or `postcopy-frontend` (`vhost/src/lib.rs:57-65`).
- Adding public items without doc comments, `unsafe` blocks without `// SAFETY:`, or commits without a valid DCO `Signed-off-by:` upstream.
- Re-adding unused features, reconnect loops, or copied seccomp tables on `xen-frontend` (`deb6a4e`, `a13e204`, `cb46caf`).

## 9. Sources

- Repository commits read: `QubesOS/vhost` `main` at `2a8b867a59` (2026-11-24) and `origin/xen-frontend` at `479090d4` (2026-12-11).
- Computed data: `data/git_commits.json`, , PR dataset  (0 PRs, complete).
- Links: https://github.com/QubesOS/vhost, https://github.com/rust-vmm/vhost
