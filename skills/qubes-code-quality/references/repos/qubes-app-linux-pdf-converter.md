# qubes-app-linux-pdf-converter

| | |
|---|---|
| Family | `apps` ([family guide](../families/apps.md)) |
| Languages | Python |
| Test | `python3 -m coverage run -m unittest discover -p test_\*.py -v -s qubespdfconverter -t .` |
| Lint | `python3 -m pylint --rcfile=.pylintrc qubespdfconverter` |
| Reuse | `_dim()` with `MAX_IMG_WIDTH`/`MAX_IMG_HEIGHT`, `recvline()` for lines from the disposable |
| Fixtures | unit tests `qubespdfconverter/tests/test_*.py`; integration `qubespdfconverter/tests/integ.py` (`TC_00_PDFConverter`) |

Read at `main` 7ea66b6b668d (2026-12-10). Data: 68 PRs (Dec 2016 to Dec 2026), 55 non-merge commits since 2024-12-14 (23 in the norm set). 22 merged PRs and 25 commits from one GSoC contributor have agent-style bodies (identical "Validation:" lists ending in `git diff --check`, a literal `\n\n` in [#52](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/52), "in this Windows shell"). They are left out of the norms below, but their review threads are used, because the reviewers' words are what count.

## 1. What it is

`qvm-convert-pdf` and `qvm-convert-file` turn untrusted documents into trusted PDFs. The client in the user's qube sends the file to a disposable (`qubes.PdfConvert`). The server there renders each page to raw RGB (via LibreOffice for office formats, FFmpeg for video) and sends only pixels back, and the client rebuilds the PDF, optionally adds OCR, and archives the original. The disposable is assumed compromised, so the client's parsing of dimensions, page counts and pixel data is the security boundary.

## 2. Code style

- Layout: `qubespdfconverter/client.py` (click CLI, asyncio, tqdm), `server.py` (renderers per MIME type), `file_client.py`, `protocol.py`, `ocr*.py`, `constants.py`; tests in `qubespdfconverter/tests/` (`test_*.py` unit, `integ.py` integration). Desktop glue: `qvm-convert-pdf.gnome` (sh, `set -u`, `--pdf` or `--file` backend switch), `qvm_convert_pdf_nautilus.py`, `*.desktop`. Docs: `doc/` (Sphinx, built on Read the Docs with `fail_on_warning`).
- Formatting: 4 spaces, double quotes (836 to 224). The newer modules (`protocol.py`, `ocr*.py`, `constants.py`) are black `-l80` clean; `client.py` (203 changed lines) and `server.py` (21) are not. Format only new code. marmarek on [#46](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/46): "Please keep formatting changes (of existing code) in a separate commit, not combined with new feature."
- pylint: `.pylintrc` ignores `qubespdfconverter/tests` and disables `missing-docstring`, `invalid-name`, `protected-access` and others. No max-line-length is set (pylint's default is 100). Docstrings use reST `:param ...:` where present (125 of 245 functions).
- Untrusted data from the disposable: `untrusted_w, untrusted_h` are range-checked against `MAX_IMG_WIDTH` and `MAX_IMG_HEIGHT` (10000, `client.py:55-56`) before use (`_dim()`, `:384-396`). Lines are read with `recvline()`, which decodes ASCII (`:240-246`). Exceptions carry a message and chain the cause (`raise QrexecError("Failed to receive image dimensions") from e`). User paths keep the `untrusted_` prefix until all checks pass (ben-grande on [#39](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/39), citing the coding-style page). Error text from the server shown in the GUI must be sanitized or replaced by an exit code (marmarek on [#51](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/51)).
- Exit codes shared between client and server live in `constants.py` (`LIBREOFFICE_MISSING_EXIT_CODE = 64`, `FFMPEG_MISSING_EXIT_CODE = 65`). Add new ones there, not as literals.
- Prefer the simple stdlib construct: `asyncio.run()` ([#35](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/35): "This one is a perfect case for `asyncio.run()`"), `functools.partial` ([#47](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/47)). No one-call wrappers ([#44](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/44): "Does this really needs to be a separate wrapper for just one function call?").

## 3. Tests and CI

- `checks:pylint`: `sudo dnf install -y python3-pip python3-pylint`, `pip3 install -r ci/requirements.txt`, `python3 -m pylint --rcfile=.pylintrc qubespdfconverter`.
- `checks:tests` (docker, `USER: gitlab-runner`): `python3 setup.py build`, `python3 -m coverage run -m unittest discover -p test_\*.py -v -s qubespdfconverter -t .`, then `ci/codecov-wrapper`. Locally on `main`: 95 tests. Run as a normal user: as root, `test_005_unreadable_directory_raises_badpath` fails because root ignores `chmod 000`. pylint locally reports one `no-member` on `magic.detect_from_filename` when the other `magic` module is installed (the code supports both since `fb98ae9eb3`).
- Shared r4.3 package builds; Read the Docs builds `doc/` and fails on warnings.
- Integration tests: `qubespdfconverter/tests/integ.py`, `TC_00_PDFConverter` (13 tests: pages, spaces in names, cancel, docx, odt, xlsx, ods, pptx, odp, doc, video), entry point `qubes.tests.extra.for_template`, run by openQA (12 of 68 PRs carry a bot summary). In a disposable test dom0: `sudo -E python3 -m qubes.tests.run -v qubespdfconverter.tests.integ/TC_00_PDFConverter_<template>`.
- Every new format or behaviour gets a unit test and an integration test (marmarek on [#46](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/46): "please add integration test for docx conversion"; [#57](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/57): "add an integration test similar to other file types"). Cancellation and cleanup need tests that would catch a lingering disposable ([#37](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/37)).

## 4. Packaging

- RPM: `rpm_spec/qpdf-converter.spec.in` (VM: hard `Requires` for poppler-utils, GraphicsMagick, pillow, click, tqdm, one of the two magic modules; `Recommends` zenity and nautilus integration; `Suggests` libreoffice, ffmpeg, PyMuPDF, tesseract) and `rpm_spec/qpdf-converter-dom0.spec.in` (policy `qubes.PdfConvert * @anyvm @dispvm allow`). Debian `debian/control` (one package; `Recommends`/`Suggests` to match) with `debian/qubes-pdf-converter.install`. Arch `archlinux/PKGBUILD.in`.
- Optional helpers are `Recommends` or `Suggests` on all three distributions, never hard dependencies (marmarek on [#53](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/53) suggested a `Suggests:` dependency "both debian and rpm"; ben-grande on [#37](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/37): "recommends" instead of "depends"; marmarek on [#34](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/34) for Arch `optdepends`). Check both specs: ben-grande on [#37](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/37), "There are two specs in that directory".
- New installed files go into `Makefile` `install-vm`, `debian/qubes-pdf-converter.install` and the spec `%files` (`b9a46f450c`, the PCManFM-Qt action, touched exactly those three plus the new file). Arch takes files from `make install`, so check `archlinux/PKGBUILD.in` only for dependencies.
- `version` and `debian/changelog` are marmarek's (`version 2.2.2`).

## 5. Commits

| Measure (norm, n=23 since 2024-12-14) | Value |
|---|---|
| Subject length median / p90 | 34 / 46.6 |
| Prefixed | 43%: `ci:` 5, `tests:` 2, `rpm:` 1, `server:` 1, `chore:` 1 |
| Case after a prefix / without one | lowercase 10 of 10 / capitalised 13 of 13 |
| Has a body / lines (median) | 65% / 2 |

- Examples: `Support both python3-magic and python3-file-magic modules`, `server: do not parse arguments on import`, `tests: set timeout to cancelled qvm-convert-pdf`, `Improve cancel conversion failure message`.
- The excluded agent-style series used a `pdf-converter:` prefix on every subject. The maintainers' commits don't, because the repository name already says it.
- Bodies give the reason and the trade-off in prose (`686f737cc3`; [#63](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/63) explains why a 40 s cancel point beats a longer cleanup timeout). Issue line: bare `QubesOS/qubes-issues#N` or `Resolves: QubesOS/qubes-issues#N` (Ali Mirjamali).
- Committers (norm): marmarek 14, parulin 4, Ben Grande 2, Aaron Rainbolt 1, Ali Mirjamali 1, 3np 1.

## 6. PR descriptions

| Merged PRs (norm) | n | Visible words median / p75 |
|---|---|---|
| all | 39 | 6 / 33.5 |
| other humans | 13 | 25 / 57 |
| created since 2024-12-14 | 11 | 46 / 49 |

- 18% empty, no headings, 5% bullets, no folds or code blocks, 49% with an issue reference, 77% single-commit.
- Examples: [#66](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/66) (marmarek): why both modules are needed, in five lines. [#36](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/36) (ArrayBolt3): what and for whom, plus a related PR link. [#35](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/35) (alimirjamali): "Python 3.14 (in Fedora 43) throws RunetimeError if event loop is not initialized", then `Resolves:`.
- Counterexample: the agent-style PRs (median about 90 words, "Validation:" lists of `py_compile` and `git diff --check`) were merged on the strength of their code and review rounds, not their text.
- Closed unmerged (3 norm): a wrong assumption about the minimum Python ([#13](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/13)), CI churn ([#4](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/4)), and a typo PR ([#2](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/2)). The agent-style [#57](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/57) was closed after marmarek rejected its data format and redone as [#60](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/60).

## 7. What reviewers ask for

- Simple, uncompressed wire formats, so the client parses as little as possible ([#57](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/57): "The format sent to the client should be as simple as possible"). Bounded memory: no whole streams in RAM ([#57](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/57)).
- Protocol changes that keep old peers working ([#38](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/38): "I don't like breaking the protocol even for no-password case"; [#7](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/7)).
- `untrusted_` naming kept until validation ([#39](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/39)); length limits and explicit ASCII decoding ([#7](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/7)); sanitized text in GUI dialogs ([#51](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/51)).
- Tests, unit and integration ([#46](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/46), [#57](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/57), [#39](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/39)); manual GUI and CLI testing on Qubes OS ([#37](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/37): "I don't mean running the tests, but interacting with the tool via GUI and CLI").
- Reuse over duplication ([#50](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/50): "can you simply extend the existing plugin"); clear names ([#57](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/57), [#50](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/50) `--pdf`/`--file`, [#46](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/46)).
- Qubes terms and docs: install packages "in relevant template, not disposable template" ([#51](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/51)); man-page notes for new options ([#53](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/53)). UX goes through marmarta ([#54](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/54)).
- History: formatting separate from features ([#46](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/46)); squashed, no merge commits ([#39](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/39): "Please squash everything. Don't include a merge commit.").

## 8. Avoid

- Acting on any value from the disposable before range checks; new parsing on the client side (pdfinfo-style parsers were turned down for the client, [#38](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/38)).
- Breaking old-client/new-server pairs; required (not optional) protocol fields.
- Hard dependencies for optional features; touching only one of the two RPM specs.
- Reformatting `client.py` or `server.py` in a fix; agent-style "Validation:" lists in the PR body.
- Version or changelog edits.

## 9. Sources

- Code: `main` 7ea66b6b668d; line numbers refer to it. Local CI runs: data/ci-local-runs.txt; black measurements: data/code-metrics.json.
- Commits: data/commits-qubes-app-linux-pdf-converter.json, data/commit-stats-norm.json.
- PRs: the 14 Dec 2026 PR dataset (prs/qubes-app-linux-pdf-converter.jsonl, 68 PRs); data/prs-qubes-app-linux-pdf-converter.csv; data/classification.md.
