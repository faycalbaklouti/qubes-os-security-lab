# rust-vmm

| | |
|---|---|
| Family | `tools-misc` ([family guide](../families/tools-misc.md)) |
| Languages | Rust |
| Test | `cargo all-features test` (upstream fork; Qubes work is on branch `os-handle`) |
| Lint | `cargo fmt --all -- --check --config format_code_in_doc_comments=true`; `cargo all-features clippy --all-targets -- -D warnings -D clippy::undocumented_unsafe_blocks` |
| Reuse | the upstream crates' validators; send upstream bugs to rust-vmm/rust-vmm |
| Fixtures | upstream tests per crate |

## 1. What it is

`QubesOS/rust-vmm` is Qubes OS's fork of the upstream `rust-vmm/rust-vmm` Rust monorepo (16 workspace crates including `vm-memory`, `vmm-sys-util`, `vm-virtio/*`, `kvm/*`, `linux-loader`, `seccompiler`, `event-manager`, `vm-allocator`, `acpi_tables`; `Cargo.toml:4-22`). Its default branch `main` is pure upstream (`0` Qubes commits); Qubes' delta is 3 commits by Val Packett on branch `origin/os-handle` (`f811a5d0`) adding `GuestMemoryMmap::get_os_handle` and `get_release_eventfd` for Xen `gntdev-dmabuf` and Linux `udmabuf`. Upstream crate bugs belong in `rust-vmm/rust-vmm`, not this fork.

## 2. Code style

- **Language and layout:** Multi-crate Rust `edition = "2021"` workspace (`resolver = "2"`, `Cargo.toml:23`), dual `Apache-2.0 OR BSD-3-Clause` (or `BSD-3-Clause` for `vmm-sys-util`), SPDX license headers (`vm-memory/src/lib.rs:7`).
- **Formatting and lints:** Strict `rustfmt` with `format_code_in_doc_comments=true` (4-space indent, <= 100 columns; median max line length 99 across 340 `.rs` files). Crates enforce doc and clippy lints at crate root: 11 crates set `#![deny(missing_docs)]` and `vm-memory/src/lib.rs:18-21` sets `#![warn(missing_docs, missing_debug_implementations, clippy::doc_markdown, clippy::assertions_on_result_states)]`.
- **Unsafe code:** CI runs `-D clippy::undocumented_unsafe_blocks` (`.buildkite/test_description.json:39`); every `unsafe` block requires a `// SAFETY:` comment (369 `// SAFETY:` comments across non-bindgen code; new code is strictly gated).
- **Error handling and untrusted guest memory:** Typed `thiserror` error enums (`vm-memory/Cargo.toml:28`, `vm-memory/src/udmabuf.rs:39` on `os-handle`). Guest addresses and ranges must go through `vm-memory` safe abstractions: `GuestMemory::check_address()`, `GuestMemory::check_range()`, `GuestMemoryRegion::check_address()`, `CheckedOffset`, `VolatileSlice`/`VolatileRef`, and `ByteValued` (`vm-memory/src/guest_memory.rs:358-363,842`, `vm-memory/src/region.rs:61`).

## 3. Tests and CI

- **CI:** Buildkite pipeline defined in `.buildkite/test_description.json` plus per-crate `.buildkite/custom-tests.json` and `rust-vmm-ci` submodule (`.gitmodules:1-3`).
- **Tests:** 638 `#[test]` functions across 113 source files, plus fuzz harnesses (`vm-virtio/fuzz/`), Kani formal proofs (`virtio-queue`), and Miri tests (`vm-memory`).
- **Exact commands from `.buildkite/test_description.json` and crate `.buildkite/custom-tests.json`:**
  ```sh
  cargo fmt --all -- --check --config format_code_in_doc_comments=true
  RUSTFLAGS="-D warnings" cargo all-features build --release --all-targets
  cargo all-features test
  cargo all-features clippy --all-targets -- -D warnings -D clippy::undocumented_unsafe_blocks
  RUSTDOCFLAGS="-D warnings" RUSTFLAGS="--cfg RUSTDOC_disable_feature_compat_errors" cargo doc --workspace --all-features --no-deps
  pytest $(find . -type f -name "test_commit_format.py")
  cargo audit -q --deny warnings
  # vm-memory Miri check:
  cd vm-memory && MIRIFLAGS='-Zmiri-disable-isolation -Zmiri-backtrace=full' cargo +nightly miri test --features backend-mmap,backend-bitmap
  # virtio-queue Kani proof:
  cargo kani --package virtio-queue
  ```

## 4. Packaging

Upstream crates publish individually to crates.io via `.github/workflows/release-*.yml` (`build: Release <crate> X.Y.Z` commits) with per-crate `CHANGELOG.md`. No Qubes RPM/Debian packaging exists; PRs must not bump crate versions.

## 5. Commits

From `git log --since=2024-12-14 --no-merges` on `main` (`n = 481` human commits, excluding 102 `dependabot[bot]` commits; Patrick Roy 90, Ruoqing He 40, Subhadeep Banerjee 38, Oliver Anderson 29):

- **Subject length:** median 40 chars, p90 53.0, range 13-79 (98.3% <= 60 chars, 73.2% <= 50 chars, 0.2% > 72).
- **Prefix and case:** 76.9% prefixed with crate or area (`chore:`, `ci:`, `virtio-bindings:`, `virtio-queue:`, `vm-memory:`, `vmm-sys-util:`, `build:`); 73.3% lowercase after prefix; 0.2% trailing period.
- **Body and trailers:** 99.8% have commit bodies (median 4 lines); 100% carry DCO `Signed-off-by:` (486 tags), enforced by CI's `test_commit_format.py`; `Fixes:` on 8 commits.
- **Granularity:** Median 1 file per commit (p90 6.0); 1 fixup, 1 revert in 481 commits. Qubes' `origin/os-handle` commits (`65b13f3`, `22ad377`, `f811a5d`) match this exact `vm-memory:` prefix + body + `Signed-off-by:` format.

## 6. PR descriptions

the PR export contains 1 PR, which is our own open submission (`QubesOS/rust-vmm#1`, excluded from norms; 0 reviews or comments). No maintainer or human-contributor PRs exist on the Qubes fork. Note `QubesOS/rust-vmm#1` as a routing counterexample: general `vm-memory` fixes belong upstream in `rust-vmm/rust-vmm` unless specific to Qubes' `os-handle` branch.

## 7. What reviewers ask for

No maintainer reviews exist in the PR export. Upstream `CODEOWNERS` and `.buildkite/test_description.json` enforce:

- Every `unsafe` block documented (`-D clippy::undocumented_unsafe_blocks`) and clean under Miri for `vm-memory`.
- Full feature-matrix builds (`cargo all-features`), zero warnings in rustc/clippy/rustdoc, and clean `cargo audit` (`.cargo/audit.toml`).
- DCO `Signed-off-by:` and commit format checked by `test_commit_format.py`.

## 8. Avoid

- Opening PRs on `QubesOS/rust-vmm` `main` for upstream `vm-memory` or `vm-virtio` bugs (submit upstream to `rust-vmm/rust-vmm`, or target `os-handle` only for Qubes' `get_os_handle` delta).
- Adding `unsafe` code without `// SAFETY:` comments, skipping `format_code_in_doc_comments=true`, or omitting `Signed-off-by:` on upstream PRs.
- Introducing new dependencies that fail `cargo audit` or break `x86_64-pc-windows-gnu` / `musl` / `aarch64` checks in `.buildkite/`.

## 9. Sources

- Repository commits read: `QubesOS/rust-vmm` `main` at `5ea92a2106` (2026-09-30) and `origin/os-handle` at `f811a5d0` (2026-12-07).
- Computed data: `data/git_commits.json`, , PR dataset  (1 PR, excluded self-submission, complete).
- Links: https://github.com/QubesOS/rust-vmm, https://github.com/rust-vmm/rust-vmm, https://github.com/QubesOS/rust-vmm/pull/1
