# Responses to council round 1 (plan), QubesOS/qubes-doc#1787

Author: Claude Opus 5.5, lane RESUBMIT-V3-doc, 16 Dec 2026. Critic: GPT 6.3 Astra (3 blocking, 6 non-blocking points). Every point is answered below; the revised plan is `PR-1787/PLAN.md` (choice at the end), the fact list `PR-1787/FACTS.md`.

`git diff --shortstat origin/main` of the PR before and after this round: `1 file changed, 2 insertions(+), 2 deletions(-)`, unchanged (the code is kept).

## Blocking

| Point | Outcome |
|---|---|
| B1. One plain fold isn't enough: one fold per run, with commands and decisive output for both changed rules, port 444, port 445, the reverted result and the docs build | Accepted in part. The body gets one plain fold per run below the bold testing fold, each with the command and the few output lines from `logs/connecttcp.txt`: page as written (port 8443 under examples 1 and 2, port 445 under example 3), with this change (the same calls), and normal use with the change (port 444 under examples 1, 2 and 4). Rejected: a fold for the docs build, because the PR's own Read the Docs check on head `d7a88f06` already says "Read the Docs build succeeded!" (commit status read on 16 Dec at about 04:08Z; the check ran 15 Dec 12:14Z), and the testing fold's sentence and the proof page give the local result; a fold would repeat what the reviewer sees on the PR (clarity rule 6b: every element must earn its place). Rejected: a fold for the reverted run, because D2.1.5 lists before, after, regression and unit or CI runs; the revert is one sentence in the testing fold, and its rows are on the proof page the fold links (README, table rows "change reverted"). |
| B2. "Three throwaway app qubes with the page's names" contradicts the proof, which also names two untested setups | Accepted. The testing fold says "three Fedora 44 app qubes with no net qube"; the decisive-lines folds say that the log shows the page's names in place of the unique names the qubes had on the test host (as the proof README, "Names in the log", says). Not tested: Debian templates and the `sys-gui-vnc` setup. |
| B3. The proof page's model list isn't established for this revision | Accepted. The proof folder is republished with two changes to its README only: the header names the signed commit on the PR (`d7a88f06`, the same tree `a2102025` and the same message as the tested `a7918c81`), and the stale `Models used:` line, which names no finder model and an older text author, is replaced by the one-sentence disclosure. The per-step table is written into that README by the pipeline (`models_step.py`) from the queue item's `models` record before the pre-judge, as the lane brief says; I fill that record from RESUBMIT-ATTRIB/attribution.json, the RESUBMIT-CODE-doc transcript and this lane's council records. The body links the README as `PROOF_URL`, which the publisher replaces with the new permalink. |

## Non-blocking

| Point | Outcome |
|---|---|
| N1. Keep code A; finish the shape round on tree `a2102025`; identify the evidence by tree | Accepted. Shape round `RESUBMIT-V3-doc-PR-1787-shape` round 1: GPT 6.3 Astra, ship, 0 blocking points, tree recorded in `TREE.txt`. The README header now names both commits and the one tree. |
| N2. "Every TCP port on localhost" conflates permission with a connection | Accepted. Fact 1 now says the client qube can reach every TCP service that listens on 127.0.0.1 in the target qube, not only the one on port 444. |
| N3. Say what was shown in the visible text; put the release and setup in the fold | Accepted. Visible: "a second service on port 8443, named in no rule, answered the client qube". The release, bare metal, the added listener, before/after, normal use and the proof link are in the testing fold. |
| N4. Say why rule order matters | Accepted. Fact 7: examples 1 and 2 now allow only port 444, so example 3's rule handles port 445 when it stands below example 1's. |
| N5. Keep the title and `[sec:low]`; leave out branches, history, earlier heads, typos | Accepted; the facts mark all of these X. No issue exists, so there is no reference line. |
| N6. The disclosure repeats the environment and ends on an awkward qualification | Accepted in part: the end becomes active, "no one checked the results by hand". Kept: the place where the tests ran, because the lane brief asks this sentence to say who ran the tests and where. Final: `Written with AI assistance: AI models found the problem, wrote the change and this description, and ran the tests on Qubes OS 4.3.2; no one checked the results by hand.` |

## Choice

Code A (keep commit `d7a88f06`, tree `a2102025`) and text option 2 with the changes above.
