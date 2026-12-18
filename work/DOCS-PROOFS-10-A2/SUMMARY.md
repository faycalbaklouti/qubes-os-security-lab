# DOCS-PROOFS-10-A2: summary

This lane replaces DOCS-PROOFS-10, which left no folder on the lab host, and rewrote the 26 proof pages of the public
tracker listed in FILES.txt. Base: tracker main `c0a633427556545c632c1a8999a2c9b04116a8a0` (18 Dec 2026 04:32:03
UTC). `docs.patch` touches only those 26 README.md files and applies with `git apply --check` to the base. No file,
folder or linked anchor was renamed, moved or deleted.

## Council

Three prose rounds on the combined `docs.patch` (cut pass and reader test), one critic of another family per round:
GPT 6.3 Astra (`openai/gpt-6.3-astra`) did the cut pass and the reader test of every round, as the result table of
each round's council SUMMARY.md shows. All three rounds are clean (0 open reader points, lead restated). The records,
with this lane's RESPONSES.md for each round, are in `COUNCIL/DOCS-PROOFS-10-A2/round-1`, `round-2` and `round-3` on
the lab host (copies in `council/` of the lane dir).

| Round | Cuts applied by the tool | Taken as written | Taken in part | Rejected |
|---|---|---|---|---|
| 1 | 47 | 33 | 12 | 2 |
| 2 | 55 (1 not found) | 49 | 6 | 0 |
| 3 | 42 (2 not found) | 36 | 0 | 6 |

"In part" means the cut was taken with a change that kept a fact or a rule the cut text lost (a "real" that marks the
evidence tier, a "would be" that keeps a conditional, no "we", no semicolon); round 2 reviewed the round 1 wording,
and round 3 the round 2 wording. Round 3 was the last round allowed, so each of its cuts was taken word for word or
rejected, and nothing of mine was added after it: the final text is round 3's input plus 36 of its cuts in the
critic's own wording. Before round 3 I also added two facts with sources (the GRUB re-send of 14 Dec and the
withdrawal of our RFC v2 2/4), and round 3 reviewed them. The `git diff --shortstat` against the base was 948/693
(insertions/deletions) before round 1, 949/696 before round 2, 952/701 before round 3 and 953/702 at the end.

The round 3 reader asked three questions that would need new wording, so they stay open for the next docs pass:
"nothing here applies" on advisory 20 refers to H02-01 part A only (it sits under that heading); the 25 checks at the
top of the dispvm-fetch log are separate from the 39 bypass cases; the GRUB lead could say that the allocation
failures were injected (the patch 2 section says it).

## Models used

| Step | Model |
|---|---|
| Fact gathering, rewrite of all 26 pages, renders, checks, responses to the council, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, the only model of this lane: the writer gate picked it because Fable 5.2 was unavailable at start, see `family.note`). The session transcript has 190 assistant messages at the time of writing, all `claude-opus-5-5` from provider `anthropic`. No refusal fallback answered any turn. |
| Council critic, rounds 1 to 3 (cut pass and reader test) | GPT 6.3 Astra (`openai/gpt-6.3-astra`), from the result table of each round's council SUMMARY.md. The accepted cuts are its wording. |

So the `Models used:` line on every page reads "text of this page by Claude Opus 5.5, cut-only review by GPT 6.3
Astra", followed by "other steps as in the table above" on the six pages with a pipeline table, and "earlier steps by
models this record does not name" (or "earlier text and steps", on the pages that kept most of their text) on the
others.

## What changed, per page

All pages: a title that names the item and the claim, a lead that says what was shown and on what, a status
paragraph when the PR or mail moved on (with the newer record linked), short sections, 64-character hashes moved out
of tables into lists, lab vocabulary gone from the prose ("nested lab", "L0", "AWS", lab qube names named by role with
the log name pattern given once), fence languages added where missing, and the `Models used:` line and
`Written with AI assistance.` last. Every fenced block and every pipeline model table is byte-identical to the base.

| Page | Main changes |
|---|---|
| Whonix__onion-grater__16 | Lead with the result and the remaining NEWNYM limit; status: one commit now, PR links 16-r2; hash table to a list; "Pushed commit" now says the branch moved on |
| Whonix__qubes-whonix__11 | First-person lead replaced; status: PR links 11-v3; results table with short rows; build hashes to a list |
| Whonix__qubes-whonix__issue-10 | Was a stub with a file table; now says what the nine cases show (4/9 safe upstream, 9/9 with the fix) in a table, and links the live records |
| Whonix__uwt__curl-wrapper-proxy-options | Light edit: wording of the lead and environment, "nested lab"/L0 removed |
| Whonix__whonix-firewall__22 | First-person lead replaced; status: three commits, PR links 22-rework; results table fits the desktop view (it was 1224 px) |
| Whonix__whonix-firewall__lockdown-transaction | Light edit; status paragraph added: sent as whonix-firewall#23, open, PR links 23-one-transaction; short column headers |
| advisory-20-remotevm-dispvm-live-verdicts | Light edit; H02-01 part A row and section updated: fix posted as qubes-core-qrexec#263, tagged [sec:mid], open |
| arkenoi__qubes-dispvm-fetch__2 | Title and lead; status: two commits, PR links 2-r2; a Files section added (the page listed none) |
| arkenoi__qubes-dispvm-fetch__issue-1 | Was a stub; now the bypass counts from the log (17/39 before, 39/39 after) and links |
| arkenoi__qubes-win-idd-driver__11 | One-paragraph inventory turned into sections; status: PR and issue link 11-r2; qube names by role |
| arkenoi__qubes-win-idd-driver__issue-10 | Was a stub; now the parser verdicts per file set and the Xvfb result, in two tables |
| ayakael__qports__mail-series | Summary table cut to two short columns, details moved into each patch section; a qubes-builder-alpine section added (its facts were only in the old table); the follow-up mail named; build logs marked as not published |
| ben-grande__qusal__147 | Title and lead; status: #148 revised 16 Dec, 148-v3; qube names by role |
| ben-grande__qusal__148 | Title and lead; status: PR links 148-v3; qube names by role in the prose; all folder files described |
| codewhitesec__qubes-keepass__xfce-window-id | Lead; status: same tree, recheck record; the two full-screen before/after captures embedded (looked at: upstream shows only KeePassXC, patched shows the rofi prompt listing "Test Login"); setup list split |
| freedomofpress__securedrop-workstation__2071 | Title and lead; status: review, revision, split, approval; results table; the before/after full-screen captures embedded (looked at: "Selected folder is not on a USB drive" against "USB drive unmounted", `EXIT_CODE=0`) |
| freedomofpress__securedrop-workstation__issue-2070 | Was a stub; now the results of the three logs in a table |
| fwupd__fwupd__contrib-qubes-jcat-unsigned | Lead; status paragraph: issue not filed, fix sent as fwupd#11617, later records linked; environment table (6 columns) to a list |
| gnu-grub__grub__multiboot-xen-cmdline | Title and lead; mail status; the two 5- and 4-column result tables split per target into 3-column tables; the test image descriptions split into sentences |
| libvirt__libxl-detach-uaf | Light edit; not-sent status; "Qubes impact" as a heading; regression as a list; the missing `build/` folder said |
| libvirt__virpcivpd-and-libxl-vbd | Light edit; not-sent status; the guest command as a code block |
| linux__usbip__stub-rx-vhci-four-fixes | Title and lead; mail status with the maintainer's answer; commit hashes out of the patch table; race counts corrected to the log |
| linux__usbip__vhci-iso-in-replies-v2 | Light edit; link to the v3 record and the reply |
| linux__usbip__vhci-iso-in-replies-v3 | Light edit; the reply that carried these results; Not covered as a list; Files as a list |
| linux__usbip__vhci-iso-in-replies | Light edit; links to v2 and v3, the withdrawal of 2/4; long setup sentences split |
| linux__xen-blk__e2e-2026-12-12 | Light edit; mail status; sections; "today" dated |

## Facts corrected or added, with sources

- Status of the reworked PRs (onion-grater#16, qubes-whonix#11, whonix-firewall#22, qubes-dispvm-fetch#2,
  qubes-win-idd-driver#11, qusal#148, qubes-keepass#14, securedrop-workstation#2071): open on 18 Dec, with the record
  their descriptions link now. Source: GitHub snapshot of 18 Dec 03:36 UTC (`state`, `headRefOid`, proof links in
  `body`), and the newer records themselves (16-r2, 11-v3, 22-rework, 2-r2, 11-r2, 148-v3, the keepass recheck,
  2071-revision and 2071-split).
- onion-grater#16 has one commit (`b9de1e5e`), so the base sentence "The 'after' code is commit `aecec285...` on the PR
  branch" was out of date. Source: snapshot `commits`.
- whonix-firewall lockdown: the patch was sent as Whonix/whonix-firewall#23 on 13 Dec 15:51 UTC; it is open and its
  description links 23-one-transaction; the revision keeps the fallback. Sources: JUDGE-QUEUE
  `done/EXP-U15-ver-01-whonix-firewall-lockdown-pr.md`, snapshot, 23-one-transaction README.
- advisory 20, H02-01 part A: the page said "`[sec:low]` proposed"; the fix went out as QubesOS/qubes-core-qrexec#263
  on 14 Dec, tagged `[sec:mid]`, open on 18 Dec. Sources: `done/ADV20-REMOTEVM-10914-pr.md`, docs/submissions.md,
  GitHub API of 18 Dec (also: qrexec#250 open since 31 Oct, body names qubes-issues#9657; #11017, #10914, #10913 and
  #9657 open).
- securedrop-workstation#2071: deeplow requested changes on 15 Dec 19:01 UTC and micahflee approved on 16 Dec
  18:48 UTC ("I manually tested with a disk called `USB DISK` and it works great."); the revision refuses a folder path
  that isn't printable ASCII (the CLÉ row of this page). Sources: snapshot reviews, 2071-revision README.
- fwupd jcat: the planned issue was not filed, because fwupd's issue form asks for a human filer; the fix went out as
  fwupd/fwupd#11617 (created 17 Dec 22:50 UTC, open). Sources: `held/EXP-U3-ver-fwupd-jcat-issue.md`, snapshot, the
  qubes-metadata-pkcs7 and update-heads-e2e records.
- libvirt (both pages): not sent upstream (held 15 Dec: non-security, and libvirt declines AI-generated
  contributions). Sources: `held/EXP-U4-01-libvirt-rfc.md`, `held/EXP-U4-05-libvirt-rfcs.md`.
- usbip four fixes: mailed 12 Dec 10:27 UTC; Greg Kroah-Hartman answered on 13 Dec 10:18 +0100 "Again, no, please
  stop." Sources: docs/audit-completion-and-submission-manifest-2026-12-11.md, the lore link on the page, advisory 39.
  The patch 1 race result said "2,000/2,000 racing unlinks pass"; the log line is
  `patch1_race summary: target=2000 submitted=2000 discard_ok=1999 reaped=2000`, so the page now gives those numbers.
- vhci ISO pages: our RFC v2 2/4 was withdrawn in the reply to Yongjin Lee's v3 on 14 Dec 18:24 UTC, and that reply
  carried the v3 results. Source: `done/USBIP-YL-reply.md`.
- GRUB: the 12 Dec mails didn't reach the list archive; on 14 Dec the reply to Mike Gilbert, copied to the list,
  linked the two patch files. Sources: `done/MAIL-GILBERT-GRUB.md`, the manifest.
- xen-blk: the three RFC patches were mailed on 12 Dec. Source: docs/uncovered-territories-coverage-2026-12-12.md.
  "the kernel Qubes ships today" is now dated 12 Dec 2026.
- Alpine qports: the follow-up mail of 12 Dec 12:14 UTC (`<email>`)
  carried the results and 3/4 v2. Source: the manifest. The `build/` folder the page listed (abuild logs,
  `atb-patched.log`, `apks-patched.SHA256SUMS`, the public part of the test key) is not in the tracker folder or in
  its lab copy `M2/publish/ayakael__qports__mail-series`; the page now says so.
- libvirt detach: `build/build-summary.txt` is not in the tracker folder (it exists on the lab host under
  `EXP-U4-lv-e2e/proof/libvirt__libxl-detach-uaf/build/`); the page now says so and points to the RPM hash in
  `live/05-swap-to-patched.txt`.
- onion-grater: a kernel version I mistyped in a draft (`6.18.118`) was caught by the fact check and restored to the
  base value `6.12.118+deb13-amd64` before any council round.

## Not verified

- Whether Yongjin Lee's v3 was merged, and whether the grub-devel moderator released the 14 Dec reply.
- Whether the current heads of the reworked PRs have the trees their newer records tested; this page set only says
  which record each description links.
- Links into these pages from mails and from GitHub items outside the hourly snapshot (closed and merged items).
  Upstream links are commit permalinks, which keep the old anchors.
- Who wrote the earlier text of the pages without a pipeline table; their `Models used:` line says so.
- The issue-2070 page says that the upstream failure is the test of a folder path with a space. The log doesn't name
  its two tests, and the lane folder that ran them is not on the lab host any more; the reading follows from the log
  name, the error (`export cancelled`) and the issue. If a judge wants it strict: "one of the two USB path tests fails
  on upstream".

## Checks

- Verbatim: `checks/verbatim_check.py` against the base, after the last edit: 26 of 26 pages OK, every fenced block
  (44) and every pipeline model table (6) byte-identical. Only missing fence languages were added (`text`, `sh`).
- Numbers: `checks/numbers.py` finds every number of every base page in its new page; the only token gone is
  "256" from the word "SHA-256" in two table headers (now "sha256"). `checks/fact_check.py` (code spans, hashes,
  links) misses only lab qube names now named by role, two file patterns now spelled out, and the removed
  "[sec:low] proposed".
- Render check: `render_md.py --check`, 0 errors on all 26 pages (base: 6 errors on 4 pages, all tables wider than
  the desktop view). One WARN remains on advisory 20, a false positive: the Markdown source of a link in a table cell
  is long, but it renders as the word "proof".
- Phone width (324 px of content), measured with `checks/phone_tables.py`: 59 tables before, 45 of them wider than a
  phone; 50 tables after, 38 wider. The widest tables shrank from 1224 to 704 px (qubes-whonix 11), 1224 to 531 px
  (whonix-firewall 22), 1012 to 447 px (onion-grater 16), 988 to 558 px (Alpine), 848 to 546 px (GRUB) and 809 to
  598 px (fwupd). The rest still scroll sideways inside their own box on a phone, as GitHub shows wide tables: their
  cells hold commands, output strings and paths that can't be shortened without changing them (the result tables of
  the vhci ISO pages are kept cell for cell).
- Screenshots: `render_md.py` renders (desktop and phone, light and dark, folds open) of every page were made from the
  final text. I looked at the desktop render of all 26 pages (the top of each, and most of the page for 9 of them),
  the phone render of 8 pages and the dark render of one, and fixed what I saw: two tables wider than the desktop view
  (whonix-firewall 22, Alpine git table) and a 56-character code span that made the onion-grater table scroll on
  phones. The embedded screenshots (keepass, SecureDrop 2071, advisory 20) render and show what their captions say.
- style-check `--kind issue` on the final pages: from 182 FAILs and 404 WARNs on the base pages to 118 FAILs, all in
  exempt classes, and 169 WARNs (per page: `checks/style-table.md` and `checks/after-style.txt`). The exempt FAILs:
  91 model names inside the six pipeline tables (kept byte for byte); 22 lab qube names inside quoted commands, policy
  lines, output and log file names (`e2e-live-dom0.log` and the like are file names, not qubes); 5 "public IP"
  matches that are the Whonix version `<public-ip>` and Tor exit addresses in quoted output. No disclosure FAIL remains
  (the base had one on every page).
- WARNs, each answered: 160 W11 (three or more code identifiers in a sentence) sit in version lists, file
  inventories, command descriptions and mechanism sentences, where the exact names are what a reader checks against
  the logs. 4 W5 are the word "genuine" on the fwupd page, the term the logs use for real LVFS metadata as opposed to
  forged (`[genuine pq=1]`). 2 S11 are parentheses inside a quoted version string (`QEMU emulator version 8.2.2
  (Debian ...)`) and the `testusb` option list of the four-fixes page, both kept as written. 1 S11 "--" is the
  option `--strict` inside a code span. 1 W12 is a sentence of the uwt lead with "the wrapper's" and "the caller's"
  (round 3 wording). 1 lead WARN is the hyphenated word "dom0" read as code on the dispvm-fetch issue page.
- Anchors: 58 heading anchors changed on 16 pages (`checks/anchors.py`). The only anchor that other pages link,
  `#correction-to-our-rfc-v2-24` on the v1 vhci page, is kept. No page of the tracker and no item in the GitHub
  snapshot links any other anchor of these pages.

## Follow-ups for other lanes (files outside this patch)

- `proofs/README.md` index: the fwupd row still says "(planned issue)"; the onion-grater row says "not Qubes-Whonix",
  but the folder has a Qubes-Whonix run; several rows describe the first PR heads without saying newer records exist.
- Publish the libvirt `build/` folder from `EXP-U4-lv-e2e/proof/libvirt__libxl-detach-uaf/build/` (the page says it is
  not in the folder). The Alpine build logs were not found on the lab host.
- `arkenoi__qubes-dispvm-fetch__2/clarity.md` records a SHA mismatch in the header of one regression trace; the log
  itself was not changed here.
