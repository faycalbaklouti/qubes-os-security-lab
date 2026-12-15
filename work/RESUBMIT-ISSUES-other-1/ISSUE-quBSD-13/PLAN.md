# Plan: body of BawdyAnarchist/quBSD#13

Problem. The body still describes six problems found at 7e92efc, four of which the maintainer fixed on main on 12 Dec, and its folds test our v2 patch, which upstream didn't take. A queued title-only change (PRIORITY-REJUDGE-20261215) renames the issue to the one security problem still open, the xephyr-xclip paste gate, at [sec:low]; the body has no security grounds in its first paragraph and no model line.

Facts: FACTS.md in this folder (each with its source).

Options.
A. Lead with item 3: one paragraph with the four grounds (an app in a jail; it only has to ask for CLIPBOARD; clipboard copied in another jail reaches it without a paste; optional daemon, after one Ctrl or Shift press; shown on FreeBSD 14.5 with Xvfb), one sentence on the cause, a pointer to #14 (which has the test table). Then a short six-row table of the original items and their state on main 54b18b3, with the fixing commits as bare SHAs so GitHub links them. No folds: the old folds test a superseded patch, and #14 plus its proof carry the current runs.
B. Keep the six-item list first (as the history of the report), add a state to each item, put the grounds paragraph after it.
C. Pointer only: two sentences on item 3, a link to #14, and "the rest is fixed, see the comment below".

Trade-offs. A matches the new title and puts the grounds first (D4.1); its table partly repeats our 12 Dec comment, but that comment is a dated status at ff1a077 and lacks d2f7fdf and the /usr/local detail. B contradicts the new title and buries the open problem under fixed ones. C is shortest, but #14 covers only item 3, so the /usr/local chflags case and the mount options would be tracked nowhere in the body.

Reviewer recommendation (quBSD maintainers have not commented; their commits are the only evidence). BawdyAnarchist has answered only with commits: b934f99 to ff1a077 on 12 Dec, then d2f7fdf 40 minutes after our comment, which is the check that comment suggested. He acts on concrete per-item problems with file names and never asked for more text. The repository uses no labels or templates. Ben's steer (12 Dec, AGENTS.md 7d): "sometimes an issue is better explained with a PR", so the PR carries the explanation of item 3. Choice: A.

What stays out: the patch harness folds and their test names, the history of our earlier patch, the chflags -R -h bug of our old head (it is in #14's body), host and lab details.

Decision (to be confirmed by the council): A.

## Decision after rounds 1 and 2 (council RESUBMIT-ISSUES-other-1-13)
Option A, amended per round-1 and round-2 RESPONSES.md: grounds first with the exact trigger (Ctrl or Shift pressed and released, plain v or Insert in the focused jail's window, 50 ms request window, 20 s copy lifetime), the tested revision (ff1a077) and the untested scope (no jailed apps on a real Xorg desktop); one cause sentence pointing to #14; the observed trace (clip-main.log) and the six-row history in folds.
