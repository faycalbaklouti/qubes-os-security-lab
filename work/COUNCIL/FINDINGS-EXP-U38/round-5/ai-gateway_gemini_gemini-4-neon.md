BLOCKING: none

NON-BLOCKING:
- In `advisory-68-MEDIUM-qubes-manager-rich-text-image-decoding-in-dom0.md` line 94, the first column header `Decoder and CVE` was left unchanged after the section heading directly above it was broadened to cover both the image decoders and their supporting libraries, even though the lower rows list `Qt base`, `FreeType`, and `brotli` (D0 W9: keep one accurate label per referent) | Broaden that first column header so it names both the image decoders and their supporting libraries, matching the revised section heading.
- In `docs-audits-exp-u38-2026-12-14.md` line 95, the phrase `one in its TIFF code` does not explicitly state why disabling XFA forms and JavaScript also excludes PDFium's bundled TIFF code (`CVE-2026-6306` in `tables/cve-table.tsv`, gated by `pdf-xfa-tiff` depending on `pdf-xfa` in `upstream-sources/qtwebengine-6.8.3-src-pdf-configure.cmake`), leaving the reader to open the excerpt to see the link (D0 T7) | Clarify in words within that clause that the excluded TIFF code is the TIFF support built only for XFA images.
- In `proof-QubesOS__dom0__pango-markup-crash-README.md` line 67, the phrase `in its sections for the Pango regression test and the GTK label` is unambiguous when checked against lines 123 and 152 of the published transcript, but `run_tests.sh` also emits sections for the CVE-2026-147322 Pango test, the harmless GTK label, and Valgrind runs (D0 W9, T7) | Specify in words that those two sections are the non-Valgrind CVE-2026-147323 Pango and GTK label checks so a reader checking a fresh run does not have to rely on line numbers.

CHOICE: n/a

VERDICT: ready
