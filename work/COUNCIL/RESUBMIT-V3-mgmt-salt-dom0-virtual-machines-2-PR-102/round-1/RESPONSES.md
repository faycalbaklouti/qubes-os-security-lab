# Round 1 responses (plan), author Claude Opus 5.5

Critic: GPT 6.3 Astra, 3 blocking and 7 non-blocking points. Each point gets one outcome.

## Blocking

1. "Removes its own entries" overstates what Salt knows. Accepted. The pattern matches any line in the exact form the state writes, so a hand-written identical line goes too. FACTS.md keeps the commit message's qualification as a visible fact: "The state removes only lines in the exact form it writes, whoever added them." No code change: the critic also keeps the code, and C3.3 needs no new branch.

2. One combined fold drops the regression trace. Accepted. The body gets three plain folds below the bold Testing and verification fold: before (main), after (this commit) and regression (this commit). The after fold quotes a read call that still works (`admin.vm.List` and `admin.property.Get`, exit 0) next to the refused write calls. The regression fold quotes step 3, which applies the state again with the pillar unchanged and shows no change and exit 0, plus the result line `checks: 15, failed: 0`. The complete transcripts stay on the proof page.

3. The disclosure sentence names the test environment. Rejected, with evidence. The orchestrator's 15 Dec standard for this rework says the sentence "must be true for this PR: say who found the bug, who wrote the patch and the text, and who ran the tests and where". The same family's QubesOS/qubes-mgmt-salt#50, posted by the judge on 16 Dec at 03:19 UTC, ends "...and ran the tests on Qubes OS 4.3.2 on real hardware, with nothing checked by hand." So the sentence keeps "on Qubes OS 4.3.2 in a virtual machine". The Testing fold also carries it, so the trailer adds no new claim. The other part of the point, that the proof page should list this PR's rework models, is handled by the pipeline. models_step.py writes a "Models used for each step of QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102" section from the queue item's `models` field before the pre-judge. The brief says lanes don't add that list themselves.

## Non-blocking

1. Keep A and the signed commit. Agreed: no code change. The shape round on tree af8ca7f5 is next (round 2).
2. Source duplication versus execution count. Accepted for the record. DECISION.md now says the counts are source occurrences: the lookup still runs once per loop iteration. The PR text doesn't mention the counts.
3. Keep the proof, then the shape review. Agreed. Round 2 is the shape round on af8ca7f5, and FACTS.md is written after it.
4. Lead with the symptom in project terms. Accepted. FACTS.md's lead: "An interface qube keeps global write access to the Admin API after you lower its permissions in pillar and apply the state again." Precondition: "This affects users who set up an interface qube and later lower its global permissions."
5. Keep the upgrade note and name who acts. Accepted. FACTS.md uses the commit's sentence ("If you already lowered the permission, apply the state once more after updating, with its pillar enabled.") and says that a missing key, another value or a disabled pillar top removes both sets.
6. Scope the verification summary. Partly accepted. The bold fold names the dom0-only state run, the release4.3 cherry-pick and the two variants that were only rendered. The opening keeps one clause of what was shown and on what ("on Qubes OS 4.3.2 with the stock package, sys-gui created a qube and set a global property after the change to `ro`"), because D4.1 and the brief require the security grounds, including what was shown and on what, in the first lines. Package versions, the run list and the check matrix go to the fold or the proof page.
7. Title, issue line, no reply. Agreed, unchanged.

## Correction found after the round

PLAN.md said the repository "already removes lines with `file.replace`". `qvm/usb-keyboard.sls` uses `file.replace` with `pattern` and `repl` to substitute a kernel option, not to remove lines. `git blame` shows Marek's commits 85224686, ea8c5ba2 and cc31b151. The point the plan made still holds: `file.replace` with `pattern` and `repl` is an idiom the maintainer uses in this formula. DECISION.md and the shape-round context now say "substitute", and the decision below uses that wording.

`git diff --shortstat origin/main pr102`, before and after this round: 1 file changed, 15 insertions(+), 15 deletions(-) (no code change).
