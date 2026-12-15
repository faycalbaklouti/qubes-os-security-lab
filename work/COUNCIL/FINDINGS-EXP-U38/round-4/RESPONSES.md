# Round 4 (prose) responses, FINDINGS-EXP-U38

Author of the revision: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, through the `ai-gateway-anthropic` route; same model).

Result: clean (GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon valid, 0 blocking points). This is the fifth run of round 4; the four earlier runs are kept as round-4-incomplete-1 to -4 with their answers.

Some non-blocking points correct small inaccuracies, so they were applied after this clean result. Round 5 checks exactly that text, because the published pages must be the reviewed ones. The other points are answered below without a change.

Outcome codes: A = accepted and fixed in the page, R = not applied, with the reason.

## openai_gpt-6.3-astra

| # | Point | Outcome |
|---|---|---|
| 1 | Advisory: "These tests did not attempt code execution" in Impact repeats the lead | R. The Impact section is read on its own, and the sentence limits the memory-error result right before it. |
| 2 | Keep the folder and fix-state qualifications | A. Kept. |
| 3 | Decoder table heading groups libraries with decoders | A. "Published fixes that the image decoders and their libraries lack". No page links the old heading's anchor (checked with grep). |
| 4 | "Verification confirmed U38-01 and widened it" | R. The paragraph reports what verification changed, which is what that part of the audit notes is about; the finding itself leads the page and the table. |
| 5 | "without the form and JavaScript engines of PDFium" is broader than the cited options | A. "Fedora builds Qt PDF without the XFA forms and JavaScript support of PDFium, so the 11 records in that code and one in its TIFF code are out." The excerpts name `pdf-xfa` and `pdf-v8`; the 11 rows say "in XFA, FormCalc or JavaScript code". |
| 6 | "The four tested rows" reads as all tested CVEs | A. "The four rows shown reachable by a test" in the audit notes and the data README. |
| 7 | "fixed in two cases" is presented as exhaustive | A. Counted the 1185 fixed rows: 1109 rest on an upstream release comparison (39 of them GraphicsMagick rows that Debian fixed in a snapshot), 36 on the RPM changelog and 1 on a Fedora update notice. Text: "... when its ID is in the changelog of the installed RPM. It also counts as fixed when upstream fixed it in a release that is not newer than the installed one. One row, CVE-2025-0977 of `rust-rpm-sequoia`, rests on a Fedora update notice instead." |
| 8 | Pango table: the linked per-test logs don't hold the exit codes | A. "Its transcript records the exit codes, which the per-test logs don't.", with a link to `run-tests.log`. |
| 9 | "must end with exit 134" puts the status in the wrong place | A. The transcript prints `exit=134` before the diagnostic (lines 123 and 152). Text: "The transcript must show `exit=134` in its sections for the Pango regression test and the GTK label (lines 123 and 152 of the published run)." |
| 10 | Move the test-build sentence above the first table | R. The table header already names the test build, and the caveat stays under the captures together with the earlier run. |
| 11 | Restructure the Valgrind table | R. Each row keeps the complete figures of its log, so a reader who opens one log can match it directly. |
| 12 | Keep environments, omissions and links | A. Kept. |
| 13 | "Other uses of OpenSSL in dom0 keep the reasons the CVE table gives" suggests a reassessment | A. "Other uses of OpenSSL in dom0 were not reassessed." |
| 14 | Keep the disclosure lines | A. Kept. |

## ai-gateway_gemini_gemini-4-neon

| # | Point | Outcome |
|---|---|---|
| 1 | Exit codes are only in the transcript | A. As GPT 8. |
| 2 | Valgrind is not pinned in the Containerfile | A. Checked: the Containerfile installs `valgrind` without a version; `run-tests.log` line 12 records `valgrind-3.25.1-1.fc41`. Text: "glib2-2.82.5-1.fc41 (pinned in the Containerfile), valgrind-3.25.1-1.fc41 (as the run recorded it)". |
| 3 | "not run in these runs"; "at the commit named above" | A. "not run"; "In qubes-core-admin-client, read at commit 1fa992e, ...". |
| 4 | Non-parallel cell in the container table | A. "no crash; invalid reads and writes under Valgrind". |

## ai-gateway_gemini_gemini-4-carbon

All six points say no change is needed (structure, folder, scope, proofs, wording, trade-offs). A. Kept.

## Checks after these changes

style-check `--kind issue`: 0 failures on all six pages, one WARN each (S6 on the one-sentence `Models used:` line that the disclosure rule requires). `render_md.py --check`: 0 errors, 0 warnings. `check_index.py`: PASS.
