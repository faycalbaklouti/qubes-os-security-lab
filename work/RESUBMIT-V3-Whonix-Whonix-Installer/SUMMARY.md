# RESUBMIT-V3-Whonix-Whonix-Installer: SUMMARY (interim, 2026-12-16T06:30Z)

In progress: the Windows 11 end-to-end re-run on the final tree is waiting for the unattended
Windows install (lab host, nested KVM; 75% at 06:28 UTC). STATUS is written when the item is queued.

| PR | keep or rewrite | commits | diff before -> after (vs master) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| Whonix/Whonix-Installer#5 | rewrite (PR-5/DECISION.md) | eba0cd7 Do not search for VBoxManage or Whonix-Starter on Windows; 728f5a2 Start cmd.exe and msiexec.exe from System32 | 25+/33- -> 21+/28- | CI-equivalent per commit (test.sh, build-dummy.sh, ShellCheck, Linux build): all pass | Windows 11 re-run pending | not yet |

Councils: round 1 plan (blocking, answered), round 2 patch (blocking: needs Windows proof, answered),
round 3 shape: ship, clean, tree 0d03a08e0d9037908a6623dad8fa44507b79d72a.
