# Inside the Qubes threat model (Qubes Security Bulletin candidates)

**As of 30 November 2026, no finding meets the bar for this folder, so it holds no advisories.**

A finding goes here only when both of these are true:

1. Both independent reviewers accept it as an attack inside the Qubes threat model.
2. A live before/after test on the updated Qubes OS 4.3.2 lab shows it.

The second review pass checked every page that used to be in this folder. None passed both tests. Each one was moved to [`02-outside-threat-model-worth-fixing/`](../02-outside-threat-model-worth-fixing/) or had parts retracted. The decision and the evidence for every claim are in the [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md).

## Where the former pages went

| Former page | Now | Decision in one line |
|---|---|---|
| 01-CRITICAL paranoid backup restore and `net.fake-ip` | [02-MEDIUM paranoid backup restore and `net.fake-ip`](../02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md) | Moved, CRITICAL withdrawn: the leftover rights after a paranoid restore reach only `admin.vm.List` and `admin.vm.Create.*`, not shown live; `net.fake-ip` values reach only that qube's own rules. |
| 02-HIGH `qubes.StartApp` and preloaded disposables | [01-MEDIUM `qubes.StartApp` and preloaded disposables](../02-outside-threat-model-worth-fixing/01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md) | Moved: preloaded disposables keeping the old firewall was shown live (trace 09), but it needs a dom0 settings change; the `qubes.StartApp` check fails only for app IDs over 37 characters. |
| 03-HIGH firstboot, Whonix and Kicksecure, U2F, other dom0 fixes | [03-MEDIUM firstboot, Whonix and Kicksecure, other dom0 fixes](../02-outside-threat-model-worth-fixing/03-MEDIUM-firstboot-usb-keyboard-ignored-whonix-kicksecure-and-dom0-fixes.md) | Moved: the ignored USB-keyboard choice is real (MEDIUM) but was not shown on a live first boot; the other items need dom0 actions; the U2F policy claim is retracted. |
| 04-MEDIUM Split-GPG | [07-LOW Split-GPG](../02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md) | Moved: both bugs are real but limited, and neither was shown live. |
| 05-MEDIUM clipboard | [04-MEDIUM clipboard](../02-outside-threat-model-worth-fixing/04-MEDIUM-gui-daemon-stale-clipboard-injection.md) | Moved: shown only in a test harness, and dom0 shows a notification naming the source qube. |
| 06-MEDIUM firewall stop and restart | [05-LOW firewall stop and restart](../02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md) | Moved: shown live (trace 01), but stopping the service needs root in the firewall qube. |
| 07-MEDIUM qmemman and QubesDB | [06-LOW qmemman and QubesDB](../02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md) | Moved: availability only. |
