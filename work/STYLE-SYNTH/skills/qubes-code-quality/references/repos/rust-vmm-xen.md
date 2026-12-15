# rust-vmm-xen

| | |
|---|---|
| Family | `tools-misc` ([family guide](../families/tools-misc.md)) |
| Languages | Rust |
| Test | `cargo test --workspace` (branch `virtio-pvh`) |
| Lint | `cargo fmt --all -- --check`; `cargo clippy --workspace --all-targets -- -D warnings`; `RUSTDOCFLAGS="-D warnings" cargo doc --workspace --no-deps` |
| Reuse | the `xen-sys` bindings and the existing ioctl wrappers |
| Fixtures | the bindgen layout tests in `xen-sys` |

## 1. What it is

`QubesOS/rust-vmm-xen` is Qubes OS's fork of upstream `rust-vmm/xen`, providing Rust Xen hypercall, ioctl, bindgen, and XenStore crates (`xen`, `xen-bindings`, `xen-ioctls`, `xen-store`, `xen-sys`, plus excluded `oxerun` and `examples/*`, `Cargo.toml:1-14`). Its default branch is `virtio-pvh`, carrying only two Qubes-specific commits on top of upstream (`c5e352a` dropping `nix`, `96695ad` adding an experimental `IOCTL_EVTCHN_EVENTFD` wrapper) for `qubes-vhost-frontend`. General fixes belong upstream in `rust-vmm/xen`, not in this fork.

## 2. Code style

- **Language and layout:** Cargo workspace (`resolver = "2"`, crates on Rust `edition = "2018"`, `xen-ioctls/Cargo.toml:9`, `xen-store/Cargo.toml:9`). License is dual `Apache-2.0 OR MIT` (`xen-bindings` adds `BSD-3-Clause`) with block license headers on every source file (`xen-store/src/xs.rs:1-9`, `xen-ioctls/src/xec/xec.rs:1-9`).
- **Formatting (`rustfmt.toml:1-7`):** Explicit workspace config: `edition = "2018"`, `format_generated_files = false`, `format_code_in_doc_comments = true`, `format_strings = true`, `imports_granularity = "Crate"`, `group_imports = "StdExternalCrate"`, `wrap_comments = true`.
- **Clippy and rustdoc:** Must compile cleanly under Clippy and `cargo doc` with warnings denied (`12404fd` switched `Error::new(ErrorKind::Other, ...)` to `Error::other()` for Clippy 1.87+; `009c9c8` wrapped bare URLs in `<...>` for rustdoc; `4e15508` removed ignored `#[inline]`). Crate-level allows are narrowly scoped (`xen-store/src/xs.rs:11`, `xen-ioctls/src/lib.rs:10`).
- **Unsafe code:** Every `unsafe` block carries an immediately preceding `// SAFETY:` comment explaining the invariant (`xen-store/src/xs.rs:79`, `xen-ioctls/src/xec/xec.rs:40-41,58-59,80-81`; 39 `// SAFETY:` comments across 57 non-bindgen `unsafe` blocks).
- **Error handling and untrusted input:** Public ioctl and XenStore APIs return `Result<T, std::io::Error>`, mapping negative `libc::ioctl` returns via `Error::last_os_error()` (`xen-ioctls/src/xec/xec.rs:50`). `xen-store/src/xs.rs:90-144` validates reply message types against the allowed `XS_*` constants and checks UTF-8 length against `xen_socket_reply_msg.len`.
- **Bindings regeneration:** `xen-bindings` is generated with `bindgen 0.61.0` via `xen-bindings/build.sh` (`xen-bindings/CONTRIBUTING.md:6-34`); do not hand-edit generated files except targeted layout fixes (`9788978`).

## 3. Tests and CI

- **CI:** Driven by the upstream `rust-vmm-ci` submodule (`.gitmodules:1-3`) on Buildkite, with line-coverage baselines in `coverage_config_x86_64.json` (`18.62`, excluding `oxerun`) and `coverage_config_aarch64.json`.
- **Tests:** Bindgen layout tests in `xen-sys` (using `core::mem::offset_of!`, commit `9788978`); no custom `#[test]` suites yet in `xen-ioctls` or `xen-store`.
- **Exact local checks matching `rust-vmm-ci`:**
  ```sh
  cargo fmt --all -- --check
  cargo clippy --workspace --all-targets -- -D warnings
  cargo test --workspace
  RUSTDOCFLAGS="-D warnings" cargo doc --workspace --no-deps
  cargo audit -q --deny warnings
  ```
- Updating code that changes covered lines may require updating `coverage_config_x86_64.json` upstream (`c226afe`, `9788978`).

## 4. Packaging

No Qubes RPM/Debian packaging or `.qubesbuilder` files exist; crates are consumed directly as git dependencies (`qubes-vhost-frontend/Cargo.toml:26-28`). Do not bump crate versions in PRs.

## 5. Commits

From `git log --since=2024-12-14 --no-merges` on `virtio-pvh` (`n = 86`, 0 bot commits; Mathieu Poirier 39, Manos Pitsidianakis 33, Koichiro Den 6, Viresh Kumar 6, Val Packett 2):

- **Subject length:** median 41.5 chars, p90 54.0, range 21-58 (100% <= 60 chars, 83.7% <= 50 chars).
- **Prefix and case:** 51.2% (44/86) use crate prefixes (`xen-sys:`, `xen-ioctls:`, `xen:`, `oxerun:`, `xen-store:`). Case after prefix is split 47.7% upper / 47.7% lower; 0% trailing period.
- **Body and trailers:** 100% (86/86) have commit bodies (median 2 lines) and DCO `Signed-off-by:` (92 tags across 86 commits). Zero `QubesOS/qubes-issues#` trailers; 0 fixups/reverts.
- **Granularity:** Median 2.0 files per commit (p90 9.5); one crate or logical change per commit.

## 6. PR descriptions

Zero pull requests exist on `QubesOS/rust-vmm-xen` (the PR export is empty). Upstream `rust-vmm/xen` PRs are brief technical descriptions backed by `rust-vmm-ci` checks and DCO sign-off. For any Qubes fork PR, follow `qubes-description-quality` D2 and state whether the patch is also being upstreamed.

## 7. What reviewers ask for

No GitHub review data exists in the PR export. From upstream `rust-vmm/xen` and Qubes fork commits:

- Keep dependencies minimal (`c5e352a` removed `nix` from `xen-store` in favor of direct `libc`).
- Maintain Clippy/rustdoc/rustfmt cleanliness across Rust toolchain updates (`12404fd`, `009c9c8`, `9788978`).
- Add `// SAFETY:` comments on all `unsafe` blocks and support versioned `xen_domctl_interface_version_0x*` Cargo features (`xen-ioctls/Cargo.toml:17-22`, `b137317`).
- Require real-person DCO `Signed-off-by:` upstream.

## 8. Avoid

- Opening PRs against `QubesOS/rust-vmm-xen` for general `xen-store`/`xen-ioctls`/`xen-sys` bugs that belong upstream in `rust-vmm/xen`.
- Using `Error::new(ErrorKind::Other, ...)` (use `Error::other(...)`), bare URLs in rustdoc comments, or `unsafe` blocks without `// SAFETY:` comments.
- Reformatting generated bindgen files (`rustfmt.toml:2`: `format_generated_files = false`).
- Adding unnecessary dependencies such as `nix` (`c5e352a`) or committing an AI/pseudonym `Signed-off-by:`.

## 9. Sources

- Repository commit read: `QubesOS/rust-vmm-xen` branch `virtio-pvh` at `96695ad216` (2026-12-11).
- Computed data: `data/git_commits.json`, , PR dataset  (0 PRs, complete).
- Links: https://github.com/QubesOS/rust-vmm-xen, https://github.com/rust-vmm/xen
