# DOCS-PROOFS-05-A2: 26 proof READMEs rewritten

`docs.patch` rewrites the 26 proof READMEs of the brief against tracker `main` at `4d23b1e6e3c097abe8011972e618ee30c3859ff5` (BASE.txt). It changes only those README files: no file was renamed, moved or deleted, and nothing was committed, pushed or posted. The lab tracker's `main` has moved to `c0a63342` since the base (10 commits), none of them touches these 26 files, and `git apply --check` of `docs.patch` passes there. 21 pages start from the text of the earlier lane DOCS-PROOFS-05 (Claude Fable 5.2 and Claude Opus 5.5, seven critique rounds), moved onto today's `main` and checked again. The five pages that changed on `main` after that lane's base (desktop-entry, Windows #20, #21, file sender, qrexec #256) were rewritten from their current versions.

Every page now opens with what was shown, then the state of the upstream item and, where the PR was revised, a link to the newer record its description links. Then come the result table, the raw logs, how it was tested, the environment and what was not covered.

## Checks

| Check | Result |
|---|---|
| Fact guard against `main` (every fenced block, models section, number, hash, code span and URL of the old page; every relative link resolves) | no lost fact. Fences differ only in the two hand-written command sketches of #257 and #262, whose lab names became `<ALL_CAPS>` placeholders. Code spans that are gone are lab qube names, globs written out as the real file names, or strings now said in words (details in `checks/`). The remaining "numbers" hits are comma artifacts of `6.18.66-2,` and `#11352,` |
| Protected models sections | byte-identical to `main` on the 5 pages that have them |
| Incoming anchors | only `#what-is-tested` and `#versions` of the forwarding page are linked (by `startup-shutdown-counts.md`); both headings kept, its `--check` passes |
| `render_md.py --check` | 0 errors on all 26; 2 warnings (see below) |
| `style-check --kind issue` (`--sec` on 7 pages) | 0 FAIL outside the protected sections on all 26; the grounds check passes on the 7 `sec` pages. Main's versions of the five pages with protected sections had 2, 1, 5, 2 and 1 FAIL outside them; the protected FAIL counts are identical on `main` |
| Tables at 390 px (Playwright, folds closed and open) | every visible table fits except ValidateParser, 2 px; examples main -> now: Windows #19 903 -> 0, ValidateParser 890 -> 2, #712 601 -> 0, #256 401 -> 0, Windows #21 351 -> 0, #9582 324 -> 0 |

## Council

| Round | Patch (sha256) | Critic | Result | Outcome |
|---|---|---|---|---|
| 1 | `a6304d76` | GPT 6.3 Astra, cut pass and reader test | clean, 0 open reader points | 34 cuts: 23 applied, 4 applied with a change, 7 rejected with the reason; three reader questions answered with new wording (#709, #262, forwarding) |
| 2 | `e6b59310` | GPT 6.3 Astra, cut pass and reader test | clean, 0 open reader points | 36 cuts applied, one taken back (#261 "in length"); two reader questions answered with new wording (#262, RemoteVM) |
| 3 | `b1400c8d` | GPT 6.3 Astra, cut pass and reader test | clean, 0 open reader points | 43 cuts: 38 applied as written, 5 rejected (two after the check pass showed a new warning); no new author wording after this round |

The answers to every point are in `COUNCIL/DOCS-PROOFS-05-A2/round-1/RESPONSES.md` to `round-3/RESPONSES.md` on the lab host. Each round also reviewed the author's edits made after the previous one (#707 KSM clause after round 1; the parenthesis rewrites on forwarding and #256 after round 2). After round 3 the pages changed only by its cut text or by keeping text it had reviewed. The final `docs.patch` has sha256 `1cb9742a9f3da41f2a973c129f4cb1600e9c9108746b543951ac7a4a52c23b8e`.

One slip in the material given to the critics: `CONTEXT.md` said round 1 applied 26 cuts; the round 1 table has 23 applied, 4 with a change and 7 rejected. The lane copy of `CONTEXT.md` is corrected.

## Files in this lane dir

- `docs.patch`, `BASE.txt`, `FILES.txt` (the 26 changed files).
- `renders/<folder>/`: `desktop-light-before.png`, `desktop-light-after.png` and `phone-light-after.png` for each page.
- `PLAN.md`, `CONTEXT.md` (what the critic was given), `RESPONSES-round-1.md` to `RESPONSES-round-3.md` (copies of the answers in `COUNCIL/DOCS-PROOFS-05-A2/`).
- `checks/`: the final output of the guard, `render_md.py --check` and `style-check` for every page (`checks-final.txt`), the table measurement of the final renders (`checks-tables-final.txt`, `tables.json`), and the two scripts (`guard.py`, `measure_tables.py`).

## Skills

skills loaded: clear-human-communication, qubes-description-quality, qubes-submission-council 2026-12-18T03:05Z; qubes-code-quality 2026-12-18T04:11Z (read; no code changed). No context compaction happened in this session.

## What changed per page

| Page | Change |
|---|---|
| agent-linux 705 | title marks the earlier head `64d6fd7d`; status: revised on 16 Dec to `f63ea85c`, PR links the `705-v3` record; Result heading; second stock run in active form |
| agent-linux 706 | title marks the PR closed; closure in its own paragraph; Result heading; long table header moved to a sentence |
| agent-linux 707 | title marks `584cd300`; status with the v3 record's statement that the drop-in bytes are unchanged; narrower table |
| agent-linux 709 | title marks `594b7e6f`; status: the revision ships the same `mount-dirs.sh` change, only the unit test was written again; table rows shortened, strings below |
| agent-linux 710 | title marks `a70960a7`; lead starts with what the net qube took; status: revision changes the rule files further and has its own live runs |
| agent-linux 711 | title marks `672cdac4`; lead split; status: reworked change with its own bare-metal runs; reset string moved below the table |
| agent-linux 712 | title marks `ba4c3a6e`; security grounds first (kept); status: reworked change with its own runs; table cells shortened, key paths and messages in the list below |
| dnat-dns 9582 | the hold is dated (13 Dec, still on 18 Dec); Result heading |
| forwarding | title says the fix was not sent and why (new upstream items only for security fixes); hash table and must-keep table narrowed, numbers in a list below; anchors `#what-is-tested` and `#versions` kept |
| ipv6-meta-l4proto | security grounds first, as in #714 (`[sec:low]`); status: #714 rewritten with the same tree, links its v3 record |
| ipv6-nexthdr-padn | same grounds and status; pointer to the correction in advisory 24; the three rule sets above the table |
| qopen long path | lead narrowed (a long path alone leaves no stray file); finding and test models named |
| qubes-open desktop entry | the 16 Dec page merged with the grounds-first lead (#715 `[sec:mid]`); the PR's changed lines checked against `fix01-main.patch`; closing lines after the protected section |
| agent-windows 19 | title marks `4a00bf6d`; status: revised to `f4d2d685`, `19-rev` record; windows-utils#11 revision changes only two comments |
| agent-windows 20 | grounds as in the PR description; status: approved head unchanged, a rewritten commit was tested but not pushed; "Administrator account" replaced by the observed window title; KSM sentence restored; duplicate "Who did what" section removed |
| agent-windows 21 | grounds first; status with omeg's proposal of 14 Dec and the unanswered reply of 16 Dec; qubes-issues#11364 also links the page; strings moved below the table |
| file sender | the earlier lane's text (corrected to the log), the issue's state and the test packer link; protected section kept; closing lines after it |
| qrexec 256 | title names the PR; lead with the results; pushed head `d5d078f1` named, tests ran on `a4bc35d6` with the same tree; KSM state from the run log; stock and reverted columns merged; per-test table became a list |
| qrexec 257 | title marks `3f4e0451`; status: the v3 record says the retry code is unchanged |
| qrexec 259 | title marks `5bd47686`; status: reworked fix with its own run of 16 Dec |
| qrexec 261 | title marks the PR closed; lead narrowed to what was run; status with the reason for the closure; visible correction of the long-command-line claim |
| qrexec 262 | title marks `b63afa9a`; status: the revision checks rules with the parser and leaves the file mode; build and shebang rewrite in order; table narrowed |
| assume-yes | Result heading; the command above the table; restored-file sentence |
| RemoteVM | title marks the first version of #263; status with the two-commit split of 16 Dec, the 14 Dec record and the v3 record; must-keep and unit-test tables narrowed, commands listed below |
| ValidateParser | review date; table header and linter name moved out of the table |
| qubesdb 88 | title marks `d6b5e283` and says dom0 limits its copy; status: reworked change with its own run of 16 Dec |

On every page: the model line names the test model from the records, "page text by", and the closing lines come after any protected models section.

## Facts corrected, with sources

| Page | Correction | Source |
|---|---|---|
| 705, 707, 709, 710, 711, 712, win 19, 257, 259, 262, qubesdb 88 | each PR was revised on 16 December 2026 and now links a newer record: heads `f63ea85c`, `72e69b71`, `221408ce`, `b6348647`, `2a8ef7c4`, `4545eea0`, `f4d2d685`, `c80c53b5`, `abf969b7`, `683dcd65`, `f1716f16` | GITHUB-SNAPSHOT of 2026-12-18T02:33:20Z (heads, body links); JUDGE-QUEUE `done/RESUBMIT-V3-*` notes (push times, trees) |
| 707, 709, 257 | what the newer record says about the change tested here (drop-in bytes, shipped script, retry code) | `707-v3`, `709-mount-dirs-v3`, `257-v3` READMEs |
| 710, 711, 712, 259, 262, 88 | the revisions changed the code; the newer records have their own live runs | the newer READMEs |
| 262 | the revision no longer changes the file mode | `262-v3` README ("The file mode, which this version leaves as it is.") |
| ipv6-meta-l4proto, ipv6-nexthdr-padn | #714 is tagged `[sec:low]`; its commit was rewritten with the same tree `ed6659f6` and links `714-ipv6-l4proto-v3`; first paragraphs carry the grounds of the PR description | snapshot (title, body); `714-ipv6-l4proto-v3` README; done note `RESUBMIT-V3-core-agent-linux-3-PR-714` |
| 261 | closed without merging on 16 Dec 11:28 UTC, comment 7769015955 | `docs/submissions.md`; done note `RESUBMIT-V3-core-qrexec-2-PR-261` |
| 261 | the claim "long dom0 -> qube command lines already work on stock" is refuted: the 12 Dec run used `qvm-run`, which sends the command on stdin; `qrexec-client -d` with a 5013-byte command line made the target's daemon exit | `261-v3` README |
| 256 | pushed head is `d5d078f1` (signed, tree `561e65a3`), not `a4bc35d6`; the tests ran on `a4bc35d6` with that tree | done note `RESUBMIT-V3-core-qrexec-PR-256`; `unit-tests/ci-summary.txt` and log headers |
| 256 | KSM was off during the run | `e2e/run.log` line 1 (`KSM run=0`) |
| 715 desktop entry | the PR's changed lines equal `fix01-main.patch` | snapshot diff `QubesOS__qubes-core-agent-linux__715.diff` compared with the patch in the folder |
| win 20 | the cmd.exe window is described by its observed title (`Administrator:`), not as an "Administrator account"; the approved head `5c563688` is still the PR head and the rewrite record's commit was not pushed | the capture `pr20-before-stock-final/screen.png`; the PR description; snapshot; held note `RESUBMIT-V3-core-agent-windows-PR-20-revision` |
| win 20 | "No KSM in dom0" restored | the original record, commit `65c53602` (removed on republish in `6caa564d7`) |
| win 21 | the PR author's reply of 16 Dec (comment 7762764878) with no answer by 18 Dec | snapshot comments |
| file sender | #11405 is open and links the test packer page | snapshot body |
| forwarding | since 14 Dec new upstream items are opened only for security fixes, which is why this fix is not sent | held note `EXP-U27-ver-forwarding-waits-for-firewall-pr`; lane brief |
| test models | Claude Opus 5.5 ran the tests of 705, 707, 709, 710, 711, qrexec 256-262, qubesdb 88, win 19-21, the long-path record; 712 names Gemini 4 Carbon and Claude Opus 5.5 | `RESUBMIT-ATTRIB/attribution-v1.json` (session counts, share 1.0); `EXP-U12-ver` and `EXP-U27` summaries; newer records' model sections |
| 706 | tests by Claude Opus 5.5 | inferred: the folder's build tag `l4pr706` and qube names place it in the L4 lane, whose transcript is all Claude Opus 5.5 in the attribution file |

## Not verified, kept or worded with care

- #709: which file blob `62c58926e67f` (named in `709-mount-dirs-v3`) is. The PR commits are not in the lab's upstream clone, so the page only says what that record says: the revision keeps the tested `mount-dirs.sh` change and rewrites only the unit test.
- #712: the model of the 12 December test. The attribution file names Claude Opus 5.5 for the session that produced the folder (1 message) and Gemini 4 Carbon for the lane's other sessions (488 messages, the PR edit at the same minute). The model line names both and says the records name both.
- #706: the test model is inferred from the L4 lane (build tag `l4pr706`, qube names), not named for the PR in the attribution file, which covers open items.
- The IPv6 records and the assume-yes and ValidateParser drafts: the model of some steps is in no record; the pages say "a model that no record names".
- #20: the KSM state comes from the original record of 12 December (`65c53602`), which the republish of 16 December dropped; it was not measured again.
- Everything the newer records say about the revisions (same bytes, same trees, their own runs) was taken from those records and the queue's done notes, not re-derived from git.

## Style-check and render warnings

`style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`, with `--sec` on the seven pages whose upstream item is `sec` (712, desktop entry, Windows 20 and 21, RemoteVM and the two IPv6 pages): 0 FAIL outside the protected models sections on all 26 pages. The grounds check passes on all seven.

- FAIL inside the protected `<!-- models: -->` sections (desktop entry 23, Windows 20 20, Windows 21 12, file sender 24, #256 31): model names, lane and run IDs and lane paths that the pipeline writes. The brief keeps these sections byte for byte, so they are exempt. The same FAILs are on `main` already.
- W11 identifier density (about 115 sentences on 23 pages): these sentences carry the exact package names, file names, hashes, rules and commands a reader has to find in the logs, many moved out of table cells so the tables fit a phone. The brief keeps these facts exactly.
- S6 long sentence on the `Models used:` lines (10 pages): the line lists the steps and their models, as the checker's own model-line rule asks.
- W5 "seamless" (Windows 19, 20, 21): the name of the Qubes Windows Tools GUI mode.
- `models-line` on desktop entry, Windows 20 and #256: these three pages already ended with the sentence form of the disclosure, which is kept; on a proof page the per-step list is where it belongs.
- `render_md.py --check`: 0 errors on all 26. Two warnings: a 531-character row inside the protected models section of #256, and link markup in a RemoteVM table cell that renders as a short link.
- Tables at 390 px: every visible table fits except ValidateParser, 2 px over (visually complete). The six per-run tables of the forwarding page are printed by `tools/f2-readme-tables.py`, stay unchanged and are folded.

## Follow-ups outside this lane

- `proofs/QubesOS__qubes-core-agent-windows__20-rewrite/README.md` says the rewritten commit `ab69bc76` was pushed to the PR. The held note `RESUBMIT-V3-core-agent-windows-PR-20-revision` (16 Dec 10:23 UTC) says nothing was pushed, and the snapshot of 18 Dec still shows head `5c563688`. That page should say the commit was prepared but not pushed.
- The protected models sections carry lane IDs, run IDs and lane paths (`EXP-U12`, `JQ11-U11`, `SEC-KIND-SWEEP-20261214`, `/srv/lanes/...`). The pipeline that writes them could leave these out of public pages.
- A sentence-form disclosure on three pages and the bare form on the rest: if the tracker wants one form on proof pages, `models_step.py` or a rule could set it.

## Models

| Step | Model |
|---|---|
| page text of the 21 pages carried over: writing (earlier lane DOCS-PROOFS-05) | Claude Fable 5.2 and Claude Opus 5.5 (that lane's notes: 62 README edits by Fable 5.2 and 96 by Opus 5.5 in its first attempt, later sessions on Opus 5.5) |
| page text: this revision of all 26 pages (fact checks, status lines, the five pages changed on `main`, table work, the edits after each council round) | Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`, provider anthropic; the writer gate chose it because Fable was unavailable: `family.note`; no refusal fallback ran in this session) |
| text review, earlier lane | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (COUNCIL/DOCS-PROOFS-05 rounds 1 to 7) |
| text review, this lane | GPT 6.3 Astra (COUNCIL/DOCS-PROOFS-05-A2 rounds 1, 2 and 3: cut pass and reader test each) |
| renders and checks | `render_md.py`, Playwright, `style-check`, this lane's guard and table scripts |

The closing `Models used:` line of each page names the test models from the run records, the page text by Claude Fable 5.2 and Claude Opus 5.5 (Claude Opus 5.5 only on #256, whose page the earlier lane never wrote), and the text reviewers above. `council.py` ran with `--author anthropic/claude-opus-5-5`, the model this lane ran on, instead of the `claude-fable-5-2` in the brief.
