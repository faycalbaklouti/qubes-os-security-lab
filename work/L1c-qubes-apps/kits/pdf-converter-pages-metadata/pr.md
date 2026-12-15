Title: server: read the page count only from the "Pages:" line

A PDF whose title, subject, keywords or author contains `Pages:` can't be converted. `page_count()` parsed every `pdfinfo` line containing that text, so the title `Summary (Pages: 1-4)` made `int()` fail. It now only uses lines that start with `Pages:`. pdfinfo prints free-text metadata before the real page count, so the loop still ends on the real value.

Fixes QubesOS/qubes-issues#ISSUE

Testing: the new `test_page_count_ignores_pages_in_metadata` fails on main and passes with this change, and the whole unit suite passes (96 tests). I also converted a one-page PDF with that title using the real client and server in a Fedora 44 container (poppler-utils 26.01.0), with `qrexec-client-vm` replaced by a script that runs the server locally. Main gave `Total Sanitized Files:  0/1`; with this change the result is 1/1. Not tested on a live Qubes system.

Written with AI assistance.
