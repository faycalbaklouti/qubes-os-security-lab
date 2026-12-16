# PLAN: nil0x42/qubes-screenshooter#4 rework (code and text)

## Problem

If `xwininfo` or ImageMagick is missing in dom0, or `mogrify` fails, both scripts still move the screenshot to the qube with the window border (title bar with the qube name, label color) and metadata intact, and the notification says "Screenshot sent". The README lists both tools as extra packages on Qubes 4.2+, and a user reported in #3 that stripping "is not working".

## Code options

1. Check the exit status of `xwininfo` and of each `mogrify` call in `vm_screenshot` (the function that strips and then calls `qvm-move-to-vm`). On failure, notify and `die` before the move. A 4-line `fail` sub per script. Keep upstream's string-form `system "mogrify ..."` calls and only test their result. 19+/3-.
2. Same checks with a bare `or die "...\n"`, upstream's existing failure idiom, without a notification. Smaller (about 10+/3-), but a keyboard-shortcut user gets no feedback: nothing arrives and nothing says why.
3. Check for the tools once at startup (`command -v xwininfo mogrify`) and refuse to run. It catches missing packages but not a failing `mogrify` (bad geometry, unreadable file), and it adds a second place that knows the tool list.

Preferred: option 1. The maintainer's code reports success with `notify-send 'Qubes Screenshot', ...` and failures with `or die`; option 1 combines both so a failure is as visible as the success message it replaces. PR #2 (enp6s0, merged by the maintainer) documents the same failure ("silently fail-open"), and the README's keyboard shortcuts plus the existing success notification are the reason to give visible feedback. Option 3 duplicates knowledge and misses failures. There is no repository guide and no maintainer review on this PR.

Left out: list-form `system` (the PR head had it; not needed for this bug), checking `qvm-move-to-vm` or `qvm-run` (they don't decide what leaks), README changes.

## Commits and tests

One commit `Don't send the screenshot if stripping fails` (upstream subjects are short sentences, no prefix convention). The repository has no tests or CI, so there's no test commit. Verification: `perl -c`, a stub run of both scripts in four states, and the real end-to-end run in a Qubes OS 4.3.2 dom0 (states: both tools, no `xwininfo`, no ImageMagick; arms: stock, patched, reverted).

## Text options

1. Short visible text: the symptom and who hits it (the README's extra packages), the change in one or two sentences, `Related to #3` (the reporter has ImageMagick; `xwininfo` is unknown, so we don't claim it fixes #3). A bold "Testing and verification" fold with 3-5 sentences, one before/after screenshot pair and the proof link, then one fold with the decisive lines of the no-`xwininfo` run.
2. Keep the current body (a 3-row table and the screenshots visible, three long trace folds). It's too long for a 19-line fix in a repository whose only merged PR body has two sentences, and it mixes testing into the visible text against the 15 Dec rule.

Preferred: option 1. The repository's one merged PR (#2) has a two-sentence body.

## Disclosure

`Written with AI assistance: ...` as the last line: what the AI wrote (code, text) and ran (tests, where), and that no step was checked by hand. No claim about who found the bug.

## Choice (after round 1)

Code option 1, with the `fail` sub only in the active-window script (three callers) and the single chosen-qube failure inlined. Text option 1 with per-script scope, a plain decisive fold per run (no xwininfo, no ImageMagick, normal case) and factual attribution. Answers in COUNCIL round-1/RESPONSES.md.
