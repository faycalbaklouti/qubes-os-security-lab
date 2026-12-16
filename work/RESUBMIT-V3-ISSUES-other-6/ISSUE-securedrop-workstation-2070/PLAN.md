# PLAN: freedomofpress/securedrop-workstation#2070 issue body rework

## Problem
Exporting the Submission Key to a USB drive with `securedrop-submission-key export --target usb` refuses the drive when its label has a space ("Selected folder is not on a USB drive: '/run/media/user/USB DISK'"), because the `/media/` prefix check runs on the `shlex.quote()` output. A successful export also prints "Failed to unmount drive" although the drive was unmounted.

legoktm asked for a PR (11 Dec); our PR #2071 is open, deeplow requested changes on 15 Dec and the revision answering them is pushed. The PR carries the explanation and the live runs.

## Options
A. Pointer only: two sentences, "Fixed by #2071", trailer.
B. The repository's bug template (`.github/ISSUE_TEMPLATE/bug_report.md`: Description, Steps to Reproduce, Expected Behavior, Actual Behavior, Comments), each filled with one or two lines; Comments points to #2071 and the proof page. One short fold is not needed: Actual quotes the one error line.
C. Keep the current long body with three pytest/ruff folds. Rejected: those logs are from a stub test, partly unrelated failures, and confuse.

## Maintainers' preference (evidence)
- Two of three answered issues by others use the template headings (#2032 by beartester34, #2028 by deeplow); #2042 (nathandyer) is free-form. The template is the repository's own.
- legoktm's only comment asked for a PR, now open; ben's steer (issue short when a PR exists).
- So B, very short. The duplicate checkbox line of the template stays out (it is a filing aid, not content)? Council to judge; B keeps it ticked if kept.

## Scope
- Only the two problems this issue reported (space in label, wrong unmount message). The non-ASCII and control-character refusal that #2071 added after deeplow's review belongs to the PR, not to this issue; mention nothing about it, or at most that #2071 covers more.
- No sentence of legoktm's comment is quoted in the body; nothing to keep word for word.

## Kind and title
- `[bug:low]` stays. No security claim.
- Title change proposed: "Submission key export refuses USB drives whose label has a space [bug:low]" (symptom first, no function name). The unmount message stays in the body.

## What goes where
- Visible: template sections, the error line, release (main `b7f8edbd553f`, 1.10.0~rc1 packages), fix pointer.
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2354e66956ce9fe7770f576b1ccb7ade4e7b1967/proofs/freedomofpress__securedrop-workstation__2071-revision/README.md
- Dropped: pytest/ruff folds, the stale patch link, the function name in the title.

## Decision
Option B with the repository template (round-1 RESPONSES.md): two cases in Steps, one plain fold under Comments, no checkbox, "proposed fix: #2071". Title: "Public key export to USB fails when the folder path contains a space [bug:low]".
