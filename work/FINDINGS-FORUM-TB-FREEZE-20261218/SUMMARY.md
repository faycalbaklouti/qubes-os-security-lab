# FINDINGS-FORUM-TB-FREEZE-20261218: tracker pages for the Tor Browser preloaded-disposable freeze report

## Result

`docs.patch` adds 100 new files to the tracker and changes none, on base `b5d45c955ac5503df401991eb4f241b375e48c81` (BASE.txt, FILES.txt):

| Path | Files | What it is |
|---|---|---|
| `proofs/whonix__tor-browser__preloaded-disposable-freeze/` | 95 | the finder's checked proof folder, published as it is: same SHA-256 for all 95 files as the lab copy |
| `proofs/whonix__tor-browser__preloaded-disposable-freeze-amd-zen5/` | 4 | the verifier's 20-start AMD Zen 5 batch (3 raw files, two names replaced reversibly) and a README written here |
| `docs/audits/tor-browser-preloaded-freeze-2026-12-18.md` | 1 | the audit notes page |

The audit page says what was reported (with links to Whonix forum topic 23768 and the Qubes forum post 44428/189). It gives what was tested and at what rates, with the Tor Browser, Firefox ESR and Debian counts apart and the 95 % bounds on 69 and 30 starts. It says that no freeze, root cause or responsible project was found, so nothing went upstream. It also covers what the second check corrected (the verifier's counts win), what the capture kit collects and redacts (linked into the proof folder), the three side findings as tracker notes, what was checked and found clean, what wasn't tested, and what was audited at which versions. The forum reply draft is not in the patch.

Council: round 2 is clean, and the shipped texts are byte-identical to its inputs. Nothing is queued; the publisher applies docs.patch.

## Findings

| Finding | Verdict | Tag | Page section | Source files |
|---|---|---|---|---|
| Tor Browser 16.0.4 sometimes starts frozen in a preloaded Whonix-Workstation disposable | not reproduced: 0 frozen in 116 starts on the first machine (69 preloaded Tor Browser in Whonix, 4 preloaded Tor Browser in Debian 13, 4 preloaded Firefox ESR in Whonix, 39 normal Tor Browser in Whonix), 0 in 20 preloaded starts on the AMD machine | none | Findings, What was tested | finder `logs/*.jsonl`, `rates.md`, README; verifier `amd1bm-logs/`, VERDICT.md check 1 and 4, VERDICT-R2.md check 1 |
| Hypothesis 1: start-up race in this build | not testable without a stack from a frozen browser; the capture kit can get one | none | Findings, The capture kit | finder SUMMARY "Result"; proof README "Capturing the freeze" |
| Hypothesis 2: sdwdate steps the clock back just before launch | tested only with steps after the start, without reproducing: 17 of 30 Tor Browser starts with Tor had a backward step 1 to 49 s after the start, and 24 normal starts had manual steps; no counted start had a backward step before the start (my recount) | none | Findings, What was tested, Not tested | `logs/*.jsonl` `detect.clock.sdwdate`, recount in notes/FACTS.md |
| Hypothesis 3: software rendering or letterboxing against the resize | tested without reproducing (C3, C4, both screen sizes, a resize in every start) | none | Findings, What was tested | `logs/C3-*.jsonl`, `logs/C4-*.jsonl`, `rates.md` |
| An empty monitor layout turns every output of a qube off | seen in qubes after the test's own call without input (26 of 28 starts got a 510x130 window, all responsive); the dom0 path in qvm-start-daemon 4.3.36 is code reading only | `bug:low`, proposed here | Tracker notes | `logs/superseded-empty-layout/`, proof README "Side observations"; qubes-core-admin-client v4.3.36 `qvm_start_daemon.py` L571-574 and L604-618 (same on `main` 5045a7b); qubes-gui-agent-linux v4.3.21 `qubes-set-monitor-layout` L39-41; VERDICT.md check 5 |
| tb-updater 48.5-1 in disposables fails without `/var/cache/tb-binary/.cache/tb`, and preloading aborts | seen in the lab setup; fixed upstream in Kicksecure/tb-updater 11f6c913 (24 Nov, first in 48.6-1), so nothing to send | `bug:low`, proposed here | Tracker notes | finder notes/NOTES.md, `scripts/setup/fix-cache.sh`; tb-updater 48.5-1 `usr/libexec/tb-updater/dispvm` L114-116; VERDICT.md check 5 |
| privleapd killed by its watchdog at unpause | 2 of 53 preloaded Whonix starts on the first machine, 5 of 20 on the AMD machine, none in one 200 s pause test, so a race and not every unpause | not ours: QubesOS/qubes-issues#11264, open, filed by someone else | Tracker notes | `logs/*.jsonl` `unpause_watchdog_t`, `logs/watchdog-after-pause-200s.txt`, AMD JSONL runs 10, 11, 15, 18, 19 |
| Claims of the first record that the second check corrected (9 rows) | the verifier's counts are used on the page and in both proof folders | n/a | What the second check corrected | VERDICT.md blocking items 1 to 5 and non-blocking 6 and 9; VERDICT-R2.md; finder SUMMARY "Changes after the verifier" |
| Checked and found clean: the detector on a synthetic freeze, the kit live and in the 24-case harness, the duplicate search | as on the page | n/a | Checked and found clean | `capture-kit-validation/`, `dup-check.log` |

No finding is a security issue, so no advisory page: the freeze stays inside one disposable, and the side issues are reliability bugs that no other qube triggers. The two `bug:low` tags had no separate priority review, because neither note goes upstream; the page says so.

## What I checked myself

- I recounted every number on both pages with my own script, from all 116 counted JSONL records and the 20 AMD records; all match (notes/FACTS.md).
- I read the code at the tagged versions: qubes-core-admin-client v4.3.36 (57a4b6c6), qubes-gui-agent-linux v4.3.21 (a7528d15), tb-updater 48.5-1 (386ce007) and 11f6c913, and qubes-core-admin v4.3.53 (16d5a733) `get_feat_preload_max`. That last one backs the workaround note: the dom0 value wins for the default disposable template.
- QubesOS/qubes-issues#11264 is open and was filed by someone else (one anonymous API call).
- The report text comes from the finder's fetch of the Whonix topic (10 Dec first post, Patrick's reply) and of the Qubes forum post 189 (18 Dec).
- Proof folder: 95 files with the same SHA-256 as the lab copy. None is ignored by `.gitignore`, and none is an LFS path. The scan found no lab host names, IP addresses, instance IDs or secrets. Its one hit, `e2e1`, sits inside a boot_id hex string.
- AMD logs: `e2e-tbfver-dvm` became `ws-dvm` and `amd1bm-preload-p30-1200` became `amd-preload-p30-1200` (20 times each in the JSONL, also in the file names). The mapping is reversible, and nothing else changed.
- docs.patch applies cleanly on BASE in a temporary index, and all 100 blobs equal the clone's files, including one empty log file.

## Checks and warnings

- style-check `--kind issue`:
  - Audit page: 0 FAIL, 1 WARN. S6 flags the disclosure sentence, which has to stay one sentence by the disclosure rule.
  - AMD README: 0 FAIL, 1 WARN, the same S6 on its disclosure.
  - Finder README: 0 FAIL, 2 WARN, published unchanged by instruction. W11 is the file list of `scripts/`, S6 the disclosure, both as the finder reported.
- render_md.py `--check`:
  - Audit page and AMD README: 0 errors, 0 warnings each.
  - Finder README: 0 errors, 5 warnings for code blocks without a language, left unchanged because the record stays as checked.
- I looked at desktop light and dark and phone renders. The tables read well on desktop; on phone the wide tables scroll sideways, as on the other audit pages.
- The first draft of the page failed style-check on two links into the mirror's lane folder (the lane ID counts as internal) and on a KSM mention outside a timing sentence. The page now links the mirror index, `../../work/README.md`, as other audit pages do, and the KSM sentence states the timing reason.

## Council (item FINDINGS-FORUM-TB-FREEZE-20261218, prose, author anthropic/claude-opus-5-5)

- Artifacts: the two new pages. docs.patch, notes/FACTS.md and notes/PLAN.md went in as context. The finder's 95 files are the verified record and must stay byte for byte, so cut passes don't apply to them.
- Round 1: GPT 6.3 Astra did the cut and reader passes. Result clean; the reader restated both leads. RESPONSES.md answers all 34 + 16 cuts:
  - 4 rejected because they changed the meaning.
  - Possessives on program names undone (W12).
  - One sentence deleted that the reader would skip.
  - 3 facts added from the reader's questions: the 25 % CPU cap can't trigger the CPU test; a late profile copy can come after the 20 s window; no backward clock step was tested just before the launch.
- Round 2: GPT 6.3 Astra again, clean. All 26 + 8 cuts rejected with reasons in RESPONSES.md. Several would break a statement or a check (for example "All counted steps came after launch" is false for one forward step, and dropping the KSM timing clause fails style-check). The rest only reword. The shipped texts are the round-2 inputs (SHA-256 bf5375c1... page, 69cf9554... AMD README, 6816ff4f... docs.patch).
- Records: `COUNCIL/FINDINGS-FORUM-TB-FREEZE-20261218/round-{1,2}/` on the lab host, RESPONSES.md in both (hashes checked).

## For the orchestrator and the publisher

- Apply docs.patch with plain `git apply` (whitespace=warn). It warns about trailing whitespace on 4 lines of two verbatim logs (`capture-kit-validation/kit-test-output.txt`, `dup-check.log`). Those lines belong to the checked record, so don't use `--whitespace=fix`.
- The lab-data mirror already holds the forum reply draft at `work/FORUM-TB-FREEZE-20261218/drafts/forum-reply.md`. It was mirrored before this lane started, and docs.patch neither adds nor links it. Since the brief says the draft is for the user to post, the mirror may want to skip that lane's `drafts/`.
- Once published, the reply's `PROOF_URL` is the permalink of `proofs/whonix__tor-browser__preloaded-disposable-freeze/README.md`.
- Still open from the finder and verifier lanes, not touched here: the forum reply's disclosure clause (VERDICT-R2 non-blocking 1) and the kit's 4 non-blocking follow-ups (VERDICT-R2 non-blocking 4).
- Index links to the new page and folders (README.md, docs indexes) are for the documentation lanes.
- The clone's base moved from d6eb3d68 to b5d45c95, the lab tracker HEAD at 18:10Z, because that commit mirrors VERDICT-R2.md. The patch adds files only.
- Incident: an apply test in a git worktree started pulling LFS objects (1.4 GB on aws2) and failed on a smudge error. I stopped it and removed it within minutes, then redid the test in a temporary index. Nothing on the lab host was touched.

## Duplicates

Nothing in this lane becomes a PR, issue, comment or mail, and nothing is queued. At b5d45c95 the tracker had no proof folder or audit page for this report. I searched `proofs/` and `docs/audits/` and ran `git grep` for the topic and the folder names; only the lab-data mirror had copies.

## Models

| Step | Model |
|---|---|
| Reproduction attempt, scripts, capture kit and the main proof README (finder lane) | Claude Opus 5.5; three sessions, 604 + 289 + 74 assistant turns, all Claude Opus 5.5 (anthropic and ai-gateway-anthropic routes), per the verifier's transcript audit in VERDICT-R2.md |
| Verification of the records in two rounds, the 20-start AMD batch, the kit filter test (verifier lane) | Gemini 4 Neon, 100 % of turns per its SUMMARY.md |
| Kit code reviews | GPT 6.3 Astra (rounds 1 to 3), Gemini 4 Neon (round 4, after GPT 6.3 Astra returned an empty answer) |
| This lane: reading the records, recount, proof-folder copy and AMD log scrub, both new pages, checks, notes, this summary | Claude Opus 5.5; all 84 assistant turns counted in `out.jsonl` when this summary was written ran on `anthropic/claude-opus-5-5`, with no fallback |
| Critique of this lane's pages (council rounds 1 and 2, cut and reader passes) | GPT 6.3 Astra. Some of its round-1 replacement wordings were taken; each is listed in round-1/RESPONSES.md |

No Gemini model wrote any text in this lane. The page's disclosure line names the writers and reviewers above.

## Cleanup

After delivery I deleted the local tracker clone (`/srv/lanes/FINDINGS-FORUM-TB-FREEZE-20261218/tracker`, 1.6 GB with the LFS objects the stopped worktree had pulled), the scratch copies in `src/` and `render/`, and my own files in `tmp/`. The harness folders in `tmp/` stay. Nothing else was started, and no VM, lab or remote process is left.
