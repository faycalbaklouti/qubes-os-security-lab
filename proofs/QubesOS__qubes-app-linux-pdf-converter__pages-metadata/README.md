# PDF converter fails on a PDF whose title contains "Pages:" (end-to-end proof)

A PDF whose title contains "Pages:" can't be converted. The disposable reads the title line of `pdfinfo` as the page count, and `int()` fails on it. The one-line fix makes the disposable read only the line that starts with "Pages:". It was built as an RPM and tested live on bare-metal Qubes OS 4.3.2, and with it the titled PDF converted to one page. Only the title field was tested.

The live runs are in [`logs/live-main.log`](logs/live-main.log) and [`logs/live-patched.log`](logs/live-patched.log).

Issue: [QubesOS/qubes-issues#11394](https://github.com/QubesOS/qubes-issues/issues/11394), open on 18 December 2026. The issue includes the fix, and no pull request was opened.

## Result

| Case | main 7ea66b6 | main + fix |
|---|---|---|
| P1 PDF titled `Summary (Pages: 1-4)` | `invalid literal for int()`, 0/1, exit 1 | 1/1, output has 1 page |
| R6 plain one-page PDF | 1/1, 1 page | 1/1, 1 page |
| R7 three-page PDF | 1/1, 3 pages | 1/1, 3 pages |
| R8 password-protected PDF, `--password secret` | 1/1 | 1/1, output encrypted (AES-256), 1 page |

The error of P1 on main, from [`logs/live-main.log`](logs/live-main.log):

```text
### P1: PDF titled "Summary (Pages: 1-4)"
[...]
 /home/user/titled.pdf...0/?error: invalid literal for int() with base 10: '           Summary (Pages'
[...]
Total Sanitized Files:  0/1
```

The shipped 2.2.1 package fails the same way on P1 ([`logs/live-shipped-2.2.1.log`](logs/live-shipped-2.2.1.log)).

The unit tests ran in a Fedora 44 container as uid 1000 ([`logs/unit-tests.log`](logs/unit-tests.log)). On main 95 passed, and with the fix 96 passed. The new test alone fails on main.

[`logs/exiftool-repro-step.log`](logs/exiftool-repro-step.log), from a container, shows how the reproducer of the issue creates the trigger. Setting the title with `exiftool -Title='Summary (Pages: 1-4)'` gives a title line that contains "Pages:". In the `pdfinfo` output that line comes before the real page count. The live run used a prepared PDF with the same title.

## How the test was run

- The fix runs in the disposable, so the RPM went into a throwaway template clone of `fedora-44-xfce`. That clone is the template of both the throwaway client qube and its throwaway disposable template, which has `template_for_dispvms=True` and is the `default_dispvm` of the client. `fedora-44-xfce`, `default-dvm` and the global prefs were not touched.
- The RPMs were built with the own spec of the repository in a Fedora 44 container ([`scripts/build.sh`](scripts/build.sh)):
  - `qubes-pdf-converter-2.2.2-1.k2a.main` from upstream main 7ea66b6.
  - `qubes-pdf-converter-2.2.2-1.k2c.pages` from main plus [`patch/0001-...patch`](patch/0001-server-read-the-page-count-only-from-the-Pages-line.patch), this fix only.
- `qpdf` was installed in the template clone as well, because `--password` needs it in the client, as the [qpdf record](../QubesOS__qubes-app-linux-pdf-converter__password-needs-qpdf/README.md) shows.
- Test PDFs, with their hashes in the logs:
  - one page,
  - the same with `/Title (Summary \(Pages: 1-4\))`,
  - three pages,
  - one page encrypted with AES-256, password `secret`.

## Environment

- Qubes OS 4.3.2 on bare metal, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), `qubes-core-dom0-4.3.53-1.fc41`.

## Not tested

- The subject, keywords and author fields. The texts claim only the title.
- Documents that go through LibreOffice, which is not installed in the template.
- Debian templates.

## Files

- [`logs/live-main.log`](logs/live-main.log): the live run on main.
- [`logs/live-patched.log`](logs/live-patched.log): the live run with the fix.
- [`logs/live-shipped-2.2.1.log`](logs/live-shipped-2.2.1.log): the live run of the shipped 2.2.1.
- [`logs/unit-tests.log`](logs/unit-tests.log): the unit tests.
- [`logs/exiftool-repro-step.log`](logs/exiftool-repro-step.log): the reproducer step of the issue.
- [`logs/rpms-built.txt`](logs/rpms-built.txt) and [`logs/tplinstall.log`](logs/tplinstall.log): the builds and the install.
- [`scripts/build.sh`](scripts/build.sh): the RPM build.
- [`scripts/tplinstall.sh`](scripts/tplinstall.sh): the install into the template clone.
- [`scripts/pdf.sh`](scripts/pdf.sh): the test script, run in dom0.
- [`scripts/unit.sh`](scripts/unit.sh): the unit tests.
- [`patch/`](patch/): the one-line fix with its test, for reference. The issue offers it, and no pull request is planned.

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

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
