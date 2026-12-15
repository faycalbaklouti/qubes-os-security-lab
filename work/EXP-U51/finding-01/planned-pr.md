TITLE: gui-domain: say how to take a GUI domain's admin rights away again [<kind>:<priority> set by the priority judge]

If a GUI domain was set up with this page and its Admin API rights are later lowered from `rwx` to `ro` as the page suggests, it keeps `rwx`. Code running in the GUI domain (for example through a bug in the GUI daemon that every qube talks to) can then still create qubes (shown below) and, by the same policy lines, change global properties such as `default_netvm`, which the user meant to take away. The page's revert steps leave a similar gap: the policy that names the GUI domain stays, so a qube created later under the same name gets the same rights.

The formula writes the grants with Salt `file.append` into `/etc/qubes/policy.d/include/admin-global-rwx` and `admin-global-ro`. `file.append` only adds lines, and `qvm-remove` doesn't touch policy. This change says to set the pillar before the first run, how to drop the `rwx` lines when switching later, and adds a step to the revert section that lists and removes the leftover policy. A fix in `qvm/template-gui.jinja` (remove the `rwx` lines when the pillar says `ro`) would make the first part unnecessary; I can send that to qubes-mgmt-salt-dom0-virtual-machines instead if you'd rather fix it there.

Tested on Qubes OS 4.3.2 (`qubes-core-dom0` 4.3.53, `qubes-core-qrexec-dom0` 4.3.15, `qubes-mgmt-salt-dom0-virtual-machines` 4.3.19) with the page's `qubesctl` commands, a qube named `sys-gui` calling `qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce`:

| Steps | `sys-gui` lines in `admin-global-rwx` | `admin.vm.Create.AppVM` from `sys-gui` |
|---|---|---|
| page as written (`rwx` applied, then pillar `ro` and the commands again) | 3 | qube created |
| this change | 0 | `Request refused` |
| page as written again | 3 | qube created |

| Revert section | policy files naming `sys-gui` afterwards | new qube named `sys-gui`: `admin.vm.Create.AppVM` |
|---|---|---|
| page as written | 3 | qube created |
| this change | 0 | `Request refused` |

`admin.vm.List` from the GUI domain and its `ro` grant keep working with the change.

<details><summary>Full run (commands and output)</summary>

PROOF_TRACE_PLACEHOLDER: finding-01/poc/22-gui-arms.log (arms P1, P2, P3, R2, R3) and finding-01/poc/21-guiBC.log (arm C)

</details>

Proof and raw logs: PROOF_URL_PLACEHOLDER

Written with AI assistance.
