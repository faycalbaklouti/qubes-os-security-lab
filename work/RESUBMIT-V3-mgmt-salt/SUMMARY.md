# RESUBMIT-V3-mgmt-salt: summary

QubesOS/qubes-mgmt-salt#50 is ready for the judge as a `pr-revision`. One commit replaces the PR's commit, and a new body replaces the current one. Nothing was pushed, posted or mailed. Lane model: Claude Opus 5.5, the writer gate's model while Fable 5.2 access is constrained.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-mgmt-salt#50](https://github.com/QubesOS/qubes-mgmt-salt/pull/50) `[sec:mid]` | rewrite: the earlier rework's smaller revision, unchanged (`PR-50/DECISION.md`) | 1 fix commit `17909d5f`, tree `2875bb75`, on `main` `f3619c8a`; no test commit, because the repository has no unit tests and CI only builds packages | before (PR head `81774bc7`): 1 file, 16 insertions, 12 deletions; after: 1 file, 15 insertions, 12 deletions | pylint with the repository's `.pylintrc`: the same 85 messages on `main` and on the tree (re-run here); RPMs built from this tree and run live on bare-metal Qubes OS 4.3.2 in the earlier rework: shipped 4.2.4-1 and `main` fail, the fix passes, the revert fails again, normal use and nine failure and interruption cases. Not repeated, because the tree, base and PR head are unchanged | `proof-for-publish/QubesOS__qubes-mgmt-salt__50/`: the published `proofs/QubesOS__qubes-mgmt-salt__50/` (tracker `5b975265`) with only README.md updated; republish under the same name | `JUDGE-QUEUE/items/RESUBMIT-V3-mgmt-salt-PR-50.json` |

## What changed against the PR as it is

- The code: the PR's commit fixed three things at once and changed the documented DispVM name with a random suffix. The revision only stops qubesctl from using an existing `disp-mgmt-<target>` qube: it always creates the DispVM under the same name, so qubesd refuses a taken name before any qrexec rule or pillar copy. It also removes a DispVM that never started, and ignores one error that qubesd 4.3 raises after Ctrl-C early in the start, which otherwise hangs qubesctl (reproduced on the installed package). QubesOS/qubes-issues#10243 and the 21-character name clash stay out, as tracker notes.
- The body: written new by the clean-context writer from `PR-50/FACTS.md`, the final patch and three merged bodies by marmarek (#47, #46, #44), then one cut-only round. The security grounds come first. "How it was tested" sits in the bold testing fold, followed by one fold with the decisive lines. Then `Fixes QubesOS/qubes-issues#11412` and the one-sentence disclosure, which this lane added from the records.
- The proof page: a paragraph on why the name stays, with links to the Salt documentation's debugging step and to `qvm-backup-restore`'s own disposable code; one clause on `auto_cleanup`; and the model for each step.

## Councils (all on aws2 under `/srv/lanes/council/`, copied to `COUNCIL/` on the lab host)

| Council | Round | Critic | Result |
|---|---|---|---|
| `RESUBMIT-CODE-mgmt-salt-50` (earlier rework, reused) | 1-9 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 | plan and patch rounds; round 9 shape `ship` on tree `2875bb75` |
| `RESUBMIT-V3-mgmt-salt-PR-50-shape` | 1 | GPT 6.3 Astra | `shrink`: one point, to delete `main`'s dead `return_data = "NO RESULT"`; rejected with evidence (the line is `main`'s and its place is unchanged, outcome (c), tracker note) |
| `RESUBMIT-V3-mgmt-salt-PR-50-shape` | 2 | GPT 6.3 Astra | `ship`, clean; tree recorded in `round-2/TREE.txt` |
| `RESUBMIT-V3-mgmt-salt-PR-50-body` | 1 | GPT 6.3 Astra (cuts and reader) | clean; 11 cuts, 3 required facts restored, reader-skipped sentences removed (`round-1/RESPONSES.md`) |

## Checker results and the answer to each warning

| Text | Result | Warning and answer |
|---|---|---|
| `PR-50/body.md` (`--kind pr-body`, with the title) | 0 failures, 1 warning | `lead`: the first sentence names `qvm-backup-restore --paranoid-mode` and `disp-mgmt-<target>`. These name the precondition and the attacker's qube; no file or function is named. |
| `PR-50/commit-msg.txt` (`--kind commit-msg`) | 0 failures, 0 warnings | none |
| branch (`--kind shape --base origin/main`) | 0 failures, 0 warnings; 27 changed non-test lines | none |
| proof README (`--kind issue`) | 0 failures, 1 warning | `S6 long_sentence` on the `Models used:` line, which lists every step's models in one line by its required form. |

## Who did each step (from the transcripts: the model of each assistant message)

| Step | Model |
|---|---|
| Finding | Gemini 4 Carbon (lane EXP-U17, RESUBMIT-ATTRIB `attribution.json`) |
| First proof, for the PR's earlier commit | Claude Opus 5.5 and Gemini 4 Neon (lanes EXP-U17-REV2, EXP-U17-rev, EXP-U17-ver) |
| Code of the revision | Claude Fable 5.2 (14 Dec, lane RESUBMIT-CODE-mgmt-salt `attempt-1` and `attempt-2`) |
| Commit message | Claude Fable 5.2, edited by Claude Opus 5.5 as refusal fallback (14 Dec 22:44-22:59 UTC) |
| Live tests on bare-metal Qubes OS 4.3.2 | Claude Fable 5.2 ran them; Claude Opus 5.5 checked the final pass and removed the test qubes; read-only checks by GPT 6.3 Astra (11 turns, 14 Dec 22:31-22:34 UTC) and Claude Fable 5.1 (37 turns, 15 Dec 09:53-10:08 UTC; 17 more turns without a tool call, 11:03-11:07 UTC) |
| Decision, facts, push instructions, lint re-run, shape answers, proof README update, queue item, this summary (16 Dec) | Claude Opus 5.5 (this lane) |
| PR body | Claude Opus 5.5 in the clean-context writer; two first-paragraph sentences edited and the disclosure sentence added by Claude Opus 5.5 in this lane; cuts and reader check by GPT 6.3 Astra |
| Reviews | the councils above; the families other than the authors' are GPT (OpenAI) and Gemini (Google) |

No Gemini model wrote code or text that is sent or published here.

## Tracker notes (not sent)

- `notes/dead-no-result-initialization.md` (new): `return_data = "NO RESULT"` in `salt_call()` is never returned, on `main` too. Cosmetic.
- The earlier rework's notes stay as they are: QubesOS/qubes-issues#10243 (start error replaced), qubesctl not exiting after Ctrl-C (a race in `main`'s worker pool), stale rules after SIGKILL (unconfirmed lead), no handler when qubesd stops answering (not reproduced).

## For the orchestrator

- `prose_writer.py` hangs after the writer finishes: in this run the writer session ended at 02:13:35 UTC, but `omo` didn't exit, and the tool timed out at 1800 s with no output. On aws2, 21 of 55 writer folders have no MODEL.txt, and most finished runs took 13-29 minutes. This lane extracted the session's final text by the tool's own rule (`PR-50/body-draft-PROVENANCE.md`). The tool was also changed on disk during the run.
- Duplicates: none. #50 is the only open PR in the repository. The held items RESUBMIT-CODE-mgmt-salt-50 and TIGHTEN-POSTS-20261214-r04 are superseded by this item and stay held.
- No reply is owed (no review or comment on the PR or on #11412), so the item has no `reply_file`. The title is unchanged.
- This lane started no VM and used no lab.
