# Facts for QubesOS/qubes-issues#11397 (placement: V visible, F fold, P proof or PR only, X drop)

Title kept: `qvm-convert-pdf --password fails because qubes-pdf-converter doesn't depend on qpdf [bug:low]` (no kind change; the proof README says "Plain functional bug; no security impact").
Labels: C: other, P: minor, needs diagnosis, affects-4.3. No comments. Linked: QubesOS/qubes-app-linux-pdf-converter#68 "packaging: require qpdf for PDF password support", opened 14 Dec 08:30 UTC by guptapratykshh (not us), open, "Fixes QubesOS/qubes-issues#11397".

1. V Symptom: converting a password-protected PDF with `--password` fails on a default Fedora template, after the disposable has rendered every page; no trusted file, the original stays, exit 1.
2. V Cause in the user's terms: the client runs `qpdf` to put the password back on the result; `qpdf` isn't installed, and no package installs it.
3. V Steps: `qvm-convert-pdf --password secret locked.pdf` in a qube on the default Fedora template (run P1 of the proof, shipped 2.2.1, template as cloned from `fedora-44-xfce`).
4. V Expected: `locked.trusted.pdf` is created and protected with the same password (the option's purpose; with qpdf present that is what happens, P3).
5. V Actual: the six output lines with `[Errno 2] No such file or directory: 'qpdf'` and `Total Sanitized Files:  0/1`; a PDF without a password converts fine.
6. V Packaging: none of the RPM spec, `debian/control` and the PKGBUILD lists qpdf on main 7ea66b6; the Debian packages (2.2.1 for Debian 12 and 13, 2.2.2 in Debian 13 security-testing) don't depend on it either (proof README, "Not tested": package metadata only).
7. V Workaround: install `qpdf` in the template; with it the shipped 2.2.1 converts and the result opens only with the same password (P3).
8. V Fix pointer: QubesOS/qubes-app-linux-pdf-converter#68 (someone else's PR adding the dependency). No comment on its design (no unsolicited review).
9. V Proof link (7ce19f5).
10. F The shipped 2.2.1 run without qpdf (P1, with the regression check on a plain PDF), as an excerpt that starts at the P1 heading, so the header line with the KSM note and the clone setup is not shown.
11. P The run with qpdf installed (P3), the build with `Requires: qpdf` (P4): proof page.
12. X "The option came with the password support for #10610 and has been there since 2.1.26" (not on the linked page), the hard-vs-weak dependency question ("is your call"; PR #68 exists), "Not tested: ... file-manager action", the two other folds.

Model line: attribution.json says finding unknown, verification Claude Opus 5.5, review unknown, text unknown (original title and body by an unrecorded session). New body: Claude Opus 5.5; the kept title was first written by an unrecorded session.
