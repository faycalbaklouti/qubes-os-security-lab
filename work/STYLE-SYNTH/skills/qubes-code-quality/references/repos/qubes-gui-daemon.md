# qubes-gui-daemon

| | |
|---|---|
| Family | `gui` ([family guide](../families/gui.md)) |
| Languages | C, Python |
| Test | `PYTHONPATH=/path/to/qubes-core-admin:. python3 -m unittest discover -s qubesguidaemon/tests -v` (not run in CI); the C daemon is checked by building (`-Werror`) and a live dom0 run |
| Lint | `black -l80 --check --diff qubesguidaemon` |
| Reuse | the `untrusted_` handling in `gui-daemon/xside.c` and its validation helpers; `check_xcb_void` in `include/util.h` |
| Fixtures | `qubesguidaemon/tests/test_mic.py` (mocks `audiovm.untrusted_qdb`) |

## 1. What it is

`qubes-gui-daemon` is the host-side GUI and audio virtualization daemon running in dom0 or a GuiVM. It connects over Xen vchan to each VM's GUI agent to composite windows with per-qube borders (`gui-daemon/xside.c`), map foreign shared memory into Xorg (`shmoverride/shmoverride.c`), relay audio (`pulse/pacat-simple-vchan.c`), update window icons (`window-icon-updater/icon-receiver`), and manage microphone attachment in `qubesd` (`qubesguidaemon/mic.py`). Because it sits on the trusted side of the VM-to-dom0/GuiVM boundary, every message from a VM is hostile input.

## 2. Code style

- **Languages and layout**: C (`gui-daemon/`, `gui-common/`, `common/`, `pulse/`, `shmoverride/`, `screen-layout-handler/`), Python 3 (`qubesguidaemon/`, `window-icon-updater/icon-receiver`), minimal POSIX sh (`gui-daemon/qubes-localgroup.sh`, `shmoverride/Xwayland-wrapper.in`), and SELinux policy (`selinux/`).
- **Formatting**: 4-space indentation, no tabs, across both C and Python. C targets 80 columns (long log/X11 lines exceed it); `gui-daemon/xside.c` puts function opening `{` on its own line (84 vs 23) while `pulse/pacat-simple-vchan.c` (26 vs 6) and `gui-daemon/trayicon.c` (7/7) keep `{` on the signature line — match the file you edit. Python under `qubesguidaemon/` is formatted with `black -l80` (`.gitlab-ci.yml:14-17`, `common.yml:6,20`); `window-icon-updater/icon-receiver` is excluded from CI lint and uses single quotes.
- **Compiler flags**: `gui-daemon/Makefile:30-35` enforces `-Wall -Wextra -Werror -Werror=missing-prototypes -fno-strict-aliasing -fno-strict-overflow -fno-delete-null-pointer-checks -fvisibility=hidden`; `pulse/Makefile:3` adds `-Wall -Wextra -Werror -fcf-protection -fstack-clash-protection`; `shmoverride/Makefile:31-34` uses `-Wall -Wextra -Werror -fvisibility=hidden`. Only `screen-layout-handler/Makefile` omits warning flags.
- **Untrusted input and existing helpers**: Prefix VM-supplied variables with `untrusted_` (`gui-daemon/xside.c` has 261 occurrences, e.g. `untrusted_hdr` at `:4241`, `untrusted_crt` at `:3234`, `untrusted_len` at `:1332`; `qubesguidaemon/mic.py:115,264`; `window-icon-updater/icon-receiver:382`) and delimit sanitization with `/* sanitize start */` ... `/* sanitize end */` (`xside.c:3249-3263,3462-3478`). Reuse `VERIFY()` / `ask_whether_verify_failed()` (`xside.c:88,154`), `validate_override_redirect()` (`xside.c:2247`), `validate_utf8_char()` / `sanitize_string_from_vm()` (`xside.c:3347,3432`), `discard_vchan_data()` (`xside.c:1321`), `CHECK_NONMANAGED_WINDOW()` (`xside.c:97`), `qubes_pure_is_valid_qube_name()` (`xside.c:4779`), `QUBES_ARRAY_SIZE()` / `check_xcb_void()` (`include/util.h:4,10`), and `qubesimgconverter.Image.get_from_stream_async()` (`window-icon-updater/icon-receiver:307`).
- **Error handling and logging**: C daemon logs to `stderr` gated on `g->log_level > 0` or `> 1`, uses `perror()`/`err()`/`errx()` or `exit(1)` on unrecoverable protocol desynchronization (`xside.c:1485-1501,4231-4236`), and `show_error_message()` (`xside.c:148`) for user-visible desktop alerts. Python extensions raise `qubes.exc.QubesException` / `QubesVMError` / `QubesVMNotRunningError` (`qubesguidaemon/mic.py:130-157`). `icon-receiver` uses `logging.getLogger('icon-receiver')` (`icon-receiver:39`).
- **Comments and typing**: Inline `/* ... */` and `//` comments explain protocol invariants and X11/ICCCM quirks (`xside.c:1852,3504`). Python uses Sphinx `#:` attribute comments (`mic.py:62`, `icon-receiver:43`) and minimal type annotations (`mic.py:50`).

## 3. Tests and CI

- **GitLab CI (`.gitlab-ci.yml`)**: Includes `common.yml`, `devel/gitlab-base.yml`, `devel/gitlab-host.yml`, and `devel/gitlab-vm.yml` (host fc41 + VM Fedora/Debian/Arch/Ubuntu builds and installs; no openQA job in `.gitlab-ci.yml`, though maintainers run openQA via PR pipelines).
- **Exact lint command CI runs**:
  - `black -l80 -v --diff --color --check --extend-exclude artifacts/ qubesguidaemon` (no `.pylintrc` exists, so `pylint-3` is skipped).
- **Local build and unit tests**:
  - Build C targets: `make all BACKEND_VMM=xen` (and `make all-selinux` for SELinux policy).
  - Unit tests live in `qubesguidaemon/tests/test_mic.py` (`unittest.TestCase`, mocking `audiovm.untrusted_qdb` and `qubes` domain events), but CI and packaging do **not** run them; run locally with `qubes-core-admin` on `PYTHONPATH`: `PYTHONPATH=/path/to/qubes-core-admin:. python3 -m unittest discover -s qubesguidaemon/tests -v`.
  - No C unit-test harness exists in-repo; C changes require building cleanly under `-Werror` and live dom0/GuiVM verification (with full-screen screenshots for visible window/border/tray changes).

## 4. Packaging

- **Targets (`.qubesbuilder`)**: Host RPM (`rpm_spec/gui-daemon.spec.in`), VM RPM (`rpm_spec/gui-daemon.spec.in`), Debian (`debian/`), Arch Linux (`archlinux/PKGBUILD.in`). Produces `qubes-gui-daemon`, `qubes-audio-daemon`, `qubes-gui-dom0`, `qubes-audio-dom0`, and `qubes-gui-daemon-selinux`.
- **Manpage**: `gui-daemon/qubes-guid.1` is generated at build time via `help2man` from `./qubes-guid` (`gui-daemon/Makefile:42-43`), not `.rst` files; keep `--help` and `longopts` in sync (`xside.c`).
- **Sync rules**: `debian/rules:32` sets `dh_install --fail-missing`. Adding installed files or dependencies requires updating `Makefile`, `rpm_spec/gui-daemon.spec.in`, `debian/*.install`, `debian/control`, and `archlinux/PKGBUILD.in` together.
- **Versions and changelogs**: Maintained exclusively by Marek Marczykowski-Górecki in dedicated `version X.Y.Z` release commits (`version` and `debian/changelog` git history; `@VERSION@`/`@CHANGELOG@` in `rpm_spec/gui-daemon.spec.in`). PRs must not bump `version` or edit `debian/changelog`.

## 5. Commits

From `git log --since=2024-12-14 --no-merges` (55 total; 48 human commits after excluding 7 commits from 6 AI-assisted PRs: #178, #179, #183–#186):
- **Subject length**: median 42.5 chars, p90 59 (non-version median 48, p90 62; 91.7% <= 60; 0 end with `.`).
- **Prefixes**: 22/48 overall (62.9% of 35 non-version commits). Dominant prefixes: `xside:` (12, plus 2 `xsize:` typos), `pulse:` (3), `debian:` (2), `clipboard:` (1), `guid.conf:` (1), `ci:` (1).
- **Capitalization**: lowercase after `prefix:` in 21/22 (95.5%); capitalized sentence case when unprefixed (13/13 non-version).
- **Bodies and trailers**: 34/48 (70.8%) include a body (median 4 lines). Issue trailers appear as bare `QubesOS/qubes-issues#N` (10), `Fixes QubesOS/qubes-issues#N` (4), `Fixes:` (1), `Related to` (1).
- **Granularity and authors**: 0 fixup commits; median 1 file per non-version commit. Primary committer is Marek Marczykowski-Górecki (35/48, 72.9%), followed by Ali Mirjamali (6) and Frédéric Pierret (4).

## 6. PR descriptions

From 141 merged human PRs (147 merged total; 6 AI-assisted PRs excluded: #178, #179, #183–#186):
- **Length and shape**: median 21 visible words, p75 48 (non-empty median 24, p75 53; 7.8% empty). Plain prose paragraphs with almost no structure: 0.7% headings, 5.7% bullets, 3.5% code blocks, 0.0% `<details>` folds. 33.3% reference an issue (15.6% with `Fixes`), and 8.5% mention testing explicitly.
- **Examples**:
  - [PR #177](https://github.com/QubesOS/qubes-gui-daemon/pull/177) (marmarek, 98w): `"Fix this by manipulating recording stream only after pulseaudio is fully set"` — symptom, 2-line error log, fix, and secondary error-handling note.
  - [PR #168](https://github.com/QubesOS/qubes-gui-daemon/pull/168) (marmarek, 67w): `"Use postinst script instead of packaging with desired permissions already"` — explains why the packaging approach is needed plus `QubesOS/qubes-issues#8841`.
  - [PR #172](https://github.com/QubesOS/qubes-gui-daemon/pull/172) (ArrayBolt3, 101w): `"ConfigureNotify, MapNotify, and ReparentNotify events all look like they can be passed through"` — problem, mechanism, and `Fixes:` link.
- **Closed-unmerged PRs (29)**: Dominated by superseded/split approaches (e.g. #67, #78, #87, #97), unworkable kernel/design assumptions (#69, #74, #84, #122), stale/no-longer-relevant issues (#29, #104), rebuild triggers (#146, #176), and unclean commit history with failing openQA (#98).

## 7. What reviewers ask for

Marek Marczykowski-Górecki merged 141/141 human PRs and wrote 526/534 maintainer review comments:
- **Owning layer and protocol versioning**: Rejects X11 header leakage into the protocol ([PR #97](https://github.com/QubesOS/qubes-gui-daemon/pull/97): `"GUi protocol definition must not depend on X headers"`), asks whether agent-side belongs instead ([PR #155](https://github.com/QubesOS/qubes-gui-daemon/pull/155): `"Shouldn't this be done on the agent side instead?"`), and requires protocol-version bumps for limit changes ([PR #150](https://github.com/QubesOS/qubes-gui-daemon/pull/150)).
- **Error handling and edge cases**: Checks incomplete reads, `ENOENT` vs real errors ([PR #150](https://github.com/QubesOS/qubes-gui-daemon/pull/150)), distinct conditions for distinct error messages ([PR #180](https://github.com/QubesOS/qubes-gui-daemon/pull/180): `"This should get separate condition, to have accurate error message."`), non-zero X11 sizes ([PR #71](https://github.com/QubesOS/qubes-gui-daemon/pull/71)), and avoiding `abort()` ([PR #82](https://github.com/QubesOS/qubes-gui-daemon/pull/82): `"No, abort() definitely is not warranted in this case."`).
- **Clean history and scope**: Requests removing commit-and-revert pairs ([PR #178](https://github.com/QubesOS/qubes-gui-daemon/pull/178): `"One commit changes few lines and the next one reverts it. Please clean it up"`) and squashing messy sequences ([PR #98](https://github.com/QubesOS/qubes-gui-daemon/pull/98)), while keeping related config/SIGHUP changes in one PR as separate commits ([PR #187](https://github.com/QubesOS/qubes-gui-daemon/pull/187)).
- **Concrete reproducers and openQA**: Asks for specific affected apps/reproducers ([PR #172](https://github.com/QubesOS/qubes-gui-daemon/pull/172): `"Do you have a test case for this?"`) and checks openQA results (`system_tests_gui_interactive`, `TC_20_AudioVM_PipeWire_*`, `qui_widgets_devices`, [PR #145](https://github.com/QubesOS/qubes-gui-daemon/pull/145)).
- **User-facing naming and context**: Rejects cryptic config names ([PR #149](https://github.com/QubesOS/qubes-gui-daemon/pull/149): `"ebuf in code is fine, but for the setting name is rather cryptic"`) and asks for commit-message context on permissions/ownership ([PR #84](https://github.com/QubesOS/qubes-gui-daemon/pull/84)).

## 8. Avoid

- Editing `gui-daemon/guid.conf` expecting runtime effect — `guid.conf:4-6` is reference-only; runtime settings come from `qvm-features`.
- Adding `## Summary` / bulleted templates in PR bodies (seen in counterexamples [PR #178](https://github.com/QubesOS/qubes-gui-daemon/pull/178), [PR #179](https://github.com/QubesOS/qubes-gui-daemon/pull/179)) or committing as `anon` (counterexample [PR #184](https://github.com/QubesOS/qubes-gui-daemon/pull/184)).
- Dropping `untrusted_` prefixes or skipping `MAX_WINDOW_*` / `MAX_CLIPBOARD_*` / `VERIFY()` checks on VM-originated structs.
- Touching `version` or `debian/changelog`, adding files without updating `debian/*.install` / `rpm_spec/gui-daemon.spec.in` / `archlinux/PKGBUILD.in`, or introducing `abort()` or unnecessary `fork()` child processes when the main poll loop works ([PR #158](https://github.com/QubesOS/qubes-gui-daemon/pull/158)).

## 9. Sources

- Repository read: `QubesOS/qubes-gui-daemon` `main` @ `4d8c2519ec7037d4cf7199404505418d343e401d` (2026-12-05).
- Shared CI templates: `QubesOS/qubes-continuous-integration` `main` @ `47b178b862fb52a1a0890ede14534676cf133589`.
- PR/review dataset:  (200 PRs: 147 merged, 29 closed unmerged, 24 open).
- Linked PRs: https://github.com/QubesOS/qubes-gui-daemon/pull/71, /82, /84, /97, /98, /145, /149, /150, /155, /158, /168, /172, /177, /178, /179, /180, /184, /187.
