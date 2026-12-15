# GUI Virtualization Family Style Guide

Applies to `qubes-gui-daemon`, `qubes-gui-agent-linux`, `qubes-gui-agent-xen-hvm-stubdom`, `qubes-gui-rust`, and `qubes-virtgpu-host`.

## 1. What holds across this family

- **Single primary maintainer for the three C repositories**: Marek Marczykowski-Górecki merged 100% of human PRs in `qubes-gui-daemon` (141/141), `qubes-gui-agent-linux` (149/149), and `qubes-gui-agent-xen-hvm-stubdom` (13/13), authored 59–100% of recent non-merge commits, and owns 100% of `version` and `debian/changelog` release bumps.
- **Short, plain-prose PR descriptions**: Human merged PRs are short plain paragraphs with essentially zero headings (`0.0%–0.7%`), zero `<details>` folds (`0.0%`), and concise medians (`21` words in `qubes-gui-daemon`, `14` in `qubes-gui-agent-linux`, `9` in `qubes-gui-agent-xen-hvm-stubdom`, `22` in `qubes-gui-rust`; p75 `29–51` words; `qubes-virtgpu-host` has 0 PRs). (Our own submissions keep full traces folded in `<details>`, end titles with `[kind:priority]`, and end `QubesOS/*` posts with `Written with AI assistance.`, per standing rules.)
- **Short, imperative commits with clean history**: 90–100% of human commit subjects are `<= 60` characters, 0% end with a period, 0 fixup commits exist, and non-version commits touch a median of 1 file (except `qubes-virtgpu-host` initial refactoring at median 4). Maintainers ask to amend/squash review fixes cleanly and reject merge commits or commit-and-revert pairs (`qubes-gui-agent-linux#256`, `#259`; `qubes-gui-daemon#98`, `#178`).
- **4-space indentation, zero tabs, strict warnings**: All five repositories indent with 4 spaces (no tabs). Both C standalone repos compile core binaries with `-Wall -Wextra -Werror`, and both Rust repos carry strict Clippy deny/forbid rules.
- **Protocol and trust-boundary discipline**: Changes affecting wire limits or messages must keep `qubes-gui-common` protocol version negotiation intact (`qubes-gui-daemon#150`, `qubes-gui-agent-xen-hvm-stubdom#11`, `qubes-gui-agent-linux#217`), never leak X11 headers into protocol definitions (`qubes-gui-daemon#97`), and place fixes in the owning layer/repository rather than adding downstream workarounds (`qubes-gui-daemon#155`, `qubes-gui-agent-linux#258`, `#269`).

## 2. Where the repositories differ

| Axis | `qubes-gui-daemon` | `qubes-gui-agent-linux` | `qubes-gui-agent-xen-hvm-stubdom` | `qubes-gui-rust` | `qubes-virtgpu-host` |
|---|---|---|---|---|---|
| Status / role | Active trusted host daemon (dom0/GuiVM) | Active untrusted Linux VM agent + Xorg/audio | Active QEMU display module in HVM stubdom | Dormant Rust 2018 protocol/vchan crates (`main` 2023-09) | Early WIP Rust 2021 `vhost-user` virtio-gpu host (KVM/Xen) |
| Primary languages | C, Python 3, SELinux | C, POSIX sh/bash, Python 3, SELinux | C, Meson, Python 3 codegen | Rust 2018 (`#![no_std]` core crates) | Rust 2021 |
| Trust boundary / `untrusted_` | Heavy `untrusted_` (261 in `xside.c`, 12 in `mic.py`) + `VERIFY()` | `untrusted_` in `encoding.c` (29) + clipboard bounds | Trusts gui-daemon; bounds-checks keycode/coords | Both sides untrusted (`UntrustedHeader::validate_length`) | `ByteValued` + `Reader::read_obj` + `GuestMemory::get_slice` (no `untrusted_` prefix) |
| CI & lint | Host+VM builds + `black -l80` on `qubesguidaemon` | Host+VM builds + openQA; no lint/shellcheck job | None in-repo (built in `qubes-vmm-xen-stubdom-linux`) | None in-repo; `#![forbid(clippy::all, missing_docs)]`; 0 crates.io deps | None in-repo; nightly `rustfmt.toml` + `[workspace.lints]` (not yet wired in member `Cargo.toml`) |
| PR dataset | 141 merged human (med 21w / p75 48w), 29 closed | 149 merged human (med 14w / p75 34w), 27 closed | 13 merged human (med 9w / p75 29w), 0 closed | 3 merged human (med 22w / p75 51w), 1 closed, 1 open review PR | 0 PRs (initial 10 commits pushed directly to `main`) |
| Packaging | RPM + DEB + Arch + SELinux (`help2man` manpage) | RPM (incl. openSUSE + SELinux) + DEB/Ubuntu + Arch | None standalone (`version` only) | None (`.cargo/config` Fedora offline registry) | None (`Cargo.toml` / `Cargo.lock` only) |
| Commit prefixes | 62.9% non-ver (`xside:`, `pulse:`, `debian:`), lowercase after `:` | 45.1% non-ver (`vmside:`, `rpm:`, `archlinux:`, `xf86-video-dummy:`), lowercase after `:` | 0% recent (plain capitalized imperative) | 2.3% (plain capitalized imperative) | 0% Qubes-only (Val Packett), 84.4% upstream `vhost-device-gpu:` |
| Trailers | Bare `QubesOS/qubes-issues#N` (10) > `Fixes ...` (4) | Bare `QubesOS/qubes-issues#N` (15) > `Fixes ...` (10) | `Fixes QubesOS/qubes-issues#N` | Rare (`Fixes:` 2/221) | `Signed-off-by:` DCO on 54/55 commits (9/10 Qubes, 45/45 upstream) |

## 3. Gaps and corrections to the installed general skills

### 3.1 `qubes-code-quality/references/repos.md`

1. **`qubes-gui-daemon` entry is inaccurate on `-Werror`, CI tests, lint scope, and prefixes** (evidence: `screen-layout-handler/Makefile` has only `LDLIBS=-lX11 -lXrandr` with no warning flags; `.gitlab-ci.yml:14-17` runs `black -l80` only on `qubesguidaemon` with no `.pylintrc`, omitting `window-icon-updater/icon-receiver`; `qubesguidaemon/tests/test_mic.py` is never run in CI or `rpm_spec/gui-daemon.spec.in`; `q-dev:` appeared 0 times since 2024-12-14 while `xside:`/`pulse:`/`debian:` dominate).
   Proposed replacement for `### qubes-gui-daemon (dom0 GUI)`:
   > - CI: `lint` runs `black -l80 -v --diff --color --check --extend-exclude artifacts/ qubesguidaemon` (no `.pylintrc`, so pylint is skipped; `window-icon-updater/icon-receiver` is not linted). Host/VM package builds verify compilation (`gui-daemon/`, `pulse/`, and `shmoverride/` compile with `-Wall -Wextra -Werror`, while `screen-layout-handler/Makefile` sets no warning flags).
   > - Tests: `qubesguidaemon/tests/test_mic.py` is not run by CI or RPM/DEB builds; run it locally with `PYTHONPATH=/path/to/qubes-core-admin:. python3 -m unittest discover -s qubesguidaemon/tests -v`. C changes require live dom0/GuiVM verification (with full-screen screenshots for visible GUI changes).
   > - Commits: prefixes `xside:`, `pulse:`, `debian:`, `clipboard:` (lowercase after `:`); bare `QubesOS/qubes-issues#N` or `Fixes QubesOS/qubes-issues#N`.

2. **`qubes-gui-agent-linux` entry omits Makefile warning flags, Arch/SELinux/Ubuntu packaging sync, and actual prefixes** (evidence: `gui-agent/Makefile:23-29`, `pipewire/Makefile:1-4`, and `pulse/Makefile:2` compile with `-Wall -Wextra -Werror`; `debian/rules:31` runs `dh_missing --fail-missing`; human commits since 2024-12-14 use `vmside:` (8), `rpm:` (6), `archlinux:` (5), `xf86-video-dummy:` (4), `clipboard:` (2), `sys-gui:` (2), and 0 non-AI `pipewire:` prefixes; `shellcheck` is not in `.gitlab-ci.yml`).
   Proposed replacement for `### qubes-gui-agent-linux (GUI agent in qubes)`:
   > - CI: host/VM builds (Fedora, Debian, Arch, Ubuntu) and openQA (`devel/gitlab-host-vm-openqa.yml`); no lint or shellcheck job. `gui-agent/`, `pipewire/`, and `pulse/` compile with `-Wall -Wextra -Werror`; build locally with `make appvm` and run `shellcheck -x -e SC1117` on edited shell scripts.
   > - Tests: none in-repo; integration tests live in `qubes-core-admin`. Test VM changes on both Fedora and Debian templates. Keep `Makefile`, `rpm_spec/gui-agent.spec.in`, `debian/control`, `debian/*.install`, and `archlinux/PKGBUILD.in` in sync (`dh_missing --fail-missing`). Prefixes: `vmside:`, `rpm:`, `archlinux:`, `xf86-video-dummy:`, `clipboard:`.

3. **Three GUI repositories are missing from `references/repos.md`** (`qubes-gui-agent-xen-hvm-stubdom`, `qubes-gui-rust`, `qubes-virtgpu-host`).
   Proposed additions to the Summary table:
   > | qubes-gui-agent-xen-hvm-stubdom | none in-repo (built in `qubes-vmm-xen-stubdom-linux`) | none (QEMU flags) | 80 (C) | none | 26 / 52 (recent 50: 28 / 45); plain capitalized imperative |
   > | qubes-gui-rust | `cargo test --workspace` (no CI; offline `.cargo/config`) | `#![forbid(clippy::all, missing_docs)]` | 100 (rustfmt) | `qubes-castable/`, `qubes-gui-connection/src/tests.rs` | 35 / 49 (all-time `main`, dormant since 2023-09); plain capitalized imperative |
   > | qubes-virtgpu-host | `cargo test` (no CI; WIP, not yet used in Qubes) | `rustfmt.toml` (nightly), `[workspace.lints]` in root `Cargo.toml` | 100 (rustfmt) | `vhost-device-gpu/src/protocol.rs` | 40.5 / 47 (Qubes-only, plain capitalized) / 46 / 57 (upstream `vhost-device-gpu:`), `Signed-off-by:` |

### 3.2 `qubes-code-quality/SKILL.md`

1. **Missing Rust coding guidance in Section 3 (C2)**: C2 has `C2.5` (Python) and `C2.6` (C) but zero Rust rules despite two Rust GUI repositories (`qubes-gui-rust`, `qubes-virtgpu-host`).
   Proposed addition (`C2.7 Rust as Qubes writes it`):
   > - **C2.7 Rust as Qubes writes it.** Match the repository's edition (`2018` in `qubes-gui-rust`, `2021` in `qubes-virtgpu-host`), formatter (`rustfmt.toml` with 100-column lines when present), and crate/workspace lints (`#![forbid(clippy::all)]`, `#![forbid(missing_docs)]`, `unsafe_op_in_unsafe_fn`). Document every `unsafe` block and trait impl with a `// SAFETY:` comment (`qubes-castable`, `vchan`, `qubes-virtgpu-host`). Encode protocol invariants in types (`Header(UntrustedHeader)`, `Option<NonZeroU32>` in `qubes-gui-rust#2`), keep `#![no_std]` crates free of `crates.io` dependencies (`qubes-gui-rust#2`), and check offline Cargo configs (`.cargo/config`) before assuming crates.io access.

2. **C2.6 (`no code in headers`) is too strict for C GUI repos**: Both `qubes-gui-daemon/include/util.h:10-18` (`static inline check_xcb_void`) and `qubes-gui-agent-linux/include/unix-addr.h:25-37` (`static inline sockaddr_un_from_path`, added in 2025) put small `static inline` helpers in headers.
   Proposed replacement in C2.6:
   > Use an initializer at the declaration (`= {0}`) instead of a separate `memset` for new code, `const` where possible, fixed-width types for wire data, and the repo's own error helpers. Keep headers declaration-only except for small `static inline` helpers already idiomatic in that repo (`include/util.h`, `include/unix-addr.h`).

3. **C4.4 packaging sync omits Arch Linux, `help2man`, and the rule against version/changelog bumps**: Both active C GUI repos build Arch Linux packages in CI (`archlinux/PKGBUILD.in`), `qubes-gui-daemon` generates its manpage with `help2man` rather than `.rst`, and 100% of `version` and `debian/changelog` bumps are maintainer-only release commits.
   Proposed replacement in C4.4:
   > Keep `rpm_spec/*.spec*`, `debian/control`, `debian/*.install`, `archlinux/PKGBUILD.in`, and manpages (`doc/manpages/*.rst`, or `--help` when `help2man` generates the manpage) in sync when adding files, dependencies, or CLI options; never bump `version` or edit `debian/changelog` in a PR.

4. **C5.2 (`After a review, add one revision on top, and force-push only when the maintainer asked`) conflicts with marmarek's stated preference on GUI repos**: On `qubes-gui-agent-linux#259`, marmarek explicitly wrote `"BTW, I prefer amending commit with such fix + force-push"`, and on `qubes-gui-daemon#98` and `#178` asked to squash/remove commit-and-revert history.
   Proposed refinement in C5.2:
   > No fixup, merge, or commit-and-revert commits in a PR. On repositories led by marmarek (including `qubes-gui-daemon` and `qubes-gui-agent-linux`), amending the relevant commit and force-pushing a clean series after review is preferred unless a reviewer asks for separate fixup commits during multi-round review.

5. **C5.1 (`Commit message`) omits lowercase-after-prefix capitalization and `Signed-off-by:` nuance**: In `qubes-gui-daemon` (21/22, 95.5%) and `qubes-gui-agent-linux` (25/32, 78.1%), the word after `component:` is lowercase, and bare `QubesOS/qubes-issues#N` is used more often than `Fixes QubesOS/qubes-issues#N`. In `qubes-virtgpu-host`, upstream and Qubes commits use `Signed-off-by:` DCO (54/55), which anonymous contributors must not fabricate (keep AGENTS.md section 7's no-pseudonym DCO rule and note why if contributing).

### 3.3 `qubes-description-quality/SKILL.md`

1. **D0 and D2.2 calibration numbers (190-word median) are far higher than GUI repositories' actual norms**: Across all four GUI repositories with PRs, human merged PRs have medians of `9–22` visible words and p75 of `29–51` words (`qubes-gui-daemon`: 21 / 48; `qubes-gui-agent-linux`: 14 / 34; `qubes-gui-agent-xen-hvm-stubdom`: 9 / 29; `qubes-gui-rust`: 22 / 51), with `0.0%–0.7%` headings and `0.0%` `<details>` folds. While our standing rules keep verification summary, proof link, disclosure, and folded traces in `<details>`, aiming for the `150–250` word visible ceiling produces descriptions 7–10x longer than what GUI maintainers read every day.
   Proposed refinement to D2.2:
   > Target 80–130 visible words (and stay under 150) for single-bug GUI PRs where repository medians are 9–22 words (`qubes-gui-daemon`, `qubes-gui-agent-linux`, `qubes-gui-agent-xen-hvm-stubdom`, `qubes-gui-rust`), while keeping the 250-word hard limit for `sec` items that carry the required Security grounds paragraph. Keep full traces in `<details>` folds, and never add `## Summary` / `### Problem` headings (which occur in `<1%` of human GUI PRs and are an immediate LLM tell).
