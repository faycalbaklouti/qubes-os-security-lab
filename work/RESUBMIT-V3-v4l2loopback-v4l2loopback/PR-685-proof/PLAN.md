# PLAN: new proof README for v4l2loopback/v4l2loopback#685

Author: Claude Opus 5.5 (lane RESUBMIT-V3-v4l2loopback-v4l2loopback), 16 Dec 2026.

## Problem

The queued replacement body (PR-685/body.md, the draft being revised; the live PR body is the 12 Dec text it replaces) links the 12 Dec proof README (tracker 135db2a4; body round 1 saw the same logs at 99d80af), which a Gemini 4 Carbon session wrote. The pre-judge held the item: user-facing docs must be written by a Claude model. The fix is a new README, written in this lane, for the same 12 Dec logs, in a new proof folder; the code, the commits, the title and the body text stay as they are (only the body's proof link becomes the publisher's PROOF_URL placeholder).

## What the reader needs

A v4l2loopback maintainer who clicked "proof page" in the PR's testing fold. They want, in this order: what was run and what it showed (one paragraph), the exact build and commands, a before/after table that points to the log for each row, how to rerun it, and what was not tested.

## Options

A. Copy the old README and lightly edit it. Fast, but it keeps text a Gemini model wrote, which is exactly what the hold forbids.

B. Write a new README from the logs only, keep every log file byte for byte, and keep the guest-side test scripts (`poc.c`, `writer.c`, `v4l-guest.sh`) and the tested patch. Drop the three host-side driver scripts (`run-vm.sh`, `v4l-drive.sh`, `v4l-nohard.sh`): they hold internal lab paths and lane names, and the README can say in one line what they did (a fresh VM boot per job, `hardened_usercopy=off` added to GRUB for runs D and E).

C. As B, but also keep the host-side scripts so the VM setup is fully reproducible.

Trade-offs: B keeps the page short and free of lab paths; a maintainer reruns the test inside any VM with the module, `poc.c` and `v4l-guest.sh`, which is all the result depends on. C is more complete but adds files nobody needs to verify the claim and puts lab paths on a page linked from an upstream PR.

Preferred: B. Evidence: the description skill (D2.5: no lab names or lane IDs, folds included) and the user's 15 Dec rule that full logs live on the proof page while the PR shows only decisive lines. The repository guide asks for nothing more than a build with `make` and the kernel log.

## Content rules for the new README

- Every number and claim must appear in one of the copied logs, or come from the stock and patched source trees (`diff -u` shows only the PR's hunk), or from the PR's diff. Claims in the old README that no log shows are cut: the GStreamer `v4l2sink` note and the host KSM state (neither is in any log; the KSM state is stated as "not recorded", since this is a functional test with no timing or memory claim).
- Every claim the PR body makes must be visible on this page: Ubuntu 24.04 VM, kernel 6.8.0-147-generic, `CONFIG_HARDENED_USERCOPY=y`, main 1023148 and the branch built with `make && make install`, a fresh boot per run, 1228800-byte buffer with 64 MiB `bytesused`, `kernel BUG at mm/usercopy.c:102` with MJPEG and the default format, `read()` returning 1228800 and a clean dmesg after the fix, MJPEG and YUYV streaming with ffmpeg and v4l2-ctl, tests/checkformat.sh, producer and consumer, and no test on a kernel built without hardened usercopy.
- No model list (the pipeline adds the per-step table), no lane IDs, no host names, no D0 faults; checked with `style-check --kind issue`.
- File names checked against the tracker's .gitignore with `git check-ignore -v`.

## Decision

Option B, after the plan round (see round-1/RESPONSES.md of council item RESUBMIT-V3-v4l2loopback-v4l2loopback-PR-685-proof), with these changes: the public copies of the logs and scripts replace the guest hostname `e2e-k1b-v4l` with `test-vm` and drop the lane name from two script comments, and the README says so; the kernel-log result is stated as the filtered check it is; the missing run-F script and the unlogged build command are stated as such.
