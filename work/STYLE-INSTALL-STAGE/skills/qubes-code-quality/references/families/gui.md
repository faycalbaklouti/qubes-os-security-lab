# Family: gui

GUI Virtualization Family Style Guide.

Applies to `qubes-gui-daemon`, `qubes-gui-agent-linux`, `qubes-gui-agent-xen-hvm-stubdom`, `qubes-gui-rust`, and `qubes-virtgpu-host`.

| Repository | Test | Guide |
|---|---|---|
| qubes-gui-agent-linux | build (`make appvm`, `-Werror`) and openQA; no unit tests in the repository | [repos/qubes-gui-agent-linux.md](../repos/qubes-gui-agent-linux.md) |
| qubes-gui-agent-xen-hvm-stubdom | none here; built and tested through qubes-vmm-xen-stubdom-linux | [repos/qubes-gui-agent-xen-hvm-stubdom.md](../repos/qubes-gui-agent-xen-hvm-stubdom.md) |
| qubes-gui-daemon | `PYTHONPATH=/path/to/qubes-core-admin:. python3 -m unittest discover -s qubesguidaemon/tests -v` (not run in CI); the C daemon is checked by building (`-Werror`) and a live dom0 run | [repos/qubes-gui-daemon.md](../repos/qubes-gui-daemon.md) |
| qubes-gui-rust | `cargo test --workspace` (no CI; dormant since 2023) | [repos/qubes-gui-rust.md](../repos/qubes-gui-rust.md) |
| qubes-virtgpu-host | `cargo test` (no CI; work in progress, not yet used in Qubes) | [repos/qubes-virtgpu-host.md](../repos/qubes-virtgpu-host.md) |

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
