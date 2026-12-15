# qubes-video-companion

| | |
|---|---|
| Family | `agent-dom0` ([family guide](../families/agent-dom0.md)) |
| Languages | Python |
| Test | integration tests `tests/qvctests/integ.py` (`qubes.tests.extra` entry point, run by openQA) |
| Lint | `shellcheck -x -e SC1117 $(grep -l '^#!/bin/\(ba\)\?sh' $(git ls-files))`; `PYTHONPATH=ci/test-packages pylint-3 sender receiver scripts` |
| Reuse | full-match regexes on `untrusted_qdb` values in `core3ext`; new-format policy files that name dom0 explicitly |
| Fixtures | `ci/test-packages/` stubs (`qubesdb.py`) for pylint; `tests/qvctests/integ.py` |

## 1. What it is

Qubes Video Companion (QVC) streams a webcam or a screen from one qube to another over qrexec: the sender (`sender/`, Python with GStreamer, run by the `qvc.Webcam` and `qvc.ScreenShare` services) reads the device or display, and the receiver (`receiver/`) feeds the stream into a v4l2loopback device. Since 2025 a dom0 qubesd extension (`core3ext/qvc`) exposes webcams through the `qvm-device` API. The stream crosses qube boundaries, so who may choose what is shared is decided by qrexec policy (`qubes-rpc/policies/90-default-video-companion.policy`), not by the receiving qube.

## 2. Code style

Read at `b9a06e9` (main, 24 Aug 2026).

- **Python**: 4-space indent, mostly double quotes, lines at most 80 columns under `.pylintrc` (`max-line-length=80`), which disables `consider-using-f-string`, `missing-docstring` and `fixme` among others. Type hints appear in newer code (`sender/service.py`, `core3ext/qvc`). No formatter runs in CI; `core3ext/qvc/__init__.py` is not linted and has lines up to 113 columns, so keep new lines within 80 anyway.
- **Input from other qubes is checked with full-match regexes before use**: qube names with `qube_re = re.compile(r"\A[A-Za-z][A-Za-z0-9_-]{0,30}\Z")` for both the target and the calling qube (`sender/service.py:114-121`); in the dom0 extension every QubesDB value from the backend qube is read through `untrusted_qdb`, kept in `untrusted_*` names and matched against `name_re`, `device_re`, `connected_to_re` or `format_re` (`core3ext/qvc/__init__.py:19-22`, `:135-173`), with errors logged through `qubes.utils.sanitize_stderr_for_log` (`:17`). A new field reuses this pattern.
- **Shell**: the qrexec services are `#!/bin/sh --` with `set -eu` (`qubes-rpc/services/qvc.Webcam:1-5`); environment defaults are set only when missing, `true "${XDG_RUNTIME_DIR:="/run/user/$(id -u)"}"` (`:6-8`), as marmarek asked: "Don't override those unconditionally." ([#23](https://github.com/QubesOS/qubes-video-companion/pull/23)). Python is started as `exec /usr/bin/python3 --` so a user's own Python can't break the service ([#37](https://github.com/QubesOS/qubes-video-companion/pull/37)).
- **Policy files** use the new format and state dom0 explicitly: "`*` matches _anything_, including `@adminvm`." ([#21](https://github.com/QubesOS/qubes-video-companion/pull/21))

## 3. Tests and CI

CI (`.gitlab-ci.yml`) runs two checks plus R4.2 and R4.3 builds for dom0 and VMs:

    shellcheck -x -e SC1117 $(grep -l '^#!/bin/\(ba\)\?sh' $(sudo git ls-files))
    sudo dnf install -y python3-gobject gtk3 python3-pylint
    export PYTHONPATH=ci/test-packages
    pylint-3 $(find sender receiver scripts -type f -name '*.py')

On `b9a06e9`, shellcheck 0.11.0 is clean, and pylint 4.2.0 reports only `import-error` for `gi` when PyGObject is not installed (CI installs it). `ci/test-packages/` holds stubs (`qubesdb.py`) for modules that exist only inside qubes; extend them rather than disabling checks.

There are no unit tests. Integration tests live in `tests/qvctests/integ.py`, registered for the dom0 test runner through the `qubes.tests.extra.for_template` entry point (`tests/setup.py`), and run per template in openQA ([#32](https://github.com/QubesOS/qubes-video-companion/pull/32)). Reviewers also run changes on real cameras and screens: "It doesn't work for me." ([#8](https://github.com/QubesOS/qubes-video-companion/pull/8)); a community tester checked one fix on Fedora 38, Debian 11 and Debian 12 and found it still broken ([#11](https://github.com/QubesOS/qubes-video-companion/pull/11)). marmarta reviewed the monitor-selection dialog by running it and posting a screenshot of what she saw ([#26](https://github.com/QubesOS/qubes-video-companion/pull/26)).

## 4. Packaging

- Two RPM specs: `rpm_spec/qubes-video-companion.spec.in` for VMs (subpackages `-sender`, `-receiver`, `-license`; the main package requires sender and receiver) and `rpm_spec/qubes-video-companion-dom0.spec.in` for dom0 (the qubesd extension, policy and sender), plus `debian/` and, since 2026, `archlinux/PKGBUILD.in`.
- Each dependency goes on the subpackage that uses it ("It's the receiver that uses setfacl, not the sender.", [#9](https://github.com/QubesOS/qubes-video-companion/pull/9)), using virtual names where the distribution has them (`desktop-notification-daemon`, [#22](https://github.com/QubesOS/qubes-video-companion/pull/22)). The dom0 package restarts qubesd in `%posttrans` so the extension is loaded (`spec.in:77-80`, [#35](https://github.com/QubesOS/qubes-video-companion/pull/35)).
- `version` (4.3.5) and `rel` (1) are bumped by marmarek (`version 4.3.5-1`), together with `debian/changelog`, whose entries are the commit subjects; both specs end with `%changelog`/`@CHANGELOG@`.

## 5. Commits

`git log --since=2024-12-14 --no-merges`: 37 commits, 34 after leaving out 3 that came from AI-disclosed PRs. marmarek wrote 26, Ali Mirjamali 2, six people 1 each.

| Measure | Value |
|---|---|
| Subject length, median / p90 | 33 / 49 |
| Prefix | 29 % (`tests:` 4, `docs:` 2, `ci:` 2, `screenshare:`, `rpm:`), always lowercase after the prefix (`rpm: restart qubesd after installing`) |
| Unprefixed | capitalised imperative (`Dynamically allocate video device`) and lowercase equally (12 each) |
| Body | 56 %; 2 lines median, wrapped near 72 |
| Issue reference | 8 of 34, mostly bare `QubesOS/qubes-issues#N` |
| Signed (OpenPGP) | 32 of 34 |
| Size | 2 files and 10 lines median |

A body says why in one or two sentences: `e65cb72` "'which' is an optional tool, so may be missing." Reviewers ask for the issue reference in the commit itself ([#11](https://github.com/QubesOS/qubes-video-companion/pull/11)). A merged commit titled `Update sender/service.py` (GitHub's web-editor default) is a counterexample.

## 6. PR descriptions

All 43 PRs (Jun 2022 to Dec 2026): 30 merged human PRs after leaving out bots, our 2 PRs and 5 AI-generated or AI-disclosed PRs; 5 closed; 1 open.

| Merged human PRs | n | Visible words median | p75 | p90 |
|---|---|---|---|---|
| All | 30 | 21 | 45 | 111 |
| Created since 14 Dec 2024 | 12 | 38 | 74 | 113 |
| Core team | 19 | 19 | 39 | 89 |
| Other contributors | 11 | 38 | 82 | 115 |

None has a heading or fold; one shows an error in a code block ([#12](https://github.com/QubesOS/qubes-video-companion/pull/12)); 17 of 30 reference an issue, 15 with a closing keyword. Our two open PRs have a median of 525 visible words with headings, code blocks and folds. Examples:
- [#39](https://github.com/QubesOS/qubes-video-companion/pull/39) (contributor): "This is an unsupported configuration, but it wasn't rejected before." then the `Fixes` link.
- [#45](https://github.com/QubesOS/qubes-video-companion/pull/45) (marmarek): the cause and why the new check is better, in two sentences.
- [#12](https://github.com/QubesOS/qubes-video-companion/pull/12) (contributor): where it failed ("On Fedora 38 the setfacl command was unable to run"), the error, the fix.

Closed without merge: an approach the maintainer called obscure ([#40](https://github.com/QubesOS/qubes-video-companion/pull/40)), a change that broke the I420 format the receiver expects ([#5](https://github.com/QubesOS/qubes-video-companion/pull/5)), a fix that failed testing ([#11](https://github.com/QubesOS/qubes-video-companion/pull/11)), a hand-made CI job where the shared Qubes CI already does it ([#2](https://github.com/QubesOS/qubes-video-companion/pull/2)), a duplicate ([#18](https://github.com/QubesOS/qubes-video-companion/pull/18)).

## 7. What reviewers ask for

Reviewers: marmarek (46 reviews and comments), DemiMarie (21), ben-grande (20), marmarta (6, GUI), Minimalist73 (6, testing).

- **The sending side and policy decide what is shared**: "receiver should not have control which screen it gets" ([#7](https://github.com/QubesOS/qubes-video-companion/pull/7), [#24](https://github.com/QubesOS/qubes-video-companion/pull/24), [#21](https://github.com/QubesOS/qubes-video-companion/pull/21)).
- **Strict, simple validation**: full-match regexes for names from other qubes ([#42](https://github.com/QubesOS/qubes-video-companion/pull/42)), but no extra checks on trusted local arguments ("I think this check is overzealous", [#8](https://github.com/QubesOS/qubes-video-companion/pull/8)).
- **Small steps**: "Lets merge zenity version first, and extend in a separate PR" ([#24](https://github.com/QubesOS/qubes-video-companion/pull/24), [#8](https://github.com/QubesOS/qubes-video-companion/pull/8)).
- **Don't break the other end or other setups**: stream formats the receiver expects, sessions where the environment is already set, NixOS ([#5](https://github.com/QubesOS/qubes-video-companion/pull/5), [#23](https://github.com/QubesOS/qubes-video-companion/pull/23), [#37](https://github.com/QubesOS/qubes-video-companion/pull/37)).
- **Packaging in the right subpackage** ([#9](https://github.com/QubesOS/qubes-video-companion/pull/9), [#22](https://github.com/QubesOS/qubes-video-companion/pull/22)).
- **Clean CI**: "Shellcheck complains" ([#8](https://github.com/QubesOS/qubes-video-companion/pull/8)); use the shared Qubes CI configuration ([#2](https://github.com/QubesOS/qubes-video-companion/pull/2)).

Rejection signals: a maintainer rejecting the approach outright ([#40](https://github.com/QubesOS/qubes-video-companion/pull/40)), a tester reporting the fix still fails.

## 8. Avoid

- Letting the receiving qube pick devices, screens or formats that policy or the sender should decide.
- Reading QubesDB or qrexec input without the `untrusted_` name and a full-match regex.
- Overriding `DISPLAY`, `XDG_RUNTIME_DIR` or the D-Bus address unconditionally; calling `python3` from `PATH` in services.
- Dependencies on the wrong subpackage, or concrete package names where a virtual one exists.
- Web-editor commit subjects; bumping `version` or `rel`.

## 9. Sources

- Code and history: https://github.com/QubesOS/qubes-video-companion at `b9a06e94a758964304aa1cdee7e821c888cecc3b`.
- shellcheck 0.11.0 and pylint 4.2.0 with the CI commands above, run on `b9a06e9`.
