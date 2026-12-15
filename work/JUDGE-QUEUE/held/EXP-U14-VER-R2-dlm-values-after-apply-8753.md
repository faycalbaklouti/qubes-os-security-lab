# EXP-U14-VER-R2-dlm-values-after-apply-8753: held for spacing (judge JQ-EXP-U14-VER-R2, 2026-12-14T07:23:30Z)

Every quality gate passed with the judged text; the PR is held only for pacing. IF4-dlm-missing-device-rules-10896-spaced, another new PR for the same repository, is queued ahead of it and was still unclaimed and unposted at 07:25 UTC on 14 Dec. Judges open at most one new PR per repository per 24 h, and the lane's own not_before (2026-12-15T07:00Z) is still in the future.

Judged text, ready to post (proof links already point at tracker commit 8f6adc3bc93887fbf534cd75bd009f12bdb7ac54):
- title: /srv/qubes-lab/runs/completion-20261212/JQ-EXP-U14-VER-R2/final/pr-8753-title.txt ("global config: show the saved values after Apply [bug:mid]")
- body: /srv/qubes-lab/runs/completion-20261212/JQ-EXP-U14-VER-R2/final/pr-8753-body.md
- commit: lane bundle bundles/qubes-desktop-linux-manager-pr-8753.bundle, commit 74924d3d7667335fb234d0685fa9144d7f6f2b48 on main 364dc8a9 (still the live main on 14 Dec), unsigned, author faycalbaklouti noreply. Re-sign with C639016166787AC6 keeping author and message, and check the tree is unchanged.
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8f6adc3bc93887fbf534cd75bd009f12bdb7ac54/proofs/QubesOS__qubes-desktop-linux-manager__global-config-values-after-apply-8753/README.md

Priority [bug:mid] and why: see judgements/QubesOS__qubes-desktop-linux-manager__8753-planned.md. A saved setting is silently undone by the next Apply, and the user report is P: default.

Duplicate decision on 14 Dec: no PR in the repository mentions 8753 (the only search hit, #291, matches a benchmark number in a CI comment), the #8753 timeline has no linked PR, and our open PRs there (#363, #365, #366, #368) are about other problems. #345 (hippalectryon-0, fixes #8796) changes the same function for a different bug and merges cleanly.

What unblocks it: re-queued as items/EXP-U14-VER-R2-dlm-values-after-apply-8753-spaced.json. Post it once the IF4 #10896 PR has been open for 24 h and not before 2026-12-15T07:00Z, after a fresh duplicate, steer and main-head check.
