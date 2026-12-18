# DOCS-PROOFS-06-A2: 26 proof READMEs rewritten

`docs.patch` rewrites the 26 proof READMEs of the brief against tracker `main` at `212b00a9b7f92e8318056a93d8ac465cf53980f2` (BASE.txt, also the public GitHub `main` when the lane started): 26 files, 1330 insertions, 568 deletions, sha256 `e8627ad790d14b2e00f281322e83ded91d70726d31624bc22df59911b3482186`. It changes only those README files. No file was renamed, moved or deleted, and nothing was committed, pushed or posted. The lab checkout is now at `2c6e7627` (GitHub `main`), six commits past the base. None of those commits touches these files, and `git apply --cached --check docs.patch` passes on that tree.

The predecessor lane DOCS-PROOFS-06 left no folder on the lab host, so there was nothing to reuse.

Every page now opens with what was shown, where it ran and where the raw logs are. Next comes the state of the issue or PR on 18 December 2026: which head the page covers, and which later record covers the current head. After that come the result tables, which fit a 390 px phone screen and have the exact details below them, then the decisive verbatim lines from the logs, and last the setup, environment, scope and files.

| Check | Result |
|---|---|
| Guard script (`checks/guard.py`): every fenced block of the base page byte-identical in the new page, every added block found in a file of the same folder, every code span, number and link of the base page still present | 0 problems on all 26 pages; 37 reasoned exceptions in `checks/exceptions/` (lab qube names replaced by roles, two errors of the base pages, file patterns replaced by links) |
| "Models used for each step" sections | byte-identical to the base on the 3 pages that have them (xfce4 Ctrl+Alt+L, Wayland 1, Windows 15) |
| `render_md.py --check` | 0 errors on all 26 pages; 3 warnings, answered below |
| Tables at 390 px and 1280 px (Playwright, `checks/measure_tables.py`) | 52 of 52 fit, no page overflow, no broken image (`checks/measure-final.txt`) |
| `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` | no FAIL except 5 exempt ones (below); 217 WARNs, answered below |
| Council | three prose rounds, critic GPT 6.3 Astra; all three clean with 0 open reader points; the delivered patch is byte-identical to the round-3 input |
| Incoming anchors | no tracker page, and no issue or PR body in the snapshot or the queue records, links an anchor of these pages. Only council notes do (4 links, the same at the base and at `2c6e7627`), and their anchors (`#result` on vchan 49, `#rerun-on-14-dec-2026` and `#how-it-was-tested` on 10754) still exist |

## Files in this lane dir

- `docs.patch`, `BASE.txt`, `FILES.txt` (the 26 changed files).
- `renders/<folder>/`: `desktop-light-before.png`, `desktop-light-after.png` and `phone-light-after.png` for each page (78 files), all rendered from the final text. Every page was also rendered dark and with folds open, and the dark render was looked at on two pages; those renders are not copied.
- `PLAN.md`, `NOTES.md`, `RESPONSES-round-1.md`, `RESPONSES-round-2.md` and `RESPONSES-round-3.md`. The council rounds themselves are in `COUNCIL/DOCS-PROOFS-06-A2/round-1/` to `round-3/`.
- `checks/`: the guard, its exceptions, the page check, the table measurement, and the final output of each.

## What changed per page

| Page | Change |
|---|---|
| qubes-core-qubesdb 89 | Title and lead give the regression result. The page now says it covers the earlier head `26bc7ef9`, while the PR holds a different one-line change; links `89-rev2`. Sections for what was tested, environment, notes on the raw logs, scope and files. Lab qube names replaced by roles |
| qubes-core-vchan-xen 49 | Lead with the three outcomes. The earlier head and the revision on `866285a` with its record. The two seven-column tables split into narrow ones, with the details below. Verbatim peer-death lines from `run.log`. A broken link fixed (see facts) |
| desktop-linux-common 83 | Title states the result. State of the PR and its `83-revision` record. Verbatim journal lines. Steps as a numbered list. Lab qube name replaced by `<disposable template>` |
| desktop-linux-common 84 | Title states the result; why it is hardening, with qubes-issues#11324 closed as not planned. Narrow table, the hashes and pixel values below it, verbatim log lines |
| desktop-linux-manager 363 | Merged state. Both full-screen screenshots embedded, with a caption for each. Verbatim stderr. Template A and B as roles |
| desktop-linux-manager 365 | State and `365-r2`. The two paste-result screenshots embedded. Qube A and B as roles |
| desktop-linux-manager 366 | State with the four-commit head and the three later records. The two submenu screenshots embedded |
| devices widget 10754 | The comment posted on the issue is linked. Lab names shortened to `dvm1`..`dvm5` in prose. Setup and scope as lists. Code fences labelled |
| Global Config device rules | Qubes A, B, C and backend qubes 1 and 2. Table narrowed, the exact options and errors below it. Setup and scope as lists. The sentence on which commit fixes which row corrected |
| Global Config qmemman, proxy, close | Table narrowed, the error text below it. Setup and scope as lists. Semicolon sentences split |
| Global Config values after Apply 8753 | No-PR status. The three-run table in three columns, the third run in one sentence. The check table in two columns |
| missing device rules 10896 | Full rewrite: lead, state of the issue and why no PR, narrow table with the details below, verbatim GUI log lines, both screenshots embedded. Two log facts corrected |
| updater selection details | Lead. PR #368 was opened from this tree; current head and `368-r2`. Narrow table with the details below. The pointer input of the fast click, verbatim |
| xfce4 Ctrl+Alt+L | Lead, state, a "Cause and fix" section, verbatim lines from `e2e.log` (bindings, key presses, the three `update-xfce-config` cases), environment as a list |
| dist-upgrade r43 LVM | Lead with the result. The PR opened from this patch and its record. A security-grounds section. Narrow tables, their logs listed below them |
| qubes-doc ConnectTCP | Lead. PR state and its later record. The port-8443 lines with dom0's decision, verbatim. Table without the port-444 column (444 was reached in every case) |
| qubes-doc emergency restore | Lead. PR state and its later record. Narrow table, the run counts and exact error below it. Verbatim last-part lines. Setup as a list |
| qubes-doc security pages | Title and lead say six sections of five pages. Index table in two columns with each item's status: two PRs open, four items held in the tracker, with the reasons |
| qubes-gentoo 41 | The earlier three-commit version and what the PR holds now. A security-grounds paragraph that says which tag cases ran on stock in this record and which only in the later one. Tables narrowed, exact messages below. Verbatim tag-check lines. Case C corrected |
| gui-agent-linux 280 | Lead; state and `280-v3`. The three CPU rounds of each build, with the driver hash, verbatim |
| x11vnc live | Lead; no-PR status. Narrow table with the details below. Verbatim listener and connection lines. Roles for the throwaway qubes |
| x11vnc container | Lead; no-PR status and the live record. Narrow table with the details below. The live finding on the NetVM added |
| gui-agent-wayland 1 | State and `1-rev2`. Narrow table. Verbatim clipboard and abort lines. Both after-copy screenshots embedded |
| Wayland harness check | Lead; no-PR status with the reasons. Narrow table with the exact results below. The harness output, verbatim |
| gui-agent-windows 15 | Lead; approved by omeg. Verbatim daemon, agent and hash lines. Both 800x600 screenshots embedded |
| gui-daemon 190 | Lead; the first commit and the revision record. Narrow table. Verbatim alive and clipboard lines. Both screenshots embedded. The "intact" claim narrowed to what the test compared |

## Facts corrected, with sources

| Page | Correction | Source |
|---|---|---|
| qubes-core-qubesdb 89 | the page covered head `26bc7ef9` (zeroing freed memory, error-path leaks); the PR now holds a different one-line change, head `2128bd8f` ("daemon: check the value allocation before copying into it"), whose record is `89-rev2` | GITHUB-SNAPSHOT (title, commits, files: `daemon/db-core.c` +1/-1); done/RESUBMIT-V3-core-qubesdb-2-PR-89.md |
| qubes-core-vchan-xen 49 | covered head `50573168`; the PR was revised on upstream `main` `866285a`, head now `69b83b52` ("Defer opening libxenctrl outside dom0"), record `49-rev-866285a` | snapshot; done/RESUBMIT-V3-core-vchan-xen-PR-49.md; `source-head.txt` |
| qubes-core-vchan-xen 49 | the base page sent readers to `../BUILD.md`, which doesn't exist; the folder's own `BUILD.md` describes both builds and is linked | tracker tree (`proofs/BUILD.md` missing) |
| desktop-linux-common 83, 84 | tested heads `9428ee94` and `4f674781`; the PRs now have heads `2bd6048f` and `8a49dd0f` (fix and test in two commits), records `83-revision` and `84-revision`; qubes-issues#11324 (84) closed as not planned | snapshot; docs/submissions.md |
| desktop-linux-manager 363 | merged by marmarek at 2026-12-17T15:49:32Z, merge commit `e6af4d5c`, at head `3b77f21f` (2 commits); this page covers the earlier head `931a8ba1`; later records `363-r2`, `363-r3` | GitHub API `pulls/363`; docs/submissions.md (Merged) |
| desktop-linux-manager 365 | covered head `ce1a405d`; now `8f33cf98`, record `365-r2` | snapshot |
| desktop-linux-manager 366 | covered head `cc17bfb8`; now `950cf747` with 4 commits (notification escaping added on 16 Dec after marmarek agreed); closes qubes-issues#11384; records `366-r2`, `366-r3`, `366-r4` | snapshot; `366-r4/README.md` |
| devices widget 10754 | the result was posted as a comment on qubes-issues#10754 on 14 Dec (issuecomment-7690929767); the issue was open on 18 Dec | done/EXP-U14-VER-R2-comment-10754.md; GitHub API |
| Global Config device rules | "Each commit in `patches/` fixes one row of the table" was inaccurate: five commits fix seven rows (`0001` the first two, `0002` the two read-only rows). The page now says "The commits in `patches/` fix the cases above." | the page's table (7 rows); the subjects of `patches/0001` to `0005` |
| Global Config values after Apply 8753 | no pull request was opened (held: new non-security PRs paused on 14 Dec); qubes-issues#8753 closed as completed on 2026-07-30 (the page already said July 2026) | held/EXP-U14-VER-R2-dlm-values-after-apply-8753*.md; GitHub API |
| missing device rules 10896 | second device id was `1209:0002:SN1002:SN1002` in the base, the logs show `1209:0002:SN1002:u030101` | `before-setup.log`, `after-setup.log` line 15 |
| missing device rules 10896 | "38 passed" was "37 passed, 1 skipped"; the log has no run of the 2 new tests on `main` without the fix; `black` reformatted the test file before its check passed | `ci-unit-lint.log` lines 3-6, 136 |
| missing device rules 10896 | the stock behaviour of the Edit dialog is marked "from the code, not logged": `before-gui.log` has no Edit step | `before-gui.log`; held/IF4-dlm-missing-device-rules-10896.md (code reading) |
| missing device rules 10896 | no pull request (held: non-security PRs paused); qubes-issues#10896 open | held/IF4-*-spaced.md; GitHub API |
| updater selection 10117 | the page called `9e98d775` the PR head; PR #368 was opened on 13 Dec from that tree as signed head `2818fba1`, head now `106a39c9`, record `368-r2`; "2 new regression tests fail on unpatched main" is not in `unit-ci.log`, which has only the run with the fix | done/IF6-desktop-linux-manager-10117-pr.md; snapshot; `unit-ci.log` |
| xfce4 Ctrl+Alt+L | PR #39 head `ddf10bd4` has the same tree as the tested commit; PR and qubes-issues#10688 open | the page's models section; done/IF9-qubes-desktop-linux-xfce4-10688.md; GitHub API |
| dist-upgrade r43 LVM | "Nothing here was posted upstream" is out of date: qubes-dist-upgrade#26 was opened on 14 Dec at 03:55 UTC from this patch (`git am -S` of the tested patch), revised on 16 Dec (head `8e94a438`), record `QubesOS__qubes-dist-upgrade__26`; related qubes-issues#11413 | done/EXP-U25-upgrade-devices-file.md; done/RESUBMIT-V3-dist-upgrade-PR-26.md; snapshot |
| qubes-doc ConnectTCP | qubes-doc#1787 opened on 14 Dec from this record (tree `6b9b9420`), revised on 15 Dec (head `d7a88f06`), record `1787-connecttcp-one-port` | done/EXP-U28-qubes-doc-connecttcp-single-port.md; done/RESUBMIT-CODE-doc-1787.md; snapshot |
| qubes-doc emergency restore | qubes-doc#1788 opened on 14 Dec from this record (tree `02c796b8`), revised on 15 Dec (head `714f8ec8`), record `1788-extract-only-verified-parts` | done/EXP-U28-qubes-doc-emergency-restore-verify-first.md; done/RESUBMIT-CODE-doc-1788.md; snapshot |
| qubes-doc security pages | "Where it goes" said pull request for items 03, 05 and 06: 03 and 05 are held as non-security, 04 parked, and 06 was downgraded from `sec:low` to `bug:low` by the second-family review and held; 01 and 02 are qubes-doc#1787 and #1788, open | held/EXP-U28-qubes-doc-*.md; docs/submissions.md |
| qubes-doc security pages | the base said "six security-related pages"; items 01 and 05 are both sections of `firewall.rst`, so the title and lead now say six sections of five pages | the index table |
| qubes-gentoo 41 | covered head `e122cb9e` (3 commits); the PR now has one commit `8e8fd610` that changes only `eclass/qubes.eclass`, so the ebuild changes tested in Part 2 are no longer in it; record `41-tagcheck-20261216` | snapshot (files list) |
| qubes-gentoo 41 | rollback case C claimed stock `rc=0`; the log has that case only for the earlier draft `6a364048`. The stock eclass accepting a tag moved to an older signed tag object is in the later record (case `obj`: `v4.2.5` on the signed `v4.2.2` tag object, full Portage builds of `qubes-gui-common`) | `e2e-chroot-eclass-and-build.log` lines 24-26; `41-tagcheck-20261216/README.md` |
| gui-agent-linux 280 | covered head `595931b1`; now `99f6d81e`, record `280-v3`; the base cites `rpmb.sh`, which is not in this folder | snapshot; folder listing |
| x11vnc container and live | no pull request (held: hardening without a user report); the live record covers the `-localhost` line only | held/EXP-U10-ver-x11vnc-localhost-pr.md; held/UNBLOCK-VNC-x11vnc-localhost-pr.md |
| x11vnc container | in `patch.diff` the backup guard is the first changed line | `patch.diff` |
| x11vnc container | added the live record's finding: a NetVM alone doesn't reach the stock listener, because the qube's own input firewall drops the connection until TCP 5900 is opened there too | `QubesOS__qubes-gui-agent-linux__x11vnc-localhost-live/README.md` (the two "NetVM connects" rows) |
| gui-agent-wayland 1 | covered head `5f471721` (three changes); a 16 Dec revision left only the two-line change in `cbits/qubes_clipboard.c`, head `51343f5d`, record `1-rev2` | snapshot (files list); `1-rev2/README.md` |
| Wayland harness check | no PR (held); `for-review` last upstream commit `f1d8c106` of 2023-10-16; PR #1 had no maintainer reaction on 18 Dec; this patch doesn't touch `qubes_clipboard.c` | held/EXP-U10-ver-wayland-combined-pr.md; audited clone on the lab host; snapshot; `patch.diff` |
| gui-agent-windows 15 | approved by omeg on 2026-12-10 (18:48:52 UTC, after changes requested at 16:50:50); head `582914b6` unchanged since | snapshot reviews and commits |
| gui-daemon 190 | covered the first commit `f1487285`; revised on 16 Dec, head `a3b86af8`, record `190-revision` | snapshot; done/RESUBMIT-V3-gui-daemon-PR-190-revision.md |
| gui-daemon 190 | the base said the image arrived in the target qube "intact", but the test compared only the size: the source logged `rgb_sha=accfe16f1ccde617` and the target only `IMAGE 2560x1600`. The page now says the target received a 2560x1600 image and showed it, and that the size was compared, not the bytes | `t190.log` lines 50 and 61 |

Checked at delivery and unchanged: every PR head the pages name matches the GitHub snapshot of 18 Dec 04:40 UTC, and #363 is merged. `v4.3.26` (`04cf4265`) on the four Global Config pages is the tag's commit; the tag object is `04b471e4` (audited clone on the lab host).

## Not verified, kept as written

- The Wayland revision record `1-rev2` names commit `f30ef3e7` but no tree, so I couldn't match it to the current head `51343f5d` by tree. The PR body links `1-rev2` as its proof (GitHub snapshot of 18 Dec 02:33 UTC), and the page says only that the revision has its own record.
- The test model of the two EXP-U10-ver records (x11vnc container, Wayland harness check): no record names it. Their closing lines say "a model that no record names", as the published sibling pages do.
- 280: `rpmb.sh`, which the base page cited, is not in the folder. The page now says so.
- 10896: the stock behaviour of the Edit dialog comes from reading the code, not from a log; the page now marks it so.
- updater: that the two new tests fail on unpatched `main` is not in `unit-ci.log`; the page now says so.

## Style-check and render warnings

- W11 (identifier density, 184 sentences): these sentences carry the exact versions, commands, file names and messages that the brief keeps, many moved out of tables so the tables fit a phone.
- S11, W12 and S6 (17, 8 and 4): most are in sentences kept from the base with their exact identifiers; the remaining ones in my text were split or reworded where the meaning allowed.
- W5 (4): "genuine" (gentoo 41, a signed tag as opposed to a forged one) and "seamless" (Windows 15, the display mode of Qubes Windows Tools) are technical terms.
- The 5 FAILs left are exempt. Four are the existing log file names `e2e-chroot-eclass-and-build.log` and `e2e-live-gentoo-netvm.log` in the gentoo folder, which the checker reads as lab qube names; files are not renamed, so the links to them stay. One is the phrase "nested-lab" inside the protected models section of the xfce4 page, kept byte for byte.
- Verbatim blocks and models sections are exempt as the brief says; `checks/style_filter.py` counts their FAILs separately (`checks/checkall-final.txt`).
- Render: two table rows over 400 characters, both inside the protected models sections (xfce4 line 92, Windows 15 line 85); and on the security-pages index, long link markup in a table cell that renders as a short name (the measured table fits at 390 px).

## Council

Three prose rounds ran on the combined diff, each with one critic from a family other than the author's. The author was Claude Opus 5.5 and the critic GPT 6.3 Astra, with a cut pass and a reader test in each round. All three rounds ended `RESULT: clean`, with 0 open reader points.

| Round | Input | Cut pass | Reader | Answers |
|---|---|---|---|---|
| 1 | the first full patch | 57 cuts | 0 open points | 47 taken as written or adapted, 10 not applied (`RESPONSES-round-1.md`) |
| 2 | the patch after round 1, sha256 `ad70b4e6` | 54 cuts, 51 placed | 0 open points, three factual questions | 52 taken, 2 in part; the questions answered by edits on gentoo #41, gui-daemon #190 and the security index (`RESPONSES-round-2.md`) |
| 3 | the patch after round 2, sha256 `e8627ad7`, which is the delivered `docs.patch` | 44 cuts, 43 placed | 0 open points | none applied: it was the last allowed round, and no point showed a factual error (`RESPONSES-round-3.md`) |

The round-2 questions also caught an error in my own round-1 text, not in the base page: the gentoo #41 lead said the stock check accepted a release tag moved to an older signed release, a case this record never ran on stock. That was fixed before round 3.

## Skills

Skills loaded: clear-human-communication qubes-description-quality qubes-submission-council 2026-12-18T03:31Z (lane notes). After a context compaction they were loaded again, with qubes-code-quality, at 2026-12-18T05:23:02Z, before the round-3 answers and the delivery. No code was written in this lane.

## Models

| Step | Model |
|---|---|
| reading, fact checks, page text, tables, the answers to all three council rounds, this summary | Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`; the writer gate had moved writing from Fable 5.2 to Opus 5.5 when the lane started, `family.note`). From about 05:25 UTC, after a retry notice, the session ran on another route for the same model (`ai-gateway-anthropic/claude-opus-5-5`); from then on it wrote only the round-3 answers and this summary, and changed no page. No refusal fallback, and no other family wrote anything |
| council rounds 1 to 3: cut pass and reader test | GPT 6.3 Astra |
| renders and checks | `render_md.py`, Playwright, `style-check` and the lane's guard scripts |

Fable 5.2 did not write any page text in this lane, and no Gemini model wrote any text. The closing line of each page names Claude Opus 5.5 as the writer of the page text and GPT 6.3 Astra as the text reviewer, and gives the test model from the attribution records: Claude Opus 5.5 for the L1, L2, L3, L7b, L8, IF9, UNBLOCK-VNC and EXP-U14-VER-R2 records; Gemini 4 Carbon for 10896 and the updater (IF4, IF6); Claude Fable 5.2 for the three qubes-doc pages (EXP-U28-ver); Claude Fable 5.2 and Gemini 4 Neon for the r43 LVM record (EXP-U25-ver `MODELS.md`).

## Follow-ups outside this lane

- The protected models sections and some log excerpts still carry internal names (`IF9`, `e2e-l2-...` in trace lines). They were kept byte for byte as the brief says; the pipeline that writes those sections could leave lane names out.
- The folder README of security-pages item 06 still has its first rating, security low, although the review of 14 December rated it a documentation bug. Only the index page was in this brief; the index now says so.
- The 43 optional wording cuts of round 3 were not applied (last round). The DOCS-REFRESH lane can take them up, with a council round of its own.
