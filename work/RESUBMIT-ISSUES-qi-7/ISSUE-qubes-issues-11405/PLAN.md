# Plan: body of QubesOS/qubes-issues#11405

Author: anthropic/claude-fable-5-2. Title, unchanged: "Qubes Windows Tools: file-sender.exe follows directory symlinks inside a copied folder [bug:low]".
State: open; labels C: windows-tools, P: minor, needs diagnosis, affects-4.3. No comments, no PR. The issue was filed without a PR on purpose: the source marks link handling as unfinished, so the behaviour is the maintainer's choice.

## Problem
The content of the posted body is sound. It needs the 14 Dec form: claims that say what was observed, shorter sentences with fewer code names each, the design choice put to the maintainer as a question, and the model line. The posted text was drafted by a Gemini model and is replaced.

## Facts and where each goes (V visible, L link only, X dropped)
- V summary: copying a folder from a Windows qube to another qube also copies files from outside that folder if it contains a directory symlink; the sender follows the link as if it were a normal folder. With a link to the parent folder, the sender was still running after 15 seconds and nothing had arrived.
- V steps (4): in a Linux qube make a tree with two files and the relative directory symlink `fwd/more -> ../other`, and copy it to the Windows qube; there copy only `fwd` to a Linux qube (I ran the command behind the "Send To" entry, not the menu); look at the incoming folder of the destination; repeat with `fwd/up -> ..`.
- V expected: the copy finishes and has no files from outside `fwd`.
- V actual: the two scenarios of the installed sender as logged (12 lines, nothing renamed or cut).
- V security and the one untested item: I didn't demonstrate a security impact. The extra file came from the same Linux qube that supplied the link, because the Windows tools keep the targets of received links inside the incoming folder of their sender. Only symlinks created by the Windows tools were tested; junctions and links a user creates elsewhere go through the same code and were not.
- V cause: the sender descends into directory symlinks when it walks the selected folder (permalink to `ProcessDirectory()` at 02d51a15); a `FIXME: symlink` comment in the same file suggests that link handling is unfinished. The Linux sender sends a symlink as a symlink (the first step of the test shows it).
- V question to the maintainer: skip these links, send relative symlinks as Linux does, or stop with an error? I tried the first: a test build that skips links copied only `photo.txt` in both cases, but it doesn't tell the user that a link was left out.
- V where it ran: bare metal.
- L the runs of the rebuilt source and of the test build, the regression run with a link-free folder, the test diff: the proof folder (tracker b19c7e83).
- X line numbers of the `#if 0` block; API names of the test build; the fold with three builds (its shipped part is now visible, the rest is behind the link).

## What the first, incomplete plan round said (GPT 6.3 Astra, 17:32 UTC; copy in plan-round-1-partial/)
Four blocking points, all taken over: junctions are not in the summary any more; "still running after 15 seconds" replaces "without finishing"; the steps keep the exact tree, paths and command; the cause sentence says "descends into directory symlinks" and places the `FIXME` in the file, not in the function. Its non-blocking points are taken over too, among them the fold: only the installed sender is shown.

## Options
A. The issue carries the report and asks the design question directly; the installed sender's trace is visible; the test build is one sentence and a link.
B. Report only: drop the test build.
C. Open a PR with the skip-links change and shrink the issue to a pointer.

Trade-offs: B hides that one of the three answers was already tried and what it costs (links dropped silently). C guesses a design the source marks as open, and non-security PRs are on hold.

## Which one the maintainers would prefer: A
- https://github.com/QubesOS/qubes-issues/issues/11107: a report that made a local experiment available without turning the issue into a PR was fixed in 4.7 days.
- https://github.com/QubesOS/qubes-issues/issues/11250: a report that marks its untested part plainly got fixed.
- AGENTS.md 7e: raise design questions with the maintainer instead of guessing.
No maintainer has commented on this issue, so the preference is my inference from these sources.

## Model line
Finding by Claude Fable 5.2, verification by Gemini 4 Carbon, review by Claude Opus 5.5 (record) and this council's critics, text by Claude Fable 5.2.

## Choice
A.

## Decision after round 1 (Claude Opus 5.5, 15 Dec)
Round 1: blocking (Gemini 4 Neon 4, Claude Opus 5.5 1). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11405/round-1/RESPONSES.md.
- A stays: ask the maintainer which behaviour the sender should have, with the one tested option.
- The bug classification rests on the receiver's check, now linked (unpack.c lines 281-286, per-sender incoming folder).
- Step 2 uses the Send To menu; the note under the steps says what the test did instead. Two contiguous log excerpts replace the spliced block.
- The Linux comparison is "sends a symlink as a symlink", with its permalink; the question no longer says "relative".


## Decision after round 2 (Claude Opus 5.5, 15 Dec)
Round 2: blocking (GPT 6.3 Astra 4, Gemini 4 Neon 4; Gemini 4 Carbon timed out). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11405/round-2/RESPONSES.md.
- A stays. The steps are the commands that ran (the packer, then the command of the Send To entry), checked against the 12 Dec driver script; the packer goes into the proof folder for the judge to publish.
- The summary names links that point outside the folder; "still running after 15 seconds" stays an observation, with the untested error-dialog case in Actual.
- The whole test log is in one fold; the test build's parent run is described with its `vchan connection closed early` line.
- Pointers: `ProcessDirectory()` from the attribute check (lines 271-326), `pack.c` 188-218 at v4.3.20, tags named per repository.

## Decision after round 3 (Claude Opus 5.5, 15 Dec)
Round 3: blocking (3 valid critiques; GPT 6.3 Astra 3, Gemini 4 Neon 4, Gemini 4 Carbon 3). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11405/round-3/RESPONSES.md.
- The steps now follow the driver: empty incoming folders at the start, the packer saved first, the command run as the account `user` with its differences from the menu entry, a 15-second wait, the recursive listing and the process check, then only the test folders removed.
- The `vchan` line belongs to the harness's process check during an early shutdown of the test qubes, not to the test build; the fold explains the cut-off last case and links its separate run.
- The fold drops the test label and the test folder name, which are internal.
- Round 4 is the last regular round.

## Decision after round 4 (Claude Opus 5.5, 15 Dec)
Round 4: blocking (3 valid critiques; GPT 6.3 Astra 2, Gemini 4 Neon 3, Gemini 4 Carbon 1 blocking point). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11405/round-4/RESPONSES.md.
- A stays.
- The Linux sender sentence claims only what pack.c shows; the summary reports the observation of the run; the steps can be repeated as written (the listing in a subshell, step 4 checks `fwd/up`); step 2 leads with the tested command and gives the menu entry as untested; step 3 queries the processes once.
- The early shutdown: the visible text states only the missing process status; the fold names who shut down which qube (lane notes) and marks the cause of the `vchan` line as an inference.
- The proof folder: the packer's comment no longer names the lane, and its README says so.
- Four rounds are done, so round 5 is the arbiter round. Open between critics: how much of the shutdown goes into the visible text (GPT B1 against Neon B3), and whether to trim the visible excerpts (GPT N4).

