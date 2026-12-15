# qubes-notification-proxy

| | |
|---|---|
| Family | `qrexec-ipc` ([family guide](../families/qrexec-ipc.md)) |
| Languages | Rust |
| Test | `cargo test` (run in the RPM, Debian and Arch package builds) |
| Lint | none (not rustfmt-clean; format only the lines you add) |
| Reuse | `validate_guest_image()` and the other server-side checks in `src/lib.rs` |
| Fixtures | the `#[cfg(test)]` module in `src/lib.rs` |

## 1. What it is

A Rust proxy for desktop notifications: `notification-proxy-client` runs in a qube, claims `org.freedesktop.Notifications` on its session bus and forwards each notification over the `qubes.Notifications` qrexec service; `notification-proxy-server` runs on the GUI side, validates what it received and re-emits it to the real notification daemon with the qube's name and colour mark. The client side is untrusted, so the server is the trust boundary. Version 1.2.0 at the commit read (`b8c3dd9`, 10 Nov 2026).

## 2. Code style

- Rust 2021, one crate `notification-emitter` (`Cargo.toml`) with two binaries in `src/bin/` and modules `src/lib.rs` (wire types and validation), `badge.rs`, `icon.rs`, `hints.rs`, `maps.rs`. Async with tokio and zbus 5; the wire format is serde plus `bincode::DefaultOptions` (`src/lib.rs:772`, `src/bin/notification-proxy-client.rs:102`).
- Formatting is rustfmt-like but not enforced: `cargo fmt --all -- --check` reports 12 diff hunks at `b8c3dd9` (import order, long `vec![]`). Format what you add; don't reformat untouched code. Lines p95 76, max 100.
- Untrusted data keeps the `untrusted_` prefix (93 uses in `src/lib.rs`) until the server validates it. Reuse the existing checks: `validate_guest_image(untrusted_image: ImageParameters) -> Result<badge::Image, &'static str>` (`src/lib.rs:191`) and `sanitize_str()` (`src/lib.rs:369`), which calls libqubes-pure's `qubes_pure_code_point_safe_for_display` over FFI under the default `unicode` feature (`src/lib.rs:285-297`).
- Errors: validation returns `Result<_, &'static str>`; diagnostics go to stderr with `eprintln!` (for example "Ignoring malformed image path hint", `src/bin/notification-proxy-client.rs:138`). `unwrap()`/`expect()` appear 55 times, mostly in setup code of the binaries.
- Check the type of a D-Bus hint before using or printing it ([#5](https://github.com/QubesOS/qubes-notification-proxy/pull/5)).
- Dependencies come from distribution packages (Fedora `%cargo_generate_buildrequires`, Debian dh-cargo), so `Cargo.toml` uses ranges that match what distributions ship (`nix = ">=0.26.2, <0.32.0"`), and a new crate must already be packaged in Fedora, Debian and Arch. Demi chose FFI over a third-party crate for `sd_notify` ([#2](https://github.com/QubesOS/qubes-notification-proxy/pull/2)).
- Image handling must stay fast: a 1024x1024 icon caused about 3 s delay in one version ([#19](https://github.com/QubesOS/qubes-notification-proxy/pull/19)).

## 3. Tests and CI

- `.gitlab-ci.yml` includes only the shared r4.3 templates: package builds for host and Fedora, Debian, Arch and Ubuntu VMs. No rustfmt or clippy job.
- Tests run inside those package builds: RPM `%check` runs `%cargo_test` (`rust-notification-emitter.spec.in:115-116`), Debian runs `dh_auto_test -- test --all` (`debian/rules:10-11`), Arch runs `cargo test --frozen` (`archlinux/PKGBUILD.in:42-46`).
- Locally: `cargo test` (the default `unicode` feature links `libqubes-pure`, packaged as `qubes-utils-devel` or `libqubes-pure-dev`).
- Unit tests live in `#[cfg(test)] mod tests` at the end of `src/lib.rs` (:767) and cover `sanitize_str()` and `validate_guest_image()` (:821-940). A validation change adds cases there.
- Behaviour is checked in a real session: maintainers review openQA screenshots of notifications ([#19](https://github.com/QubesOS/qubes-notification-proxy/pull/19)). Contributors show a short command and its output ("Tested by:" block, [#15](https://github.com/QubesOS/qubes-notification-proxy/pull/15); `dbus-send` call, [#17](https://github.com/QubesOS/qubes-notification-proxy/pull/17)).

## 4. Packaging

- `rust-notification-emitter.spec.in` (Fedora rust-packaging macros, license summary), `debian/` (dh-cargo; `.qubesbuilder` disables the Debian build for bookworm, bullseye, jammy and noble), `archlinux/PKGBUILD.in` with `archlinux/Cargo.lock`, the only lockfile. Arch fetches with `cargo fetch --locked` (`archlinux/PKGBUILD.in:32`), so a new crate must be added to that lockfile too (commit `0d64d92`, needed by [#19](https://github.com/QubesOS/qubes-notification-proxy/pull/19)).
- `version` (1.2.0) changes only in Marek's `version X.Y.Z` commits (12 of 12 since Dec 2024), which also update `debian/changelog`.
- Arch needs its `makedepends` complete: a missing `qubes-vm-utils` broke the build ([#20](https://github.com/QubesOS/qubes-notification-proxy/pull/20)).

## 5. Commits

Window 2024-12-14..`b8c3dd9`: 39 non-merge commits, 12 version bumps; 1 AI-generated README excluded, leaving 26.
- Subjects: median 39, p90 50 chars. 20 of 26 are capitalized imperative sentences ("Abort dbus tasks when client disconnects"); 6 use `archlinux:`, `debian:`, `rpm:` or `ci:` prefixes for packaging.
- Bodies: 21 of 26 have prose, median 3 lines (p90 4), wrapped at 72 ("This is necessary for actually exiting the process when client disconnects.").
- References: `Fixes QubesOS/qubes-issues#N` (4), bare `QubesOS/qubes-issues#N` (5), `Fixes <issue URL>` (1).
- Granularity: single-commit PRs; a second try comes as a new PR ("Second attempt.", [#14](https://github.com/QubesOS/qubes-notification-proxy/pull/14)).
- Authors: Marek 32 of 39 commits; Janik Besendorf, Corey Ford, Mariusz Zaborski, fepitre.

## 6. PR descriptions

Merged PRs by human authors (n=15, all since 2023; our two PRs excluded).
- Visible words: median 29, p75 42, p90 65. One empty, one with headings, two with bullets, two with a short command block, none with folds. 73% link a qubes-issue and 53% carry `Fixes` or `Closes`; 20% mention testing.
- 8 of 9 single-commit PRs reuse the commit message as the body, and all 9 titles equal the commit subject.
- Examples: [#22](https://github.com/QubesOS/qubes-notification-proxy/pull/22) gives the reason in two sentences and `Closes QubesOS/qubes-issues#10128`. [#15](https://github.com/QubesOS/qubes-notification-proxy/pull/15) is a `Fixes <url>` line and a "Tested by:" command block. [#19](https://github.com/QubesOS/qubes-notification-proxy/pull/19) shows a visual change with one screenshot and "This is what I got:".
- Closed without merge (5): a Dependabot bump, a review-iteration branch ([#2](https://github.com/QubesOS/qubes-notification-proxy/pull/2)), an outside readability refactor ([#5](https://github.com/QubesOS/qubes-notification-proxy/pull/5)), a draft replaced by [#19](https://github.com/QubesOS/qubes-notification-proxy/pull/19) ([#10](https://github.com/QubesOS/qubes-notification-proxy/pull/10)), and a lockfile fix the maintainer pushed directly ([#21](https://github.com/QubesOS/qubes-notification-proxy/pull/21)).

## 7. What reviewers ask for

32 maintainer comments on other people's PRs (DemiMarie 15, marmarek 10, ben-grande 5, marmarta 1).
- Treat client data as hostile: "This should check that `j` is an integer before calling `Display::display`." ([#5](https://github.com/QubesOS/qubes-notification-proxy/pull/5)).
- Use what the desktop provides: load the qube icon from the icon theme instead of drawing it ([#19](https://github.com/QubesOS/qubes-notification-proxy/pull/19)); handle SVG icons, not only PNG ([#19](https://github.com/QubesOS/qubes-notification-proxy/pull/19)).
- Visual and UX review: readability with transparent or colourful icons ([#19](https://github.com/QubesOS/qubes-notification-proxy/pull/19)).
- Cover every qube state: preloaded disposables and qubes without a GUI broke the first session-wait fix ([#13](https://github.com/QubesOS/qubes-notification-proxy/pull/13), then [#14](https://github.com/QubesOS/qubes-notification-proxy/pull/14)).
- CI builds must pass on all targets ("This fails to build, see CI logs.", [#20](https://github.com/QubesOS/qubes-notification-proxy/pull/20)).
- Fewer dependencies ([#2](https://github.com/QubesOS/qubes-notification-proxy/pull/2)).

## 8. Avoid

- New crates or version floors that distributions don't ship; a lockfile change outside `archlinux/`.
- Printing or using client-supplied values before validation; a second sanitizer next to `sanitize_str()`.
- Whole-file `cargo fmt` runs in a functional change.
- Long descriptions (repo p90: 65 words); headings.

## 9. Sources

- Commit read: `b8c3dd971f21` (main, 10 Nov 2026); CI templates QubesOS/qubes-continuous-integration `47b178b`.

