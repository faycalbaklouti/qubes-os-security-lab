# qubes-app-linux-img-converter

| | |
|---|---|
| Family | `apps` ([family guide](../families/apps.md)) |
| Languages | Python |
| Test | none here; the library's tests run in qubes-linux-utils (`python3 -m coverage run -m unittest discover -v imgconverter -p test.py`) |
| Lint | none in CI |
| Reuse | `qubesimgconverter.Image.get_through_dvm()` and `Image.get_from_vm()`; new checks on image data go into the library in qubes-linux-utils |
| Fixtures | none here; `imgconverter/qubesimgconverter/test.py` in qubes-linux-utils |

Read at `main` a2a93245a43c (2025-10-10). Data: 27 PRs (May 2016 to Dec 2026, one ours, one AI, one agent-style) and 81 commits in total, only 3 of them since 2024-12-14. Commit figures therefore cover the last 78 non-merge commits (since 2013). Shared family rules are in the family guide.

## 1. What it is

Front ends for image sanitization. `qvm-convert-img` (VM) sends an image to a disposable through `qubes.GetImageRGBA` and writes a trusted copy; `qvm-get-image` and `qvm-get-tinted-image` (dom0) fetch an image from a qube, for icons and wallpapers. The parsing and validation of the RGBA stream from the other qube is **not here**: it lives in the `qubesimgconverter` library from qubes-linux-utils (`imgconverter/`), and the `qubes.GetImageRGBA` service in qubes-core-agent-linux. A bug in decoding or size checks belongs there (marmarek on [#25](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/25): the integration test "might be better to move" to the other repository).

## 2. Code style

- Files: `qimg-convert-client`, `qvm-get-image`, `qvm-get-tinted-image` (Python 3, `#!/usr/bin/python3 -O`, argparse, single quotes, a `# vim: ft=python sw=4 ts=4 et` modeline), `qvm_convert_img_nautilus.py` (Nautilus extension), `qvm-convert-img*` (sh with `set -e`), `qvm-convert-img.1` (hand-written troff man page), `.desktop` actions.
- The scripts are short and old-fashioned (`from __future__ import print_function`, `'...'.format()`). Match that in a fix; don't modernize or black-format (all 4 Python files would change).
- Each script hands the work to the library: `qubesimgconverter.Image.get_through_dvm(args.src)`, then `img.save(args.dst)` (`qimg-convert-client:44-46`); `Image.get_from_vm(vm, args.src)` (`qvm-get-image:46`). New checks on image data go into the library's `Image` code with its unit tests, not into these wrappers.
- dom0 tools look qubes up through `qubesadmin.Qubes().domains[name]` and report a missing one with `parser.error(...)` (`qvm-get-image:37-44`).
- Shell: `"$1"` quoted, `exec /usr/lib/qubes/qrexec-client-vm '@dispvm' qubes.GetImageRGBA ...` (`qvm-convert-img:15`). shellcheck finds 1 warning and 1 info on `main`.

## 3. Tests and CI

- `.gitlab-ci.yml`: shared r4.2 and r4.3 templates only (package builds, install, repro). There are no tests in this repository.
- The library's unit tests run in qubes-linux-utils CI (`python3 -m coverage run -m unittest discover -v imgconverter -p test.py`). An integration test for the conversion path belongs with the service, not here ([#25](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/25)).
- Test a change here by hand on Qubes OS: `qvm-convert-img in.png out.png` in an app qube, the file-manager actions this repo ships (Nautilus, PCManFM-Qt), and `qvm-get-image <qube> <path> out.png` in dom0.

## 4. Packaging

- RPM: `rpm_spec/qimg-converter.spec.in` (VM `qubes-img-converter`, noarch; `Requires: qubes-utils, python3-qubesimgconverter`, Nautilus bits) and `rpm_spec/qimg-converter-dom0.spec.in` (dom0 `qubes-img-converter-dom0`: `qvm-get-image`, `qvm-get-tinted-image`). Debian builds `qubes-img-converter`; Arch has `archlinux/PKGBUILD.in`.
- The `Makefile` `install-vm` target lists every installed file. A new desktop action is added there, in `debian`, and in the spec (`7906ec2796` "Add pcmanfm-qt integration").
- `main` serves all supported releases (marmarek on [#9](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/9): "master branch of qubes-app-* repos applies to both"). `version` and `debian/changelog` are marmarek's.

## 5. Commits

- Last 78 commits: subject median 27, p90 51 characters; 31% prefixed; 30% with a body.
- Since 2024-12-14: `Add pcmanfm-qt integration` (Aaron Rainbolt), `ci: drop R4.1, add R4.3`, `version 1.2.19`.
- Earlier examples: `qvm_convert_img_nautilus.py: Execute external commands asynchronously`, `Replace ImageMagick with GraphicsMagick`, `fix: add existence check to image file` (contributor; the maintainer's own style has no conventional prefix).
- Family norm: the family guide (imperative, capitalised or `component: lowercase`, about 40 characters).

## 6. PR descriptions

| Merged PRs (norm) | n | Visible words median / p75 |
|---|---|---|
| all | 20 | 5 / 20.5 |
| other humans | 10 | 19 / 33 |

- 25% empty, no headings, 5% bullets, no folds, 30% with an issue reference, 70% single-commit.
- Examples: [#24](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/24) (ArrayBolt3), 19 words naming the file manager and the Whonix release that needs it. [#19](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/19) (noskb), one sentence on why the Nautilus calls go asynchronous.
- Closed unmerged: [#25](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/25) (agent-style test in the wrong repository), [#3](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/3) (a duplicate of [#4](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/4)), [#6](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/6) (CI churn). Open [#23](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/23) points at an issue about a different tool (marmarek: "That issue is about qvm-convert-img (a tool in a VM), but this PR changes only qvm-get-image").

## 7. What reviewers ask for

- The right repository and tool for the issue ([#25](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/25), [#23](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/23)).
- Consistent help text and option values, and no trailing spaces ([#23](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/23): "The size here and in the help text below do not match").
- Accurate issue keywords: one PR closes one actionable issue (andrewdavidwong on [#23](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/23) about `improves:` versus `Closes:`).
- One branch for all supported releases ([#9](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/9), [#4](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/4)).
- No stray build artefacts in the tree ([#1](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/1): "Should this file really be here?").

## 8. Avoid

- Adding image parsing, size limits or format detection in these wrappers; they belong in `qubesimgconverter`.
- Tests that guess installed paths of another package's service.
- Reformatting the scripts; version or changelog edits.

## 9. Sources

- Code: `main` a2a93245a43c; line numbers refer to it.
- Commits: data/commits-qubes-app-linux-img-converter.json (window and last 150).
- PRs: the 14 Dec 2026 PR dataset (prs/qubes-app-linux-img-converter.jsonl, 27 PRs); data/prs-qubes-app-linux-img-converter.csv.
