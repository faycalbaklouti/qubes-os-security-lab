# Tracker note: after stage 4 of the R4.3 upgrade, a command sent as root runs as `user` in qubes that are still running (not security, not sent)

After stage 4 of the R4.3 upgrade, a command that dom0 sends as root to a running qube runs as the default user instead. This happens once stage 4 has upgraded the qube's template, in qubes that were started before that. dom0 prints no error. After the qube is restarted, the same call runs as root again.

I saw it on 14 Dec 2026 while testing QubesOS/qubes-dist-upgrade#26 again. The system was R4.2.4 from the signed ISO with the template fedora-41-xfce, upgraded with qubes-dist-upgrade 4.2.5-1. It is not related to that pull request.

## How to see it

After stage 6 and before the reboot, sys-net and a qube `work` had been running since the first R4.3 boot. `qvm-run -p -u root <qube> 'id -un'` then printed `user` for both (proof folder of the revision, `logs/patched-root-probe.txt`):

```
features of fedora-41-xfce: qrexec 1 os-version 41 qubes-agent-version 4.3 template-release 202501300253
sys-net, qvm-run -p -u root 'id -un': user
sys-net, agent package: qubes-core-agent-4.2.47-1.fc41.x86_64 qubes-core-qrexec-4.2.25-1.fc41.x86_64
work, qvm-run -p -u root 'id -un': user
qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
```

In the same boot before stage 4, and again after the reboot, `dmesg` sent the same way printed the kernel log. Between stage 4 and the reboot it printed `dmesg: read kernel buffer failed: Operation not permitted`. The official package behaves the same. The logs are `logs/patched-stages-4-6.txt`, `logs/patched-after-reboot.txt` and `logs/official-stages-4-6.txt` in the proof folder.

## Cause

I did not check the source. My guess from the output above: dom0 picks the way it passes the user from the `qubes-agent-version` feature, which a qube takes from its template. The template reports 4.3 as soon as stage 4 has upgraded it, while the running qubes still run the 4.2 agent.

## Effect

A command that needs root fails or does less than asked. It never runs with more rights than asked, so this is not a security issue. Stage 5 of the upgrade sends commands as root only to templates and standalones, which it starts itself.

No user has reported this, so it stays in the tracker.

Models used: finding and verification by Claude Fable 5.2, text by Claude Fable 5.2.

Written with AI assistance.
