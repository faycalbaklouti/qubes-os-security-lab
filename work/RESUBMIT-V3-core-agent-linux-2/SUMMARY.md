# RESUBMIT-V3-core-agent-linux-2: summary (16 Dec 2026)

Brief: bring our open PRs QubesOS/qubes-core-agent-linux#705, #710, #711, #716 and #707 to the standards of 15 Dec, as
their code author. This lane ran entirely on Claude Opus 5.5 (199 of 199 assistant turns in out.jsonl are
anthropic/claude-opus-5-5; Fable 5.2 and 5.1 unavailable at start). Nothing was pushed, posted or mailed. No person
has commented on or reviewed any of the five PRs (hourly snapshot of 07:20 UTC, 16 Dec); main is still 573c5c05.

| PR | Keep or rewrite | Commits | Diff vs main, before -> after | Tests | Proof | Queue item |
|---|---|---|---|---|---|---|
| [#705](https://github.com/QubesOS/qubes-core-agent-linux/pull/705) forwarding from uplinks `[bug:mid]` | rewrite (posted code by Gemini 4 Carbon) | 1: f752f1b4 | 3 files +76 -3 -> 3 files +36 -2 | `./run-tests` 35 OK, shellcheck clean; live on bare-metal Qubes OS 4.3.2: official, control rebuild, patched | `proof-for-publish/QubesOS__qubes-core-agent-linux__705-v3/` (to publish) | `JUDGE-QUEUE/items/RESUBMIT-V3-core-agent-linux-2-PR-705.json`, pr-revision, tree 9ffd21e4 |
| [#707](https://github.com/QubesOS/qubes-core-agent-linux/pull/707) printer applet `[perf:low]` | rewrite (posted code had no recorded author); drop-in byte-identical | 2: 45cf8725 fix, 880380d0 test | 3 files +67 -> 3 files +42 | three arms: test alone on main fails, fix 35 OK, series 36 OK; shellcheck clean; the published live Debian 13 run covers the identical drop-in | `proof-for-publish/QubesOS__qubes-core-agent-linux__707-v3/` (to publish, links the published live run) | `...-PR-707.json`, pr-revision, tree 39816272 |
| [#710](https://github.com/QubesOS/qubes-core-agent-linux/pull/710) IPv6-disabled rules `[bug:mid]` | rewrite (posted code by Gemini 4 Carbon), same behaviour | 2: 5bfa518c fix, 2e875228 test | 5 files +129 -1 -> 5 files +63 -1 | three arms: test alone on main fails test_00, fix 35 OK, series 38 OK; shellcheck clean; live on bare-metal Qubes OS 4.3.2: official, control rebuild, patched | `proof-for-publish/QubesOS__qubes-core-agent-linux__710-v3/` (to publish) | `...-PR-710.json`, pr-revision, tree a0eb07b6 |
| [#711](https://github.com/QubesOS/qubes-core-agent-linux/pull/711) DNS conntrack `[bug:mid]` | rewrite, reusing d11c2dec (Claude Fable 5.2, lane RESUBMIT-CODE-core-agent-linux-w2b) unchanged | 1: d11c2dec | 3 files +263 -2 -> 1 file +11 -1 | `./run-tests` 35 OK, shellcheck clean (16 Dec); live runs of lane w2b on this exact tree | `proof-for-publish/QubesOS__qubes-core-agent-linux__711-dns-conntrack/` (to publish) | `...-PR-711.json`, pr-revision, tree 326210b1, new title |
| [#716](https://github.com/QubesOS/qubes-core-agent-linux/pull/716) copy errors in a dialog `[bug:mid]` | **withdraw** (last try: candidate 891bfb97, tree c200bd7f; r3 patch round blocks: `mktemp` makes a writable temporary directory a precondition for every copy) | none ship (posted ea469216 stays; rewrites 711bea95, 32140389, 891bfb97 not queued) | 1 file +18 -3 -> nothing pushed (candidate was +20 -5) | candidate: `./run-tests` 35 OK, shellcheck clean; scratch checks `size-check.txt` (posted head reads stderr into the size) and `mktemp-check.txt`; no live run (the round blocked first) | `proof-for-publish/QubesOS__qubes-core-agent-linux__716-withdraw/` (to publish) | `JUDGE-QUEUE/items/RESUBMIT-V3-core-agent-linux-2-PR-716-withdraw.json`, pr-withdraw |

## Council records (aws: COUNCIL/<item>/round-<n>/, every round with SUMMARY.md and RESPONSES.md)

| Item | Rounds | Last result |
|---|---|---|
| RESUBMIT-V3-core-agent-linux-2-PR-705 | 1 plan, 2 patch, 3 shape (TREE.txt 9ffd21e4) | clean, GPT 6.3 Astra: ship |
| RESUBMIT-V3-core-agent-linux-2-PR-705-body | 1 prose | clean |
| RESUBMIT-V3-core-agent-linux-2-PR-707 | 1 plan, 2 patch, 3 shape (TREE.txt 39816272) | clean, GPT 6.3 Astra: ship |
| RESUBMIT-V3-core-agent-linux-2-PR-707-body | 1 prose | clean |
| RESUBMIT-V3-core-agent-linux-2-PR-710 | 1 plan, 2 patch, 3 shape (TREE.txt a0eb07b6) | clean, GPT 6.3 Astra: ship |
| RESUBMIT-V3-core-agent-linux-2-PR-710-body | 1 prose | clean |
| RESUBMIT-V3-core-agent-linux-2-PR-711 | 1 plan (Gemini 4 Neon; GPT failed), 2 shape (TREE.txt 326210b1) | clean, GPT 6.3 Astra: ship |
| RESUBMIT-V3-core-agent-linux-2-PR-711-body | 1 prose (body and title) | clean |
| RESUBMIT-V3-core-agent-linux-2-PR-716 | 1 plan, 2 patch, 3 shape (TREE.txt 1ece608c) | blocking: shrink |
| RESUBMIT-V3-core-agent-linux-2-PR-716-r2-patch | 1 patch (tree c0f2137a) | blocking: 3 points, GPT 6.3 Astra |

Each round had one valid critic from another family than the code's author (OpenAI or Google; the code is Anthropic).
The final body of each queued PR is the last prose round's cut text, with the changes listed in that round's
RESPONSES.md (#707: one number corrected to the final log; #710: one offer sentence deleted; #705 and #711: none).

## #716: why it is held

The plan round blocked the posted tree 236b1bcf (Claude Opus 5.5, lane IF2) because it captures the checker's stderr
together with the size. The rewrite 711bea95 keeps the success path as on main and, after a refusal, runs the check a
second time to get the message for the dialog. It works live (zenity dialog with the checker's message, exit 1, no
qrexec call; normal copies arrive). The patch and shape rounds asked instead for one check with stderr in a temporary
file. The shape verdict is shrink, but its own text says the removal alone can't fix the bug, so no removal-only tree
exists. A new design needs a patch round, a new live GUI run and a fourth shape round. Options (a) single run with a
temporary file, (b) the posted tree, (c) this tree: COUNCIL/RESUBMIT-V3-core-agent-linux-2-PR-716/round-3/RESPONSES.md.
Held item RESUBMIT-CODE-core-agent-linux-w2b-716 stays held.

Resume (orchestrator, 09:13 UTC): option (a). Commit 32140389 (tree c0f2137a, +15 -2) runs the check once with stderr
in a `mktemp` file, removed by an EXIT trap and explicitly before the move trap. CI is green and the scratch check
shows the dialog and a clean size. The patch round (RESUBMIT-V3-core-agent-linux-2-PR-716-r2-patch round 1) blocks
with 3 points: (1) the unguarded `printf` to stderr exits under `set -e` before the dialog when stderr is closed
(reproduced: no dialog, exit 1); (2) exit 0 and 2 now drop stderr that main printed, such as the checker's loader
warning (reproduced by counting warning lines); (3) no live GUI run of this tree, which was planned for after the
shape round. As the resume note says, the lane stopped there: no shape round, no live run, no body, nothing queued.
The answers are in that round's RESPONSES.md.

For the orchestrator's decision, an unreviewed candidate is ready: commit 891bfb97, tree c200bd7f (branch
pr716-single-run-cand, PR-716/series-cand/). It takes the status with `|| status=$?`, replays the file to stderr once
with `|| :`, uses one `if/elif/else` for the three outcomes, and disarms the trap after the `rm`. `./run-tests` gives
35 OK and shellcheck is clean. The scratch check shows a dialog also with stderr closed, the checker's warning back on
stderr, status 2 unchanged and no temporary file left. It is the largest tree so far (+20 -5, against +18 -3 posted),
and it would need a patch round, a shape round (round 4 of the code's council) and the live run. RPMs of
v4.3.48 + 32140389 and the live script g716a.sh (loader-warning case, leftover temp file count, policy lint before
use) exist; a run of the candidate needs RPMs rebuilt from it. The orchestrator's other options stand: keep the posted
code with a body edit, or withdraw.

## Which model did what (this lane: Claude Opus 5.5 throughout)

| Step | #705 | #707 | #710 | #711 | #716 |
|---|---|---|---|---|---|
| finding | unknown (RESUBMIT-ATTRIB) | unknown | unknown | unknown | a person (QubesOS/qubes-issues#10621) |
| code | Claude Opus 5.5 (this lane) | Claude Opus 5.5 (this lane) | Claude Opus 5.5 (this lane) | Claude Fable 5.2 (lane w2b), reused | Claude Opus 5.5 (this lane: 711bea95, 32140389, candidate 891bfb97; none queued) |
| verification | Claude Opus 5.5 (this lane, live + CI) | Claude Opus 5.5 (L2, live, 12 Dec; this lane, CI) | Claude Opus 5.5 (this lane, live + CI) | Claude Fable 5.2 (w2b, live); Claude Opus 5.5 (this lane, CI) | Claude Opus 5.5 (this lane, live + CI) |
| review | GPT 6.3 Astra (rounds 1-3, body) | GPT 6.3 Astra (rounds 1-3, body) | GPT 6.3 Astra (rounds 1-3, body) | Gemini 4 Neon (plan), GPT 6.3 Astra (shape, body); RCALW2B-711 earlier | GPT 6.3 Astra (rounds 1-3; r2-patch round 1) |
| text | Claude Opus 5.5 (prose_writer.py), cut by GPT 6.3 Astra | same | same | same | closing comment: Claude Opus 5.5 (prose_writer.py), cut by GPT 6.3 Astra |
| kind judgement | unknown, kept | unknown, kept | unknown, kept | unknown, kept (SEC-KIND-XFAM: bug) | unknown, kept |

Each queue item's `models` field carries the same, with the earlier judge reviews from RESUBMIT-ATTRIB.

## Mechanical checks (style-check), every WARN answered

- Commit messages: 0 failures everywhere. WARN `prefix` on `tests:` (#707, #710 test commits): kept, used by this
  repository's own test-only commits. WARN `prefix` on `qvm-copy-to-vm.gnome:` (#716): used by earlier commits on that
  file.
- `--kind shape`: 0 failures on all five trees. WARN size on #705 (38 changed non-test lines): each family file needs the
  same 5 lines and the hook needs the applied-connection D-Bus lookup the plan round asked to keep; the posted head had
  79.
- `--kind pr-body`: 0 failures on all four bodies. WARN S6 on the disclosure sentence (all): it must stay one sentence.
  WARN T1 on #707 ("In Debian qubes,"): the condition names who is affected; the cut round kept it. WARN S11 on #705
  (two parentheticals naming the groups): the group numbers are what a maintainer compares with the rules. WARN T6 on
  #710 ("This PR compares"): kept from the cut text; the sentence states the change.
- `--kind issue` on the proof READMEs: 0 failures. Remaining WARN: the PR title's `network:` prefix (it is the PR
  title, not an issue title) and identifier density on lines that list files and commits, which is what those pages are
  for.

## Lab hosts

- perf2bm (bare-metal Qubes OS 4.3.2, KSM off): templates e2e-rv3cal2-t-{ctl,705,710,716} and throwaway qubes
  e2e-rv3cal2-*, all removed at 08:05 UTC; /root/e2e/RV3CAL2 and /var/tmp/e2e-rv3cal2-shots removed; START, incident and
  END notes in /root/e2e/SWAP.log; no dom0 package change; LOCK not taken, LOCK.display taken for the GUI runs.
- Incident: a temporary qrexec policy file of this lane (29-e2e-rv3cal2.policy) had an invalid line (`qubes.Filecopy+allow-all-names`
  as the service name) for about a minute twice, from 07:47:25 and 07:49 UTC. qrexec policy evaluation failed host-wide
  then, and one qubes.Notifications call of another lane's qube (e2e-rv3sg2-fc) was refused. The file was removed at
  07:50 UTC, the line fixed (`qubes.Filecopy +allow-all-names ...`, parsed with qrexec.policy.parser before use), and
  the GUI runs repeated. Noted in SWAP.log.
- The dom0 display is shared: another run's qrexec prompt stayed on screen during the #716 GUI runs, so the screenshots
  show that prompt in front of the dialog (#716 is held anyway).
- aws3 and aws4 were unreachable (ssh timeout); builds ran in the Fedora 44 CI image on aws2.

## Tracker notes (nothing queued for them)

- TRACKER-NOTES.md.

## #716: withdrawn (16 Dec, after 10:00 UTC)

The orchestrator's last try sent candidate 891bfb97 (tree c200bd7f, +20 -5, Claude Opus 5.5) to a patch round. Round 1
of RESUBMIT-V3-core-agent-linux-2-PR-716-r3-patch (GPT 6.3 Astra) blocks with one point, which was accepted and
reproduced. `errors=$(mktemp)` under `set -e` makes a writable temporary directory a precondition for every copy: with
TMPDIR=/dev/null the script exits 1 before the check, and main has no `mktemp` (PR-716/r3/mktemp-check.txt). As
decided, there was no further revision, no shape round and no live run. The RPMs of v4.3.48 plus 891bfb97 were built
on aws2 (BUILD_EXIT 0) but never installed, and perf2bm wasn't touched (read-only check only, no qubes created).

Withdraw item RESUBMIT-V3-core-agent-linux-2-PR-716-withdraw (kind pr-withdraw, schema of RESUBMIT-V3-core-qrexec-2-PR-261).
The comment PR-716/withdraw/comment.md was written by prose_writer.py (Claude Opus 5.5, clean context), cut in reply
round 1 of council RESUBMIT-V3-core-agent-linux-2-PR-716-withdraw (GPT 6.3 Astra, clean), and only split into shorter
sentences afterwards (RESPONSES.md). Style-check --kind comment gives 0 failures and 0 warnings. Its claim rests on the
scratch check size-check.txt (Fedora 44 CI image, bash 5.3.9): with a loader warning on stderr, the posted head's
captured size is the warning text and `4`, and the progress expression fails with "arithmetic syntax error in
expression"; main captures `4`. Proof folder proof-for-publish/QubesOS__qubes-core-agent-linux__716-withdraw/ has a
README (style-check --kind issue 0 failures, 0 warnings), the script and two logs, and all 4 files pass check-ignore.
The old folder 716-v3 (tree 1ece608c) is not for publishing.

Style-check WARNs: none on the comment or the README. The r3 patch round's prefix point is answered in its RESPONSES.md.

Model for each step of this resume (transcript out.jsonl): all steps by Claude Opus 5.5; critiques by GPT 6.3 Astra.


## Hold fix, 16 Dec 11:39 UTC (RESUBMIT-V3-core-agent-linux-2-PR-716-withdraw)

The pre-judge held the withdraw item because the disclosure line didn't name GPT 6.3 Astra, which made the three cuts in reply round 1. The last line of PR-716/withdraw/comment.md now reads "Written with AI assistance (the scratch check and this comment by Claude Opus 5.5, cuts by GPT 6.3 Astra, nothing checked by hand).", in the form of the #261 closing comment. No other word changed. The change is recorded in COUNCIL/RESUBMIT-V3-core-agent-linux-2-PR-716-withdraw/round-1/RESPONSES.md. style-check --kind comment gave 0 failures and 0 warnings. The item file was updated in place (models.text, notes, requeued_at). Step and model: disclosure edit, RESPONSES.md entry and item update by Claude Opus 5.5 (this lane).
