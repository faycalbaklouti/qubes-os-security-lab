# qubes-app-linux-usb-proxy

| | |
|---|---|
| Family | `apps` ([family guide](../families/apps.md)) |
| Languages | Python |
| Test | `sudo -E python3 -m qubes.tests.run -v qubesusbproxy.tests/TC_30_USBProxy_core3` in a test dom0 (needs qubes-core-admin on `PYTHONPATH` elsewhere) |
| Lint | `mypy --install-types --non-interactive --ignore-missing-imports --junit-xml mypy.xml qubesusbproxy` |
| Reuse | `self._sanitize(untrusted, safe_chars=...)`, `qubes.utils.sanitize_stderr_for_log`, the cache and attach helpers in `qubesusbproxy/utils.py`, the `QubesUSBException` family |
| Fixtures | `TC_30_USBProxy_core3` with the fakes `TestVM` and `TestQubesDB`, `mock.patch` and `AsyncMock`; integration `TC_00_USBProxy`, `TC_20_USBProxy_core3` |

Read at `main` 4591e95c053a (2026-12-10). Data: 64 PRs (Jul 2017 to Dec 2026), 33 non-merge commits since 2024-12-14 (24 in the norm set). The norm leaves out version bumps, bots, our account and AI submissions (the family guide).

## 1. What it is

USB passthrough between qubes. In the USB qube, `usb-export` binds a device to `usbip-host` and serves it over qrexec (`qubes.USB`). In the receiving qube, `usb-import` attaches it through `vhci_hcd` (`qubes.USBAttach`, `qubes.USBDetach`). In dom0, a qubesd extension (`qubesusbproxy/core3ext.py`) implements the `usb` device class for `qvm-usb` and the device API. It reads device data from the USB qube's QubesDB, which a compromised USB qube controls.

## 2. Code style

- Layout: `qubesusbproxy/core3ext.py` (`USBDevice(DeviceInfo)` and `USBDeviceExtension(qubes.ext.Extension)`), `utils.py` (cache and attach helpers shared with other device classes), `tests.py` (unit and integration). In the VMs: `src/usb-export` (bash), `src/usb-import` (sh), `src/usb-reset` (python3), `src/usb-detach-all`, udev rule, and `qubes-rpc/qubes.USB*` (sh).
- Python is black `-l80` clean in `qubesusbproxy/` (0 changes since Ben Grande's `a9dc33798c` "Blacken qubesusbproxy"), with double quotes (544 to 17). Keep it that way: run `black -l80 qubesusbproxy` on touched files. `setup.py` and `src/usb-reset` are not black.
- Typing is partial (16 of 106 functions annotated). CI only runs mypy without `--strict`, so annotate new code but don't retrofit.
- dom0 parses USB-qube data: `self.backend_domain.untrusted_qdb.read(...)` into `untrusted_*` names (64 identifiers), then `self._sanitize(untrusted, safe_chars=...)` (`core3ext.py:325`, which decodes `\xNN` escapes and keeps only allowed characters). Names are checked with `usb_device_re` (`:110`) and `usb_connected_to_re` (`:112`). Reuse these; don't write another sanitizer. Device ids keep only qrexec-safe characters (`b2d6bfa176`).
- Errors: `qubes.exc.QubesValueError` and the local `QubesUSBException` / `USBProxyNotInstalled` (subclasses of `qubes.exc.QubesException`, `:488`). VM stderr goes into messages only through `qubes.utils.sanitize_stderr_for_log` (`:719`). Bad input is logged with `vm.log.warning(...)` and skipped (`:633`).
- Cross-release compatibility is part of the style: optional imports sit in their own `try/except ImportError` (`AssignmentMode`, `:95-101`; `6331e91233`, "Keeps the extension working on R4.3 whichever package is updated first").
- Shell: `usb-export` is bash with `set -euo pipefail`; the rest is `sh` with `set -eu`. shellcheck reports 26 warnings on `main` (mostly `local` in sh, SC3043, and unused variables). CI doesn't run it; add no new warnings.

## 3. Tests and CI

- `.gitlab-ci.yml`: a `mypy` job (`fedora:40`): `mypy --install-types --non-interactive --ignore-missing-imports --junit-xml mypy.xml qubesusbproxy` (clean on `main`). It also includes the shared r4.3 build, install and repro jobs and **`r4.3/gitlab-host-vm-openqa.yml`**, so a PR pipeline publishes packages for openQA runs (21 of 64 PRs carry a qubesos-bot openQA summary).
- Tests in `qubesusbproxy/tests.py`: integration classes `TC_00_USBProxy` and `TC_20_USBProxy_core3` (USB gadget in throwaway qubes, entry point `qubes.tests.extra.for_template`), and dom0 unit tests `TC_30_USBProxy_core3` with fakes `TestVM`, `TestQubesDB`, `TestApp` (entry point `qubes.tests.extra`, `list_unit_tests`). No CI job runs the unit tests; openQA does.
- Local run in a disposable test dom0: `sudo -E python3 -m qubes.tests.run -v qubesusbproxy.tests/TC_30_USBProxy_core3`. Outside dom0 the module needs a qubes-core-admin checkout on `PYTHONPATH`.
- A dom0 fix adds a `TC_30` unit test (for example `test_100_device_id_plus`, `:1049`, for the `+` serial fix). Patch the singleton extension with `mock.patch`, use `AsyncMock` for coroutines (marmarek on [#39](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/39): "You can't do that, use patch instead"), and update integration tests that openQA shows failing ([#32](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/32), [#51](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/51)).

## 4. Packaging

- RPM: `rpm_spec/qubes-usb-proxy.spec.in` (VM; `Requires: usbutils`) and `rpm_spec/qubes-usb-proxy-dom0.spec.in` (`Requires: qubes-core-dom0 >= 4.3.50`). Raise that bound when the extension needs a new core-admin API (`82f3f11473` "rpm: update required qubes-core-dom0 version"). Debian `qubes-usb-proxy`, Arch `archlinux/PKGBUILD.in`.
- Branches: `release4.3` carries R4.3 (it equals `main` up to `version 4.3.8`), `release4.2` carries R4.2, and `main` moves ahead. PRs target `main`; maintainers merge to release branches (marmarek on [#44](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/44): "I've merged this to the release4.2 branch").
- `version` and `debian/changelog` are marmarek's (`version 4.3.N` commits). A PR doesn't touch them.

## 5. Commits

| Measure (norm, n=24 since 2024-12-14) | Value |
|---|---|
| Subject length median / p90 | 38.5 / 58.7 (2 over 60) |
| Prefixed | 54%: `q-dev:` 9, `rpm:` 2, `usbproxy:` 1, `core3ext:` 1 |
| Case after a prefix / without one | lowercase 13 of 13 / capitalised 11 of 11 |
| Has a body / lines (median) | 75% / 1 |

- `q-dev:` (the device API rework) is Piotr Bartman-Szwarc's prefix for extension changes: `q-dev: fix sys-usb kernel panic on usb detach`, `q-dev: allow only qrexec-safe characters in device_id`. Others write plain sentences: `Fix udev permissions`, `Cache device information from hwdata`.
- The body is short (median 1 line): why, then the issue line (`Fixes QubesOS/qubes-issues#11143`, a bare `QubesOS/qubes-issues#N`, or Ben's `For: <issue URL>`, `a0f4b05bd4`).
- Committers: Piotr Bartman-Szwarc 11, marmarek 6, Ben Grande 4, Vertex X7-53 2, Ali Mirjamali 1 (norm set).

## 6. PR descriptions

| Merged PRs (norm) | n | Visible words median / p75 |
|---|---|---|
| all | 49 | 11 / 29 |
| created since 2024-12-14 | 14 | 21.5 / 35 |

- 12% empty, no headings, 8% bullets, no folds, 4% code blocks, 59% with an issue reference, 45% single-commit.
- Examples: [#64](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/64) (Piotr): "USB devices with + in their serial could not be attached. Forbidden characters become _." [#62](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/62) (Piotr): short "What:" and "Why:" blocks for a kernel crash, naming the commits that caused it. [#51](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/51) (RealityAnomaly): links the core-admin PR it depends on.
- Closed unmerged (9): two were already covered by another PR or a new device API ([#42](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/42), [#23](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/23)); [#6](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/6) renamed the package against the documented name; [#3](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/3) gave install steps without an integrity check; the rest were maintainer branch logistics ([#43](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/43), [#45](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/45), [#38](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/38), [#44](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/44) merged to `release4.2`).

## 7. What reviewers ask for

- Both release lines and either update order keep working ([#61](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/61): "put this one into separate `try/except`, so it's safe also for R4.3"; [#60](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/60): core-admin change plus package dependency; [#32](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/32)).
- Hostile-device thinking before usability changes ([#55](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/55): reattaching to host drivers after a qube used the device, with a second opinion from HW42).
- Sanitize what a VM sends, replacing rather than dropping characters ([#41](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/41): "we use '_' for that in several places"). Use explicit hex checks, not loose `int()` ([#32](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/32)).
- Correct mocks and async handling in tests ([#39](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/39)); locking against parallel attach ([#51](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/51)).
- `set -e` changes reviewed line by line for which failures should be fatal ([#33](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/33)).
- Numbers for performance claims ([#58](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/58): "Is your version faster?").
- Rejection signals: a duplicate of a PR in flight ([#42](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/42): "already covered in [#39](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/39)"), or a change against documented names.

## 8. Avoid

- Trusting QubesDB values, or putting raw VM stderr in exceptions or logs.
- Hard dependencies on new core-admin symbols without a fallback or a version bound in the dom0 spec.
- Black-reformatting `setup.py` or the shell scripts with unrelated changes; new shellcheck warnings.
- Performance PRs without a measurement; usability changes that hand a device back to sys-usb drivers without a security argument.
- Version or changelog edits; targeting `release4.x` branches yourself.

## 9. Sources

- Code: `main` 4591e95c053a; branches `release4.3` (ae8b6034f7) and `release4.2`. Line numbers refer to `main`.
- Commits: data/commits-qubes-app-linux-usb-proxy.json, data/commit-stats-norm.json; shellcheck baseline in data/shellcheck-baseline.json; local mypy run in data/ci-local-runs.txt.
- PRs: the 14 Dec 2026 PR dataset (prs/qubes-app-linux-usb-proxy.jsonl, 64 PRs); data/prs-qubes-app-linux-usb-proxy.csv; data/openqa-bot-usage.json.
