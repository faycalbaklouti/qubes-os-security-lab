# qubes-app-linux-pdf-converter: "Pages:" in PDF metadata aborts the conversion

Recommendation: SUBMIT (issue + PR). `[low priority]` tag: yes (benign trigger is uncommon; no security
impact). If the judge wants only one pdf-converter PR, prefer the archive-exdev kit (more common
trigger) and keep this one as ISSUE_ONLY or record it as not sent.

## Facts
- Upstream main 7ea66b6b668d1005ca8bac66e4110803795a97ef. `qubespdfconverter/server.py`
  `PdfRenderer.page_count()`: `if "Pages:" in line: pages = int(line.split(":")[1])`. Since 4d1ac9e
  (2020-04-18). Also used for LibreOffice-converted documents (`DocumentRenderer.page_count`).
- Benign trigger: any free-text metadata field (Title, Subject, Keywords, Author, Creator, Producer)
  containing `Pages:`. Effect: the whole conversion fails with a generic qrexec error.
- Not a security issue: runs in the disposable on the untrusted PDF; a malicious PDF can always make its
  own conversion fail. Origin: commit 5/5 of the tracker's frontiers series (that commit also decodes with
  errors="replace" and requires an integer value; the minimal fix here is only `startswith`).
- Duplicates: none (qubes-issues searches for "invalid literal for int", pdf + title, converter failures;
  #7759/#6681 are a different cause).

## Evidence (tier: container harness with real client + real server; not live)
- `tests/pdf-pages-e2e.sh`, `logs/pre-fix.log`: benign PDF titled "Summary (Pages: 1-4)" -> 0/1, exit 1;
  unit test raises `ValueError: invalid literal for int() with base 10: '           Summary (Pages'`.
- `logs/post-fix.log`: 1/1, exit 0; suite 96/96 OK as uid 1000.
- exiftool reproducer step verified in the same container (perl-Image-ExifTool 13.55, pdfinfo shows
  the title and `Pages: 1`).

## Patch
`patch/0001-server-read-the-page-count-only-from-the-Pages-line.patch` on 7ea66b6: 1-line fix + 1 test
(added to tests/test_password.py, which already holds the server page_count tests).
