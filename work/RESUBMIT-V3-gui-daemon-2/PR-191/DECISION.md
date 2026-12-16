# QubesOS/qubes-gui-daemon#191: decision

Decision: rewrite to a one-line fix on current `main`. Kind `pr-revision`. Written by Claude Opus 5.5 in this lane, 16 Dec 2026.

## Thread state

Open, head `c61820dec99913b896dd7e4c9efa5360d0129277` (one commit on the older merge base 9d1dc964, with a `Co-authored-by: sisyphus-dev-ai` trailer), no comment, no review, no label (snapshot 2026-12-16T06:16:18Z). Linked issue QubesOS/qubes-issues#11330 (ours, from code analysis, `P: minor`, `needs diagnosis`). Nobody asked for a change, so no reply.

## What the bug is

`qubes-guid -p NAME=c:v1,v2,...` sets a CARDINAL property on the qube's windows. `parse_cmdline_prop()` stores the values in a `long` array, as Xlib expects for format-32 data, but allocates `nelements * 4` bytes, so on x86_64 half of the values are written past the allocation. With 1000 values glibc aborts in `malloc()` before any window appears (shown on main in this lane's run). Only a dom0 user who starts `qubes-guid` by hand reaches it: `qvm-start-daemon` passes only `_KDE_NET_WM_COLOR_SCHEME=s:...`.

Separately, an empty item (`c:1,,2`) ends qubes-guid through `assert(i == nelements)`. That is a clean stop on a malformed dom0 option, not memory corruption; it is left as it is (one problem per PR), so the PR says "Related to", not "Fixes".

## Owner note (C1.2)

1. Owner: the `c:` branch of `parse_cmdline_prop()`.
2. Existing idiom: the `a:` branch beside it allocates `sizeof(Atom)`.
3. Sibling sites: the `s:` and `a:` branches size their data correctly.
4. Places changed: the one `malloc()`.

## Why not keep the head

The head rewrites the parser (`strsep()`, `reallocarray()`, whitespace, sign, range and empty-item checks, a new include; 22+ 24-), which answers much more than the bug (C3.1-C3.3); its patch author isn't recorded (attribution: unknown), and it sits on an old base. The smallest fix is one line (C3.1, "this literally has a one-line fix", desktop-linux-manager #362).

## Should it exist

Found by code analysis, no user report. Lane w2a recommended withdrawing it on 15 Dec. The user's rule of 16 Dec brings submitted PRs to the current standard, and the brief lists #191; after the rewrite it is a one-line review of a heap overflow that every `c:` use hits. Withdrawal stays the orchestrator's call. `[bug:low]`: only a dom0 user can reach it.

## Code provenance and proof

The line was written in this lane (Claude Opus 5.5, transcript on aws2). New tree `4e9650aa4770fa462ebe3ca1119480165ae83de9`, so a new end-to-end run in this lane: Qubes OS 4.3.2 on real hardware (KSM off), dom0 RPMs of `main`, this tree and `main` again, cases of 1000 values, 3 values and an empty item, then a normal start through `qvm-start-daemon`; stock 4.3.20 restored with `rpm -V` clean (`proof-for-publish/QubesOS__qubes-gui-daemon__191-revision/`). The RPMs were built from commit 3ecc65fb, which has the same tree as the final commit (only the message changed after the build).

## Size

`git diff --shortstat`: PR head against its merge base 1 file, 22 insertions, 24 deletions; revision against `main` 1 file, 1 insertion, 1 deletion.
