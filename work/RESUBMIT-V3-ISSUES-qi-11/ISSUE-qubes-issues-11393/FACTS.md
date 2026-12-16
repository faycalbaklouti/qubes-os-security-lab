# Facts: QubesOS/qubes-issues#11393 (in-place edit of our open issue)

Kind and priority: bug:low. Template: Minor bug report, the six headings exactly.
Title: unchanged: qvm-convert-pdf fails to archive PDFs stored outside the home filesystem [bug:low]
Qubes OS release line: Qubes OS 4.3.2 (qubes-pdf-converter 2.2.1)

- What the user sees: qvm-convert-pdf writes the trusted PDF but then reports the conversion as failed when the original isn't on the home filesystem, for example in /tmp (a tmpfs in the default templates) or on another mounted drive. The untrusted original stays next to the trusted copy instead of moving to ~/QubesUntrustedPDFs. The same happens with `--archive` to a directory on another filesystem.
- Steps (in an app qube based on fedora-44-xfce, where /tmp is a tmpfs and /home is on the private volume; run as written on Qubes OS 4.3.2 with the shipped 2.2.1):
  1. cp some.pdf /tmp/doc.pdf
  2. qvm-convert-pdf /tmp/doc.pdf
- Expected: /tmp/doc.trusted.pdf is created, doc.pdf is moved to ~/QubesUntrustedPDFs, and the tool prints `Total Sanitized Files:  1/1`.
- Actual (observed): `error: doc.pdf: [Errno 18] Invalid cross-device link: '/tmp/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'`, `Total Sanitized Files:  0/1`, exit code 1. /tmp/doc.trusted.pdf exists, /tmp/doc.pdf is still there, and ~/QubesUntrustedPDFs is empty. A PDF in the home directory converts normally.
- Cause: the original is moved with `Path.rename()`, which can't cross filesystems: https://github.com/QubesOS/qubes-app-linux-pdf-converter/blob/7ea66b6b668d1005ca8bac66e4110803795a97ef/qubespdfconverter/client.py#L802-L805 (main 7ea66b6 has the same code).
- Workaround: copy the PDF into the home directory first. (`--in-place` also converts, but it replaces the original.)
- Fix: our open PR QubesOS/qubes-app-linux-pdf-converter#67 moves it with `shutil.move()`. The PR carries the explanation and test results; the issue stays short and points to it.
- Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-pdf-converter__archive-exdev/README.md
- The one fold, verbatim lines from the shipped 2.2.1 run (keep exactly; the archive listing is empty, so nothing follows its heading):
  ## TEST 1 (stock package): qvm-convert-pdf /tmp/doc.pdf  [PDF on tmpfs, home on another filesystem]
  error: doc.pdf: [Errno 18] Invalid cross-device link: '/tmp/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'
  Total Sanitized Files:  0/1
  exit code: 1
  -- /tmp:
  /tmp/doc.pdf
  /tmp/doc.trusted.pdf
  -- ~/QubesUntrustedPDFs:
- Disclosure sentence (exact, last line): Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this report, with nothing checked by hand.
