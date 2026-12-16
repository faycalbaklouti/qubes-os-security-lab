# PR-4 decision: rewrite (same behaviour, code written again in this lane)

PR: https://github.com/nil0x42/qubes-screenshooter/pull/4, head `4f7b11534bc5`, base `master` `8ac06ad8e06a`, open, no comments or reviews (GitHub snapshot of 2026-12-16T05:11:57Z).

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-16T05:55Z
guide read: qubes-screenshooter has no repository guide (neither `qubes-code-quality/references/repos/` nor the STYLE-* dirs on the lab host have one); the generic rules and the two upstream scripts were used as the reference.

## Why rewrite and not keep

DEEP-ATTRIB (RESUBMIT-ATTRIB/attribution.json) records the patch author as unknown: commit 4f7b11534b first appears in the output of session K1a-sub (a judge-and-submit session) with no edits before it, and none of its added lines appear in assistant-written input in the searched stores. Under the brief, code whose transcript is missing is written again in this lane. Every changed line on the new branch was written in this session (Claude Opus 5.5) with the edit tool.

## Owner and design

- Owner: `vm_screenshot` in each script. It strips the image and then hands the file to `qvm-move-to-vm`, so the check belongs there, before the move.
- Existing idiom: upstream stops on failure with `... or die "...\n"` (`front_vm`, the `_NET_ACTIVE_WINDOW` match) and reports success with `notify-send 'Qubes Screenshot', ...`. The new `fail` sub is those two lines put together, so the user sees why nothing arrived. A plain `die` would be quieter. It's a keyboard-shortcut tool, so a bare `die` leaves the user with no feedback at all.
- Places changed: active-vm (after the `xwininfo` backticks, the crop `mogrify`, the strip `mogrify`) and chosen-vm (the strip `mogrify`).
- Duplication: `notify-send` plus `die` on failure: 0 places on base, 2 on head (the `fail` sub in active-vm with three callers, and one inline `or do { ... }` block in chosen-vm, which has one failure point; council round 1 asked for no one-caller helper, C3.2). The repository is two standalone scripts with no shared module, and each already carries its own copy of the move, notify and `qvm-run` code. A shared Perl module would add an install step to the README for a 4-line sub.
- Change from the PR head: the two `mogrify` calls keep upstream's string form `system "mogrify ..."`. The PR head rewrote them to list form, which isn't needed for this bug (the path comes from xfce4-screenshooter in dom0). For the paths xfce4-screenshooter writes (no spaces or shell metacharacters), both forms run the same command, and a missing `mogrify` gives a non-zero result in both. Argument handling is left as upstream has it.

## Size

`git diff --shortstat master`: PR head 2 files, 19 insertions, 3 deletions; new branch after council round 1, 2 files, 15 insertions, 3 deletions. Smaller.

## Commits and tests

One commit, as before. The repository has no test suite or CI, so there's no test commit to split out. Verification is the end-to-end run in a real dom0 (stock, patched, reverted, plus the normal case with both tools installed) and a stub run of both scripts (`stubtest.sh`).

## Kind

`[bug:low]`, unchanged. The tool's stated purpose (README, "OPSEC") is that a screenshot the user later shares carries no qube name, label color or metadata. When a README dependency is missing, it silently fails open and reports success. That's a functional failure of an opt-in community tool. No attacker controls an input and no Qubes isolation boundary is crossed, so it isn't `sec`.
