# qubes-virtgpu-host

| | |
|---|---|
| Family | `gui` ([family guide](../families/gui.md)) |
| Languages | Rust |
| Test | `cargo test` (no CI; work in progress, not yet used in Qubes) |
| Lint | `cargo fmt --check` with `rustfmt.toml` (nightly); the workspace lints in `Cargo.toml` |
| Reuse | `vm_memory::ByteValued` structs and `virtio_queue` decoding for guest commands |
| Fixtures | `virtio_queue::mock::MockSplitQueue` and `vm_memory::GuestMemoryMmap` in `vhost-device-gpu/src/protocol.rs` |

## 1. What it is

`qubes-virtgpu-host` is an early work-in-progress Rust `vhost-user` backend server implementing the minimal `virtio-gpu` subset for desktop integration: `CROSS_DOMAIN` and `DRM` context types and blob resources only, with no legacy 2D/3D transfers, scanouts, or virtual cursors (`README.md:1-10`). Derived from upstream `rust-vmm/vhost-device`'s `vhost-device-gpu` and backed by `rutabaga_gfx` and `virglrenderer`, it is not yet used in Qubes OS (`README.md:1`, `"This is NOT used in Qubes YET"`). Its single crate lives under `vhost-device-gpu/` (`Cargo.toml:4-6`) and currently targets KVM `crosvm` with a `xen` Cargo feature stub (`vhost-device-gpu/Cargo.toml:16-17`).

## 2. Code style

- **Languages and layout**: Rust 2021 (`vhost-device-gpu/Cargo.toml:10`, `rustfmt.toml:1`), 6 `.rs` files: `lib.rs` (capset bitflags, builder config, daemon startup), `main.rs` (`clap` CLI), `device.rs` (`VhostUserBackend` implementation and vring queue loop), `renderer.rs` (`rutabaga_gfx` wrapper and blob shmem mapping), `protocol.rs` (virtio-gpu wire structs, `GpuCommand::decode`, `GpuResponse::encode`, unit tests), and `gpu_types.rs` (fence state and iovec types).
- **Formatting (`rustfmt.toml`)**: 4-space indentation, 100-column default (`wrap_comments = true`, `format_code_in_doc_comments = true`, `format_generated_files = false`). Uses nightly rustfmt import rules: `imports_granularity = "Crate"` and `group_imports = "StdExternalCrate"` (`rustfmt.toml:4-5`), followed consistently across `lib.rs:18-32`, `device.rs:42-82`, and `protocol.rs:9-66`.
- **Lints (`Cargo.toml:16-48`)**: Root `Cargo.toml` defines strict `[workspace.lints.rust]` (`unsafe_op_in_unsafe_fn = "deny"`), `[workspace.lints.rustdoc]` (`broken_intra_doc_links`, `redundant_explicit_links`), and `[workspace.lints.clippy]` (all standard groups plus `enum_glob_use`, `dbg_macro`, `rc_buffer`, `as_underscore`, `assertions_on_result_states`, `cast_lossless`, `cast_possible_wrap`, `cast_ptr_alignment`, `ptr_as_ptr`, `bool_to_int_with_if`, `borrow_as_ptr`, `missing_safety_doc`, `undocumented_unsafe_blocks`). Note: `vhost-device-gpu/Cargo.toml` does not yet declare `[lints] workspace = true`, though `vhost-device-gpu/src/lib.rs:6-11` keeps `#![allow(clippy::missing_errors_doc, clippy::missing_panics_doc, clippy::cloned_ref_to_slice_refs, clippy::must_use_candidate)]` for strict clippy compliance.
- **License headers**: Every `.rs` file carries `// Copyright ...` and `// SPDX-License-Identifier: Apache-2.0 or BSD-3-Clause` (`vhost-device-gpu/src/lib.rs:1-4`, `Cargo.toml:9`). Note `README.md:35` says MIT/Apache-2, contradicting `Cargo.toml` and `LICENSE-BSD-3-Clause`; follow `Cargo.toml` and existing `.rs` headers.
- **Input validation and existing helpers**: Unlike the C GUI daemons, this repo does **not** use the `untrusted_` prefix; guest commands are decoded via `vm_memory::ByteValued` structs (`protocol.rs:108-110`), `virtio_queue::Reader::read_obj()` in `GpuCommand::decode()` (`protocol.rs:791-931`), and `GuestMemoryMmap::get_slice()` in `sglist_to_rutabaga_iovecs()` (`renderer.rs:104-124`). Every `unsafe impl ByteValued` and `unsafe` FFI call (`renderer.rs:293-296`) requires a `// SAFETY:` comment. Unsupported commands return `Err(GpuResponse::ErrUnspec)` (`device.rs:200-285`).
- **Error handling and logging**: Typed error enums derive `thiserror::Error` (`GpuConfigError` and `StartError` in `lib.rs:129-153`, `device::Error` in `device.rs:86-120`, `GpuCommandDecodeError`/`GpuResponseEncodeError` in `protocol.rs:722,1001`). Logging uses `log::{trace, debug, info, warn, error}` with `env_logger::init()` (`main.rs:80`).

## 3. Tests and CI

- **CI**: None in this repository (no `.gitlab-ci.yml`, `.github/workflows/`, or `.qubesbuilder`).
- **Exact local check commands**:
  - Format check (nightly needed for `rustfmt.toml` unstable options): `cargo +nightly fmt --all -- --check` (or `cargo fmt --all -- --check` for stable subset).
  - Lint: `cargo clippy --all-targets --all-features -- -D warnings`.
  - Unit tests: `cargo test` (9 tests in `vhost-device-gpu/src/protocol.rs:1199-1445`, using `virtio_queue::mock::MockSplitQueue` and `vm_memory::GuestMemoryMmap`). Check Xen feature compilation with `cargo check --features xen`.
  - End-to-end KVM run (from `README.md:27-31`): `cargo run -- --socket-path /tmp/gpu.sock --capset cross-domain,drm` paired with `crosvm run --vhost-user gpu,max-queue-size=1024,socket=/tmp/gpu.sock`.

## 4. Packaging

- **Not packaged for Qubes yet**: No `rpm_spec/`, `debian/`, `archlinux/`, `.qubesbuilder`, or `version` file exists. Only `Cargo.toml` (`version = "0.2.0"` in `vhost-device-gpu/Cargo.toml:3`) and a checked-in `Cargo.lock` exist; `vhost-device-gpu/CHANGELOG.md` was explicitly removed during Qubes import (`b81683f9`). Do not bump crate version unless preparing a release.

## 5. Commits

From `git log --since=2024-12-14 --no-merges` (71 total; 55 human commits after excluding 16 `dependabot[bot]` commits; 95 commits all-time):
- **Two distinct layers in history**:
  - **Qubes-side commits (10 commits, all by Val Packett on 2026-08-12, `79016a79..b81683f9`)**: subject median 40.5 chars, p90 47 (100% `<= 50`, 0 end with `.`), **0% prefixed**, 100% capitalized imperative start (`Support parsing blob commands`, `Implement blob operations (with host resources)`), 90% have a body (median 2 lines), 9/10 carry `Signed-off-by: Val Packett <val@invisiblethingslab.com>`.
  - **Upstream `rust-vmm/vhost-device` history (45 human commits before import)**: subject median 46, p90 57 (100% `<= 60`), 84.4% prefixed (`vhost-device-gpu:` 24, `gpu:` 4, `chore:` 3), 100% carry a body (median 5 lines) and `Signed-off-by:` DCO (45/45; `Fixes:` 4).
- **Combined human (`n=55`)**: median 45, p90 56, 0 fixup commits, median 2 files (4 for Qubes-side refactoring commits).

## 6. PR descriptions

- **Dataset**: the PR export contains **0 pull requests** (0 merged, 0 closed, 0 open; Val Packett pushed the initial import and cleanup directly to `main`).
- **Expected practice**: Match Val Packett's concise Qubes commit style and the rest of the Qubes GUI family — plain short prose stating what changed, why, and how it was tested (`cargo test` / `crosvm` / Xen), without boilerplate headings or AI-style recaps.

## 7. What reviewers ask for

- **No GitHub PR review history exists yet** (0 PRs in dataset). Primary Qubes author/owner is Val Packett (`val@invisiblethingslab.com`, `vhost-device-gpu/Cargo.toml:4`).
- **Inferred bar from code and `README.md`**: Keep the surface minimal (`README.md:13-15` emphasizes reducing TCB and inlining/simplifying dependencies for auditability), reject legacy 2D/3D transfer/scanout features (`efce50c6`), preserve `// SAFETY:` documentation on every `unsafe` block, and avoid adding new crates casually (`README.md:1`).

## 8. Avoid

- Re-introducing legacy 2D/3D transfer, display/scanout, cursor, UUID, or multi-backend abstractions that Val Packett explicitly stripped (`f3322cc8..67eb0dc5`).
- Adding new dependencies or unguarded `unwrap()`/`panic!()` on untrusted guest input (note existing WIP `unwrap()`s in `renderer.rs:434` and `device.rs:330` are early-prototype shortcuts, not patterns to copy).
- Omitting `// SAFETY:` comments on `unsafe` blocks/impls, violating `rustfmt.toml` import grouping (`StdExternalCrate`, `Crate` granularity), or fabricating a pseudonymous `Signed-off-by:` trailer.
- Submitting unsolicited non-security polish PRs while the repository is marked early WIP and unused in Qubes (`README.md:1`).

## 9. Sources

- Repository read: `QubesOS/qubes-virtgpu-host` `main` @ `b81683f9b12d2e6aa3713da060af6aea92660d7b` (2026-08-12).
- Key commits referenced: `79016a79`, `f3322cc8`, `efce50c6`, `67eb0dc5`, `b81683f9`.
