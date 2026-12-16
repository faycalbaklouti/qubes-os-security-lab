# DECISION: codewhitesec/qubes-keepass#14

Decision: rewrite the commit in this lane, with the same code. Kind of queue item: `pr-revision` (new head commit, same tree, new body).

## Why the code is written again
RESUBMIT-ATTRIB records the patch author as unknown: commit d87d050 first appears in the output of session K1a-sub (12 Dec, OpenCode on the local qube), with no edits to the file before it and no transcript that shows who wrote the lines. The brief says code without a transcript is written again in this lane. This lane (Claude Opus 5.5, session 01a27d6a-0a16-7291-b740-c5f504a4d8fc, transcript /srv/lanes/RESUBMIT-V3-codewhitesec-qubes-keepass/out.jsonl on aws2) checked out upstream main cd22a38 and edited `get_id()` with the edit tool, then wrote the commit message again from scratch. No code is reused from another lane.

## Why this code (option A in PLAN.md)
- Owner: `get_id()` is the only place that turns the root window's `_NET_ACTIVE_WINDOW` into a window id. The fix stays there, and nothing else changes.
- Idiom: the fix parses with bash parameter expansion, as `get_xprop()` in the same file does (`${VALUE#*\"}`, `${VALUE%\"*}`).
- Size: +3/-1 including a one-line comment that shows the two formats. Option B (`xprop -root 32x ' $0'`) would be +1/-1 but uses an xprop feature found nowhere else in the repository, and its new tree would need a fresh end-to-end run for identical behaviour. Option C (`xdotool getactivewindow`) adds a dom0 dependency.
- Result: the tree b6f631db44fa219bae7886f1387b2f9e5ae2d1f7 is byte-identical to the current PR head's tree, so the published real-hardware proof (Qubes OS 4.3.2, Xfce, real vault with KeePassXC and rofi) applies to it unchanged. No new end-to-end run was needed (the brief: "Don't redo a proof that still holds"). This lane re-checked the behaviour on current packages in a container (Fedora 44, xfwm4 4.20.0, i3 4.25.1): stock `0x0` on xfwm4, fixed id after; i3 unchanged.

## Tests and commits
The repository has no tests, no test runner and no CI, so there is no test commit (adding a shell test harness would be new machinery, C3.2). One commit, as before.

## Diff size
`git diff --shortstat cd22a38`: before (d87d050) 1 file changed, 3 insertions(+), 1 deletion(-); after (3a95c07) 1 file changed, 3 insertions(+), 1 deletion(-). No growth.

## Text
The old body (about 300 visible words with a table and a screenshot shown) mixes testing into the visible text and is far longer than this maintainer's PR bodies (#12: three sentences). The body is written again by prose_writer.py from FACTS.md, with testing in the bold fold and only the decisive lines in the trace folds.

## Kind and priority
`[bug:mid]`, unchanged: a functional failure with no security claim. The tool does nothing at all on the default Qubes desktop, and a user reported it (#10), but it's a community tool and no data is lost.
