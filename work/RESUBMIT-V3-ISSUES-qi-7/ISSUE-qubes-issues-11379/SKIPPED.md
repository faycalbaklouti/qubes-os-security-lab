# QubesOS/qubes-issues#11379: skipped, no text written

The bug is gone from upstream. Marek Marczykowski-Górecki committed 9d4e53d7 on qubes-app-linux-usb-proxy main on 15 Dec 2026 03:50 +0100: "Revert "Query attachments from cache"", which reverts fbe494a2, the commit that introduced the frontend VM in on_device_list_attached. On current main (9d4e53d7) the handler is back to the released form (it iterates get_all_devices and yields devices whose attachment is the VM), and released packages never had fbe494a2.

A rewritten body would describe a bug that no longer exists on any branch, so I wrote nothing. Our fix PR QubesOS/qubes-app-linux-usb-proxy#65 now targets code that main no longer has.

For the orchestrator (not done here, no credentials and outside this brief): the issue and PR #65 are probably resolved by the revert. A short comment on #11379 noting 9d4e53d7, and closing or withdrawing #65, is a decision for the orchestrator and the maintainers. The issue was not edited, and no queue item was made.

Checked: snapshot 2026-12-16T03:03Z (no comments on #11379 or #65), /srv/qubes-lab/repos/qubes-app-linux-usb-proxy origin/main 9d4e53d7 (git log 4591e95c..origin/main shows only the revert).
