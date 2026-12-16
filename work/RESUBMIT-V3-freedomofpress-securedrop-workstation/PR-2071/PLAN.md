# PLAN: freedomofpress/securedrop-workstation#2071 to the 15 Dec standard

Problem: the PR's one commit holds the fix and its tests, and its body has a long testing section and the old model-list disclosure. The code itself answers deeplow's review with his own sketch, and he hasn't reviewed the revision yet.

## Code and commits
Option A (chosen): keep the tree a5cf1f56 and split into two commits on b7f8edbd:
1. "Accept USB paths with spaces in submission key export": files/securedrop-submission-key.py only, the existing message, Fixes #2070.
2. "Add tests for the USB export folder checks": tests/test_submission_key.py only (the script fixture and the three test cases).
Tests go after the fix because all three fail on the base (three-arm log in the proof). Each commit must pass make lint and make test-local.
Option B: four commits (space fix, ASCII checks, unmount message, tests). More reviewable per idea, but deeplow reviewed the fix as one change, the three edits are in one function and one issue (#2070's title names the space and the unmount message; the ASCII checks are his sketch for the same input), and the repo's own fix commits often bundle a small "also" (c0caeef "factor out prompt usb + vault checks, other review comments"). Rejected: churn for a reviewer mid-review.
Option C: drop the unmount message (the last shape round on 15 Dec asked for that). Rejected: #2070 reports both symptoms (its title: "logs unmount error on success"), and the live run shows `Failed to unmount drive` on main after a successful unmount and `USB drive unmounted` on this tree.
Maintainers' preference: the repository merges PRs with merge commits and keeps commits as written, and has separate test commits (a48028c "Add tests for new sd-admin-usb Filecopy RPC"), so a fix-then-tests split fits.

## Text
Option A (chosen): follow the repository's PR template as its maintainers fill it (#2072, #2052, #2057): short what-and-why paragraphs, "## Test plan" holding our bold "Testing and verification" spoiler and the decisive-line folds, "## Checklist" with the template's boxes, then "Fixes #2070" and the one-sentence disclosure last. The template's headings are the repository's convention; all three examples retain them.
Option B: no headings at all (our general rule). Rejected: every recent maintainer PR keeps the template, and dropping it reads as ignoring it.
Visible text: the space bug and its cause, the ASCII refusal and why (silent shortened path; control characters in the dom0 terminal), the unmount message. Testing spoiler: bare-metal Qubes OS 4.3.2, built RPMs, the table of three folders before and after, regression (USBDISK, Documents), what wasn't covered (sys-usb passthrough, sd-admin), unit three arms, proof link. Folds: decisive lines only.
Checklist: tick packaging (no files added or removed); leave documentation unticked with "the selected folder path must now be printable ASCII" since deeplow said docs would follow (CC nathandyer).
Title unchanged.

## Decision after round 1 (GPT 6.3 Astra)
Code A and text A. Added: a regression fold (USBDISK, Documents), per-commit lint and test results, and a new proof folder 2071-split that records the two commits, the unchanged tree and their CI logs and links the 15 Dec live proof. The shape round runs on the final tree (round 2).
