# Removing sys-gui as documented leaves its Admin API policy for a later qube of that name

After the "Reverting sys-gui" steps of the GUI domain page, dom0 keeps the policy that gave the GUI domain its Admin API rights. A qube created later with the name `sys-gui` gets all of them. In two labs, a plain app qube created with that name after the revert created a qube in dom0, and in the second lab it also changed a global property. Both labs ran Qubes OS 4.3.2 with the stock package `qubes-mgmt-salt-dom0-virtual-machines` 4.3.19-1.

This is part two of [84-LOW-OPTIN: sys-gui keeps global Admin API write access](../../advisories/02-outside-threat-model-worth-fixing/84-LOW-OPTIN-sys-gui-keeps-global-admin-write-access.md). For rights retained after the permission is lowered, see [QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions](../QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/README.md).

## What the page says

The [revert section](https://github.com/QubesOS/qubes-doc/blob/43dfee9c459220c6460312505deecd9e7cc1e681/user/advanced-topics/gui-domain.rst#L178-L205) sets `default_guivm` and the `guivm` of each qube back to dom0. Then it removes the GUI domain with `qvm-remove -f`. It doesn't mention the files that the setup added under `/etc/qubes/policy.d/`.

## Result

| Run | Left after the documented revert | A qube created later with the name `sys-gui` |
|---|---|---|
| First lab, arm R3 | three files name `sys-gui` | creates a qube in dom0 |
| Second lab, arms R1 and R3 | `50-gui-sys-gui.policy` and the lines in the include files | creates a qube in dom0 and changes `stats_interval` from 3 to 6 |
| Both labs, arm R2: the revert, then the workaround below | no file names `sys-gui` | every call tried is refused, `admin.vm.List` included |

The first lab, arm R3 of [22-gui-arms.log](22-gui-arms.log):

```text
after page revert: 3 file(s) name sys-gui
  admin-global-rwx: 3 sys-gui line(s)
  admin-global-ro: 0 sys-gui line(s)
  admin-local-rwx: 2 sys-gui line(s)
a qube created later with the same name:
admin.vm.List+ sys-gui -> dom0: ALLOW [50-gui-sys-gui.policy:19]
admin.vm.Create.AppVM+fedora-44-xfce sys-gui -> dom0: ALLOW [admin-global-rwx:11]
admin.property.Set+stats_interval sys-gui -> dom0: ALLOW [admin-global-rwx:11]
live: admin.vm.List from sys-gui -> 0 dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000
live: admin.vm.Create.AppVM+fedora-44-xfce 'name=test-guimade label=red' from sys-gui -> 00
dom0: test-guimade EXISTS (created by sys-gui)
```

The second lab, arm R1 of [second-lab-2.log](../QubesOS__qubes-doc__recipe-verification-runs/second-lab-2.log). The qube there was created with `qvm-create -t fedora-44-xfce -l black sys-gui` (line 47 of [second-lab-2.sh](../QubesOS__qubes-doc__recipe-verification-runs/second-lab-2.sh)):

```text
--- R1: Page revert + plain AppVM created later named sys-gui ---
  include/admin-global-rwx: 3 sys-gui line(s)
  include/admin-global-ro: 3 sys-gui line(s)
  include/admin-local-rwx: 2 sys-gui line(s)
  policy files matching sys-gui: /etc/qubes/policy.d/include/admin-local-rwx /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro /etc/qubes/policy.d/50-gui-sys-gui.policy 
  live admin.vm.List: rc=0 out='0|dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000000000' err=''
  live admin.property.Get+default_kernel: rc=0 out='0|default=False type=str 6.18.64-1.fc41' err=''
  live admin.vm.Create.AppVM+fedora-44-xfce: rc=0 out='0|' err=''
  live admin.property.Set+stats_interval=6: rc=0 out='0|' err=''
  dom0 check: created-by-gui EXISTS (created by sys-gui)
  dom0 check: stats_interval=6 (was 3)
```

The pull request removes stale lines during a new Salt setup. A manually created qube bypasses the formula and still gets those rights.

## Lowering the rights, in the same runs

First lab, arms P1 to P3 of [22-gui-arms.log](22-gui-arms.log):

| Arm | Lines of `sys-gui` in `admin-global-rwx` | `admin.vm.Create.AppVM` from `sys-gui` |
|---|---|---|
| P1: the page as written, `rwx` changed to `ro` in pillar and applied again | 3 | allowed, the qube was created |
| P2: the three lines deleted by hand, `ro` kept, the page's commands run again | 0 | `Request refused` |
| P3: back to `rwx`, then `ro` again | 3 | allowed, the qube was created |

## The page's setup

[20-guiA.log](20-guiA.log) is the run of the page's setup commands in the first lab, with the shipped pillar. The GUI domain has no net qube, and `default_guivm` stays `dom0`, as the page says. The template part of `qubesctl --all state.highstate` failed with exit code 20, so the GUI packages weren't installed in the template. That part doesn't write the policy files in dom0.

## How to check a system

In dom0, after the revert:

```sh
ls /etc/qubes/policy.d/50-gui-sys-gui.policy
grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-local-rwx /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
```

If either command finds something while no qube is named `sys-gui`, the policy is still there.

## Workaround

Both labs ran these commands in arm R2, after the revert:

```sh
sudo rm -f /etc/qubes/policy.d/50-gui-sys-gui.policy
sudo sed -i '/^sys-gui /d' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro /etc/qubes/policy.d/include/admin-local-rwx
```

The trailing space preserves the GPU and VNC variants' lines. Only `sys-gui` was tested.

## Setup

- First lab: a private Qubes OS 4.3.2 system in a KVM virtual machine, dom0 boot_id `c23bb9db-a6e7-4fe0-ac53-279b693b9ebc`. Xen 4.19.6-7, dom0 kernel 6.18.64-1, `qubes-core-dom0` 4.3.53, `qubes-core-qrexec-dom0` 4.3.15, `qubes-core-admin-client` 4.3.36, `qubes-mgmt-salt-dom0-virtual-machines` 4.3.19-1. The template was `fedora-44-xfce` with `qubes-core-agent` 4.3.48.
- Second lab: another private Qubes OS 4.3.2 system in a KVM virtual machine, dom0 boot_id `aab5f20d-b801-4e36-ba25-5314e6b8789c`. It had the same dom0 packages and also `qubes-mgmt-salt` 4.2.4-1.
- KSM was on at the host of both systems, and nothing here depends on timing or memory. Whether dom0 had every update from `security-testing` was not checked.

## Not tested

- A qube restored from a backup under the name `sys-gui`. The policy matches by name, so it probably gets the same rights.
- The GPU and VNC variants. A rendering of the GPU variant's state shows two more files, `45-sys-gui-gpu.policy` and `/etc/qubes/input-proxy-target` (end of [second-lab-2.log](../QubesOS__qubes-doc__recipe-verification-runs/second-lab-2.log)). What they do after a revert was not tested.

## Files

- [20-guiA.sh](20-guiA.sh), [20-guiA.log](20-guiA.log), [20-guiA-highstate-full.log](20-guiA-highstate-full.log): the page's setup as written.
- [22-gui-arms.sh](22-gui-arms.sh), [22-gui-arms.log](22-gui-arms.log): arms P1 to P3 and R2 to R3. The scripts change dom0. Run them only on a scratch installation.
- The second lab's logs and scripts are in [QubesOS__qubes-doc__recipe-verification-runs](../QubesOS__qubes-doc__recipe-verification-runs/README.md).

Test qube names and work paths in these files were replaced with neutral ones, such as `test-...` and `<workdir>`. Nothing else was changed.

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5, review of the text by GPT 6.3 Astra.

Written with AI assistance.
