# PDF converter fails on a PDF whose title contains "Pages:" (end-to-end proof)

A PDF titled `Summary (Pages: 1-4)` can't be converted: the disposable parses the title line as the page count and `int()` fails. The one-word fix (`line.startswith("Pages:")`) was built as an RPM and tested live on bare-metal Qubes OS 4.3.2. Only the title field was tested.

## Environment

- Qubes OS 4.3.2 on bare metal, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), `qubes-core-dom0-4.3.53-1.fc41`.
- The fix runs in the disposable, so the RPM went into a throwaway template clone of `fedora-44-xfce` that is the template of both the throwaway client qube and its throwaway disposable template (`template_for_dispvms=True`, the client's `default_dispvm`). `fedora-44-xfce`, `default-dvm` and global prefs were not touched.
- RPMs built with the repo's own spec in a Fedora 44 container (`scripts/build.sh`):
  - `qubes-pdf-converter-2.2.2-1.k2a.main` from upstream main 7ea66b6
  - `qubes-pdf-converter-2.2.2-1.k2c.pages` from main + `patch/0001-...patch` (this fix only)
- `qpdf` was installed in the template clone as well, because `--password` needs it in the client (see the note below).
- Test PDFs (hashes in the logs): one page; the same with `/Title (Summary \(Pages: 1-4\))`; three pages; one page encrypted with AES-256, password `secret`.

## Result (`logs/live-main.log` vs `logs/live-patched.log`)

| Case | main 7ea66b6 | main + fix |
|---|---|---|
| P1 PDF titled `Summary (Pages: 1-4)` | `invalid literal for int()`, 0/1, exit 1 | 1/1, output has 1 page |
| R6 plain one-page PDF | 1/1, 1 page | 1/1, 1 page |
| R7 three-page PDF | 1/1, 3 pages | 1/1, 3 pages |
| R8 password-protected PDF, `--password secret` | 1/1 | 1/1, output encrypted (AES-256), 1 page |

The shipped 2.2.1 package fails the same way on P1: `logs/live-shipped-2.2.1.log`.

Unit tests (`logs/unit-tests.log`, Fedora 44 container, uid 1000): main 95 passed; with the fix 96 passed; the new test alone fails on main.

`logs/exiftool-repro-step.log` (container): `exiftool -Title='Summary (Pages: 1-4)'` on a plain PDF gives a `pdfinfo` title line with `Pages:` before the real `Pages:` line, so the reproducer in the issue creates the trigger. The live run used a prepared PDF with the same title.

## Not tested

- Subject, keywords and author fields (the texts claim only the title).
- Documents that go through LibreOffice (not installed in the template).
- Debian templates.

## Files

- `logs/live-main.log`, `logs/live-patched.log`, `logs/live-shipped-2.2.1.log`, `logs/unit-tests.log`, `logs/exiftool-repro-step.log`, `logs/rpms-built.txt`, `logs/tplinstall.log`.
- `scripts/`: `build.sh`, `tplinstall.sh`, `pdf.sh`, `unit.sh`.
- `patch/`: the one-line fix with its test (reference only; the issue offers it, no PR planned).
- `issue.md`: the issue text (`<PROOF_URL>` points here).

<!-- models: QubesOS/qubes-issues#11394 -->
## Models used for each step of QubesOS/qubes-issues#11394

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification | Claude Opus 5.5 |
| review | earlier pre-posting review unknown (RESUBMIT-ATTRIB); this lane's council: round 1 plan critique by Gemini 4 Neon (GPT 6.3 Astra failed), rounds 2 cut-only edits and reader by GPT 6.3 Astra |
| text | Claude Opus 5.5 (clean-context writer, prose_writer.py), cut-only edits by GPT 6.3 Astra (council), fact sheet, plan and restorations by Claude Opus 5.5 (this lane) |
| kind judgement | Claude Opus 5.5 and GPT 6.3 Astra (SEC-KIND-SWEEP-20261214, as that lane is configured; kept bug:low) |
<!-- /models: QubesOS/qubes-issues#11394 -->
