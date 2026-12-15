# qubes-gui-rust

| | |
|---|---|
| Family | `gui` ([family guide](../families/gui.md)) |
| Languages | Rust |
| Test | `cargo test --workspace` (no CI; dormant since 2023) |
| Lint | `cargo clippy` under `#![forbid(clippy::all, missing_docs)]`; rustfmt |
| Reuse | `qubes_castable::castable!` and the typed headers (`UntrustedHeader`) |
| Fixtures | `VchanMock`/`MockVchan` in `qubes-gui-connection/src/tests.rs` |

## 1. What it is

`qubes-gui-rust` is a Rust workspace implementing the Qubes OS GUI protocol, Xen vchan bindings, and non-blocking message framing as standalone libraries (`README.md:1-15`). It contains six crates: `qubes-castable` (padding-free POD casting), `qubes-gui` (protocol types and header validation), `qubes-gui-agent-proto` (agent-side parser), `vchan-sys` (raw FFI to `libvchan-xen`), `vchan` (safe wrapper), and `qubes-gui-connection` (framing state machine). Its `main` branch is declared a development branch ([PR #2](https://github.com/QubesOS/qubes-gui-rust/pull/2)) and has been dormant since 2023-09-27 (`d5fa72c4`; `origin/recreate` merged the 2022 [PR #4](https://github.com/QubesOS/qubes-gui-rust/pull/4) on 2026-06-09).

## 2. Code style

- **Languages and layout**: Rust 2018 across all 6 crates (`*/Cargo.toml`), zero external `crates.io` dependencies (only workspace path deps plus `#[link(name = "vchan-xen")]` in `vchan-sys/src/lib.rs:39`). `qubes-castable`, `qubes-gui`, and `qubes-gui-agent-proto` are `#![no_std]` (`lib.rs:5`, `:117`, `:22`).
- **Formatting**: 4-space indentation, no tabs, standard `rustfmt` (no `rustfmt.toml`; max line lengths 92–104). Files open with the Qubes GPLv2+ header (except `qubes-castable`, which is `MIT OR Apache-2.0`, `qubes-castable/Cargo.toml:5`).
- **Lints (enforced in source)**: All 6 crates set `#![forbid(clippy::all)]`; `qubes-gui/src/lib.rs:116` and `qubes-gui-connection/src/lib.rs:23` set `#![forbid(missing_docs)]`; `qubes-gui-connection/src/lib.rs:24` adds `#![forbid(unconditional_recursion)]`; `vchan/src/lib.rs:22` adds `#![forbid(improper_ctypes, improper_ctypes_definitions)]`.
- **Untrusted input and existing helpers**: Unlike the C agent, *both* daemon and agent treat the peer as untrusted (`qubes-gui/src/lib.rs:106-109`). Reuse `qubes_castable::castable!` (which compile-time asserts zero padding via `static_assert!`, `qubes-castable/src/lib.rs:399-453`), `Castable::from_bytes()` / `as_bytes()` (`:69,128`), `UntrustedHeader::validate_length()` returning `Result<Option<Header>, BadLengthError>` (`qubes-gui/src/lib.rs:732-775`), `WindowID(Option<NonZeroU32>)` (`:359-364`), `Event::parse()` requiring a validated `Header` (`qubes-gui-agent-proto/src/lib.rs:131-196`), and `untrusted_` names for unvalidated values (`untrusted_len`, `untrusted_window()`, `untrusted_data`).
- **Unsafe, errors, and docs**: Every `unsafe` block and `unsafe fn`/`trait` carries `// SAFETY:` comments and `# Safety` doc sections (`qubes-castable/src/lib.rs:32,70,90,141`, `vchan/src/lib.rs:201-278`). Use explicit `Error` enums with `Display` + `From<vchan::Error> for io::Error` (`vchan/src/lib.rs:49-78`, `qubes-gui-agent-proto/src/lib.rs:34-52`), never `async/await` (callers integrate with C `wlroots`, [PR #2](https://github.com/QubesOS/qubes-gui-rust/pull/2)). Put non-generic helpers inside the outer generic wrapper (`server_inner` in `vchan/src/lib.rs:107-122`).

## 3. Tests and CI

- **CI**: None in this repository (no `.gitlab-ci.yml`, `.github/workflows/`, or `.qubesbuilder`).
- **Exact test and lint commands**:
  - `.cargo/config:7-12` redirects `crates.io` to `/usr/share/cargo/registry`, though the workspace currently has no external crates.io dependencies.
  - Pure-Rust crates (no `libvchan-xen` needed): `cargo test -p qubes-castable -p qubes-gui -p qubes-gui-agent-proto` (3 unit tests + 18 doctests including `compile_fail` and `should_panic` in `qubes-castable/src/lib.rs`).
  - Full workspace (requires `libvchan-xen` dev libs for `vchan-sys` linking): `cargo test --workspace` (runs `qubes-gui-connection/src/tests.rs` using `VchanMock` / `MockVchan` over `Rc<RefCell<MockVchan>>`) and `cargo clippy --workspace --all-targets`.

## 4. Packaging

- **Not packaged standalone**: No `rpm_spec/`, `debian/`, `archlinux/`, `.qubesbuilder`, or `version` file exists. `.cargo/config` prepares for Fedora's `/usr/share/cargo/registry`. All six crates sit at `version = "0.1.0"`; `Cargo.lock` is checked in. Note license split: `qubes-castable` is `MIT OR Apache-2.0`; the remaining crates are GPLv2 / GPLv2+ (`README.md:19-33`).

## 5. Commits

From `git log --since=2024-12-14 --no-merges`: **0 commits** on `main` (HEAD is `d5fa72c4` on 2023-09-27). Across all 221 non-merge commits on `main` (0 excluded):
- **Subject length**: median 35 chars, p90 49, max 56 (100% `<= 60`, 92.8% `<= 50`; 1 ends with `.`).
- **Prefixes**: 2.3% (5/221: `Agent:`, `vchan:`, `qubes-gui:`, `Castable:`). Plain capitalized imperative sentences dominate (96.4% capitalized start: `Validate event types`, `Support protocol 1.7`).
- **Bodies and trailers**: 93.2% have a short body (median 1 non-empty line; only 2/221 exceed 72 chars). Trailers are rare (`Fixes:` 2, `Reported-by:` 1).
- **Granularity and authors**: 0 fixup commits; median 1 file (70.1% single-file). Authors: Demi Marie Obenour (220/221) and Maja Kądziołka (1).

## 6. PR descriptions

From all 5 PRs in the repository's history (3 merged human: #3, #4, #6; 1 closed unmerged: #5; 1 open review container: #2; 0 excluded):
- **Length and shape**: median 22 visible words, p75 51 (0% empty, 0% headings, 0% bullets, 0% `<details>`). Single-sentence or short-paragraph explanations; multi-commit PRs point to commit messages.
- **Examples**:
  - [PR #4](https://github.com/QubesOS/qubes-gui-rust/pull/4) (meithecatte, 51w): `"we don't need the user of the macro to make up separate names for the constants."` — explains macro simplification and asks a naming question.
  - [PR #3](https://github.com/QubesOS/qubes-gui-rust/pull/3) (DemiMarie, 22w): `"See individual commit messages for details."` — short summary for a multi-commit branch.
  - [PR #6](https://github.com/QubesOS/qubes-gui-rust/pull/6) (DemiMarie, 6w): `"See individual commit messages for details."`
- **Closed-unmerged PR (1)**: [PR #5](https://github.com/QubesOS/qubes-gui-rust/pull/5) had an empty body and its single commit was cherry-picked directly onto `main` (`5bb2f5b5`).

## 7. What reviewers ask for

Reviews in [PR #2](https://github.com/QubesOS/qubes-gui-rust/pull/2) and [PR #4](https://github.com/QubesOS/qubes-gui-rust/pull/4) were conducted by Maja Kądziołka (`meithecatte`), Demi Marie Obenour (`DemiMarie`), and Marek Marczykowski-Górecki (`marmarek`):
- **Type-encoded invariants and accurate Qubes semantics**: Encode protocol invariants in types (`Header` wrapping `UntrustedHeader` so unvalidated bodies cannot reach `Event::parse()`), and model optional window IDs as `Option<NonZeroU32>` ([PR #2](https://github.com/QubesOS/qubes-gui-rust/pull/2), marmarek: `"Window IDs are never 0 — Not true in general case"`).
- **Avoid third-party `crates.io` dependencies**: Third-party crates are avoided because `crates.io` packages are unsigned ([PR #2](https://github.com/QubesOS/qubes-gui-rust/pull/2), DemiMarie: `"I don't think it is worth pulling in a third-party crate just for this."`).
- **Idiomatic Rust and explicit docs**: Document `Result<Option<T>>` semantics (`Ok(None)` = unknown message), replace magic numbers like `4` with `size_of::<u32>()`, use `const _: () = assert!(...)`, avoid no-op single-segment `use` imports, and choose unambiguous names (`RawMessageStream`, `flush_pending_writes`, [PR #2](https://github.com/QubesOS/qubes-gui-rust/pull/2)).
- **Macro hygiene and README accuracy**: Check macro item hygiene ([PR #4](https://github.com/QubesOS/qubes-gui-rust/pull/4)) and keep `README.md` in sync with crate renames/removals ([PR #2](https://github.com/QubesOS/qubes-gui-rust/pull/2)).

## 8. Avoid

- Adding `crates.io` dependencies, proc macros, or `std` dependencies to `#![no_std]` crates (`qubes-castable`, `qubes-gui`, `qubes-gui-agent-proto`).
- Introducing `async/await` APIs (must stay callable from C `wlroots`, [PR #2](https://github.com/QubesOS/qubes-gui-rust/pull/2)) or omitting doc comments on public items (`#![forbid(missing_docs)]`).
- Implementing `Castable` manually instead of via `castable!` (`qubes-castable/src/lib.rs:37-38`), or bypassing `UntrustedHeader::validate_length()`.
- Assuming `main` is actively maintained or synced with `origin/recreate` without checking both branches first.

## 9. Sources

- Repository read: `QubesOS/qubes-gui-rust` `main` @ `d5fa72c40e6e4633d7d8f55a476cc140cd95f11a` (2023-09-27); also inspected `origin/recreate` @ `d322fb8`.
- PR/review dataset:  (5 PRs: 3 merged, 1 closed unmerged, 1 open).
- Linked PRs: https://github.com/QubesOS/qubes-gui-rust/pull/2, /3, /4, /5, /6.
