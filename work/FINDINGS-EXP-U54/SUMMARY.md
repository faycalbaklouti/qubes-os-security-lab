# FINDINGS-EXP-U54: tracker pages for the audit of the OpenBSD 8.0 template (tester drop 1, with a drop 2 image check)

The audit of `Nio692001/qubes-bsd-guests`, tag `openbsd-drop1`, is written up for the public tracker: one advisory for the security finding, one audit notes page for all eight findings and the clean checks, nine drop 1 proof folders and one drop 2 proof folder. `docs.patch` adds 70 new files (12 pages, 58 logs and scripts) and changes no existing file. Nothing was pushed, posted or mailed by this lane, and no VM, lab or job was started; the two `gpg-agent` daemons that earlier drop 2 checks of this lane had left running were stopped.

## How to apply

- Base: tracker head `45fe62054409310a61bd72d7a66f1ff08268ee55` (`BASE.txt`), the head of `/srv/qubes-lab/tracker` at 21:26 UTC on 15 December. `git apply --cached --check` passed against a clean index of that head and, at 22:46 UTC, of the newer head `0a6f3771ae9c2db42aa18239c4da698ec317a71c`; none of the 70 paths exists in either. The patch only adds files. `docs.patch` has SHA-256 `7c94b81097d538919831a41b7e1c81a021877fefeb7d197918512fd4dc097057` here and on the lab host.
- The raw logs keep their trailing whitespace byte for byte, so use `git apply --whitespace=nowarn docs.patch`.
- No file matches an LFS pattern in `.gitattributes` (`git check-attr filter` is unspecified for all 70).
- No index page is edited. The links still to be added by the documentation lanes: the advisory and the audit notes page from `README.md`, `advisories/README.md` and the docs index, and one row for `01-MEDIUM-qubes-bsd-guests-openbsd-drop1-base-errata.md` in `advisories/04-community-projects/README.md`.

## The folder README is no longer part of the change

Earlier versions of this patch created `advisories/04-community-projects/README.md`. Another lane created that folder at tracker commit `ae831e67` (15 December, 17:05 UTC) with its own README for three qubes-mcp advisories numbered 02 to 04. That page is now an existing index page, so this patch no longer touches it, and the row for our advisory is the documentation lanes' job. The advisory keeps the free number 01, which puts the one MEDIUM page above the three LOW ones, as the tracker's most-critical-first rule asks. No page of this patch linked the old README.

## Pages

| Page | What it is |
|---|---|
| `advisories/04-community-projects/01-MEDIUM-qubes-bsd-guests-openbsd-drop1-base-errata.md` | the advisory for finding 1, covering drops 1 and 2 |
| `docs/audits/openbsd-drop1-2026-12-14.md` | audit notes: all eight findings with verdict, tag and where each went, what the second run changed, a drop 2 table, the clean checks, what was not covered |
| `proofs/Nio692001__qubes-bsd-guests__openbsd-drop1-<topic>/README.md` | nine drop 1 proof folders (`base-errata`, `update-check`, `inbound-ssh`, `repo-key-scope`, `install-timeout`, `net-qube-role`, `usb-double-completion`, `image-hygiene`, `checks-that-held`), each with `logs/` and, where scripts exist, `scripts/` |
| `proofs/Nio692001__qubes-bsd-guests__openbsd-drop2-image-check/README.md` | drop 2 read from its package, image and source on a Linux host, with its four scripts and five logs |

## Findings

The second run's verdict is used wherever the two runs differ, and the audit notes say so in "What the second run changed". No finding was refuted.

| # | Finding | Verdict | Tag | Page | Source files |
|---|---|---|---|---|---|
| 1 | The base system ships without OpenBSD's patches (9 outside the kernel, 7 labelled security fixes by OpenBSD, among them the libc resolver fix 015). | confirmed by both runs; drop 2 has the same state in its image | `sec:mid` | advisory, proof `base-errata` | first run: note 01, image inspection log, update log, errata list, erratum 015 patch. Second run: logs 01 to 05. Drop 2: `drop2-02`, `drop2-04`. |
| 2 | The update check does not start with dom0's default settings. | confirmed by both runs | `bug:mid` | audit notes, proof `update-check` | first run: note 08, services log, aborted update attempt. Second run: log 04. Source: the template's rc and late-start scripts, `qubes-core-admin`, `qubes-core-agent-linux` (`vm-systemd/qubes-sysinit.sh` at `4f3a093e`). |
| 3 | Qubes listen for SSH on all addresses, and the packet filter passes inbound connections except TCP to ports 6000 to 6010. | confirmed by both runs, no break shown (accounts locked, no login tried) | `bug:mid` | audit notes, proof `inbound-ssh` | first run: note 02, app qube log, probe log, image inspection log. Second run: log 04. |
| 4 | The repository file is enabled by default, so dom0 accepts its key for any template name. | confirmed for one enabled extra repository; the rest read in dom0's code. The dom0 part overlaps tracker advisory `02-outside-threat-model-worth-fixing/25-LOW-qvm-template-u2f-and-defense-in-depth.md`, which the page links. | `bug:low` | audit notes, proof `repo-key-scope` | first run: note 03, repository test log, dom0's `qvm_template.py`. Second run: log 04, test 5 (could not run). |
| 5 | The install returns success when the first start times out and leaves the template without `qrexec`; `qvm-copy` as the user needs a service the guide omits. | part 1 narrowed by the second run (not on bare metal), part 2 confirmed by both | `bug:low` | audit notes, proof `install-timeout` | first run: note 04, install log, guide-as-written log, template log, file copy log. Second run: logs 03 to 05. dom0's `qvm_template_postprocess.py`. |
| 6 | The net qube code is in the template and announced to dom0, and the documents say the role is not in this drop. | confirmed; one short test, IPv6 read in the source only | `bug:low` | audit notes, proof `net-qube-role` | first run: note 05, net qube test log, image inspection log. Second run: log 04, test 4. Source: `qubes-xnb-net`, `qubes-firewall-pf`, the feature script. |
| 7 | The USB driver could complete a transfer twice when a reply meets the transfer's timeout. | read in the source and the disassembly, not reproduced; the second run corrected the likely effect (a crash of the OpenBSD qube, not a logged message) | `bug:low` | audit notes, proof `usb-double-completion` | first run: note 06. Second run: log 02, USB section. Source: `qvhci.c`. |
| 8 | Three scripts differ between the published source and the image, and the image carries build leftovers. | confirmed by both runs | `bug:low` | audit notes, proof `image-hygiene` | first run: note 07, image inspection log, image file listing. Second run: log 02, last section. |

Downgraded or narrowed claims, each shown on the audit notes page: the install timeout (narrowed to slow hosts), the cause of the guide's post-install message (does not fit the bare-metal run), the USB double completion (corrected to a probable crash), the static helpers (settled in part: resolver bound shown, no saved log for X library code), the shared SSH host key (made precise). Checked and found clean: audit notes "Checked and found clean" and the proof folder `checks-that-held`, which also holds the logs and scripts that several findings share.

These statements of the two runs' own summaries are not on the pages, because the saved logs don't back them: instruction counts for X library functions in the static helpers (the log printed 0 for all five counts); the new resolver bound in the updated libc (the in-qube check printed its fallback line); `--repo-files` adding to dom0's default list (dom0's code and the live listing show that it replaces it); 25 seconds for the bare-metal start during the install (that figure is a later boot); two locked accounts (the image has three with a login shell, all locked). One drop 2 claim was withdrawn after round 9: that the deleted entry of the build-only service file `/etc/qubes-rpc/ai.Exec` had left the drop 2 listing. The pattern in `drop2-02-image-check.sh` ends at the file name and misses the `(deleted)` mark, and a `grep` of the unpublished drop 2 listing on aws2 (`drop2-redo/work/body.txt`) still finds `/etc/qubes-rpc/ai.Exec (deleted)`. The pages now say that the log does not show it; a later drop 2 lane can publish a corrected check. The round 9 wording "the four build leftovers that section 8 names remain" read as confirming that entry again, because section 8 named it as its fourth leftover. Round 10 caught that, and section 8 and the drop 2 rows now keep the deleted helper directory (in the drop 2 log) and the deleted service file (not in it) apart.

## Tester drop 2

Drop 2 (`openbsd-drop2`, commit `7824c4da`, package `8.0.2-1`) was published on 15 December. PLAN.md decision 8 covers it: this lane read its package, image and source on aws2, without a Qubes OS system, and every drop 2 sentence says that it rests on the image or the source. The separate lanes EXP-U66 (finder, Gemini 4 Neon) and EXP-U66-ver (verifier, Claude Opus 5.5) audited drop 2 live after these pages were drafted. Four logs of the live drop 2 check (EXP-U66-ver) entered the tracker at 22:19 UTC in the report lane's proof folder (below). These pages don't use them and claim nothing from that run; where a page says that drop 2 was not installed or booted, it describes this lane's own drop 2 check. If a FINDINGS lane for EXP-U66 is started, it should extend `proofs/Nio692001__qubes-bsd-guests__openbsd-drop2-image-check/` and the drop 2 table of the audit notes rather than add a parallel drop 2 folder.

Project state at 21:20 UTC on 15 December: `git ls-remote` shows `main` and the tag `openbsd-drop2` at `7824c4da` and only the tags `openbsd-drop1` and `openbsd-drop2`; the anonymous API listed no issue and no pull request (`[]`, HTTP 200). The project site served the drop 2 repository metadata (`5a8045fe...`) at 21:21 UTC.

## Overlap with the report lane (COMMUNITY-SEC-DRAFT): read before applying

The report lane's proof folder `proofs/Nio692001__qubes-bsd-guests__openbsd-base-errata/` entered the tracker at 22:19 UTC on 15 December (commit `3aedc61d`), while this lane's round 11 was running and after this patch's base `45fe6205`. Its queue item `items/EXP-U54-BSD-GUESTS-base-errata.json` (kind `new-issue`, updated by that lane at 22:09 UTC) has not been posted as far as the judge queue shows.

That folder holds the same ten drop 1 logs as this patch's `proofs/Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/logs/`: nine are byte-identical, and `first-run-16-update.log` has two section titles shortened, which its README says. It also holds four logs of the live drop 2 check, seven scripts and its own README, a claims-to-logs table for both drops. So applying `docs.patch` as it is puts those ten logs (75 KB) in the tracker twice, and finding 1 gets two proof READMEs. Each set of pages is consistent in itself: these pages describe this lane's own image-only drop 2 check, and their README the separate live run.

The brief says to reuse a proof folder that already exists. That folder did not exist when this patch was built and judged, and repointing the pages now means about 25 link changes, new wording wherever these pages say that drop 2 was not installed or booted, and at least one more council round. Because the brief marks these pages as urgent and said to publish them regardless of the report lane, this lane delivers the patch that round 12 judged. Please choose one:

1. Publish `docs.patch` now and leave the dedupe to a follow-up (for example the FINDINGS lane for EXP-U66, which has to add the live drop 2 results to these pages anyway).
2. Hold it and send this lane back for the dedupe. The plan: drop the ten logs from `openbsd-drop1-base-errata/logs/`; point its README's log links and the 12 log links on the other pages to `../Nio692001__qubes-bsd-guests__openbsd-base-errata/logs/`; add a line to "How the logs were prepared" that the logs in that folder carry the edits its README lists (the two shortened titles of `first-run-16-update.log`, whose script here keeps the original titles); scope the advisory's "Drop 2 was not booted" (grounds table and Limits), the audit notes' drop 2 row 5 and the install timeout page's drop 2 paragraph to this audit's own check, with one pointer to the live check; then run a council round on that change.

When the report goes out, the advisory's "Fix state" and the audit notes' "Reports to the project" need its link.

## Redone after 03:09 UTC on 15 December

Claude Opus 5.5 wrote this lane's turns from 03:06 to 03:58 UTC through omo's availability chain while Claude Fable 5.2 was down. That text and the council rounds 3 and 4 that judged it were redone (`REDO-NOTES.md`):

| What | Redone by | When |
|---|---|---|
| drop 2 check (scripts and logs), drop 2 page, advisory | Claude Fable 5.1 | attempt 4, 09:39 to 09:59 UTC |
| base-errata page edit | Claude Opus 5.5 through the writer gate | attempt 5, 10:27 to 10:40 UTC |
| the other pages, with the applicable points of rounds 3 and 4 | Claude Opus 5.5 through the writer gate | attempts 7 and 10, 10:54 to 14:26 UTC |
| round 5, replacing rounds 3 and 4 | critics below | attempt 11 |

The writer rule of 15 December lets Fable 5.1, else Opus 5.5, write while Fable 5.2 is constrained. The writer gate chose Opus 5.5 for attempts 5 to 13 (`family.note`; Fable 5.2 and Fable 5.1 did not answer at the start of attempts 5, 7, 10, 11, 12 and 13). Attempt 11 (14:36 to 17:10 UTC) answered rounds 5 to 7 and ran round 8. Attempt 12 ended on provider errors without an answer. In attempt 13 (this session, from 21:08 UTC) Claude Opus 5.5 answered all 8 blocking and 13 non-blocking points of round 8 (`RESPONSES-round-8.md`), revised nine pages, dropped the folder README, moved the pages to the tracker head `45fe6205`, updated `PLAN.md` decisions 1 and 6 and `CONTEXT-FOR-REVIEW.md`, and ran round 9. It then answered round 9 (1 blocking and 11 non-blocking points, `RESPONSES-round-9.md`), revised six pages and ran round 10. It answered round 10 (2 blocking and 12 non-blocking points, `RESPONSES-round-10.md`), revised seven pages and ran round 11. Round 11 was clean with three valid critiques. Because Gemini 4 Carbon gave its first valid critique there, the pages were reopened to add Carbon to every `Models used:` line, four non-blocking points of round 11 were applied (`RESPONSES-round-11.md`), and round 12 judged that change. The redo of the Opus span itself was not repeated: the rule of 15 December makes Opus 5.5 an allowed writer while Fable 5.2 is down, and the redone text was judged again in rounds 5 to 12.

## Models

| Step | Model | Record |
|---|---|---|
| Finding and first live run (EXP-U54-BSD-GUESTS) | Claude Fable 5.2 | all assistant messages of that lane, as its own summary and the verifier counted from its transcript |
| Verification and second run (EXP-U54-BSD-GUESTS-ver) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) | facts only; none of its text is on the pages |
| Drop 2 image and source check (this lane) | Claude Opus 5.5 (attempt 2, 03:06 to 03:58 UTC, 98 messages, plus 2 by Fable 5.2 at its start), redone by Claude Fable 5.1 (attempt 4, 35 messages) | this lane's transcripts |
| Text of the pages, `build_tree.py` and the check scripts | Claude Fable 5.2 (attempt 1, 14 Dec 18:40 to 22:28 UTC, 261 messages, 252 of them through the `ai-gateway-anthropic` route); Claude Opus 5.5 (attempt 2, redone); Claude Fable 5.1 (attempt 4); Claude Opus 5.5 through the writer gate (attempts 5, 7, 10, 11 and 13: 29, 12, 75, 129 and 104 messages, the last count at 22:53 UTC before the closing steps) | this lane's 13 session transcripts, counted with one script (`message_end` events of role `assistant` that did not end in an error) |
| Refusal fallback | none: no Gemini or GPT model answered any turn of this lane | same transcripts |
| Scrub of the ten base-errata logs | the script of COMMUNITY-SEC-DRAFT (Claude Fable 5.2 and Claude Opus 5.5), then `build_tree.py` | |
| Review (council) | GPT 6.3 Astra (`openai/gpt-6.3-astra`, rounds 1 to 12), Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, valid in rounds 1, 2, 3, 5, 8, 9, 10, 11, 12), Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`, timed out in rounds 5 to 10, valid in rounds 11 and 12), Claude Opus 5.5 (rounds 1 and 2, of the Fable 5.2 text; also the round 3 slot, not counted as independent). | council summaries |
| Patch | none; no code was written for the audited project | |

Every page's `Models used:` line names these models. Attempts 3, 6, 8, 9 and 12 produced no assistant message (provider errors only).

## Council

Twelve rounds ran on item `FINDINGS-EXP-U54` (prose, `faycalbaklouti/qubes-os-security-lab`). Each round's prompt, critiques, `SUMMARY.md` and answers are in `COUNCIL/FINDINGS-EXP-U54/round-N/` on the lab host; the lane dir has the `council-round-N.out` lines and the answers.

| Round | Author of the text judged | Valid critiques (blocking points) | Result | Answers |
|---|---|---|---|---|
| 1 | Claude Fable 5.2 | GPT 6.3 Astra (9), Gemini 4 Neon (10), Claude Opus 5.5 (2) | blocking | `RESPONSES.md` |
| 2 | Claude Fable 5.2 | GPT 6.3 Astra (9), Gemini 4 Neon (4), Claude Opus 5.5 (2) | blocking | `round-2/RESPONSES.md` |
| 3 | Claude Opus 5.5 (Opus span, redone) | GPT 6.3 Astra (14), Gemini 4 Neon (6), and an Anthropic slot named Fable 5.2 that ran on Opus 5.5, the author, so not independent (1) | blocking; replaced by round 5 | `RESPONSES-round-3.md` |
| 4 | Claude Opus 5.5 (Opus span, redone) | only GPT 6.3 Astra finished before that session stopped | not finished; replaced by round 5 | none (read again for `REDO-NOTES.md`) |
| 5 | Claude Fable 5.1 and Claude Opus 5.5 (redo) | GPT 6.3 Astra (7), Gemini 4 Neon (7); Gemini 4 Carbon timed out | blocking | `RESPONSES-round-5.md` |
| 6 | Claude Opus 5.5 (answers to round 5) | GPT 6.3 Astra (7); Gemini 4 Neon and Gemini 4 Carbon timed out | incomplete (does not count) | `RESPONSES-round-6.md` |
| 7 | Claude Opus 5.5 (answers to round 6) | GPT 6.3 Astra (5); Gemini 4 Neon and Gemini 4 Carbon timed out | incomplete (does not count) | `RESPONSES-round-7.md` |
| 8 | Claude Opus 5.5 (answers to round 7); artifact: word diff of the 13 pages since round 5 | GPT 6.3 Astra (4), Gemini 4 Neon (4); Gemini 4 Carbon timed out | blocking | `RESPONSES-round-8.md` |
| 9 | Claude Opus 5.5 (answers to round 8); artifact: word diff of the 12 pages since round 5, with the diff since round 8 as context | GPT 6.3 Astra (1), Gemini 4 Neon (0, "ready after the non-blocking changes"); Gemini 4 Carbon timed out | blocking | `RESPONSES-round-9.md` |
| 10 | Claude Opus 5.5 (answers to round 9); artifact: word diff of the 12 pages since round 5, with the diff since round 9 as context | GPT 6.3 Astra (1), Gemini 4 Neon (1); Gemini 4 Carbon timed out | blocking | `RESPONSES-round-10.md` |
| 11 | Claude Opus 5.5 (answers to round 10); artifact: word diff of the 12 pages since round 5, with the diff since round 10 as context | GPT 6.3 Astra (0, "ready after the non-blocking changes"), Gemini 4 Neon (0, "ready"), Gemini 4 Carbon (0, "ready") | clean | `RESPONSES-round-11.md` |
| 12 | Claude Opus 5.5 (Gemini 4 Carbon added to the model lines, four non-blocking points of round 11); artifact: word diff of the 12 pages since round 11 | GPT 6.3 Astra (0, "ready"), Gemini 4 Neon (0, "ready"), Gemini 4 Carbon (0, "ready") | clean | `RESPONSES-round-12.md` |

Both Gemini critics ran out of their 900 seconds on the full set of pages in rounds 6 and 7, while the same route answered other items in the same hour. From round 7 on, the critics got the logs as a directory snapshot (`/srv/lanes/council/FINDINGS-EXP-U54/evidence/`) instead of the 550 KB `docs.patch` as required reading, and from round 8 on they judged the word diff of all pages since round 5, the last round that judged every page with two model families. The published text is the round 5 text plus that diff: rounds 1, 2 and 5 judged all pages with two model families, rounds 6 and 7 had GPT 6.3 Astra judge the full set, rounds 8 to 11 judged every change since round 5, and round 12 judged the changes made after the clean round 11. The evidence snapshot was rebuilt before rounds 9 to 12. After round 9, the 60 files other than the READMEs still matched their checksums; the READMEs were left out of that comparison by a filter mistake. After rounds 10, 11 and 12, a check of all 70 files found them unchanged. Before the copy to the lab host, all 70 files in the clone were compared with the round 12 snapshot and none differs, so `docs.patch` is the text that round 12 judged.

## Checks

- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` on the 12 pages: exit 0, no FAIL. WARNs: one S6 on the `Models used:` line of each of the 12 pages, which is the required one-line disclosure; two W11 on the drop 2 page, line 27 (it names the six subdirectories the first script deletes, which a reader must know before choosing a work directory) and line 40 (it names the output lines to read, because the first script does not stop on a failed check). Both are kept.
- `render_md.py --check`: 0 errors on every page. The warnings are Markdown link targets inside table cells, whose rendered link text is short, and four long table rows in the Markdown source (one of them the Files row of the checks page, 421 characters after round 9); they wrap normally when rendered. Phone renders of this session (`render/a13-*`, made before round 9) of the changed sections show no sideways scroll outside code blocks; the later edits changed words inside existing lines, and `render_md.py --check` found no new error.
- Scrub scan of all 70 files against the nine addresses of the lab hosts and this host (from `hostname -I`, the ssh config and `/etc/hosts`), host names, lane names, instance IDs and internal paths: no match.
- Every changed sentence of this session was checked against its script or log; `RESPONSES-round-8.md` to `RESPONSES-round-12.md` give the lines.
- KSM: read on the KVM hosts on 14 December (on); the run logs record it only for bare metal (`ksm_run=0`). The pages say so.

## Duplicate check

- Tracker head `45fe6205`: no page or proof folder on this project. Head `0a6f3771` adds the report lane's proof folder (see the overlap section); `docs/submissions.md` has nothing on `Nio692001/qubes-bsd-guests`; the GitHub snapshot (taken 20:39 UTC) has nothing on it.
- Judge queue: the report item above (waiting) and `held/EXP-U54-BSD-GUESTS-base-errata.md` (the superseded finder text, held since 14 December). This lane queued nothing.
- The tracker pages are this lane's own deliverable; the brief asks for them whether or not anything is sent upstream.

## Open points for the orchestrator

- The proof folder overlap with the report lane, above: publish now or send this lane back for the dedupe.
- The index links and the row in the community folder README, above.
- Priority: the brief gives `sec:mid`, and this lane does not re-rate it. If the priority judge lowers it, the file name `01-MEDIUM-...` and the tag in the advisory and the audit notes change together.

## Files in this lane dir

- `docs.patch`, `BASE.txt`, `FILES.txt`, `SUMMARY.md`, `STATUS`
- `docs-pages.patch`: the 12 pages only. `pages-delta-since-round5.diff`: the artifact of rounds 8 to 11, the word diff of all pages since round 5. `pages-delta-since-round8.diff`, `-round9.diff` and `-round10.diff`: the context diffs of rounds 9, 10 and 11. `pages-delta-since-round11.diff`: the artifact of round 12.
- `PLAN.md`, `CONTEXT-FOR-REVIEW.md`, `REDO-NOTES.md`, `SOURCE-EXCERPTS.md`, `RESPONSES.md` (rounds 1 and 2), `RESPONSES-round-3.md`, `RESPONSES-round-5.md` to `RESPONSES-round-12.md`, `council-round-*.out`; every round's prompt, critiques and summary are in `COUNCIL/FINDINGS-EXP-U54/` on the lab host.
- `build_tree.py`, `verify_quotes.py`, `verify_quotes2.py`, `EVIDENCE-FILES.txt`, `NOTES.md`, `upstream-state/`
- On aws2 only: `drop2-redo/work/` (4.3 GB, the work directory of the drop 2 check behind the published drop 2 logs; its unpublished file listing `body.txt` shows `/etc/qubes-rpc/ai.Exec (deleted)`) and `drop2/work/` (4.3 GB, the superseded check of the Opus span). Both are scratch and can be removed; this lane left them in place for a later drop 2 lane. The tracker clone was deleted.
