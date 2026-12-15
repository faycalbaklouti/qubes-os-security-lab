# Finding 01: gui-domain.rst: switching a GUI domain to `ro` after setup leaves it with `rwx` Admin API rights, and the revert steps leave its grants for any later qube of the same name

**Page:** `user/advanced-topics/gui-domain.rst` (QubesOS/qubes-doc `main` at `43dfee9c`, 2026-12-09), the intro paragraph on admin permissions and the section "Reverting sys-gui".
**Tested on:** private nested Qubes OS 4.3.2 lab, dom0 boot_id `c23bb9db-a6e7-4fe0-ac53-279b693b9ebc`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41`, `qubes-mgmt-salt-4.2.4-1.fc41`. Nested lab, KSM on at L0 (no timing or memory claim).

## Why it is a security issue

Attacker: whoever controls the GUI domain (`sys-gui`, `sys-gui-gpu` or `sys-gui-vnc`), for example through a bug in the GUI stack that every qube using it talks to. Boundary: the GUI domain's qrexec Admin API access to dom0. Precondition: the user created a GUI domain with the page's formula and then followed the page's advice to reduce its admin permissions from `rwx` to `ro`, or removed it with the page's revert steps and later created a qube with the same name. What was shown: after the documented switch to `ro`, a qube named `sys-gui` still created a new qube through a live `admin.vm.Create.AppVM` call, and the installed policy engine still allowed it `admin.property.Set` on global properties; with the patched steps the same live call returned `Request refused` and the engine denied both. Configuration: opt-in (GUI domains are not set up by default).

## What the page says

"By default, the configured GUI domain is a management qube with global admin permissions `rwx` but can be adjusted to `ro` ... in pillar data of the corresponding GUI domain to setup. For example, pillar data for `sys-gui` located at `/srv/pillar/base/qvm/sys-gui.sls`." The revert section ends with `qvm-remove -f sys-gui-gpu`.

## What happens on 4.3.2

The formula (`qvm/template-gui.jinja`) writes the grants with Salt `file.append` into `/etc/qubes/policy.d/include/admin-global-rwx` (when the pillar says `rwx`), `admin-global-ro` (when it says `ro`) and `admin-local-rwx`, plus a `50-gui-<name>.policy` file. `file.append` only adds lines. Switching the pillar to `ro` and applying the formula again adds the `ro` lines but leaves the `rwx` lines, so the GUI domain keeps write access. `qvm-remove` deletes the qube but none of the policy, and the policy names the qube, so a qube created later under the same name inherits everything.

| Arm | `admin-global-rwx` lines for `sys-gui` | `admin.vm.Create.AppVM` from `sys-gui` (live, through qrexec) | `admin.property.Set+stats_interval` (policy engine) |
|---|---|---|---|
| P1: page as written (shipped pillar `rwx` applied, then pillar set to `ro` and the page's commands run again) | 3 | `00` (success); dom0: `test-guimade EXISTS (created by sys-gui)` | ALLOW `[admin-global-rwx:11]` |
| P2: patched page (lines removed from `admin-global-rwx`, pillar `ro`, page's commands run) | 0 | `Request refused`; no qube created (`admin.vm.List` still works) | DENY |
| P3: page as written again (`rwx` applied, then `ro`) | 3 | `00`; `test-guimade EXISTS` | ALLOW |

| Arm | Files under `/etc/qubes/policy.d` naming `sys-gui` after the revert | A qube created later as `sys-gui`: `admin.vm.Create.AppVM` |
|---|---|---|
| C: page's revert as written (`default_guivm dom0`, `qvm-remove -f`), after arms A and B | 4 (`50-gui-sys-gui.policy`, `include/admin-global-rwx`, `include/admin-global-ro`, `include/admin-local-rwx`) | ALLOW (policy engine) |
| R3: page's revert as written again, after a fresh `rwx` setup | 3 (`50-gui-sys-gui.policy`, `include/admin-global-rwx`, `include/admin-local-rwx`) | ALLOW; live call created a qube |
| R2: patched revert (also delete the files and lines the `grep` lists) | 0 | DENY for `admin.vm.List`, `admin.vm.Create.AppVM` and `admin.property.Set` |

Verbatim (P1, `logs/22-gui-arms.log`):

```
        admin-global-permissions: 'ro'
  admin-global-rwx: 3 sys-gui line(s)
admin.vm.Create.AppVM+fedora-44-xfce sys-gui -> dom0: ALLOW [admin-global-rwx:11]
live: admin.vm.Create.AppVM+fedora-44-xfce 'name=test-guimade label=red' from sys-gui -> 00
dom0: test-guimade EXISTS (created by sys-gui)
```

P2:

```
  admin-global-rwx: 0 sys-gui line(s)
admin.vm.Create.AppVM+fedora-44-xfce sys-gui -> dom0: DENY (no matching rule found)
live: admin.vm.Create.AppVM+fedora-44-xfce 'name=test-guimade label=red' from sys-gui -> Request refused
dom0: no qube created
```

The three `rwx` lines (`sys-gui @adminvm`, `sys-gui @tag:guivm-sys-gui`, `sys-gui sys-gui`, each `allow target=dom0`) give the GUI domain the calls that the installed `90-admin-default.policy` routes to `include/admin-global-rwx`: creating qubes, setting global properties such as `updatevm`, `default_netvm` or `default_dispvm`, adding and removing storage pools and labels, starting backups, and removing the qubes that use it. They don't reach local calls on qubes that don't use the GUI domain (`admin.vm.property.Set` from `sys-gui` on `vault` was denied in arm A, `logs/20-guiA.log`).

## Method

- Arm A (`logs/20-guiA.log`): the page's four commands as written (`top.enable qvm.sys-gui`, `top.enable qvm.sys-gui pillar=True`, `qubesctl --all state.highstate`, `top.disable`). dom0's part completed (35 states, 0 failed); the template part failed with salt-ssh return code 129 under host load (the the KVM host host reached load 535-812 from another lane's job), so the GUI packages were not installed into `fedora-44-xfce`. The policy result does not depend on that part.
- Arms B/C and P1-P3/R2/R3 (`logs/21-guiBC.log`, `logs/22-gui-arms.log`): the page's commands with `qubesctl state.highstate`, which is the dom0 half of the page's `--all` run and the half that writes the policy. Decisions come from the installed qrexec policy engine (`qrexec.policy.parser.FilePolicy` on the live `/etc/qubes/policy.d`). Live calls ran inside a plain `fedora-44-xfce` qube named `sys-gui` with `qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce`; qrexec policy matches by qube name, so the qube's content does not matter for the decision.
- Everything was cleaned up: test qubes removed, the GUI-domain policy removed, the shipped pillar restored (`admin-global-permissions: 'rwx'`), `qvm.sys-gui` top disabled.

## Fix

Patch `patch/0002-gui-domain-say-how-to-take-a-GUI-domain-s-admin-righ.patch` (qubes-doc branch `gui-domain-admin-rights`, commit `05d31fa4`, author faycalbaklouti, unsigned), 9 insertions, 1 deletion in `gui-domain.rst`: say to set the pillar before the first run and to delete the GUI domain's lines from `admin-global-rwx` when switching later; in the revert section, list the policy that still names the GUI domain (`sudo grep -rl sys-gui-gpu /etc/qubes/policy.d/`) and remove it. The steps the patch describes are exactly the commands arm P2 and arm R2 ran.

A code fix in `qvm/template-gui.jinja` (remove the GUI domain from `admin-global-rwx` when the pillar says `ro`, for example with `file.line` `mode: delete`) would make the doc step unnecessary for the `ro` switch; it was not built or tested here.

Must keep working (checked in P2): `admin.vm.List` from the GUI domain (`ALLOW [50-gui-sys-gui.policy:19]`, live call returned the qube list), the `ro` grant itself (3 lines in `admin-global-ro`).

## Duplicate check

GitHub search (14 Dec, 12:15 UTC): qubes-issues `sys-gui admin-global-rwx` (5 results, none about this; #8154 "Issue installing GUI domain" is an install failure), `sys-gui remove policy leftover` (0), qubes-mgmt-salt-dom0-virtual-machines `admin-global` (3 closed PRs, unrelated). Open qubes-doc PRs: #1779 adds a developer page `developer/system/gui-domain.rst`; none touches `user/advanced-topics/gui-domain.rst`. Tracker: `admin-global-permissions` appears only in the retracted advisory 19, the PR #101 proof (sys-gui-vnc pillar) and the backup-restore-tags proof; an earlier audit pass tested a GUI domain configured `ro` from the start, not the switch. qubes-issues#6740 covers the dom0 password hash copy into `sys-gui-gpu`/`sys-gui-vnc`, a different topic.

---

Lab host names, internal paths and test-qube names in this folder were replaced with neutral ones (`test-...`, `<workdir>`, `other-lab-qube`); nothing else in the logs was changed.
