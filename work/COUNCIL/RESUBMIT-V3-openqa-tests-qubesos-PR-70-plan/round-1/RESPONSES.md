# RESPONSES: RESUBMIT-V3-openqa-tests-qubesos-PR-70-plan, round 1 (plan)

Author of these responses: Claude Opus 5.5 (lane RESUBMIT-V3-openqa-tests-qubesos), 2026-12-16. Critic: GPT 6.3 Astra, 3 blocking points. The code isn't touched by any point (tree `e407fbde` stays), so `git diff --shortstat` stays 1 file changed, 47 insertions(+), 26 deletions(-).

## Blocking

1. Test environment in the visible description. **Accepted in part.** The container image, the web servers and their configuration, and the versions move into the bold Testing and verification fold. The visible grounds keep what was shown and the words "on a test openQA instance", because D4.1 asks for what was shown "on what", and whether it was production changes a maintainer's decision. PLAN.md, "Placement of the facts", now says so.
2. One trace fold for several runs. **Accepted in part.** Below the bold fold come three plain folds, one per run: before (`main`), after (the fix) and the regression check (a real archive with the two Arch symlinks, on `main` and with the fix). Each fold has the commands and their decisive output lines. The reverted run and the function-level check stay as one sentence each in the bold fold, with the proof link. A reverted-run fold would repeat the `main` fold line for line, apart from the build name. The function check's result is the one line "59 of 59 as expected", and its table is on the proof page.
3. Modes and times. **Accepted.** The visible behaviour change now names both effects: files and directories get their modes from the service umask, and they no longer keep the stored times. The proof page says "zipfile does not restore stored modes and times" and gives the modes with the default umask 0022 (an executable stored as 0755 comes out as 0644).

## Non-blocking

- Shared owner and scope: agreed. No change.
- Extraction strategy and comments: agreed. The text says in one clause why the Arch links stay (500709b), and FACTS.md marks the earlier, discarded fixes as "leave out".
- Commit structure and tests: agreed. No change.
- Opening: accepted. FACTS.md tells the writer to open with the attacker and the effect, never with the PR or the change as the subject.
- Visible explanation and proof scope: agreed. Two short paragraphs. Versions, server configuration, the ETag observation, the comment counts and the edge cases stay on the proof page. The missing real PR, production request and worker run go into the bold fold.
- Disclosure and references: **rejected in part.** This lane's brief requires the sentence to say who ran the tests and where, so the place stays in it, in the same form as our other PRs of 16 Dec: `Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on a test openQA instance, with nothing checked by hand.` On the proof link: the pipeline writes the per-step model table into the proof page before the pre-judge, and it points the body's proof links at that commit (lane brief). So the body uses the placeholder `PROOF_URL`. Title kept, no `Fixes` line, edit in place, no reply: agreed.

## Choice

Code A (keep the commit) and text A (short body, grounds first, bold fold, one plain fold per run), with the changes above. They are recorded at the end of PLAN.md.
