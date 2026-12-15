# qubes-rpm-oxide

| | |
|---|---|
| Family | `qrexec-ipc` ([family guide](../families/qrexec-ipc.md)) |
| Languages | Rust |
| Test | `cargo test --all-features --release` (run in the package builds) |
| Lint | none in CI (rustfmt-clean) |
| Reuse | `check_hash_algorithm(hash, AllowWeakHashes)` in `openpgp-parser/src/signature.rs` (the one crypto-policy gate) |
| Fixtures | `#[cfg(test)]` modules, `rpm-writer/tests/`, the fixtures in `data/` |

## 1. What it is

A Rust workspace for checking RPM packages before dom0 trusts them: `openpgp-parser` (strict OpenPGP signature parser), `rpm-parser` (header parsing and signature verification; `rpmcheck`, `rpmgetsigheadersize`), `rpm-crypto` (calls into librpm and librpmio through small C stubs) and `rpm-writer` (`rpmcanon`, which rewrites a verified package into canonical form). Packages that dom0 receives from the update qube go through it ("Error canonicalizing file" in the dom0 journal, [#14](https://github.com/QubesOS/qubes-rpm-oxide/pull/14)); the `openpgp-parser` CLI is also used for fwupd ([#26](https://github.com/QubesOS/qubes-rpm-oxide/pull/26)). Version 0.2.9 at the commit read (`7d453a2`, 28 May 2025).

## 2. Code style

- Rust 2018 crates, `MIT OR Apache-2.0`, author Demi Marie Obenour. rustfmt-clean: `cargo fmt --all -- --check` exits 0 at `7d453a2` (formatting was applied in `9af9d2a`, "No functional change intended."). Lines p95 77, max 123.
- Safety attributes: `openpgp-parser` has `#![forbid(missing_docs, unsafe_code, deprecated)]` (`openpgp-parser/src/lib.rs:7`), so public items need doc comments and no `unsafe`; `rpm-crypto` has `#![forbid(improper_ctypes)]` (`rpm-crypto/src/lib.rs:7`) and holds all FFI.
- FFI goes through C stubs in `rpm-crypto/ffi.c`, compiled by `rpm-crypto/build.rs` with the `cc` crate, because hand-written bindings once had a signed/unsigned bug (`ceaf630`).
- Untrusted bytes are named `untrusted_*` (39 uses in `openpgp-parser/src/buffer.rs`), e.g. `check_hex(untrusted_body: &[u8])` (`rpm-parser/src/header/mod.rs:20`). Errors are typed (`pub enum Error`, `openpgp-parser/src/lib.rs:22`) and returned, not panicked.
- Crypto policy has one gate: `check_hash_algorithm(hash, AllowWeakHashes)` (`openpgp-parser/src/signature.rs:172`); reuse it rather than adding algorithm checks elsewhere.
- Magic numbers get a name or a comment ("Please at least add a comment that it's `RMIL_CMDLINE`. Or define constant.", [#10](https://github.com/QubesOS/qubes-rpm-oxide/pull/10)); progress output uses consistent units ([#10](https://github.com/QubesOS/qubes-rpm-oxide/pull/10)).
- Dependencies must exist as distribution packages: RPM and Debian builds use the system crate registry (`rpm-oxide.spec.in:32`, `debian/rules`), and the spec lists them as `rust-*-devel` BuildRequires (`:26-31`).

## 3. Tests and CI

- `.gitlab-ci.yml` includes the shared r4.2 and r4.3 templates: package builds for dom0 and VM distributions. No separate test, rustfmt or clippy job.
- Tests run in the package builds: RPM `%check` runs `%set_build_flags` and `cargo test --all-features --release` with the system registry (`rpm-oxide.spec.in:50-52`); Debian runs the same through `debian/rules`; Arch runs `cargo test --frozen --all-features`.
- Locally: `cargo test --all-features` (needs `rpm-devel` for librpm).
- Unit tests sit in `#[cfg(test)]` modules next to the code; `rpm-writer/tests/gen_bad_i18ntable.rs` builds a malformed package; fixtures live in `data/` (headers, signatures, a real `lua` RPM).
- A parser change brings tests for the malformed inputs it rejects ("it could use some tests, including malformed package.", [#14](https://github.com/QubesOS/qubes-rpm-oxide/pull/14)) and, for `rpmcanon`, a run over every package of the supported Fedora releases plus Qubes' own ([#23](https://github.com/QubesOS/qubes-rpm-oxide/pull/23)).
- Builds must pass for the oldest supported dom0: R4.0 build failures came up in 7 comments on 6 PRs ([#6](https://github.com/QubesOS/qubes-rpm-oxide/pull/6), [#10](https://github.com/QubesOS/qubes-rpm-oxide/pull/10), [#13](https://github.com/QubesOS/qubes-rpm-oxide/pull/13), [#15](https://github.com/QubesOS/qubes-rpm-oxide/pull/15), [#22](https://github.com/QubesOS/qubes-rpm-oxide/pull/22), [#29](https://github.com/QubesOS/qubes-rpm-oxide/pull/29)).

## 4. Packaging

- `rpm-oxide.spec.in` (dom0 and VM), `debian/`, `archlinux/PKGBUILD.in` with `archlinux/Cargo.lock`. Arch builds use `--locked`, so the lockfile must be in the repository ([#30](https://github.com/QubesOS/qubes-rpm-oxide/pull/30)).
- Use the distribution's build flags (`%set_build_flags`) instead of custom `RUSTFLAGS` ([#29](https://github.com/QubesOS/qubes-rpm-oxide/pull/29)).
- `version` (0.2.9) is bumped by Marek in `version X.Y.Z` commits (9 of 11 all-time, 2 by Demi); crate versions in `Cargo.toml` (0.2.2) are not bumped per release. Don't bump either in a PR.

## 5. Commits

The window since 2024-12-14 has only 3 commits (Marek: CI, Arch packaging, version), so these numbers cover all history (2021-01..2025-05): 176 non-version commits, 162 by Demi.
- Subjects: median 35, p90 48 chars. 160 of 176 are capitalized imperative sentences ("Check that i18nstrings are valid and consistent", `9fbd914`); 7% use a prefix (`ci:`, `debian:`, `archlinux:`, `spec:`).
- Bodies: 158 of 176 have one, usually a line or two (median 1, p90 3) on why. Changes to parsing rules and FFI explain the rule, the accepted edge cases and the tests in 10-15 lines, then `Fixes: QubesOS/qubes-issues#N` (`ceaf630`, `9fbd914`).
- Granularity: 5 `origin/pr/N` merges, median 2 commits per branch; mechanical steps are separate commits (a series of "Drop support for rustc < 1.NN" commits).

## 6. PR descriptions

All 22 PRs are by humans; merged ones: n=17 all-time (n=4 since 2023).
- Visible words: median 35, p75 100, p90 110 (since 2023: median 18). No headings or folds; 18% use bullets, one pastes a build log; 29% mention testing, 24% link a qubes-issue.
- Longer bodies are accepted when they state a security-relevant rule: [#23](https://github.com/QubesOS/qubes-rpm-oxide/pull/23) (148 words) lists which i18n tables are rejected and which must still be accepted.
- Examples: [#21](https://github.com/QubesOS/qubes-rpm-oxide/pull/21) explains an error-message change in two sentences and `Fixes QubesOS/qubes-issues#7545.` [#15](https://github.com/QubesOS/qubes-rpm-oxide/pull/15) ends with one test note: "Tested by running the test suite several times on a multi-core system." [#28](https://github.com/QubesOS/qubes-rpm-oxide/pull/28) gives the reason and the bug it found in 35 words.
- Closed without merge (4): a CI-only branch, a fix already covered by another PR ([#7](https://github.com/QubesOS/qubes-rpm-oxide/pull/7)), and PRs replaced by a reopened version ([#24](https://github.com/QubesOS/qubes-rpm-oxide/pull/24) by [#25](https://github.com/QubesOS/qubes-rpm-oxide/pull/25), [#27](https://github.com/QubesOS/qubes-rpm-oxide/pull/27) by [#28](https://github.com/QubesOS/qubes-rpm-oxide/pull/28)).

## 7. What reviewers ask for

33 maintainer comments (marmarek 27, DemiMarie 6).
- Build on every supported release, or wait until the old one is end of life ("Maybe better use alternative branch for R4.0?", [#22](https://github.com/QubesOS/qubes-rpm-oxide/pull/22)).
- Tests with malformed packages ([#14](https://github.com/QubesOS/qubes-rpm-oxide/pull/14)) and large real-world runs of `rpmcanon` ([#23](https://github.com/QubesOS/qubes-rpm-oxide/pull/23)).
- Debian packaging done right: `debhelper` compat that the oldest Debian supports, `${shlibs:Depends}`, `override_dh_auto_*` targets ([#10](https://github.com/QubesOS/qubes-rpm-oxide/pull/10)); VM builds included in CI ([#10](https://github.com/QubesOS/qubes-rpm-oxide/pull/10)).
- Named constants and consistent units ([#10](https://github.com/QubesOS/qubes-rpm-oxide/pull/10)); default distribution flags ([#29](https://github.com/QubesOS/qubes-rpm-oxide/pull/29)); Arch lockfile and `--locked` ([#30](https://github.com/QubesOS/qubes-rpm-oxide/pull/30)).
- Keep it simple: cross-language LTO "I wouldn't bother with it in this case." ([#30](https://github.com/QubesOS/qubes-rpm-oxide/pull/30)).

## 8. Avoid

- `unsafe` outside `rpm-crypto`, or FFI declared by hand instead of through `ffi.c`.
- Accepting more input formats or weaker hashes without a test for each new case and a stated reason.
- New crates that Fedora, Debian or Arch don't package; custom `RUSTFLAGS`.
- Version bumps in PRs.

## 9. Sources

- Commit read: `7d453a288966` (main, 28 May 2025); CI templates QubesOS/qubes-continuous-integration `47b178b`.

