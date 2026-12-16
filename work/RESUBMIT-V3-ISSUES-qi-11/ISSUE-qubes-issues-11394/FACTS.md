# Facts: QubesOS/qubes-issues#11394 (in-place edit of our open issue)

Kind and priority: bug:low. Template: Minor bug report, the six headings exactly.
Title: unchanged: PDF converter fails on a PDF whose title contains "Pages:" [bug:low]
Qubes OS release line: Qubes OS 4.3.2 (qubes-pdf-converter 2.2.1)

- What the user sees: a PDF whose title contains "Pages:" can't be converted. The conversion aborts and no trusted PDF is written. (Use plain quotes in the first sentence, no backticks. No sentence about how rare it is.)
- Steps (in an app qube, on any PDF; keep the file name titled.pdf throughout):
  1. exiftool -Title='Summary (Pages: 1-4)' titled.pdf   (package perl-Image-ExifTool)
  2. qvm-convert-pdf titled.pdf
- Expected: titled.trusted.pdf is created.
- Actual (observed on Qubes OS 4.3.2 with the shipped 2.2.1): the conversion fails with `error: invalid literal for int() with base 10: '           Summary (Pages'`, prints `Total Sanitized Files:  0/1`, exits 1, and writes no trusted PDF.
- The live run used a prepared PDF with the same title; the exiftool step was checked separately and gives the same `Title:` line. Both are on the proof page.
- Cause: the server in the disposable takes every `pdfinfo` line that contains `Pages:` as the page count, so the title line is parsed as a number: https://github.com/QubesOS/qubes-app-linux-pdf-converter/blob/7ea66b6b668d1005ca8bac66e4110803795a97ef/qubespdfconverter/server.py#L146 (main 7ea66b6 has the same code).
- Fix (a one-line change; no PR is open, do not offer one): match only the line that starts with `Pages:`. With that change built as an RPM on Qubes OS 4.3.2, the same PDF converts to a one-page trusted PDF, and a plain PDF, a three-page PDF and a password-protected PDF with `--password` still convert. The patch and its unit test are on the proof page.
- Limitation: only the title field was tested.
- Workaround: none tested.
- Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-pdf-converter__pages-metadata/README.md
- The one fold, verbatim lines (keep exactly, two labelled parts):
  Shipped 2.2.1:
  ## TEST 3 (stock package): qvm-convert-pdf ~/titled.pdf  [Title: Summary (Pages: 1-4)]
   /home/user/titled.pdf...0/?error: invalid literal for int() with base 10: '           Summary (Pages'
  Total Sanitized Files:  0/1
  exit code: 1
  With the one-line change:
  Title:           Summary (Pages: 1-4)
  Pages:           1
  Total Sanitized Files:  1/1
  exit code: 0
  /home/user/titled.trusted.pdf
  Pages:           1
- Disclosure sentence (exact, last line): Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this report, with nothing checked by hand.
