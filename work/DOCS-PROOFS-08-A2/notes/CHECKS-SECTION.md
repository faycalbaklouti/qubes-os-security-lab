| Check | Result |
|---|---|
| Preservation (`checks/guard.py`): every fenced block of each base page byte-identical in the new page, every added fenced block found verbatim in a log of its folder, every code span, number and link of the base page still present | 0 problems on all 26 pages; the exceptions used are listed with their reasons in `checks/exceptions/` |
| "Models used for each step" sections | byte-identical to the base on the 4 pages that have them (11391, btrfs, linux-utils 156, fw-apply-ok) |
| `render_md.py --check` | 0 errors on all 26 pages; 1 warning, the 632-character row of the protected models table of linux-utils 156 |
| Tables at 390 px and 1280 px (`checks/measure_tables.py`, `checks/cells.py`) | no table or page overflow, no broken image, on all 26 pages |
| `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`, on each page without its protected models section | 0 FAIL except 5 hits of a lab qube name inside verbatim blocks of the base (exempt); the W11 warnings answered below |
| Incoming anchors | the only anchor into these pages, `#a-fix-and-what-was-tested-of-it` of the btrfs page (4 links in `work/`), still resolves |
| Patch | applies to the base tree (`git apply --cached --check`); the 26 files are unchanged on the lab host's current tracker head `bc5aeab6` |
| Visual review | desktop and phone renders of every changed page looked at in light mode, and the embedded screenshots viewed before embedding |
