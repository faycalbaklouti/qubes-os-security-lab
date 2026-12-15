# qubes-gui-agent-linux

| | |
|---|---|
| Family | `gui` ([family guide](../families/gui.md)) |
| Languages | C |
| Test | build (`make appvm`, `-Werror`) and openQA; no unit tests in the repository |
| Lint | none in CI (`shellcheck -x -e SC1117` on edited scripts) |
| Reuse | `is_valid_clipboard_string_from_vm()` and `sanitize_string_from_vm()` in `gui-agent/encoding.c`; the helpers in `include/` |
| Fixtures | none here; integration tests live in qubes-core-admin |

## 1. What it is

`qubes-gui-agent-linux` is the VM-side GUI and audio agent for Linux qubes. It runs an Xorg session backed by the `dummyqbs` video driver (`xf86-video-dummy/`) and `qubes` input/grant-table driver (`xf86-input-mfndev/`, `xf86-qubes-common/`), forwards windows, events, and clipboard over Xen vchan (`gui-agent/vmside.c`), relays window icons (`window-icon-updater/icon-sender`), and provides PipeWire (`pipewire/qubes-pw-module.c`) and legacy PulseAudio (`pulse/module-vchan-sink.c`) audio modules. Its counterpart on the host side is `qubes-gui-daemon`.

## 2. Code style

- **Languages and layout**: C (`gui-agent/`, `pipewire/`, `pulse/`, `xf86-video-dummy/`, `xf86-input-mfndev/`, `xf86-qubes-common/`), Shell (`appvm-scripts/` — mix of POSIX `#!/bin/sh` and `#!/bin/bash`), Python 3 (`window-icon-updater/icon-sender`), SELinux policy (`selinux/`), and 31 vendored `pulse/pulsecore-*` header directories.
- **Formatting**: 4-space indentation, no tabs in `gui-agent/`, `pulse/`, `xf86-*`, and `icon-sender` (26 stray tab lines remain in `pipewire/qubes-pw-module.c`). C targets 80 columns and places function opening `{` on its own line (`gui-agent/vmside.c` 63 vs 10, `pipewire/qubes-pw-module.c` 49 vs 2, `xf86-video-dummy/src/dummy_driver.c` 41 vs 7), with K&R braces on control statements; `xf86-qubes-common` uses K&R. No `.clang-format`, `.pylintrc`, or `black` config exists; keep Python single-quoted as in `window-icon-updater/icon-sender` and keep POSIX `#!/bin/sh` scripts free of bashisms.
- **Compiler flags**: `gui-agent/Makefile:23-29` enforces `-Wall -Wextra -Werror -fPIC -Wmissing-prototypes -Wstrict-prototypes -Wold-style-declaration -Wold-style-definition`; `pipewire/Makefile:1-4` enforces `-Wall -Wextra -Werror -Wno-missing-field-initializers -Wno-unused-parameter -fno-strict-aliasing -fno-strict-overflow -fno-delete-null-pointer-checks`; `pulse/Makefile:2` sets `-Wall -Wextra -Werror -O2`; `xf86-qubes-common/Makefile:6` uses only `-Wall`; `xf86-input-mfndev` and `xf86-video-dummy` use autotools (`XORG_DEFAULT_OPTIONS`).
- **Validation and existing helpers**: Although `gui-daemon` is more trusted than the VM, reuse `is_valid_clipboard_string_from_vm()` / `sanitize_string_from_vm()` (`gui-agent/encoding.c:111,135`), `valid_clipboard_image()` (`gui-agent/vmside.c:1225`), `png_to_clipboard_image()` / `clipboard_image_to_png()` (`gui-agent/clipboard-png.c:28,70`), `sockaddr_un_from_path()` (`include/unix-addr.h:25`), `parse_number()` (`pipewire/qubes-pw-module.c:173`), `QUBES_ARRAY_SIZE()` (`vmside.c:72`), and `write_struct()` / `write_data()` (`gui-agent/txrx-vchan.c:56`, `include/txrx.h`). Note `vmside.c:1254-1257`: large payloads (clipboard images) must use `write_data()`, not `real_write_message()`.
- **Error handling and logging**: Subsystem-specific: `gui-agent/` uses `fprintf(stderr, ...)` gated on `g->log_level > 0`/`> 1` plus `perror()`/`err()`/`errx()` (`vmside.c:668-705`, `txrx-vchan.c:42`); `pipewire/` uses `pw_log_error`/`warn`/`info`/`debug`/`trace` with `PW_LOG_TOPIC_STATIC` (`qubes-pw-module.c:156-195`); `pulse/` uses `pa_log()` and `pa_assert()` (`module-vchan-sink.c:162,335`); Xorg drivers use `xf86DrvMsg()` (`dummy_driver.c:328`) and `xf86Msg()` (`qubes.c:212`); `icon-sender` uses `logging.getLogger('icon-sender')` (`icon-sender:53`).

## 3. Tests and CI

- **GitLab CI (`.gitlab-ci.yml`)**: Includes `devel/gitlab-base.yml`, `devel/gitlab-host.yml`, `devel/gitlab-vm.yml`, and `devel/gitlab-host-vm-openqa.yml` (host fc41 + VM Fedora, Debian, Arch, Ubuntu builds, install checks, and openQA). Neither `.lint` nor `.shellcheck` is enabled in `.gitlab-ci.yml` (12 of 29 tracked shell scripts currently have pre-existing `shellcheck -x -e SC1117` warnings; keep new/edited scripts clean).
- **Exact build commands**:
  - `make appvm` (builds `qubes-gui`, `qubes-gui-runuser`, `qubes_drv.so`, `dummyqbs_drv.so`, `libxf86-qubes-common.so`, `module-vchan-sink.so`, `qubes-pw-module.so`) and `make selinux`.
  - Check edited shell scripts: `shellcheck -x -e SC1117 <edited-script>`.
- **Automated tests**: None in-repo; integration tests for GUI agent behavior live in `qubes-core-admin` (see [PR #227](https://github.com/QubesOS/qubes-gui-agent-linux/pull/227): `"this could use an integration test (in core-admin)"`). Test VM-side changes in both Fedora and Debian templates.

## 4. Packaging

- **Targets (`.qubesbuilder`)**: Host RPM (`rpm_spec/gui-agent.spec.in`), VM RPM (`rpm_spec/gui-agent.spec.in` + SELinux `rpm_spec/gui-agent-vm.spec.in`, also supporting openSUSE `%if 0%{?is_opensuse}`), Debian (`debian/`, substituting `pipewire-qubes` for `pulseaudio-qubes` via `.qubesbuilder:15`), Ubuntu (`debian/` + `series-debian-vm.conf` quilt patches), and Arch Linux (`archlinux/PKGBUILD.in`).
- **Sync rules**: `debian/rules:31` runs `dh_missing --fail-missing`. Adding files or build/runtime dependencies requires updating `Makefile`, `rpm_spec/gui-agent.spec.in`, `debian/control`, `debian/*.install`, and `archlinux/PKGBUILD.in` together ([PR #259](https://github.com/QubesOS/qubes-gui-agent-linux/pull/259)).
- **PulseAudio headers**: Update `pulse/pulsecore-*` using `./get-latest-pulsecore.sh` (headers only, never `.c` files).
- **Versions and changelogs**: Bumped exclusively by Marek Marczykowski-Górecki in `version X.Y.Z` commits (`version`, `debian/changelog`). PRs must not touch `version` or `debian/changelog`.

## 5. Commits

From `git log --since=2024-12-14 --no-merges` (94 total; 87 human commits after excluding 7 commits from AI-assisted PRs #264–#266, #271, #274–#276):
- **Subject length**: median 43 chars, p90 61 (non-version median 46, p90 61; 89.7% <= 60; 0 end with `.`).
- **Prefixes**: 32/87 overall (45.1% of 71 non-version commits). Top prefixes: `vmside:` (8), `rpm:` (6), `archlinux:` (5), `xf86-video-dummy:` (4), `clipboard:` (2), `sys-gui:` (2), `debian:` (1), `ci:` (1).
- **Capitalization**: lowercase after `prefix:` in 25/32 (78.1%); capitalized imperative start when unprefixed (36/87 overall; 36/39 non-version unprefixed).
- **Bodies and trailers**: 53/87 (60.9%) include a body (median 3 lines). Trailers: bare `QubesOS/qubes-issues#N` (15), `Fixes QubesOS/qubes-issues#N` (10), `Fixes:` (2), `For:` (1).
- **Granularity and authors**: 0 fixup commits; median 1 file per non-version commit (73% single-file). Top committers: Marek Marczykowski-Górecki (51/87, 58.6%), Simon Gaiser (14), Ali Mirjamali (6), Frédéric Pierret (3), Thomas GRIM (3).

## 6. PR descriptions

From 149 merged human PRs (160 merged total; 11 excluded: 7 AI-assisted PRs #264–#266, #271, #274–#276 and 4 `fepitre-bot` PRs):
- **Length and shape**: median 14 visible words, p75 34 (non-empty median 18.5, p75 39; 12.8% empty). Plain prose only: 0.0% headings, 5.4% bullets, 0.7% code blocks, 0.0% `<details>` folds. 30.9% reference an issue (10.1% with `Fixes`); 3.4% mention testing.
- **Examples**:
  - [PR #273](https://github.com/QubesOS/qubes-gui-agent-linux/pull/273) (marmarek, 102w): `"Avoid the issue by waiting for the render node to appear"` — startup race, driver impact, and fix.
  - [PR #272](https://github.com/QubesOS/qubes-gui-agent-linux/pull/272) (heinrich5991, 41w): `"Pass /bin/sh as arg0 instead, to make it equivalent to the other branch"` — exact cause and fix in three sentences.
  - [PR #254](https://github.com/QubesOS/qubes-gui-agent-linux/pull/254) (marmarek, 52w): `"Do this by calling VT_ACTIVATE ioctl on stdin - which is a tty."` — why the workaround failed, proper fix, and `Fixes`.
- **Closed-unmerged PRs (27)**: Wrong repository or owning layer (#258, #269), overly complex threading/redesign (#152, #176), superseded attempts (#154, #162, #179, #204, #256), unneeded after upstream/dom0 changes (#161, #207), or broken branches (#189).

## 7. What reviewers ask for

Marek Marczykowski-Górecki merged 149/149 human PRs and wrote 478/489 maintainer comments:
- **Owning repository and simple design**: Moves non-agent features out ([PR #269](https://github.com/QubesOS/qubes-gui-agent-linux/pull/269): `"I wonder if it really belongs to this repository, though"`), rejects downstream workarounds for `qubes-core-admin` bugs ([PR #258](https://github.com/QubesOS/qubes-gui-agent-linux/pull/258)), and pushes back on added threads ([PR #176](https://github.com/QubesOS/qubes-gui-agent-linux/pull/176): `"I blinked and suddenly gui-agent got another thread."`).
- **Amend + force-push, clean splits, no merge commits**: Prefers amending fixes cleanly ([PR #259](https://github.com/QubesOS/qubes-gui-agent-linux/pull/259): `"BTW, I prefer amending commit with such fix + force-push"`), separating CI/packaging commits ([PR #217](https://github.com/QubesOS/qubes-gui-agent-linux/pull/217), [PR #154](https://github.com/QubesOS/qubes-gui-agent-linux/pull/154)), and rebasing out merge commits ([PR #256](https://github.com/QubesOS/qubes-gui-agent-linux/pull/256): `"Please remove the merge commit."`).
- **Cross-distro packaging and deps**: Flags missing build deps across RPM and Debian ([PR #259](https://github.com/QubesOS/qubes-gui-agent-linux/pull/259): `"Yes. And similarly in debian/control."`) and checks `pulsecore-*` hygiene ([PR #183](https://github.com/QubesOS/qubes-gui-agent-linux/pull/183): `"Please don't include *.c files, only headers."`).
- **Explicit error handling and protocol guards**: Rejects silent `except` blocks ([PR #231](https://github.com/QubesOS/qubes-gui-agent-linux/pull/231): `"Silently ignoring all other errors is a bad idea."`), flags missing error checks and INCR paths ([PR #267](https://github.com/QubesOS/qubes-gui-agent-linux/pull/267)), and checks protocol-version guards ([PR #217](https://github.com/QubesOS/qubes-gui-agent-linux/pull/217)).
- **Clear naming and whitespace hygiene**: Rejects misleading feature names ([PR #214](https://github.com/QubesOS/qubes-gui-agent-linux/pull/214)) and trailing whitespace/extra blank lines ([PR #194](https://github.com/QubesOS/qubes-gui-agent-linux/pull/194)).

## 8. Avoid

- Markdown `### Problem` / `## AI assistance` section headers in PR bodies (seen in AI-assisted counterexamples [PR #264](https://github.com/QubesOS/qubes-gui-agent-linux/pull/264), [PR #265](https://github.com/QubesOS/qubes-gui-agent-linux/pull/265), [PR #266](https://github.com/QubesOS/qubes-gui-agent-linux/pull/266)).
- Adding threads, non-C languages ([PR #152](https://github.com/QubesOS/qubes-gui-agent-linux/pull/152)), or `pulse/pulsecore-*/*.c` files ([PR #183](https://github.com/QubesOS/qubes-gui-agent-linux/pull/183)).
- Sending large payloads through `real_write_message()` instead of `write_data()` (`vmside.c:1254-1257`), or adding a build dependency to `rpm_spec/` without `debian/control` and `archlinux/PKGBUILD.in`.
- Bumping `version`, editing `debian/changelog`, or introducing bashisms into `#!/bin/sh` scripts.

## 9. Sources

- Repository read: `QubesOS/qubes-gui-agent-linux` `main` @ `2ff799ab85421dcbb34a2983c8c4e23dd611fc28` (2026-11-25).
- Shared CI templates: `QubesOS/qubes-continuous-integration` `main` @ `47b178b862fb52a1a0890ede14534676cf133589`.
- PR/review dataset:  (200 PRs: 160 merged, 27 closed unmerged, 13 open).
- Linked PRs: https://github.com/QubesOS/qubes-gui-agent-linux/pull/152, /154, /176, /183, /194, /214, /217, /227, /231, /254, /256, /258, /259, /264, /265, /266, /267, /269, /272, /273.
