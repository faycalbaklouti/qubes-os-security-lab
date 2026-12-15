# JQ-IF4: independent judge for lane IF4 (2026-12-13, 01:03-01:31 UTC)

STATUS: done. Nothing was posted publicly by this lane, so ACTIONS.md has no new entries.

| Item | Decision | Failed gate | Next step |
|---|---|---|---|
| IF4-usb-proxy-port-lock-11120 (QubesOS/qubes-issues#11120, usb-import port race) | held, re-queued as `items/IF4-usb-proxy-port-lock-11120-spaced.json` | spacing: usb-proxy#66 opened 2026-12-12 16:49:32 UTC, no maintainer activity on #65/#66 | not_before 2026-12-13T16:49:32Z; post the judge's commit 41f8c36e (fix only), title `usb-import: lock vhci_hcd port selection and attach [bug:mid]` |
| IF4-dlm-missing-device-rules-10896 (QubesOS/qubes-issues#10896, false duplicate rules for missing devices) | held, re-queued as `items/IF4-dlm-missing-device-rules-10896-spaced.json` | spacing: JQ-IF6 opened desktop-linux-manager#368 at 2026-12-13 01:24:31 UTC | not_before 2026-12-14T01:24:31Z; post the lane's commit 4218b29d, title `global config: don't flag rules for missing devices as duplicates [bug:mid]` |

Both items pass the other gates. Both issues are user reports that are open and unassigned, with no other PR and nobody working on them. The maintainer-view review and the end-to-end proof both pass, and there is no maintainer stop request. Details are in `JUDGE-QUEUE/held/<id>.md`.

## What the judge changed
- #11120: dropped the lane's integration test `test_012_assign_multiple`. It never ran (only the TC_30 unit tests ran), it can't fail deterministically without the fix, and it reloads dummy_hcd in the backend. The judged commit `41f8c36e06c9928586e8ad666b9b74196f4f2a2d` (tree 2d2b481b) changes only src/usb-import and has a clearer message. Its usb-import is byte-identical to the file installed in the live after run once rpmbuild's /bin/sh to /usr/bin/sh shebang rewrite is applied (sha256 76527728..., stock db3c5a22... in the same way).
- #10896: the code is unchanged. The judge reran the unit tests on aws4 in a fedora:41 container with the repo's CI setup. The 2 new tests fail on main and 37 pass with the fix. A throwaway check confirms that on main the Edit dialog hides the "not currently connected" notice for an unplugged rule. black 26.5.1 is clean. Log: `evidence/judge-unit-rerun-10896.log`.
- Both bodies were rewritten for a busy maintainer: a plain lead, a plain-word table, visible key lines, an honest "Tested" paragraph (nested lab, KSM on, scripted GUI, untested scope) and verbatim folds. Both render cleanly through the GitHub Markdown API, and `Written with AI assistance.` is the last line.

## Checks
- Matrix inbox (`matrix/matrix-inbox.jsonl`, read at 01:15 and 01:27 UTC): no message from an invisiblethingslab.com account after 2026-12-13 00:25 UTC. The latest is ben's at 2026-12-12 17:58 UTC. The file was last written at 00:26:17 UTC, and `matrix_bot.py wait` is running.
- #10896 and EXP-U14-01 (checked 01:34 UTC on request): no conflict. They share no lines, apply in either order to the same tree and pass 42 tests together, and each fix's tests fail without its own patch. The two identity tuples answer different questions: `rule_device_key()` mirrors qubesd's own assignment equality, while `assignment_id()` groups rows and needs mode and options. So the PR stays as judged and EXP-U14-01 stays in the tracker. Details: `held/IF4-dlm-missing-device-rules-10896.md`, log `evidence/exp-u14-01-interplay.log`.
- #368 touches qui/updater only. Both commits cherry-pick cleanly onto release4.3, so no backport PR is offered; the bodies say they apply cleanly.

## Files
- `planned/`: judged titles and bodies `pr-11120-*.judged.*` and `pr-10896-*.judged.*`
- `bundles/fix1-11120-judged.bundle` and `patches/0001-usb-import-lock-vhci_hcd-port-selection-and-attach.judged.patch`
- `evidence/`: judge-unit-rerun-10896.log, run.sh, scratch_edit_check.py
- Temporary clones: /tmp/opencode/JQ-IF4 on the workstation and /srv/qubes-lab/runs/JQ-IF4-ci on aws4, both deleted.
