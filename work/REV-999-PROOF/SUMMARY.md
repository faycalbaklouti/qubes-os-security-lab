# REV-999-PROOF: proof folder of QubesOS/qubes-core-admin#999 rewritten by Claude Fable 5.2, final edits by Claude Opus 5.5

Folder: `REV-999-DEDUP/proof-for-publish/QubesOS__qubes-core-admin__999/` on the lab host, rewritten in place. It
equals this lane's working copy file for file (58 files, sha256 lists in `snap/delivered.sha256` and
`snap/remote-after.sha256`). Nothing was pushed, posted or published by this lane, and it started no VM, build or lab
job.

Council: clean in round 9 (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon; 0 blocking points). The delivered README is byte-identical to the round 9 input (sha256 compared). Delivered to the lab host on 15 Dec at 10:54 UTC.

## Files

| File | What changed |
|---|---|
| `README.md` | Written again from the logs: security grounds and result first, then conditions and limits, result table with two log excerpts, reproduce, regression checks, unit tests and lint, what ran, not covered, changes to the published logs. 9,725 -> 21,603 bytes. The H1 now ends with `[sec:mid]`, the tag of PR #999. |
| `traces.md` | Intro, the four fold summaries, the `#` comment lines and the two hand-written `#####` headings inside the folds, two notes in the regression fold, the model line. Every command line and every log line is unchanged. The code fences are marked `text`. The three hand-written whole-suite lines became two `#` comment lines plus the two pytest summary lines, byte for byte from the suite logs. |
| `backport-equivalence.txt` | Three prose lines (one more accurate, one split in two, American spelling). The git output below them is unchanged (checked with diff). |
| `logs/live/journal-traceback-2-after-patched.txt` | New. The one traceback of the patched run's qubesd journal with the two lines before it, cut from the raw journal through the earlier lane's own `sanitize.py`. It backs the sentence that explains the `Traceback: 1` count. |
| `logs/unit/full-suite-failure-reasons.txt` | New. The counted exception lines of the two full whole-suite outputs (raw logs of the earlier lane, same sanitizer). It backs the sentence on why 50 storage tests fail in the container. |
| `logs/probe-revision.txt` | New. Output of four read-only git commands (run in the earlier lane's checkout) that show `8369478a`, the revision the timer probe ran on, has the same `qubes/firewall.py` and `qubes/vm/mix/net.py` blobs as the final commit. |

The other 52 files (logs, scripts, patches) are byte-identical to the originals: `sha256sum -c` against the checksums
taken before the first edit, 52 of 52 OK (`checks/unchanged-52.txt`). File names did not change. The three texts as
they were before this lane are kept in `before/`.

For the judge:

- The queue item's `planned` list does not name the three new files, because the brief allowed one new key and
  nothing else. They are part of the folder and are linked from the README.
- The PR description (`REV-999-BODY/body.md`) builds its folds from this folder's logs with `build_body.py`. Its
  summary asks to re-run that script against the published folder and compare. The 52 logs it can quote are unchanged,
  and the three new files have not changed since 14 Dec. Only README.md and traces.md changed on 15 Dec.
- The model line of this page and the one in `REV-999-BODY/trailer.md` now agree on the shared steps (finding,
  verification, patch, code review). Their "text" and "text review" parts differ, because each names who wrote and
  reviewed that text.

## What changed on 15 Dec (this session)

The lane's first run (14 Dec) wrote the folder and ran council rounds 1 to 4. Round 4 ended with one valid critique,
and three resume attempts failed on provider errors before any work. This session:

- Checked that the lab-host folder was still the 14 Dec delivery (58 of 58 checksums).
- Corrected the `Models used:` line in README.md and traces.md. It said "finding by an unrecorded model". The
  project's attribution record (`RESUBMIT-ATTRIB/attribution.json`, item QubesOS/qubes-core-admin#999) names the
  finding (Gemini 4 Carbon, 1 Dec), the earlier verification (Kimi K3 on 1 Dec, Claude Opus 5.5 with the first proof
  folder on 12 Dec) and the one unrecorded part: the PR's original commit, of which three changed lines of
  `test_006_auto_expire_rules` are in the final commit (compared in the patch and in the snapshot's PR diff).
- Ran council round 5 (clean) and applied its accepted non-blocking points: 11 sentences in README.md, one in
  traces.md, and the model line in both. One of them fixes a wrong word in traces.md ("third stock run" for the second
  one). Another says in "Reproduce" that `run.sh` swaps the `qubes-core-dom0` package in dom0.
- Round 6 (one blocking point: "when it starts" could mean the qube) and round 7 (clean) were run by Fable 5.2. Their edits stayed local until this session delivered them.
- The writer gate moved the lane from Claude Fable 5.2 to Claude Opus 5.5 at 10:16 UTC, because Fable 5.2 access is constrained. Opus 5.5 then made the last edits. It applied five optional round 7 points: the suspend limit is now marked as a code inference, plus the backport bullet's subject, "its count of three callback errors", qubesd as the actor in check 5, and the model line "text by Claude Fable 5.2 with final edits by Claude Opus 5.5" in both pages.
- Round 8 had one blocking point. When the H1 is passed as `--title`, style-check FAILs because the tag is missing. The brief's command (no `--title`) passed, and none of the 315 tracker proof READMEs carries a tag. Fixed anyway: the H1 ends `[sec:mid]`, the same tag as PR #999. The check gives 0 FAIL with and without `--title`. Opus 5.5 applied seven non-blocking points: title parallelism, the lead's actor, a comma, the stock-run sentence, check 4 (verified with `grep -c`: 3, 3 and 0 callback errors in the three journal excerpts), "both tags", and no possessive on asyncio. Opus also corrected the round 7 record.
- Round 9 was clean. Its optional points are answered in round 9's `RESPONSES.md` and not applied, so the page ships as reviewed.

## Facts checked, and what was wrong before

Every number, hash and version in the README was checked against the published logs, and the published logs against
the raw logs of REV-999-DEDUP (its sanitizer re-run on the raw files gives the published files byte for byte; it
drops no line). A scripted check confirms that every backticked string in the README's prose occurs in the folder's
logs or scripts, except code names and commands. On 15 Dec the main numbers were checked again by grep against the
logs (`factcheck.sh`): the pings and QubesDB entries 8 s after expiry in all three runs, 97 s, the first samples
without the rule (+0.02 s and +0.09 s), the 60, 300 and 600 s checks, the three callback errors per stock run, the
journal summary counts, the unit, suite, coverage, lint, release and #1036 results, the repository check, the
checksums and the package swap.

Corrections against the earlier README:

- The whole-suite failures: the old text said the 50 tests "need loop devices and btrfs". The full output shows
  missing `mkfs.btrfs`/`mkfs.xfs`/`mkfs.ext4` (37 on main), a missing `/usr/lib/qubes/create-snapshot` (4) and test
  directories that already existed (9 on main, 46 with the commit). The two runs fail the same 50 test IDs with
  different exceptions; the README says so and links the new counts file.
- The backticked whole-suite summaries left out `49 warnings,`. They are now the log strings.
- "qubesd is active and lists all 19 qubes": the third run listed 20. The count is gone ("`qvm-ls` answered").
- The regression list was numbered 1 to 6 while the logs say `still works 1` to `5`. The numbers now match the logs.
- "with the commit" was used for live results that ran a package built from an earlier backport revision
  (`434fe072`). Live results now say "patched package"; the equivalence statement names the right pair (tested
  backport and final backport have the same blobs for the two non-test files; backport and main commit have the same
  added and removed lines).
- The timer probe log is from `8369478a`, not the final commit. Said, with evidence (`logs/probe-revision.txt`).
- The patched journal's summary counts one `Traceback` that the old text did not explain. It is from `qvm-appmenus`
  (connection reset at the scripted qubesd restart); new excerpt file.
- The swap command is `rpm -Uvh --oldpackage --replacepkgs` (old text: `rpm -Uvh`).
- `current-testing` had 4.3.54-1 and 4.3.55-1 on the test day; not run live. Now under "Not covered".
- What the sanitizer changed is listed completely (test directory, lock and swap-log paths, container names, the
  word `arm`, one warning text), and the page says which logs are script-made summaries or excerpts.
- Marked as inference from the code and not run: a system reboot as a third trigger, and the Qube Settings option
  "Allow full access for" as a second way to set a temporary rule (label read in qubes-manager `ui/settingsdlg.ui`).
- Limits added: the runs did not establish what removes the stale rule on the stock package, or when; case A alone
  doesn't show start-up loading, because the script lists the rules right after the restart.
- Check 4: the three callback errors per stock run all come from timers of `test-gone` (three saves with a pending
  rule in `rules_expiring`). The stock `clone()` schedules nothing, so the disposable `test-gone2` causes none.

Checked outside the folder (read-only): `git cat-file -t` for the `v4.3.53` tag object `47acef6a` and its commit
`16d5a733`; spec line 207 and `dispvm.py` line 397 at that commit (the two permalinks); `run-tests` on main (pytest)
and at `v4.3.53` (`qubes.tests.run`); main's version 4.4.1; stock `qubes/firewall.py` (`save()` is the only caller of
`call_later`, `qdb_entries()` skips expired rules).

No duplicate: this lane prepares no new PR, issue, comment or mail. The folder belongs to the existing queue item
REV-999-DEDUP for our own PR QubesOS/qubes-core-admin#999 (open in the snapshot of 15 Dec 07:54 UTC).

## Checks (on the delivered files)

- Render (`/srv/lanes/tools/render_md.py`): README.md and traces.md `--check` 0 errors, 0 warnings
  (`checks/render-check.txt`). Screenshots looked at for desktop and phone, light and dark, on 14 Dec and again on
  15 Dec after the edits. Fixed after looking (14 Dec): the result table went from four to three columns (the fourth
  scrolled off a phone), the hash block was split so it no longer clips at 1280 px, code fences got a language.
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab README.md`, also with `--sec`: 0 FAIL, 1 WARN
  (`checks/style-check.txt`). Two FAILs were fixed on 14 Dec (a KSM mention outside a timing claim; security grounds
  missing from the first lines). WARN `S6 long_sentence` on the `Models used:` line: kept, because the user's rule
  asks for every step and every model in that one line.
- `style-check --kind issue` on traces.md: 0 FAIL, 1 WARN (the same model line, kept for the same reason).
- backport-equivalence.txt is a text file of git output, not a page, so it carries no model line; it was scanned for
  internal names only (none).
- Verbatim (`checks/verbatim.txt`): of the fenced lines in README.md and traces.md, every line that is not a comment
  line or one of the listed command lines occurs byte for byte in the folder's logs.
- Internal names: no lab host name, lab IP address, lane name or boot ID in the three texts or the three new files
  (grep). The 10.137.x.x and 10.138.x.x addresses are those of the test qubes and are part of the traces.

## Council (`COUNCIL/REV-999-PROOF/`, kind prose, author anthropic/claude-fable-5-2, plan in `PLAN.md`)

| Round | Critics with a valid answer | Blocking points | Result |
|---|---|---|---|
| 1 | GPT 6.3 Astra, Gemini 4 Carbon, Claude Opus 5.5 (Gemini 4 Neon: empty answer) | 10 | blocking, answered |
| 2 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | 8 | blocking, answered |
| 3 | GPT 6.3 Astra (1), Gemini 4 Neon (4), Claude Opus 5.5 (0) | 5 | blocking, answered |
| 4 | Gemini 4 Neon (2); GPT 6.3 Astra, Claude Opus 5.5 and Gemini 4 Carbon failed within seconds | 2 | incomplete, answered |
| 5 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | 0 | clean; non-blocking points answered and applied |
| 6 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | 1 | blocking, answered |
| 7 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | 0 | clean; optional points applied by Opus 5.5 |
| 8 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (in the Fable 5.2 slot; same family as the author, not counted as independent) | 1 | blocking, answered |
| 9 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | 0 | clean; shipped as reviewed |

Every point of every critic is answered in each round's `RESPONSES.md`. Rejected with reasons: a `Models used:` line
under 35 words (the user's disclosure rule), backticks around the branch name main, `<details>` folds inside the
README (two critics asked to keep those details visible; the page was shortened instead), and in round 5 a second
rewording of the lead's attacker sentence (it has the form the description skill asks for, and it came from the same
critic's round 3 point). The plan itself had no separate council round: rounds 1 to 5 each put the plan's options to
the critics with the text, and every critic chose option B.

## Models per step

- Rewrite of README.md, traces.md and backport-equivalence.txt, the three new excerpt files, fact checks and council rounds 1 to 7: Claude Fable 5.2 (14 Dec and 15 Dec until 10:16 UTC; transcripts in the lane's attempt folders).
- Final edits after rounds 7 and 8, round 8 and 9 answers, delivery, queue key and this summary: Claude Opus 5.5. The writer gate switched the lane at 10:16 UTC. Later in this session the retry engine moved it to the ai-gateway route of the same Opus 5.5 model. All 240 assistant messages in this session's `out.jsonl` are Opus 5.5; none is Gemini.
- Critique (council): GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Carbon (rounds 1 and 9), Gemini 4 Neon (rounds 2 to 9; its
  round 1 answer was empty and is not counted). The Gemini models only critiqued; they wrote none of the text.
- From the project's attribution record and the earlier lane's summary, as stated in the page's model line: finding
  by Gemini 4 Carbon; earlier verification by Kimi K3 and Claude Opus 5.5; tests, live runs and patch of the rework
  by Claude Fable 5.2 after a draft by Claude Opus 5.5, with three test lines from the PR's original commit, whose
  model is not recorded; patch review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5; the logs were packaged by
  a Gemini 4 Neon session that ran the existing scripts.
- About the earlier README: REV-999-DEDUP's transcript (113 Fable and 12 Gemini 4 Neon assistant messages in its last
  attempt) shows every `edit`/`write` to the proof README and to the script that builds traces.md as Fable turns.
  The Gemini turns ran the packaging script. The text is rewritten here all the same, as briefed.

## Style-check warnings, one sentence each

- README.md, WARN S6 on the `Models used:` line: kept, the line has a fixed one-line form.
- README.md, WARN "issue titles carry no component prefix" (only with `--title`): kept. That rule is for qubes-issues, where maintainers set the `C:` label. This is a tracker page about a qubes-core-admin PR.
- traces.md, WARN S6 on the same line: kept for the same reason.

## Queue item

`JUDGE-QUEUE/items/REV-999-DEDUP.json`: re-read as the last step, then `"proof_author_lane": "REV-999-PROOF"` was added with `queue_key.py` (temp file and rename; the script asserts that the item equals the old object plus that one key). Nothing else in the item changed.
