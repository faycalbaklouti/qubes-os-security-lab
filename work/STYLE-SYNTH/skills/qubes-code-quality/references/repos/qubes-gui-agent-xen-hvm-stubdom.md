# qubes-gui-agent-xen-hvm-stubdom

| | |
|---|---|
| Family | `gui` ([family guide](../families/gui.md)) |
| Languages | C |
| Test | none here; built and tested through qubes-vmm-xen-stubdom-linux |
| Lint | none in CI |
| Reuse | the `qubesgui_` QEMU hooks in `include/qubes-gui-qemu.h` |
| Fixtures | none |

## 1. What it is

`qubes-gui-agent-xen-hvm-stubdom` is the QEMU display module that acts as the Qubes GUI agent inside Xen Linux HVM stubdomains. It shares the QEMU guest framebuffer via Xen grant tables (`xengntshr_share_pages`) and forwards keyboard, mouse, and resize events over Xen vchan to `qubes-gui-daemon` in dom0 or a GuiVM. It has no standalone build or CI pipeline and is compiled directly inside QEMU's source tree as part of `qubes-vmm-xen-stubdom-linux` (`README.txt:1-3`, `meson.build:1-9`).

## 2. Code style

- **Languages and layout**: 14 tracked files total — C (`gui-agent-qemu/qubes-gui.c`, `gui-common/double-buffer.c`, `gui-common/txrx-vchan.c`, `include/{qubes-gui-qemu,double-buffer,txrx}.h`), a Meson fragment (`meson.build`), a small codegen `Makefile` + Python 3 script (`gui-agent-qemu/gen-keycode2scancode`), and `version`.
- **Formatting**: 4-space indentation, no tabs (`qubes-gui.c`: 493 four-space lines, 0 tabs). Line length targets 80 columns (max 85 in `qubes-gui.c`, max 79 in `gen-keycode2scancode`). Function opening `{` is mostly on its own line (Allman, 24 vs 7 in `qubes-gui.c`; 5/5 in `double-buffer.c`; 9/9 in `txrx-vchan.c`), with K&R braces on control statements. No `.clang-format` or formatter config exists.
- **Naming and QEMU integration**: Public QEMU integration hooks use the `qubesgui_` prefix (`qubesgui_alloc_surface_data`, `qubesgui_free_image_data`, `qubesgui_domid` in `include/qubes-gui-qemu.h:26-28`); static handlers mirror `vmside.c` (`handle_keypress`, `handle_motion`, `process_pv_resize`, `qubes-gui.c:1,193-417`). Follows QEMU's `DisplayChangeListenerOps`, `QemuDisplay`, `type_init()`, `container_of()`, `g_new0()`, and `pixman_image_ref()`/`unref()` idioms (`qubes-gui.c:438-442,588-601,743-753`).
- **Headers and constants**: Include `"qemu/osdep.h"` early (`qubes-gui.c:4`) and `<qubes-gui-protocol.h>` (`qubes-gui.c:12`). Explicitly advertise the stubdom's own protocol cap (`QUBES_GUI_PROTOCOL_VERSION_STUBDOM`, `qubes-gui.c:77,412,658`) rather than blindly echoing the header's latest constant.
- **Error handling and logging**: Uses `fprintf(stderr, ...)` (verbose paths gated on `qs->log_level > 1`, `qubes-gui.c:208,252,300,401`), `perror()` + `exit(1)` on fatal vchan/allocation failures (`gui-common/double-buffer.c:37-40`, `gui-common/txrx-vchan.c:119-122`), and `/* fallthrough */` comments in switch statements to keep QEMU's `-Wimplicit-fallthrough` clean (`qubes-gui.c:522`, commit `41f2cbef`).
- **Input handling**: Runs inside the stubdomain talking to trusted dom0/GuiVM (`qubes-gui.c` treats gui-daemon as trusted except bounds checks like `keycode > 255 || keycode < 0` at `:243`, clamping pointer coordinates to surface `w - 1`/`h - 1` at `:346-349`, and discarding unsupported messages using `qs->hdr.untrusted_len` at `:509-547`). Reuse `write_message()`, `write_struct()`, `read_struct()`, `read_data()`, and `write_data()` (`include/txrx.h:28-36`).

## 3. Tests and CI

- **CI**: None in this repository (no `.gitlab-ci.yml`, `.qubesbuilder` is `{}` and `Makefile.builder` is empty; confirmed by marmarek on [PR #9](https://github.com/QubesOS/qubes-gui-agent-xen-hvm-stubdom/pull/9): `"isn't present in this repo at all"`).
- **Exact build and test commands**:
  - Regenerate keycode table (only if changing `gen-keycode2scancode`): `make -C gui-agent-qemu`.
  - Compile and verify by building `qubes-vmm-xen-stubdom-linux` (which embeds this repo into QEMU's `ui/` via `meson.build` and compiles it under QEMU's warning flags) and booting an HVM qube (e.g. Fedora or Windows HVM with Linux stubdom) to test display resize, mouse, keyboard, LED sync, and reconnect.
- **Automated tests**: None in-repo.

## 4. Packaging

- **Not packaged standalone**: No `rpm_spec/`, `debian/`, or `archlinux/` directories exist (`README.txt:1-3`). Built and shipped as part of `qubes-vmm-xen-stubdom-linux` (`xen-hvm-stubdom-linux` RPM).
- **Versions**: Only `version` (`4.4.0`) exists, bumped exclusively by Marek Marczykowski-Górecki in `version X.Y.Z` commits (10/10 recent `version` commits). PRs must not bump `version`.

## 5. Commits

From `git log --since=2024-12-14 --no-merges` (5 commits, all by Marek Marczykowski-Górecki; 0 excluded; 591 commits all-time):
- **Subject length**: median 26 chars, p90 52 (non-version median 32, p90 52; 100% <= 60; 0 end with `.`). Across the last 50 commits: median 28, p90 45, 100% <= 60.
- **Prefixes**: 0/5 since 2024-12-14 (and only 10% in the last 50 commits — e.g. `qubes-gui:`, `gen-keycode2scancode:`). Plain imperative sentences without prefixes are the norm (`Update for QEMU 11`, `Fix initializing DisplayChangeListener`).
- **Capitalization**: Capitalized imperative start (4/5 since 2024-12-14; only `version 4.4.0` is lowercase).
- **Bodies and trailers**: 3/5 (60%) carry a short body (median 4 lines); `Fixes QubesOS/qubes-issues#N` appears on 1/5 (4/50 in recent 50).
- **Granularity and authors**: 0 fixup commits; median 1 file per non-version commit. Recent 50 commits: HW42 (23), Marek Marczykowski-Górecki (19), Frédéric Pierret (4), Simon Gaiser (2).

## 6. PR descriptions

From all 13 PRs in the repository's history (13/13 merged, 0 closed unmerged, 0 open, 0 excluded):
- **Length and shape**: median 9 visible words, p75 29 (non-empty median 26, p75 34; 38.5% empty). 15.4% reference an issue (`Fixes QubesOS/qubes-issues#N` in 7.7%); 0% use `<details>` folds or test sections. Single-commit PRs paste the commit message or leave the body blank; multi-commit PRs list commit summaries.
- **Examples**:
  - [PR #12](https://github.com/QubesOS/qubes-gui-agent-xen-hvm-stubdom/pull/12) (marmarek, 30w): `"The \"con\" member used to have implicit default via the \"active_console\" variable"` — names the upstream QEMU commit that broke it plus `Fixes QubesOS/qubes-issues#9764`.
  - [PR #11](https://github.com/QubesOS/qubes-gui-agent-xen-hvm-stubdom/pull/11) (marmarek, 12w): `"... not necessarily latest defined in the header."` — links the companion `qubes-gui-common` PR.
  - [PR #7](https://github.com/QubesOS/qubes-gui-agent-xen-hvm-stubdom/pull/7) (kalkin, 34w): `"removed u2mfn lib and broken the vmm-xen-stubdom-linux build."` — names the breaking upstream PR.
- **Closed-unmerged PRs**: None (0).

## 7. What reviewers ask for

Marek Marczykowski-Górecki merged all 13/13 PRs. Review traffic is light because almost all changes come from core maintainers updating for new QEMU releases:
- **QEMU compatibility and compiler warnings**: Catch switch-statement placement and `-Wimplicit-fallthrough` bugs ([PR #9](https://github.com/QubesOS/qubes-gui-agent-xen-hvm-stubdom/pull/9): `"default case should be one line over."`), and keep QEMU API transitions paired with `qubes-vmm-xen-stubdom-linux` ([PR #4](https://github.com/QubesOS/qubes-gui-agent-xen-hvm-stubdom/pull/4), [PR #13](https://github.com/QubesOS/qubes-gui-agent-xen-hvm-stubdom/pull/13)).
- **Protocol and grant-table lifecycle**: Do not claim support for protocol versions the stubdom does not implement ([PR #11](https://github.com/QubesOS/qubes-gui-agent-xen-hvm-stubdom/pull/11)), and verify live HVM/Windows display resizes don't leak or prematurely unshare grant pages ([PR #12](https://github.com/QubesOS/qubes-gui-agent-xen-hvm-stubdom/pull/12), [PR #13](https://github.com/QubesOS/qubes-gui-agent-xen-hvm-stubdom/pull/13)).
- **vchan drain semantics**: Check that incoming and buffered vchan data cannot stall ([PR #1](https://github.com/QubesOS/qubes-gui-agent-xen-hvm-stubdom/pull/1): `"Without this messages can get stuck in libvchan's internal buffer."`).

## 8. Avoid

- Assuming standalone CI will compile-check your PR — this repo has no `.gitlab-ci.yml`; always test-build inside `qubes-vmm-xen-stubdom-linux`.
- Advertising `QUBES_GUI_PROTOCOL_VERSION_LINUX` or header-latest protocol version instead of `QUBES_GUI_PROTOCOL_VERSION_STUBDOM` (`qubes-gui.c:77`).
- Freeing the previous `DisplaySurface` grant pages synchronously before `gui-daemon` sends `MSG_WINDOW_DUMP_ACK` (`qubes-gui.c:147-153,435-443`).
- Bumping `version` or adding packaging files (`rpm_spec/`, `debian/`) to this repo.

## 9. Sources

- Repository read: `QubesOS/qubes-gui-agent-xen-hvm-stubdom` `main` @ `9c7c0302c40b8c1c31accabe66fc40bff443996f` (2026-11-29).
- PR/review dataset:  (13 PRs: all 13 merged).
- Linked PRs: https://github.com/QubesOS/qubes-gui-agent-xen-hvm-stubdom/pull/1, /4, /7, /9, /11, /12, /13.
