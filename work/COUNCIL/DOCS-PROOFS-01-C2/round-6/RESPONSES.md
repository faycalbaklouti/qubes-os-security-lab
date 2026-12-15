# Responses to round 6, part C2 (image and PDF converters)

Two valid critiques: GPT 6.3 Astra and Gemini 4 Neon. Gemini 4 Carbon stopped at the 900 s limit, so it is not listed as a reviewer of these five pages. The revision is by Claude Opus 5.5.

## Blocking

1. Astra, output-symlink lead: the symlink alone made sufficient. Accepted, fixed: "The converter builds its output in `/tmp`, and in this test the move into the PDF's folder crossed filesystems, so it became a copy that followed the symlink." The next sentence now names what "both" are ("The PDF and the symlink can both come from the same extracted tar archive.").
2. Astra, password-needs-qpdf: "every `--password` conversion fails". Accepted, fixed: "on a template without qpdf the client fails when it tries to re-encrypt the converted PDF, after the disposable has done the work".
3. Neon, image converter title: the case ran the file-manager action (`qvm-actions.sh img`, line 5 of `live-e2e.log`), not `qvm-convert-img`. Accepted, fixed: "The file-manager image conversion moved the unconverted image into another folder", and the lead says the same.
4. Neon, archive-exdev row R3: the `/tmp` input missing. Accepted, fixed: "R3: `--archive` to a custom folder, file in `/tmp`".

## Non-blocking

Accepted and fixed:

- output-symlink: the tracker-only status is stated once, in the title, as on the three security-misc pages ("Upstream: nothing was sent." removed); the limit sentence says what the symlink decides and what gets written.
- Image converter: the second lead paragraph no longer repeats the first ("The symlink can come from an extracted archive. Both folders are in the same qube.").
- archive-exdev: the lead starts with the converter ("The converter writes the trusted PDF but then fails to archive the original when the PDF is stored outside the home filesystem.").
- pages-metadata: the lead starts with the cause ("The disposable reads the title ... as the page count, and `int()` fails").
- password-needs-qpdf: the long first sentence split, naming the `fedora-44-xfce` template.

Declined, with the reason:

- Image converter tense, the bare "pass" cells and the third mention of the uninstalled file: past tense describes the run; "pass" matches the row label (a check); the uninstalled file is named where each section needs it.
- archive-exdev and pages-metadata leads without the after-fix result, and the 8-word subjects: both leads already say the fix and where it was tested; the results are in the table right below.
- output-symlink "After the run" table grouping, "one-word fix" against "one-line fix", and code-font consistency across the three PDF pages: small and inherited; changing them would not change what a reader can check.
- Keep the shared decisions: no change.
