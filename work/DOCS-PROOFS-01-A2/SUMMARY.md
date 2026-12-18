# DOCS-PROOFS-01-A2: 26 proof READMEs rewritten

`docs.patch` rewrites the 26 proof READMEs of the brief against tracker `main` at `ad086bfd19df84e7bfc2449f6f7f26a26f632b25` (BASE.txt): 26 files, 1688 insertions, 683 deletions, sha256 `935746d4850499978f59d746fb54450f7bbf1b6db6f818bf3f4f812dccd82eb6`. It changes only those README files. No file was renamed, moved or deleted, and nothing was committed, pushed or posted. Tracker `main` has moved to `72de6489` since the base, but no commit since then touches these 26 files, and `git apply --check` of `docs.patch` passes on it.

Every page now opens with what was shown, who it affects and where the raw logs are, then the state of the issue or PR, then a result table that fits a phone screen, the decisive excerpts and the setup. Every check passes on all 26 pages:

| Check | Result |
|---|---|
| Verbatim blocks (guard: base fences byte-identical, every added block found in a file of the folder, every base code span, number and link still present) | 0 problems; 26 reasoned exceptions in `checks/exceptions/` |
| "Models used for each step" sections | byte-identical to the base on the 9 pages that have them |
| `render_md.py --check` | 0 errors; 3 warnings, answered below |
| Tables at 390 px and 1280 px (Playwright, `checks/measure_tables.py`) | 52 of 52 fit, no page overflow, no broken image |
| `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` | 0 open FAIL; WARNs answered below |
| Council | round 1 clean (GPT 6.3 Astra, cut pass and reader test) |
| Incoming anchors | no page of the tracker, no issue or PR body in the snapshot and no queue item links an anchor in these pages, so the new headings break no link |

## Files in this lane dir

- `docs.patch`, `BASE.txt`, `FILES.txt` (the 26 changed files).
- `renders/<folder>/`: `desktop-light-before.png`, `desktop-light-after.png` and `phone-light-after.png` for each page (78 files). Every page was also rendered in dark mode and with its folds open; dark mode was looked at on three pages. Those renders are not copied.
- `RESPONSES.md`: the answer to every cut and reader point of council round 1. The round itself is in `COUNCIL/DOCS-PROOFS-01-A2/round-1/`.
- `checks/`: the final check output (`checkall-final.txt`) and the guard exceptions with their reasons.

## What changed per page

| Page | Change |
|---|---|
| quBSD 14-rebase-ff1a077 | new lead: the paste gate is still open on `main` and the two-line fix closes it (three runs); PR state with head `33d8fc0d`; three numbered sections with headings that say what each shows; Environment, Not covered and Files added; internal lane name removed |
| quBSD 14 | 26-line page rewritten around a five-row result table; the tested head is named an earlier head; screenshot, environment, scope and files sections |
| quBSD issue-13 | 14-line file list turned into a result page (harness tests fail on the reported commit, pass with the patch); internal lab path removed |
| quBSD x11-probe | system calls moved from a wide table into a list; the writable-files table replaced by the verbatim lines of `03-jail-root-writable-files.txt`; verdict kept; file shorthand replaced by linked names |
| qubes-os-helper 2 | lead and result table; PR now at `e297c88` with the third record; how test 3 and the crafted hard link differ |
| qubes-core-wg 2 | merged state; result table, decisive lines, environment, method, scope and files |
| open-link-confirmation 6 | result table cut to phone width with the exact options below it; what the log shows and what only `tested-paragraph.md` says, kept apart; environment as a list |
| open-link-confirmation issue-5 | 12-line list turned into a result page: `pre`/`a3` against `v2`, the Firefox, Brave and Chromium lines, and a verbatim excerpt of `firefox-createprofile.txt` |
| privleap 12 | closed state and the maintainer's commit; result table; the unit check described correctly (see facts) |
| sdwdate persisted-fast-grace | how the floor goes wrong, versions, harness table, live check, scope and files |
| security-misc fm-shim | table header and cells shortened; the failing test name moved out of the table; Files section |
| security-misc pam-su | table cells shortened ("refused", "runs as the target") with the exact messages below; Files section |
| security-misc remount | table now lists the arguments of `remount-secure` ("boot option 2" defined above it), so it fits a phone |
| systemcheck 8 | result table with the exact commands below it; the tested head and its amendment described correctly (see facts) |
| systemcheck issue-7 | 10-line list turned into a result page with an "Allowed with" table and the regression-suite excerpt |
| tor-control-panel 7 | closed state; short result table with each input and message listed below; the obfs4 run described as logged |
| tor-control-panel issue-6 | 10-line list turned into a result page; the two identical patched columns merged |
| dom0 blkid and keyring notes | table header shortened, the three cache entries moved into the text |
| anaconda-addon usb-keyboard | result table for the unticked box (stock against patched) and one sentence for the ticked regression run; screenshot table with short headers; who checked the screenshots |
| anaconda no-auto-oemdrv | run table in three columns (the identical driver-update and `%pre` columns merged); run 5 and the console note; method, versions, scope |
| antievilmaid 49 | short step table with the exact messages in a numbered list below; packages as a list |
| img-converter | short result table with each case in a paragraph below; what was merged against what was tested |
| pdf-converter archive-exdev | result table split so each row has one result; exact commands below it |
| pdf-converter output-symlink | three-column result table with the exact file contents below it |
| pdf-converter pages-metadata | lead, result, error excerpt, method, environment, scope, files |
| pdf-converter password-needs-qpdf | result table with the commands and the exact error below it; why it fails |

## Facts corrected, with sources

| Page | Correction | Source |
|---|---|---|
| quBSD 14-rebase | head `33d8fc0d` of quBSD#14 changes the same two lines as the tested patch | GITHUB-SNAPSHOT diff of BawdyAnarchist/quBSD#14 |
| quBSD 14, qubes-os-helper 2, olc 6, systemcheck 8, antievilmaid 49 | the tested heads `86d7cc8`, `ddc2c72`, `8342bc55`, `e56b3410`, `bb057f93` are now called earlier heads, not "first heads": the base pages say only "PR head tested", and the queue keeps no record of the opening heads | base pages; snapshot of 2026-12-18T01:29:39Z (current heads `33d8fc0d`, `e297c88`, `2c963294`, `a060051c`, `202dabf2`) |
| qubes-os-helper 2, olc issue-5, systemcheck 8, systemcheck issue-7, antievilmaid 49 | each issue or PR now links the later record the page names | PR and issue bodies in the snapshot |
| systemcheck 8 | `e56b3410` was itself the amended head that removes the `/usr/sbin/anondate` rule; the current commit has the same tree with a new message | base page ("PR head `e56b3410` (amended so ...)"); `Kicksecure__systemcheck__8-v3/README.md` |
| systemcheck 8 | the base page said the base package ran all five commands as root with mode 4755; the logs show four ran, and the `dmesg ""` call was refused on both builds, because that call doesn't test its rule | `logs/before-base.log`, `logs/after-head.log` |
| qubes-core-wg 2 | merged at 2026-12-14T07:22:42Z at the tested head `a4e4b88` | GitHub API; docs/submissions.md (merged table) |
| privleap 12 | closed without merging at 2026-12-14T04:42:27Z at the tested head `643255e8`, in favour of ArrayBolt3/privleap@64790b1 | GitHub API; docs/submissions.md ("not merged") |
| privleap 12 | the direct `parse_config_file` check agrees with the live runs; the base and head outputs differ | `logs/unit-ci.log` (found by the council reader) |
| tor-control-panel 7 and issue-6 | #7 closed unmerged and #6 closed as not planned on 16 December 2026, as duplicates of org-ai-assisted/tor-control-panel#18 | docs/submissions.md |
| tor-control-panel 7 | the obfs4 call timed out after the test script's 20 seconds; root checked the file outside the script, then Tor bootstrapped | `logs/regression-gui-and-obfs4.log` |
| anaconda-addon usb-keyboard | PR #30 merged at 2026-12-16T20:39:30Z at `60965dbc` (tree `543bd612`); qubes-issues#11408 closed as completed at the same second | GitHub API; the page's models section |
| anaconda no-auto-oemdrv | PR #43 approved by fepitre on 16 December 2026; its commit changes the same dracut lines as the tested patch; run 5 not counted; runs 1 to 4 used `console=hvc0` | snapshot review; the folder's logs |
| img-converter | PR #27 merged at 2026-12-16T20:55:28Z at `bff28bc2` with only `mv -fT`; the tested patch had five lines with `--` | GitHub API; `..._mv-no-target-dir-v3/README.md` |
| pdf-converter archive-exdev | PR #67 merged at 2026-12-16T20:44:40Z at `4ba540ac` as a rename with an EXDEV fallback, tested in the revision record; #11393 closed at 2026-12-16T20:44:39Z | GitHub API; revision record |
| pdf-converter password-needs-qpdf | #11397 closed as completed at 2026-12-16T20:44:40Z by pdf-converter#68 of guptapratykshh ("Fixes QubesOS/qubes-issues#11397", merged at the same second) | GitHub API |
| dom0 blkid | #11404 closed as completed at 2026-12-16T12:10:01Z | GitHub API |
| olc 6 | the redirect arguments and the `--` before `-CreateProfile` come from `tested-paragraph.md`, not from the logs, and the page now says so | `logs/` |
| qubes-os-helper 2 | test 3 of the main run used a hard-link archive that both builds extracted; the crafted `LNKTYPE` case comes from a second check | `trace-*.log`, `e2e-live-dom0.log` |
| x11-probe | `/libexec/ld-elf.so.1` has `schg` in both appjails | `02-schg-flags-and-security-context.txt` |
| security-misc remount | only `remountsecure=2` was booted; the other values fail by the code | `logs/05-*` |
| pdf-converter archive-exdev, pages-metadata | the file lists named `issue.md` and `pr.md`, which are not in the folders; removed | the folders |

## Not verified, kept as written

- The models of some test runs (x11-probe, qubes-core-wg 2 and the pages whose closing line says "a model that no record names"): no record names them.
- quBSD 14-rebase: "compiled with `cc -DDEBUG -Wall -Wextra -Werror -std=c11`, without warnings". No build log is in the folder.
- quBSD issue-13: which `v0` and `v2` logs match the first issue text. It comes from the earlier copy of that text, not re-read here.
- systemcheck 8: that the current commit `a060051c` has the same tree as `e56b3410`. The page cites the v3 record, which says so; the tree was not re-computed.

## Style-check and render warnings

- W11 (identifier density) on 36 sentences on 14 pages. These sentences carry the exact commands, versions, file names and messages that were moved out of tables so the tables fit a phone. The brief keeps those facts exactly, so the sentences stay.
- S6 and S11 on the "Models used" line of usb-keyboard: the line lists the steps of that item one by one, as the pipeline recorded them.
- Render: a 429-character row in the protected models section of quBSD 14-rebase (kept byte for byte); long link markup in table cells of quBSD issue-13 and usb-keyboard, which renders as a short name (the measured tables fit).
- The FAILs the checker reports inside verbatim blocks and models sections (model names, `EXP-U9` markers in the OEMDRV serial log, the qube name in olc 6 prompts) are exempt: those blocks are kept byte for byte.

## Council

| Round | Kind | Critic | Result |
|---|---|---|---|
| 1 | prose, combined `docs.patch`, author Claude Opus 5.5 | GPT 6.3 Astra (cut and reader) | clean: 66 cuts, 0 open reader points |

The cuts were applied to the README sources by hand: 49 as written, 10 with a change and 7 not applied (a verdict, the security grounds, a claim-scope sentence, two list lead-ins, the reason for the untested scope, and the lead's pointer to two findings). RESPONSES.md gives the reason for each. The reader's three questions led to the privleap and usb-keyboard corrections and to a check of the later records. Its skimmed sentences were merged or removed, except one that explains the raw logs. After the round, the "first head" wording and the systemcheck 8 amendment sentence were corrected (table above). No further round ran, because round 1 was clean and the later edits only corrected facts.

`council.py` ran with `--author anthropic/claude-opus-5-5` instead of the `claude-fable-5-2` in the brief, because the lane rules say to name the model the lane actually ran on.

## Skills

Skills loaded: clear-human-communication qubes-description-quality 2026-12-18T02:58:24Z (again after the context compaction; the council-round edits made before this were checked with style-check, which runs the same D0 checks).

## Models

| Step | Model |
|---|---|
| reading, fact checks, page text, tables, edits after the council | Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`; all 246 assistant messages of this session are `claude-opus-5-5`, no refusal fallback) |
| council round 1, cut pass and reader test | GPT 6.3 Astra |
| renders and checks | `render_md.py`, Playwright, `style-check`, and the lane's own guard scripts |

Fable 5.2 wasn't used: the writer gate had moved writing to Opus 5.5 when this lane started. The closing line of each page names Claude Opus 5.5 as the writer of the page text.

## Follow-ups outside this lane

- The protected models sections and some verbatim log excerpts carry internal lane names or lab qube names (`EXP-U9` markers, `e2e-l5-olc` prompts, record names like `RESUBMIT-ATTRIB`). They were kept byte for byte as the brief says. The pipeline that writes those sections could leave them out.
- A published script in the x11-probe folder still contains an internal lane name in its paths. Scripts were not edited here.
