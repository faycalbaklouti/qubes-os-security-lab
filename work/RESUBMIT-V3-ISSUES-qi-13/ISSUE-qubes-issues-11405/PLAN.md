# Plan: body (and title) of QubesOS/qubes-issues#11405

Author: claude-opus-5-5 (lane RESUBMIT-V3-ISSUES-qi-13). Our own open issue, filed 12 Dec with the Minor bug template, tag `[bug:low]` (kept). No comments, no linked PR, nobody quoted the body. No fix PR exists on purpose: the issue asks the maintainer which behaviour the Windows sender should have.

## Problem

When a Windows qube user copies a folder to another qube with "Copy to other qube", `file-sender.exe` follows directory links inside the folder: a link to a sibling folder copies files that weren't selected, and a link to a parent folder makes the sender recurse without finishing. The live body is correct but long: sentence 1 names the binary, the release line carries a commit hash, Additional information narrates the code and the test, the fold holds the whole 3-build trace with hashes and a boot ID, the title has a `Qubes Windows Tools:` component prefix, and the disclosure is the old bare form.

## Options

A. Short report, no fold: six headings; summary in user terms; steps; one-line Expected with its design source (Linux `qfile-agent` sends a link as a link); Actual with the four received paths and the "still running" line; Additional information = cause permalink, the question to the maintainer (skip links, send them as links, or refuse), the one limitation (only links created by `file-receiver.exe` were tested), proof link, disclosure.
B. A plus one fold with the decisive lines of the run: the installed build and the test build that skips links, for both scenarios (about 15 lines). Full logs, the stock build and the regression run stay on the proof page.
C. Keep the body and only fix rule breaks (disclosure, title prefix).

## Trade-offs

- A matches human reports best (examples: summary ~30 words, no folds), but the issue claims a live result and a tested alternative ("a build that skips links fixes both"), and the rule for issues with a live result is one fold of decisive lines (D3.7).
- B costs one fold; it shows the alternative's effect, which is what the maintainer has to decide on.
- C keeps the binary name in sentence 1, the long narration and the full trace (rules D2.5, D3.7, D6 rows 3 and 8).

## Maintainers' preference (evidence)

- marmarek on qubes-devel (msg06013): non-security bugs found by code analysis wait behind user reports; this one is already filed, so the edit should make it cheap to read, not longer.
- marmarek, 14 Dec: no "unfiltered LLM output"; marmarek's verbosity feedback on QubesOS/qubes-core-admin#905. The design question must be visible and asked as a question (description skill T4).
- Human reports in qubes-issues (ex1-ex3 in this lane): short summary, numbered steps, one-line Expected and Actual, Additional information with pointers.

## Title

Change to the symptom without the component prefix (D3.3), tag kept: "Copying a folder from a Windows qube follows directory links inside it [bug:low]". The `C: windows-tools` label already carries the component.

## Choice

B, with the title change. Visible: what the user meets, steps from the tested run (the Linux qube sends the tree with the published test packer, because `qvm-copy` refuses a link that points outside the copied folder; then the Windows qube runs what the "Copy to other qube" shortcut runs), Expected with the Linux source permalink, Actual, Additional information as in A plus the fold. Dropped: hashes, boot ID, KSM, the stock build (same as installed), code narration beyond one permalink pair.

## Decision after round 1 (claude-opus-5-5, 16 Dec 2026)

B with the title change, as the critic (GPT 6.3 Astra) chose. Expected is now only the observable (the copy finishes and holds only what is in `fwd`); the Linux sender is a comparison in Additional information; the parent-link case is reported as observed (still running after 15 s, stopped by the test); the test build is described by its results, not as the fix. Every point is answered in /srv/lanes/council/RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11405/round-1/RESPONSES.md.
