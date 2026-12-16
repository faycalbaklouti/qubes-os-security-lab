# Round 1 (plan) responses: RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11356
Critic: GPT 6.3 Astra. Author: Claude Opus 5.5.

## Blocking
1. "on a test system, or restore right away" makes an unsafe promise. Accepted: the steps say "Use a test system only. Run these commands in dom0. The windows of every running qube can disappear." The original values are saved first; the restore step stays, without any promise that it prevents the exit.
2. Screenshots. Rejected for the issue body, with reason: the claim is the daemon's exit and the window disappearing; the fold shows the exit (stderr and exit status) and the proof page shows the full-screen pair one click away. The captures show a throwaway test qube's name in the title bar, which D6.8 keeps out of our posts, so the issue won't embed them. They are already public on the proof page since 12 Dec; this edit adds no new copy. Retaking the captures with a neutral qube name needs a new run on the shared display for a visual that adds no decision-relevant fact to the issue.

## Non-blocking
3. Title. Accepted in part: the title now leads with the visible effect and keeps the two property names, which are what a maintainer searches for: "All windows of a qube disappear when _NET_CURRENT_DESKTOP points past the end of _NET_WORKAREA [bug:low]". Tag unchanged, no prefix.
4. Lead with the visible effect; release and package. Accepted.
5. Starting qube and application, one action per step. Accepted: qvm-run test-qube xterm, then the save, the two xprop commands and the restore as separate steps. The claim stays at what was observed (one xterm of the test qube).
6. Expected. Accepted: "The window stays open." The existing "window manager bug?" path goes to Additional information with the permalink, as a pointer, not as a guarantee.
7. Limitation wording. Accepted: "I set the properties directly with xprop. I don't know of a window manager that produces this state."
8. PR link, one plain fold. Accepted.
9. Option B wording. Accepted.
10. Disclosure. Accepted: one sentence last; model table on the proof page via the pipeline.

## Choice
A, with the warning rewritten and the title changed.
