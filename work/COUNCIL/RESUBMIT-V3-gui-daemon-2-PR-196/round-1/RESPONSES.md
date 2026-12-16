# Responses, council RESUBMIT-V3-gui-daemon-2-PR-196, round 1 (plan)

Author: Claude Opus 5.5 (this lane's writer). Critic: GPT 6.3 Astra, verdict blocks submission (4 blocking points), choice C for submission, A for the retained patch.

`git diff --shortstat origin/main` before and after this round: 1 file changed, 21 insertions(+), 11 deletions(-), unchanged (tree be36f272).

## Blocking

| # | Point | Outcome |
|---|---|---|
| 1 | A vs C: no practical trigger; recommend withdrawal | Rejected for this lane, recorded for the orchestrator. #196 was submitted on 10 Dec; the user's rule of 16 Dec covers bringing these PRs to the standard ("we want all already submitted brought to the same standard, no pacing on that"), and the brief lists #196. A revision lane can't close a PR. The queue item's notes say that this council and lane w2a's (15 Dec) recommend withdrawal under C0.2/C0.4, and that A is the patch if it stays. |
| 2 | The lead overstates when the daemon exits and when the fix helps | Accepted, checked in the code. At start-up `update_work_area()` runs (xside.c:727) before `XSetErrorHandler()` (:5335), and the saved work area is still 0x0, so a short property still ends qubes-guid there, on `main` and on the branch alike (`Work area 0x0 smaller than ...` on the branch). FACTS.md limits the claim to a running qubes-guid: "A running qubes-guid exits when the current desktop's entry starts past the end of `_NET_WORKAREA`", and states the start-up limit. |
| 3 | The regression check can't show that the right entry is used | Accepted, new run: on a nested X screen, three different work areas, then the current desktop set to 2 (expect `0 40 700 500` in qubes-guid's `work area` log line), then the property cut to one entry while the desktop stays 2 (expect the branch to keep `0 40 700 500` and keep running, `main` to exit). Builds: `main`, the branch, `main` again (t196v3.sh, perf host, 16 Dec). |
| 4 | Evidence layout and disclosure | Accepted: bold Testing spoiler with environment, results, limits, proof links and the published full-screen pair from the earlier proof (the qube's window gone on `main`, still shown with the branch); then plain folds per run; `Fixes QubesOS/qubes-issues#11356`; the one-sentence disclosure last. |

## Non-blocking

| # | Point | Outcome |
|---|---|---|
| 1 | B's rejection reason incomplete | Accepted: FACTS.md notes that the caller also exits on a failed read, so a handler change alone wouldn't fix it. |
| 2 | Prefix read grows with the desktop index | Accepted as a recorded trade-off: the request is bounded by the existing `max_display_width` check on the current desktop (4,194,308 items at most), and one bounded request beats a separate length query that can go stale. |
| 3 | The code comment speculates about window managers | Rejected for this revision: changing it moves the tree away from the one the published proof tested; the comment's examples are hedged ("for example") and say when the state can occur. A maintainer can ask for the shorter wording. |
| 4 | No C test commit; record exact trees | Agreed; trees are in DECISION.md. |
| 5 | "a state that a window manager bug can produce" | Accepted: FACTS.md says "No affected window manager is known." |
| 6 | Lead order | Accepted: symptom first, then the failed request; "keeps the previous work area if the property is too short". |
| 7 | Commit, prefix, trailer, `[bug:low]` | Agreed, no change. |
