# PLAN: rework QubesOS/qubes-gui-agent-wayland#1 (code and text)

## Problem

When dom0 copies a Wayland app's clipboard (Ctrl+Shift+C), `qubes_on_clipboard_data()` grows its buffer with
`wl_array_add()`, which also adds the new space to `size`. If the app's pipe is empty at that moment (`EAGAIN`), the
handler returns with unwritten space counted as data: the GUI daemon gets compositor memory inside the clipboard, or
the size assertion at the next call aborts the compositor and the qube's windows close (shown on bare-metal Qubes
OS 4.3.2 on 12 Dec with the old head). The open PR's single commit also changes the growth amount, adds two includes,
and fixes two unrelated spots (a 0-length `memcpy`, a NULL `parent` read in XWayland code); it was written by a
Gemini model, so the code must be rewritten in this lane anyway.

## Code options

A. One line in the owner, right after `wl_array_add()`: `clipboard_data->size = size;` with a one-line comment.
   Keeps the "size counts bytes read" invariant at every return. Diff: 1 file, +2. Leaves growth policy alone.
B. Restore `size` only in the `EAGAIN` branch (`clipboard_data->size = size; return 0;`). Same size, but the
   invariant is broken between the grow and the read, and a future early return would have the same bug.
C. Keep the old head (growth change, includes, two side fixes). 3 files, +11/-6, three problems in one commit,
   Gemini-written; fails one-problem-per-PR and the writer rule.

Maintainers' preference: A (the lane's recommendation from the repository's history, C1.3). The repository's
maintainer (Demi Marie Obenour, author of all 25 recent commits on `for-review`) writes small single-purpose commits:
f1d8c10 "Avoid setting message to invalid Xwayland window", a7eac6b "Free more per iteration". The GUI family guide
(which does not list this repository) records a median of 1 file per non-version commit and fixes placed in the
owning code. A puts the fix where the wrong value is created.

Left out, each as its own tracker note: the `memcpy` length-0 guard and the NULL `parent` read.

## Tests and commits

The repository has no unit tests (meson builds the compositor only; CI is the Qubes builder's RPM and DEB build).
So the branch is one fix commit, no test commit. Qubes ships no package of it for R4.3 and the spec needs wlroots
0.16, which Fedora 44 lacks, so the arms are built from the same meson project with the bundled wlroots 0.16
subproject. The base already fails `werror=true` with GCC 16 in other files, so the arms build with `werror=false`
and must show zero warnings from `cbits/qubes_clipboard.c`. Arms: base, fix, fix reverted (local branch only).
Live run on bare-metal Qubes OS 4.3.2, same scripts as 12 Dec: writer paused at the buffer-growth points (500 and
32,756 bytes) and a normal writer (30,000 and 60,000 bytes), each on all three arms. Per case: dom0 clipboard size,
sha256, NUL count and `cmp` against the text generated in the qube; compositor alive (`pgrep`); full-screen
screenshots of dom0's display before and after the copy. Commit subject in the repository's
style: plain capitalized imperative, no prefix: "Count only bytes read as clipboard data", with
`Fixes QubesOS/qubes-issues#11388`.

## Text options

T1. Short what-and-why paragraph (symptom for users, cause, the one-line change), then the bold Testing and
    verification fold (3-5 sentences: where, before and after, regression, not covered, proof link), then plain
    folds with only the command and the decisive output lines per run, then `Fixes`, then the disclosure sentence. Matches the family's short plain PR bodies (median about 20 words) while keeping our
    required fold.
T2. Keep the old body's table of results visible. Longer, mixes testing into the description (marmarek, 15 Dec:
    testing info must not be mixed with the description).

Choice: T1. Title changes to the new commit subject plus `[bug:low]`: "Count only bytes read as clipboard data
[bug:low]". Kind stays `bug:low`: the extra bytes are the same qube's compositor memory, sent only on the user's own
copy, in an experimental component not shipped in Qubes OS 4.3. The copy sends data from the source qube to dom0 as
the user asked; no other recipient and no isolation break was shown.

## Decision (after round 1)

Code option A and text option T1 with the two-level folds. Round 1 answers: COUNCIL round-1/RESPONSES.md.
