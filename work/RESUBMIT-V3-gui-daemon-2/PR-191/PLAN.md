# Plan: QubesOS/qubes-gui-daemon#191 (-p cardinal allocation), rework of 16 Dec 2026

Author: Claude Opus 5.5 (this lane's writer while Fable 5.2 is constrained).

## Problem

`qubes-guid -p NAME=c:v1,v2,...` sets a CARDINAL property on the qube's windows. `parse_cmdline_prop()` stores the values in a `long` array, as Xlib expects for format-32 data, but allocates `nelements * 4` bytes. On x86_64 every use writes past the allocation; with 1000 values glibc aborts (`malloc.c:2599 (sysmalloc)`, earlier proof) before any window appears. Only a dom0 user passes this option by hand; `qvm-start-daemon` passes only `s:` for KDE. Found by code analysis (QubesOS/qubes-issues#11330, ours, P: minor). Separately, an empty item (`c:1,,2`) ends qubes-guid through `assert(i == nelements)`.

## Options

- A. Keep the head (c61820de, on old merge base 9d1dc96): a parser rewrite with `strsep()`, `reallocarray()`, whitespace, sign, range and empty-item checks, a new include; 22+ 24-. Patch author unknown (attribution), so it would need rewriting anyway.
- B. One line on current `main`: `malloc(nelements * sizeof(*value_c))`, as the atom branch beside it allocates `sizeof(Atom)`.
- C. B plus replacing the `assert()` (empty items).
- D. Withdraw (C0.2/C0.4; w2a's 15 Dec recommendation).

## Trade-offs

- B fixes the memory error, which hits every `c:` use; it leaves the empty-item assert, which is a clean stop on a malformed dom0 option, not memory corruption.
- C needs a decision about what an empty item means (skip or reject) that nobody asked for: one problem per PR (C1.6).
- A answers much more than the bug and is on an old base.
- D leaves the heap overflow in place; the PR is open and unreviewed, and B is a one-line review.

## What the maintainers would prefer

B. A one-line fix over a rewrite ([desktop-linux-manager #362]: "this literally has a one-line fix"); reuse the sibling idiom (`sizeof(Atom)` in the `a:` branch, C2.1); one problem per PR. The issue stays open for the empty-item part, so the PR says "Related to", not "Fixes".

## Tests and commits

No C test harness, so no test commit. Built as RPMs with -Werror (0 warnings, this lane). New end-to-end run (new tree 4e9650aa): Qubes OS 4.3.2 dom0 on real hardware (perf host with KSM off), RPMs of `main`, this commit and `main` again, qubes-guid started by hand for a throwaway qube with `-p` 1000 values, 3 values and an empty item; then a normal start through `qvm-start-daemon`; stock 4.3.20 restored with `rpm -V` clean.

## Text

- First: qubes-guid aborts before showing any window when a dom0 user passes a long `-p ...=c:` list.
- Visible: cause and the one-line fix in two sentences; that only manual dom0 use reaches it; that the empty-item assert is unchanged.
- Bold Testing fold with the three arms; one trace fold. `Related to QubesOS/qubes-issues#11330`. Kind `[bug:low]`.
- Title: `xside: allocate sizeof(long) per -p cardinal value [bug:low]` (the commit subject; the repository uses `xside:` for this file, 12 commits).

## Choice

B for the patch, after round 1 (GPT 6.3 Astra: D for submission, B for the patch). Keeping the PR open or withdrawing it is the orchestrator's decision; the queue item says both councils recommend withdrawal.
