# qubes-app-linux-input-proxy

| | |
|---|---|
| Family | `apps` ([family guide](../families/apps.md)) |
| Languages | C, Python |
| Test | integration tests `qubesinputproxy/tests.py` (`TC_00_InputProxy`, `TC_01_InputProxyExclude`, `qubes.tests.extra`); build `make -C src` |
| Lint | none in CI |
| Reuse | `read_all()` and `write_all()` in `src/common.[ch]`; the wire structs in `src/protocol.h` |
| Fixtures | `TC_00_InputProxy` cases; the libFuzzer harness in `fuzz/` with its seed corpus |

Read at `main` 6a517c4c7dff (2026-10-27). Data: 44 PRs (Mar 2016 to Oct 2026), 17 non-merge commits since 2024-12-14 (10 in the norm set). The window is small, so the last 150 commits (since May 2016) are given where they differ.

## 1. What it is

Forwards USB keyboards, mice and tablets from the USB qube to dom0 or the GUI qube. In the USB qube, `input-proxy-sender` grabs an evdev device and streams its capabilities and events over qrexec (`qubes.InputKeyboard`, `qubes.InputMouse`, `qubes.InputTablet`). In dom0, `input-proxy-receiver` checks everything against the allowed capabilities before creating a uinput device. The receiver parses data from a USB qube that may be compromised, so it is the code that matters for security; the sender and the trigger scripts are glue.

## 2. Code style

- Layout: `src/` C (`input-proxy-receiver.c`, `input-proxy-sender.c`, `common.[ch]` with `read_all()` and `write_all()`, `protocol.h` with the wire structs), `fuzz/` (libFuzzer harness for the receiver plus a seed corpus), `qubes-rpc/` (RPC stubs in sh, `qubes-input-sender` and `input-proxy-arg` in bash, `qubes-input-trigger` in Python, udev rules, sudoers, systemd units, deny-by-default policies), `qubesinputproxy/tests.py`.
- C formatting: 4 spaces, K&R braces everywhere, function braces on the same line (108 end-of-line, 0 own-line), `-std=gnu99`. 24 of 988 C lines exceed 79 columns.
- Build flags: `-g -Wall -Wextra -Werror -O2 -std=gnu99`, plus `-Wno-missing-braces -Wno-missing-field-initializers` (`src/Makefile:1-4`). A new warning breaks the build.
- Errors: `perror("...")` or `fprintf(stderr, ...)` then `return -1`. Messages about invalid data respect `--quiet` (`input-proxy-receiver.c:465`).
- Untrusted input (78 `untrusted_` identifiers): read whole structs, then copy field by field after checks. `receive_and_validate_caps()` (`:67`) ANDs the remote capability bitmaps with the locally allowed ones (`LONG_AND`, `:122`) and accepts only printable ASCII in names (`:149-155`). `validate_and_forward_event()` (`:313`) checks each event type and code against those bits and `SYN_MAX`. New event types extend this path; nothing reaches uinput unchecked.
- A non-obvious line gets a comment saying why (DemiMarie on [#32](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/32): a comment "reduces the risk of someone removing this code"; `0d1c940`).
- Python (`qubes-input-trigger`, tests) mostly uses single quotes and is not black-formatted (the tests file would change in 533 lines); match the file.
- Shell: `input-proxy-arg` builds the qrexec argument from sysfs and strips quotes and slashes (`qubes-rpc/input-proxy-arg`). Users can opt out of port and serial with `/run/qubes-service/input-proxy-exclude-port` and `...-serial`. A new argument part needs the same kind of opt-out (`ecea75b8fc`).

## 3. Tests and CI

- `.gitlab-ci.yml` includes the shared r4.2 and r4.3 templates only: package builds, install and repro jobs. No lint, unit-test or fuzz job.
- Build locally: `make -C src` (warning-free). The fuzz target needs the oss-fuzz define, otherwise `input-proxy-receiver_fuzzer.c` stops with `#error` (checked on `main`): `CC=clang CXX=clang++ CFLAGS='-g -O1 -fsanitize=fuzzer-no-link,address -DFUZZING_BUILD_MODE_UNSAFE_FOR_PRODUCTION' CXXFLAGS=-fsanitize=address LIB_FUZZING_ENGINE=-fsanitize=fuzzer make -C fuzz input-proxy-receiver_fuzzer`, then `./fuzz/input-proxy-receiver_fuzzer -runs=20000 fuzz/seed-corpus-in` (20,000 runs clean on `main`). Run it after any receiver change; it is the only automated check of the parser.
- Integration tests: `qubesinputproxy/tests.py`, `TC_00_InputProxy` (7 tests: mouse, keyboard, deny-keyboard, late attach, tablet) and `TC_01_InputProxyExclude` (QEMU tablet). They use a fork of python-uinput (`tests: Switch to own fork of python-uinput`), are registered under `qubes.tests.extra.for_template` (`setup.py`), and run in openQA (17 of 44 PRs carry a bot summary). In a disposable test dom0: `sudo -E python3 -m qubes.tests.run -v qubesinputproxy.tests/TC_00_InputProxy_<template>`.
- A behaviour change in the receiver adds or extends a `TC_00_InputProxy` case, and shows the fuzzer still runs clean.

## 4. Packaging

- One RPM spec, `rpm_spec/input-proxy.spec.in`, builds `qubes-input-proxy` (dom0), `-sender` and `-receiver`, for both host and VM (`.qubesbuilder`). Debian builds `qubes-input-proxy-sender` and `-receiver`; Arch has `archlinux/PKGBUILD.in`.
- Files are installed by `qubes-rpc/Makefile` and `src/Makefile`. New files go into those, the spec `%files` and `debian/*.install`. openQA packaging checks keep directory ownership correct (`rpm: adjust BR for directory ownership check in openSUSE`).
- Policies ship deny-all (`qubes.InputMouse.policy`: `$anyvm $anyvm deny`); real policy lives in dom0's policy.d. Don't loosen the defaults.
- `version` and `debian/changelog` are marmarek's (22 of 22 such commits since 2022).

## 5. Commits

| Measure | Since 2024-12-14 (norm, n=10) | Last 150 commits |
|---|---|---|
| Subject median / p90 | 41 / 56 | 31.5 / 54 |
| Prefixed | 20% (`rpm:` 2) | 36% |
| Has a body | 100% (median 4 lines) | 46% |

- Subjects are capitalised imperatives (`Add device serial to qrexec call argument`, `Fix handling remove event`, `Improve ignoring QEMU-emulated USB controller`). The prefix is used for the sender (`input-proxy-sender: Mask LED events`) and packaging (`rpm: ...`).
- Bodies explain the hardware or kernel behaviour behind the change (`b99b4d6`, which quotes the kernel source) and end with a bare `QubesOS/qubes-issues#N` or `Follow up for QubesOS/qubes-issues#11175`. Contributors' commits carry `Signed-off-by:` and `Suggested-by:` (m-v-b, `0d1c940`). That is optional here; ours carry none (AGENTS.md).
- Committers: marmarek 15 of 17, Vertex X7-53 2.

## 6. PR descriptions

| Merged PRs (norm) | n | Visible words median / p75 |
|---|---|---|
| all | 40 | 19 / 45 |
| other humans | 8 | 45.5 / 56 |
| created since 2024-12-14 | 7 | 47 / 72 |

- 15% empty, no headings, 5% bullets, no folds or code blocks, 50% with an issue reference, 75% single-commit.
- Examples: [#41](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/41) (RealityAnomaly): why serials matter, then the opt-out. [#32](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/32) (m-v-b): the symptom and the kernel cause in two short paragraphs. [#42](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/42) (marmarek): a new option and why the policy prompt needs it.
- Closed unmerged (3): a duplicate submission ([#2](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/2)), a builder workaround ([#1](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/1)), and a build fix made elsewhere ([#5](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/5)).

## 7. What reviewers ask for

- Name the issue in the commit message ([#36](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/36): "please add it to the commit message"), with the `Fixes` keyword ([#16](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/16): "Please also add "fixes" prefix to the issue reference").
- Signed commits ([#15](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/15): "The last commit is not signed").
- Design that fits disposable sys-usb and policy ([#36](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/36): put device info in the qrexec argument so policy can allow or deny; done later in [#40](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/40) and [#41](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/41)).
- Comments where code looks removable ([#32](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/32)).
- No unneeded privilege ([#15](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/15): "I think you don't need sudo for this"); remove leftovers.
- Coordinated merges across repos ([#30](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/30): merged only together with the gui-agent change).

## 8. Avoid

- Copying untrusted struct fields to the output before checking them; trusting `caps_size`, names or event codes.
- Policy defaults other than deny; sudo where udev or systemd already runs as root.
- Reformatting the Python files; new compiler warnings.
- Version or changelog edits.

## 9. Sources

- Code: `main` 6a517c4c7dff; line numbers refer to it.
- Commits: data/commits-qubes-app-linux-input-proxy.json (window and last 150), data/commit-stats-norm.json.
- PRs: the 14 Dec 2026 PR dataset (prs/qubes-app-linux-input-proxy.jsonl, 44 PRs); data/prs-qubes-app-linux-input-proxy.csv.
