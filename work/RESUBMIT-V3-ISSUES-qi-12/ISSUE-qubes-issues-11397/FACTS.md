# Facts: QubesOS/qubes-issues#11397 (in-place edit of our open issue)

Kind and priority: bug:low. Template: Minor bug report, the six headings exactly.
Title (unchanged): qvm-convert-pdf --password fails because qubes-pdf-converter doesn't depend on qpdf [bug:low]
Qubes OS release line: R4.3 (qubes-pdf-converter 2.2.1-1.fc44 in the default fedora-44-xfce template)

- What the user sees: converting a password-protected PDF with `qvm-convert-pdf --password` fails in a qube based on the default `fedora-44-xfce` template. The disposable converts the pages, then the client fails because `qpdf` isn't installed. No trusted file is written; the original PDF stays. A PDF without a password converts fine.
- Who hits it: anyone who uses `--password` on a template without `qpdf`; the default fedora-44-xfce template doesn't have it.
- Steps (run as written on 12 Dec on bare-metal Qubes OS 4.3.2, in a qube on a clone of the default fedora-44-xfce template, shipped 2.2.1, no qpdf):
  1. In a qube based on the default `fedora-44-xfce` template, have a PDF `locked.pdf` protected with the password `secret`.
  2. `qvm-convert-pdf --password secret locked.pdf`
- Expected: `locked.trusted.pdf` is created and protected with the same password.
- Actual (observed, exact lines):
  /home/user/locked.pdf...fail
  error: locked.pdf: [Errno 2] No such file or directory: 'qpdf'
  Total Sanitized Files:  0/1
  (exit status 1; no `locked.trusted.pdf` written)
- Cause (two short sentences): the client runs `qpdf --encrypt` to put the password back on the result: https://github.com/QubesOS/qubes-app-linux-pdf-converter/blob/7ea66b6b668d1005ca8bac66e4110803795a97ef/qubespdfconverter/client.py#L753-L766 . None of the RPM spec, `debian/control` and the Arch PKGBUILD lists `qpdf` (main 7ea66b6, version 2.2.2).
- Workaround (tested): install `qpdf` in the template of the qube that runs the command. With it, the same command converts the file and the result opens only with `secret`.
- Not tested: Debian templates (their packages don't list `qpdf` either; checked from package metadata only).
- Fix: the open PR QubesOS/qubes-app-linux-pdf-converter#68, by another contributor, adds `qpdf` to the RPM spec, `debian/control` and the PKGBUILD. It's not our PR.
- Proof page (runs before and after, with the logs): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7ce19f5e3fc6a3f2cf645dd2bbcb15f14f3af022/proofs/QubesOS__qubes-app-linux-pdf-converter__password-needs-qpdf/README.md
- Layout (council round 1): the six template headings only. Actual behavior: the observed result in one or two sentences, with at most one verbatim error line. Additional information: cause pointer, fix link, the one limitation, the proof link, then exactly one plain `<details><summary>...</summary>` fold with the command and the decisive output lines listed under Actual above; no bold summary, no other fold. Use `qube`, never `VM`. Write cross-repository links as owner/repo#N.
- No security-grounds paragraph (functional bug).
- Disclosure sentence (exact, last line): Written with AI assistance: AI models found the bug, ran the steps on a bare-metal Qubes OS 4.3.2 system and wrote this report, with nothing checked by hand.
