# qubesctl's qrexec rules outlive a killed run

Unconfirmed lead, not sent. No security impact demonstrated. Seen while testing QubesOS/qubes-mgmt-salt#50; it is the same on main and with that PR's revision.

## What was seen

For each target qubesctl adds three lines to `/run/qubes/policy.d/30-qubesctl-salt.policy` and removes them when the run ends:

    qubes.Filecopy * disp-mgmt-<target> <target> allow user=root
    qubes.VMShell * disp-mgmt-<target> <target> allow user=root
    qubes.VMRootShell * disp-mgmt-<target> <target> allow user=root

When qubesctl is killed with SIGKILL while salt runs, the three lines stay, with the management DispVM still running. That much is expected: a killed process can't clean up.

The lines also survive the next run for the same target. That run adds the three lines a second time and removes one copy of each at its end, so the file still holds one copy. They stay until something removes them or the system reboots (the file is under `/run`).

Qubes OS 4.3.2 on real hardware, qubes-core-dom0 4.3.53, `qubes-mgmt-salt-admin-tools` built from main (f3619c8a) and from the #50 revision (tree c4bdb40c, and again the final tree 2875bb75). Logs in the proof folder of #50: `sigkill-main.log` and `sigkill-fix.log` (the final tree's run). A reviewer in the last council round of the #50 revision reached the same reading from the code: `qrexec_policy()` appends a line even when it is already there and removes only the first copy. Both show the policy file after the kill, after the next run, and after the run that followed the removal of the leftover DispVM.

## Why it may matter

While the lines are there, any qube named `disp-mgmt-<target>` may call `qubes.VMRootShell` in `<target>` as root, with no qubesctl run involved. After the leftover DispVM is gone, the name is free. A qube with that name could come from a backup restored with `qvm-backup-restore --paranoid-mode`, as in QubesOS/qubes-issues#11412.

This was not tested. It needs three things in a row: a qubesctl that ended without its cleanup since the last boot (SIGKILL, the OOM killer, a crash), a restore of such a backup, and a start of the restored qube. The fix in #50 doesn't cover it, because that fix is about which qube qubesctl uses, and here qubesctl doesn't run at all.

## What would settle it

A finder and a verifier lane: leave the lines as above, create a qube with the name through a paranoid-mode restore, start it, and call `qubes.VMRootShell` in the target from it. If that works, a fix belongs in `qrexec_policy()`, for example removing every copy of a line instead of the first one, and removing a target's old lines before a run adds new ones.
