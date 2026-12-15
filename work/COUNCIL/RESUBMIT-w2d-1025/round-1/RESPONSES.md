# Responses, round 1 (plan), QubesOS/qubes-core-admin#1025

Author: Claude Fable 5.2. All three critics chose option A with the Admin API tests, in one commit. That is the
choice (recorded at the end of PLAN.md). Result of the round: 3 valid critiques, 3 blocking points, all about what
the plan left out. Each point below is accepted (with the change) or rejected (with the reason).

## ai-gateway/gemini/gemini-4-neon

| Point | Answer |
|---|---|
| B1 no plan for trailers, commit body and PR metadata | Accepted. The commit message is written (`commit-message.txt`): subject "Tolerate created-by-* tags naming removed qubes" (47 characters), 9 body lines, three `Fixes QubesOS/qubes-issues#N` lines, no bullet list, no `Co-authored-by`. The PR title and body belong to the prose step; FACTS.md tells it that the title's second clause and every sentence about the dropped commit must go. |
| B2 no re-verification plan | Accepted, and done or running. (1) Live run on Qubes OS 4.3.2 with `qubes-core-dom0` 4.3.53 rebuilt with the revision: stock, rebuilt, stock again, including every item of the must-keep list (`lab-raw/25-*.log`). (2) The two new tests against main's code, against the commit, and with each guard removed on its own (`unit-three-arms.log`: 2 failed, 2 passed, 2 failed in `admin.py:231`, 2 failed in `gui.py:216`). (3) CI's commands on main and on the commit (`ci/`). (4) `git cherry-pick` onto `release4.3` conflicts in `qubes/ext/gui.py` and `qubes/tests/api_admin.py`; the hand-resolved backport applies to `release4.3` (`cherry-pick-4.3.log`, `backport-on-v4.3.53.diff`). |
| N3 test number and place | Accepted. `test_563_*` after `test_562`, `test_644_*` after `test_643` (before `test_650`), which also makes that hunk apply on 4.3. |
| N4 line count and comment | Accepted. One comment line per guard, saying why: `# the tag outlives the qube it names`. Code is +10 -2. |
| N5 reason for leaving `vm.app.domains[created_guivm]` alone | Accepted. Added to the plan: a creator that names a missing GUI qube is a configuration error; returning there would silently give the new qube dom0's GUI. |
| N6 client commit summary, links | Accepted. The plan now says `5856be34fb` skips four prefixes and links every citation. |
| N7 plan prose, clean history | Accepted. The problem statement is split, "arguably" is gone, the owner line names the two lookups at lines 231 and 216, and the plan says the one commit replaces the two (force-push, no fixup). |

## anthropic/claude-opus-5-5

| Point | Answer |
|---|---|
| B1 no end-to-end run of the new tree | Accepted, see B2 above. The three cases asked for are in the run: `qvm-run --dispvm=<restored template> 'echo ok'` (Case 2), `qvm-tags <qube> add created-by-<removed qube>` (Case 4), and the must-keep list (Keep 1 to 3). |
| N2 placement, assertions, four runs | Accepted. Assertions follow `test_560` and `test_640` (return value or new qube, template, `save` called). Four runs recorded. |
| N3 size and comment | Accepted, with the proposed comment text. |
| N4 issue lines | Accepted: three `Fixes` lines. GPT asked to keep #9256 as a related line; I follow Opus here because the traceback in QubesOS/qubes-issues#9256 is this `KeyError` (`set_guivm_on_created_by`, called from `admin.vm.tag.Set`), the reporter first hit it through a third-party tool that sets tags itself (wyng-util-qubes), and the repository guide asks for `Fixes` when the commit fixes the issue. |
| N5 subject | Accepted: "naming removed qubes". |
| N6 evidence for A and T2 | Accepted. The plan now calls DemiMarie's sentence the reporter's diagnosis, and gives the real reasons for T2: the neighbours are `call_mgmt_func` tests, nothing tests `tag-created-vm-with` or `set-created-guivm` today, and T1 needs a new class plus a test that passes on main. |
| N7 evidence against B | Accepted. `691a6f4d` (2017, every tag is copied), `971c7d4a` and `b3a7d7de` (the starter gets its own tags), and the `@tag:created-by-*` rules in `qubes/tests/integ/dom0_update.py:783-801` go into the tracker note about B. |
| N8 4.3 and PR text | Accepted. `release4.3` has the same lookups (`qubes/ext/admin.py:198`, `qubes/ext/gui.py:244`) and the same tag copy; the cherry-pick result is recorded; FACTS.md carries the title and first-sentence facts. |
| N9 commit body | Accepted. Short sentences, one idea each. |

## openai/gpt-6.3-astra

| Point | Answer |
|---|---|
| N1 lead with the failure | Accepted. The commit body now starts with what fails, then the lookup, then the paranoid mode example. |
| N2 "only readers" | Accepted: "the only two handlers that look the creator up by name". The `try` covers that lookup alone; the configured GUI qube lookup stays outside it. |
| N3 B's effect | Accepted in the tracker note: "unless X also creates the disposable", and B also stops applying a surviving creator's features. |
| N4 assertions | Numbering and neighbours' assertions: accepted (new qube, its template, `save`). Asserting the inherited creator tag: rejected. That would pin the tag copy, which this commit neither changes nor claims; the live run shows it unchanged (Case 1, Keep 2), and whether to keep it is option B's question for the maintainers. |
| N5 both reversals | Accepted: both single-guard runs are in `unit-three-arms.log`. |
| N6 client precedent | Accepted: `68ed06a2` (2017) for cloning, `5856be34fb` for restore and the three other prefixes. Neither says what qubesd should do. |
| N7 commit and proof | One commit, the subject, the live cases with A alone: accepted. "#9256 as related": rejected, see Opus N4. Folding traces, the proof link, the 4.3 statement and the correction of our comments on #8618 and #9963 are in FACTS.md and push.md for the prose step and the judge. |

## Size

`git diff --shortstat`: PR today (d6f47cb4..bc55cf91) 6 files, +62 -3. After this round (54618967..8ec6103d)
3 files, +32 -2.
