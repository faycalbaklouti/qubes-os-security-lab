# Responses, council RESUBMIT-V3-gui-daemon-2-PR-191, round 1 (plan)

Author: Claude Opus 5.5 (this lane's writer). Critic: GPT 6.3 Astra, verdict blocks submission (3 blocking points), choice D for submission, B for the patch.

`git diff --shortstat origin/main` before and after this round: 1 file changed, 1 insertion(+), 1 deletion(-), unchanged (tree 4e9650aa; only the commit message changed).

## Blocking

| # | Point | Outcome |
|---|---|---|
| 1 | Eligibility: our own code-analysis finding, no user report, no security impact; choose D | Rejected for this lane, recorded for the orchestrator. #191 was submitted on 4 Dec. The user's rule of 16 Dec is about exactly these PRs ("we want all already submitted brought to the same standard, no pacing on that"), and the brief lists #191 and says "Prepare every listed PR". A revision lane can't close a PR; whether to keep or withdraw it is the orchestrator's call. The queue item's notes say plainly that this council (and lane w2a's on 15 Dec) recommend withdrawal under C0.2/C0.4, and that B is the patch if it stays. |
| 2 | Verification plan incomplete; check the property's type, count and values | Accepted. The new run (perf host, 16 Dec) read the property with `xprop` on the qube's window: main aborted on 1000 values (no window), the branch set `_RV3_CARD(CARDINAL)` with 1000 values, 3 values read `7, 8, 9` on all builds, the empty item hit the same assertion on all builds, and a normal start through `qvm-start-daemon` showed the window. The body gets the bold Testing spoiler with release, results, regression, caveats and proof link, then one plain fold per run with the decisive lines. No screenshot: the result is the property value and the process exit, which the text shows exactly. |
| 3 | Disclosure | Accepted: `Related to QubesOS/qubes-issues#11330`, then the one-sentence disclosure last; models per step on the proof page. |

## Non-blocking

| # | Point | Outcome |
|---|---|---|
| 1 | Keep B in `parse_cmdline_prop()` | Agreed, no change. |
| 2 | Reject A and C | Agreed, no change. |
| 3 | "every value written past the first half" wording | Accepted: the commit message now says "it writes 8 bytes for each value, so it writes past the end of the allocation", and keeps the observed abort as its own sentence (style-check 0 warnings). |
| 4 | "Only a dom0 user passes this option" | Accepted for FACTS.md: "The normal KDE start passes a string property (`s:`), not a CARDINAL one." |
| 5 | "a clean stop" for the assertion | Accepted: FACTS.md says "An empty item still ends qubes-guid through the existing assertion." |
| 6 | One commit, no invented harness | Agreed, no change. |
| 7 | Title, lead, references | Agreed; the lead says what was observed (an abort with 1000 values). |
| 8 | Link #362 | Accepted: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/362 in DECISION.md. |
