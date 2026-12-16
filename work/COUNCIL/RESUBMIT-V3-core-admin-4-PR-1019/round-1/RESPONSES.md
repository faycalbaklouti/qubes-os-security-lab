# Responses, RESUBMIT-V3-core-admin-4-PR-1019 round 1 (plan)

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4). Critic: GPT 6.3 Astra. Diff before and after this round: 2 files changed, 21 insertions(+), 2 deletions(-) (unchanged; tree 47280d1d).

## BLOCKING

1. Re-proof on current main. Rejected for a new live run, with evidence, and covered with a cheaper check. The brief of this lane says "A commit split alone needs no new end-to-end run: the tree is unchanged", and the tree is the one whose `qubes/api/admin.py` the 12 Dec run installed (sha256 6de92912, `arm-fix.txt` line 9 of the published proof). The dispatcher the critic names is `qubes/api/__init__.py`: `git diff --stat d6f47cb4 origin/main -- qubes/api` is empty, and the only commit on main since the base that touches these files, 56b3b941, adds 20 lines to `qubes/tests/api_admin.py` only. Added: the two new tests run on the branch merged into current main fb2b66d8 (`ci/1019-merge-main`), next to the three arms and CI on main and on each commit. The 12 Dec run already covers last-rule deletion, clone, restore, notes deletion and the non-last-rule and bad-rule checks; the proof page lists them.
2. Folds. Accepted: the body gets the bold `Testing and verification` fold first (where it ran, before and after, normal use, untested scope, proof link), then plain folds with the decisive lines of the before and after run and of the unit arms. Full logs stay on the proof pages, as the user decided on 15 Dec ("Decisive lines only").

## NON-BLOCKING

1. Keep the two declarations only. Accepted; nothing else changes.
2. Fixtures and numbered test. Accepted; the arms are recorded (2 failed, 2 passed, 2 failed). The firewall fixture starts with one rule, so `rules == []` shows the clearing.
3. Commit order and issue lines. Accepted as planned; CI ran on the base and both commits.
4. Title. Accepted: D6 check 11 says a PR title is the commit subject, so the title becomes `Allow empty payload in firewall.Set and notes.Set [bug:mid]`. `bug:mid` kept.
5. Opening sentence. Accepted for the facts: the first fact is the failing command, and main-only scope is its own sentence.
6. Distinct results. Accepted: delete-last-rule, clone, restore and notes are separate facts, each as the live run showed it (clone exits 1 with accept-all; restore reports a firewall error and exits 0 with accept-all).
7. Identifiers. Accepted: the hash stays in the commit message; the facts say "rejects an empty payload" and name `admin.vm.feature.Set` once.
8. Internal terms. Accepted: "CI and unit tests for each commit".
