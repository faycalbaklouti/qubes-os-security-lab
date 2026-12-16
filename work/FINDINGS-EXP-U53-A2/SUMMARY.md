# FINDINGS-EXP-U53-A2: audit U53 (Split Browser bookmarks) written up for the public tracker

`docs.patch` adds 62 new files to the tracker and changes none. They are the audit notes page `docs/audits/exp-u53-2026-12-14.md` and the proof folder `proofs/rustybird__qubes-app-split-browser__planted-bookmarks/`: its README, the raw logs and tab dumps of both live runs, the script test, the four Marionette scripts, the prototype patch and a source check re-run today. The base commit is `9527352584f1` (`BASE.txt`, the tracker head at 10:21 UTC on 16 December), and the file list is in `FILES.txt`. A second, Git-LFS-aware step adds six redacted screen captures (`media/` and `media-embeds.patch`, see below). Nothing was pushed, posted, mailed or queued, and no lab VM was started.

This lane continues FINDINGS-EXP-U53, whose host lanes4 has been unreachable since about 19:59 UTC on 15 December. That lane's drafts were recovered byte for byte from the inputs of its council rounds on the lab host (`COUNCIL/FINDINGS-EXP-U53/round-1/inputs/docs.patch` and `round-2/inputs/docs-prose.patch`). They were checked again against the raw logs, corrected, and finished here. FINDINGS-EXP-U53 queued nothing (JUDGE-QUEUE items, claimed, done, held and held-archive checked at 10:30 UTC on 16 December).

The audit has no security finding, so there is no advisory page and no judge-queue item.

## Findings: page, verdict, sources

`R` is `/srv/qubes-lab/runs/completion-20261212` on the lab host. Where the verifier corrected the finder, the pages carry the verifier's result and say so ("What the independent check changed" on the audit page).

| Finding | Verdict on the pages | Kind:priority | Where it went | Pages | Source files |
|---|---|---|---|---|---|
| 1. Bookmarks planted by a compromised disposable open privileged `about:` pages (system principal), local files and `resource://` addresses in later disposables | Confirmed, no security impact shown. The earlier review's `sec:mid` was downgraded. | `bug:low` | Tracker only (non-security submissions are stopped) | Proof README, audit page | `R/EXP-U53/SUMMARY.md`, `findings.json`, `finding-01/`, `proof-for-publish/`; `R/EXP-U53-ver/SUMMARY.md`, `raw/` |
| 2. Opt-in UTF-8 mode: a carriage return, U+202E or 30 U+3000 in a title make the chooser show one address while it opens another | Confirmed, no security impact shown. The verifier's three new facts are on the pages: picking opens the hidden address, an override alone reverses the URL column, and U+3000 gets past the third prototype commit. | `bug:low` | Tracker only | Proof README, audit page | `R/EXP-U53-ver/raw/live_run.log`, `tabs-arm1b-*`, `tabs-arm2b-*`, screenshots; `R/EXP-U53/finding-01/poc/raw/results/gap-*.log` |
| 3. A login request for `javascript:alert(1)` opens the "Name a login database entry" prompt in the persistent qube | Confirmed, no impact beyond the prompt | `bug:low` | Recorded with finding 1 | Audit page, README regression fold | `gap-stock-utf8.log`, `gap-patched-utf8.log` |

Claims of the earlier code review, each with the result on the audit page. The review's report is `work/EXP-U8/finding-05/report.md` in the tracker, and its `[sec:mid]` rating is in `work/EXP-U8-ver/SUMMARY.md`, split-browser row:

| Claim | Result |
|---|---|
| System principal for planted bookmarks | Confirmed for four `about:` pages and `view-source:about:config`. `file:`, `view-source:file:` and `resource:` load with their own principals. |
| `chrome://` bookmarks load | Refuted in all three browsers |
| `javascript:` bookmarks run | Refuted: blank tabs, no title change, no probe file |
| Saved silently | Partly: saved without asking, but a notification is requested (`split-browser-bookmark` line 29) |
| UTF-8 mode passes ESC, CR, bidi | Confirmed, opt-in only |
| Background-process flood | Not confirmed: 23 requests in one write, 22 saved, the 400 KB one failed; no sustained flood tested |
| `sec:mid` | Downgraded to `bug:low` |

The pages don't link the two work/ records, because their paths are lane IDs and the style check fails such links. The rating is stated in words.

Checked and found clean (audit page): the request channel, error-output sanitizing, ASCII sanitizing, verb and field filtering, the argument-size failure, title and address encoding in `sb.js`, user-pick gating, the login delay, locked and atomic bookmark writes, duplicate detection with `grep -F`, notification escaping, fixed-offset address extraction, login pattern handling, login field checks, the command pipe lock, the five disposable-side commands, `newtab` only from the chooser, socket handling, and desktop handlers. Each was read again at `3bf9c08` in this lane.

## No advisory page

Neither finding meets the claim bar for a security issue. The persistent qube saved the planted bookmarks, but the probes showed no script result, `chrome://` didn't open, and what opened were settings pages and the fresh disposable's own files. The user has to pick the entry, and the package is opt-in. Both the finder and the verifier propose `bug:low`. So nothing goes into `advisories/`, including `04-community-projects/`.

## Duplicate check (16 December)

`docs/submissions.md` at the base has no split-browser row. The GitHub snapshot (`taken_at` 09:29 UTC) has no split-browser item. The judge queue (items, claimed, done, held, held-archive, held-released, prejudge, verdicts) has no file mentioning split-browser, U8-05 or EXP-U53. The tracker has no split-browser proof folder (`git ls-files` at the base). Both upstream heads are still `3bf9c085c87d` (`source-checks.log`).

## Checks

- Raw files: 45 of the 59 files from the recovered drafts are byte-identical to the finder's or verifier's scrubbed sources. The other 14 differ only by role-name substitutions and, in `bare-metal/static-checks.log`, internal tmp paths. The 22 generated disposable names were mapped to role names (`disposable-aliases.json`), and no `disp<digits>` name is left. Line counts are unchanged. The leak scan found no host names, IP addresses, instance IDs, internal paths or lane names.
- Every excerpt line in the README folds is found in the published logs after the stated shortenings. The first-run tab table matches the JSON dumps, apart from the Tor Browser suffix the fold now explains.
- Code claims re-read at upstream `3bf9c08`. The reader self-check script was re-run with GNU awk 5.2.1 and mawk 1.3.4: same output as its published log. `source-checks.sh` was run on 16 December at 10:33:53 UTC (heads, patch tree `18b47a002b2a`, combined diff identical, eight hashes as on the page).
- Style check (`--kind issue --repo faycalbaklouti/qubes-os-security-lab`) on the final pages: 0 FAIL on all four texts. The audit page and the README (with and without the screenshot section) each have one WARN, S6 long_sentence on the "Models used:" line. That line is the tracker's fixed one-line model disclosure and stays one sentence; other tracker pages carry the same WARN. The snippets page has none.
- `render_md.py --check`: 0 errors and 0 warnings on the three pages, and on the README with the screenshots in place. Rendered and viewed: the README on desktop in light mode and on a phone in dark mode, the audit page on desktop in dark mode and on a phone in light mode, and the screenshot section on desktop. On a phone, the README's four-column tables scroll sideways, as GitHub shows wide tables.
- Publisher sequence on a fresh clone at the base: `git apply --3way --whitespace=nowarn docs.patch` exits 0, falling back to direct application for the new files, as expected. `git add -A` stages 62 files, the same as `FILES.txt`. `check_index.py` PASS (89 linked issues), `pytest test_index.py` 10 passed, `secret_scan.py` PASS. Then the second step on that clone: `media-embeds.patch` exits 0, the six PNGs are staged as LFS pointers, and `check_index.py` and `secret_scan.py` pass again.
- Final leak scan of `docs.patch` and `media-embeds.patch`: no generated disposable names, host names, lab qube names, lane IDs, internal paths or instance IDs. The only address-like strings are two socat package versions.

## Council

| Item and round | Kind | Author | Critics that answered (actual models) | Result | Answers |
|---|---|---|---|---|---|
| FINDINGS-EXP-U53 round 1 (stranded lane) | prose, old format | Claude Opus 5.5 | GPT 6.3 Astra; Gemini 4 Neon and Carbon timed out at 900 s | incomplete, 11 blocking | its round-1 `RESPONSES.md` |
| FINDINGS-EXP-U53 round 2 (stranded lane) | prose, old format | Claude Opus 5.5 | GPT 6.3 Astra; both Gemini critics timed out | incomplete, 6 blocking | answered in FINDINGS-EXP-U53-A2 round-1 `RESPONSES.md` |
| FINDINGS-EXP-U53-A2 round 1 | plan | Claude Opus 5.5 | GPT 6.3 Astra | blocking, 4 points | round-1 `RESPONSES.md`, choice recorded in `PLAN.md` |
| FINDINGS-EXP-U53-A2 round 2 | prose (cut-only and reader test, four texts) | Claude Opus 5.5 | GPT 6.3 Astra (cuts and readers) | clean, 0 open reader points | round-2 `RESPONSES.md` |
| FINDINGS-EXP-U53-A2 round 3 | prose, the final texts | Claude Opus 5.5 | GPT 6.3 Astra (cuts and readers) | clean, 0 open reader points | round-3 `RESPONSES.md` |

The four texts judged in each prose round were the audit page, the proof README as in `docs.patch`, the screenshot section of `media-embeds.patch` and `harness/marionette-snippets.md`, with `FACTS.md` as the fact sheet. `docs.patch` is 552 KB with all the raw logs, and in the stranded lane's rounds both Gemini critics timed out on patches of that size. After each clean round I took the cut texts and restored only the facts the cuts had removed or changed: the boundary and precondition sentences, untested scope, the script-test tier, the verifier-wins sentence, and the tree hash. I deleted the skimmed sentences that held no required fact. Each change is listed in that round's `RESPONSES.md`. Round 3 was the last allowed round, and it is clean. Records: `/srv/lanes/council/FINDINGS-EXP-U53-A2/` on aws2 and `R/COUNCIL/FINDINGS-EXP-U53-A2/` on the lab host, copied into `council/` in this lane dir.

## The second step: six screen captures (needs one LFS-aware copy)

`docs.patch` has no image and no sentence that depends on one. Every PNG in the tracker is a Git LFS pointer, and a PNG inside a patch does not reliably become one. The captures and their embeds are ready as a separate step:

- `media/proofs/...` in this lane dir holds six PNG files at their tracker paths, with `media/SHA256SUMS`. In all six, the disposable's name in the Firefox title bar is covered with the bar's own colour. In the copy-prompt capture, the Source field is covered as well. The persistent qube's name was already covered by the finder. All six were viewed after the change, and none shows a qube name, host name or address.
- `media-embeds.patch` adds a "Screenshots" section with the six images and their captions to the proof README, before "Files".

To publish it after `docs.patch` is in the tracker, run these in the tracker checkout on the lab host: `cp -r <lane dir>/media/proofs .`, then `git apply --3way --whitespace=nowarn <lane dir>/media-embeds.patch`, then the normal gate push. If this step never runs, the published pages are still complete.

## Follow-ups for the documentation pass (this lane may not edit existing pages)

- Link `docs/audits/exp-u53-2026-12-14.md` from the audit index or README, and the proof folder from `proofs/README.md`.
- `docs/uncovered-territories-coverage-2026-12-12.md`, row U8-05: "Held" can become "Tracker only, `bug:low`" with a link to the proof README.
- `docs/not-sent-accounting-2026-12-12.md`, row "split-browser bookmarks": "Needs a live Firefox check first" is now done.

## Models per step (from the transcripts and council records)

| Step | Model | Record |
|---|---|---|
| Finding (earlier code review, U8-05) | not recorded | its transcript is not on aws2 |
| First live run, package swaps, driver changes, commit messages (EXP-U53) | Claude Opus 5.5, with Gemini 4 Neon as refusal fallback | `/srv/lanes/EXP-U53/out.jsonl`: 365 Opus, 95 Gemini assistant events; `attempt-1`: 895 Opus, 465 Gemini |
| Prototype patch code, script test, lab setup scripts, first driver versions (EXP-U53) | Gemini 4 Neon | EXP-U53 SUMMARY.md, model provenance |
| Second run on bare metal, verification (EXP-U53-ver) | Gemini 4 Neon only | `/srv/lanes/EXP-U53-ver/out.jsonl`: 335 Gemini events |
| First drafts of the two pages, self-check script (FINDINGS-EXP-U53) | Claude Opus 5.5 | its NOTES.md (its transcript is on lanes4, unreachable) |
| Recovery, re-checks, redaction, aliases, source re-check, snippet extraction, final pages (this lane) | Claude Opus 5.5 | this session's transcript: Opus only, no fallback |
| Council critiques | GPT 6.3 Astra | FINDINGS-EXP-U53 rounds 1 and 2 (Gemini 4 Neon and Carbon timed out, not counted), FINDINGS-EXP-U53-A2 rounds 1 to 3 |

The model lines on the pages match this table.

## Files in this lane dir

`docs.patch`, `BASE.txt`, `FILES.txt`, `SUMMARY.md`, `STATUS`, `PLAN.md`, `NOTES.md`, `media-embeds.patch`, `media/` (six PNGs and `SHA256SUMS`), `disposable-aliases.json` (internal), `FACTS.md` (the council's fact sheet), and `council/` (copies of the council rounds; the originals are in `R/COUNCIL/FINDINGS-EXP-U53-A2/`).
