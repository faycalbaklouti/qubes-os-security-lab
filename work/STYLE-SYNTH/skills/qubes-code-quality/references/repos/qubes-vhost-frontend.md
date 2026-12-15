# qubes-vhost-frontend

| | |
|---|---|
| Family | `tools-misc` ([family guide](../families/tools-misc.md)) |
| Languages | Rust |
| Test | no tests yet; `cargo check --all-targets` |
| Lint | `cargo fmt --all -- --check`; `cargo clippy --all-targets -- -D warnings` |
| Reuse | the rust-vmm crates it builds on; no new dependencies |
| Fixtures | none |

## 1. What it is

`qubes-vhost-frontend` is a privileged Rust daemon (technical preview, not yet in production Qubes OS) that bridges `vhost-user` device backends such as `qubes-virtgpu-host` to x86-64 Xen PVH guests as `virtio-mmio` devices (`README.md:1-13`). It owns `/dev/xen/privcmd` and `xenstored` access while leaving device backends unprivileged with only `gntdev` grant access (`README.md:12-13`). Originally forked from Linaro's `xen-vhost-frontend`, it is now maintained directly by Invisible Things Lab on default branch `xenbus` (`Cargo.toml:4-10`, commit `890f069`).

## 2. Code style

- **Language and layout:** Single-crate Rust binary, `edition = "2024"`, `resolver = "2"` (`Cargo.toml:10-13`), 12 modules under `src/` (`main.rs`, `device.rs`, `epoll.rs`, `frontend.rs`, `guest.rs`, `interrupt.rs`, `mmio.rs`, `vhost_user_frontend.rs`, `xdm.rs`, `xec.rs`, `xfm.rs`, `xs.rs`).
- **Formatting:** Default `rustfmt` (4-space indent, 100-column soft limit; median max line length across `src/*.rs` is 97.5). No `rustfmt.toml` or `clippy.toml` is committed; `#[rustfmt::skip]` is used only for the aligned `SUPPORTED_DEVICES` table (`src/vhost_user_frontend.rs:51-60`). Every source file carries an `SPDX-License-Identifier` header (`Apache-2.0` or `Apache-2.0 AND BSD-3-Clause`).
- **Imports and naming:** Standard Rust `snake_case` functions/modules, `UpperCamelCase` types, `SCREAMING_SNAKE_CASE` constants; imports grouped `std`, external crates, then `crate::`/`super::` (`src/device.rs:6-21`, `src/mmio.rs:6-37`).
- **Error handling and logging:** Typed `thiserror = "2.0"` enums (`Error` in `src/main.rs:34-60` and `src/vhost_user_frontend.rs:78-108`) with `pub type Result<T> = std::result::Result<T, Error>`. Logging uses the `log` crate routed to an async stderr writer thread (`src/main.rs:62-94`). Recent commits actively remove `.unwrap()` panics on runtime paths (`03c1f62`, `9420384`).
- **Untrusted guest input:** Validate all guest-driven MMIO and XenBus values before indexing or shifting: clamp config I/O lengths with `.min(8)` (`src/mmio.rs:151,164`), bounds-check `queue_sel` via `.get()`/`.get_mut()` (`src/mmio.rs:170-173,218-225`), reject `features_sel > 1` (`src/mmio.rs:185,229,235`), reject zero `vq_size` or ring addresses (`src/mmio.rs:402-412`), guard XenBus state bit shifts with `val < 32` (`src/xs.rs:90`), and reuse `get_host_address_range()` (`src/vhost_user_frontend.rs:66-76`, backed by `GuestMemoryBackend::check_range`) instead of raw pointer math. Use grant-only mappings (`MmapXenFlags::GRANT`), never foreign mappings (`b02396b`).
- **Dependencies:** Kept minimal; maintainer commits explicitly stripped `clap`, `lazy_static`, `field_offset`, and unused `vhost` features (`ee94dcf`, `45e7d55`, `583c9f8`).

## 3. Tests and CI

- **CI:** None configured (no `.gitlab-ci.yml`, no `.github/workflows/`).
- **Tests:** No `#[test]` unit tests or `tests/` directory exist yet (`0` test functions across 12 `.rs` files).
- **Local checks to run before submitting:**
  ```sh
  cargo fmt --all -- --check
  cargo check --all-targets
  cargo clippy --all-targets -- -D warnings
  ```
- **Manual/integration testing:** Requires Xen dom0/stubdom with `/dev/xen/privcmd`, `/dev/xen/gntdev`, `xenstored`, and the xenstore provisioning script in `README.md:37-58`. Note `Cargo.toml:26-28` pulls `xen-ioctls`, `xen-store`, and `xen-bindings` from `QubesOS/rust-vmm-xen` branch `virtio-pvh`.

## 4. Packaging

No RPM spec, Debian packaging, `.qubesbuilder`, or `version`/`rel` files exist yet (`Cargo.toml` stays at `version = "0.1.0"`). Do not add packaging or bump `Cargo.toml` version unless asked.

## 5. Commits

From `git log --since=2024-12-14 --no-merges` on `xenbus` (`n = 33`, 0 bot commits; 31 by Val Packett `<val@invisiblethingslab.com>`, 2 by Koichiro Den):

- **Subject length:** median 33 chars, p90 50.8, range 7-53 (100% <= 60 chars, 87.9% <= 50 chars).
- **Prefix and case:** Unprefixed imperative sentences dominate (only 1/33 = 3.0% prefixed, `mmio:`). 87.9% start uppercase, 0% trailing period.
- **Body and trailers:** 100% have bodies (median 2 non-empty lines, mostly the DCO trailer plus a 1-3 line rationale when non-obvious). `Signed-off-by:` appears on 32/33 commits (97%); `Fixes:` appears on 2/33. No `QubesOS/qubes-issues#` trailers yet.
- **Granularity:** Focused single-topic commits (median 3 files, p90 7.6; 0 fixups/reverts), e.g. `Validate offsets and lengths coming from the guest` (`a589dfb`), `Reduce unwraps/panics` (`03c1f62`).

## 6. PR descriptions

Zero pull requests exist on `QubesOS/qubes-vhost-frontend` (the PR export is empty). Follow `qubes-description-quality` D2: lead with the user- or guest-visible bug, explain the root cause and fix in 1-2 short paragraphs, state exact `cargo` checks and Xen testing scope, fold full traces in `<details>`, and end with `Written with AI assistance.`.

## 7. What reviewers ask for

No GitHub review history exists in the PR export. From the maintainer's own commits on `xenbus`, priorities are clear:

- Eliminating guest-triggerable panics and `.unwrap()` calls (`a589dfb`, `03c1f62`, `9420384`).
- Removing dead code, unnecessary `Option`/`Mutex` layers, and external crate dependencies (`4ea4646`, `ee94dcf`, `45e7d55`, `583c9f8`).
- Keeping privilege separation strict (grant-only mapping, no foreign guest memory access, `b02396b`).
- Clean `rustfmt` formatting (`9420384`) and DCO `Signed-off-by:` on human commits.

## 8. Avoid

- Adding new Cargo dependencies (especially `clap`, `lazy_static`, or `nix`) when `std` or existing `rust-vmm` crates suffice (`ee94dcf`, `45e7d55`).
- Introducing `.unwrap()` or unchecked arithmetic/indexing on guest MMIO or XenBus values (`a589dfb`, `src/mmio.rs:151-225`, `src/xs.rs:90`).
- Re-introducing foreign-mapping mode (`b02396b`) or adding unrequested features while the repo is in active preview refactoring.
- Submitting `Signed-off-by:` with an AI or pseudonym identity; note the DCO gap plainly if submitting anonymously.

## 9. Sources

- Repository commit read: `QubesOS/qubes-vhost-frontend` branch `xenbus` at `890f0694dd` (2026-12-12).
- Computed data: `data/git_commits.json`, , PR dataset  (0 PRs, complete).
- Links: https://github.com/QubesOS/qubes-vhost-frontend
