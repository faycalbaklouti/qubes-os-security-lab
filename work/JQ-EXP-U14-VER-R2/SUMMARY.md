# JQ-EXP-U14-VER-R2: judge for the three EXP-U14-VER-R2 queue items

Two items are posted and one is held for spacing.

| Item | Decision | Result |
|---|---|---|
| EXP-U14-VER-R2-qm-strict-reset-5554 | posted | https://github.com/QubesOS/qubes-manager/pull/487, "settings: show and clear the PCI no-strict-reset option [bug:low]", signed commit 54f38f00efae626371c39906ca128df7223b0935 (verified, code-signing success) |
| EXP-U14-VER-R2-comment-10754 | posted | https://github.com/QubesOS/qubes-issues/issues/10754#issuecomment-7690929767 |
| EXP-U14-VER-R2-dlm-values-after-apply-8753 | held for spacing | all gates passed; re-queued as items/EXP-U14-VER-R2-dlm-values-after-apply-8753-spaced.json, to go out 24 h after the IF4 #10896 PR in the same repo and not before 2026-12-15T07:00Z |

Records: JUDGE-QUEUE/done/EXP-U14-VER-R2-qm-strict-reset-5554.md, JUDGE-QUEUE/done/EXP-U14-VER-R2-comment-10754.md, JUDGE-QUEUE/held/EXP-U14-VER-R2-dlm-values-after-apply-8753.md. Judgements are in judgements/, and the posted and ready texts in final/.

## Published to the tracker

One commit, 8f6adc3bc93887fbf534cd75bd009f12bdb7ac54, adds the six proof folders of the lane. The four tracker notes are inside them as NOTE.md (EXP-U14-01 in device-rules-merged, -03 in the 10754 folder, -04 in qmemman-proxy-close, -05 in settings-search-prohibit-start). Their absolute links became relative, and two sentences that described queue state were dropped.

- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8f6adc3bc93887fbf534cd75bd009f12bdb7ac54/proofs/QubesOS__qubes-manager__settings-search-prohibit-start/README.md
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8f6adc3bc93887fbf534cd75bd009f12bdb7ac54/proofs/QubesOS__qubes-desktop-linux-manager__global-config-device-rules-merged/README.md
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8f6adc3bc93887fbf534cd75bd009f12bdb7ac54/proofs/QubesOS__qubes-desktop-linux-manager__global-config-qmemman-proxy-close/README.md
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8f6adc3bc93887fbf534cd75bd009f12bdb7ac54/proofs/QubesOS__qubes-desktop-linux-manager__devices-widget-dispvm-templates-10754/README.md
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8f6adc3bc93887fbf534cd75bd009f12bdb7ac54/proofs/QubesOS__qubes-desktop-linux-manager__global-config-values-after-apply-8753/README.md
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8f6adc3bc93887fbf534cd75bd009f12bdb7ac54/proofs/QubesOS__qubes-manager__settings-pci-strict-reset-5554/README.md

The same commit adds qubes-issues 5554, 8753, 10618, 10754 and 10896 to the tracker's linked-issue index (EXPECTED in verification/maintainer-triage/check_index.py, and five entries in github-issues-2026-12-14.json with their own checked_at_utc). The tracker's index gate refuses any linked issue that isn't listed there.

## Notes for the orchestrator

- Publishing one folder at a time can't work for this lane: three of its folders link to each other, and the gate refuses broken relative links. The first attempt failed at that check, the second at the issue-index check; each time only this judge's files were removed from the tracker checkout, under the tracker lock. Between my attempts another lane staged its own qubes-doc folder; I didn't touch it. The batch publisher (logs/publish-batch.py) runs the same steps and gate as publish_and_push.py for several folders in one commit.
- The proofs/README.md rows for the 5554 and 8753 folders say "fix for qubes-issues#N" without a PR number; qubes-manager#487 can go into that row at the next docs refresh.
- New public actions for the status room (not posted on Matrix by this judge): QubesOS/qubes-manager#487 and the #10754 comment, both logged in ACTIONS.md.
- The temporary clone was under /tmp/opencode/JQ-EXP-U14-VER-R2 on the workstation and is deleted with the rest of the scratch.
