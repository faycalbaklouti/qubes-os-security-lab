# A GUI domain with limited rights can still assign dom0's PCI devices to the qubes it displays

An attacker controlling a limited GUI domain can assign dom0's PCI devices to itself and the qubes it displays, and change the settings of those qubes. This affects `sys-gui` and its GPU and VNC variants in the limited setup that a maintainer described on [QubesOS/qubes-issues#11323][c11323], where the pillar leaves out `admin-global-permissions`. The setup is opt-in. The boundary is dom0's hardware and the device configuration, which the maintainer said the limited setup should not change. On Qubes OS 4.3.2 with the stock packages, dom0 accepted the assignment of its PCI device `00_14.2` to a displayed qube and saved it, while it refused calls outside the GUI domain's scope.

The same assignment works with `ro`, an option on the [GUI domain page][guidoc]. Whether `ro` should also limit local rights is an open question for the maintainers. The default `rwx` setup is unaffected because it grants full control by design. If your GUI domain uses `ro` or has no `admin-global-permissions` key, run the check under "Am I affected?".

| | |
|---|---|
| **Classification** | Folder `02`, LOW (`sec:low`): both the GUI domain and its limited settings are opt-in. The attacker must already control the GUI domain, which controls the displayed windows. |
| **Affected version** | Qubes OS 4.3.2 with `qubes-mgmt-salt-dom0-virtual-machines` 4.3.19-1, tested. Source review found the same lines on `main` (`e0836d54`). Other releases were not tested. |
| **How it was proven** | Live on two bare-metal Qubes OS 4.3.2 systems with stock packages: all three setups on one, the issue's exact steps on the other. |
| **Verified fix** | None. |
| **Upstream** | Reported as [QubesOS/qubes-issues#11423][i11423] on 17 December 2026. [QubesOS/qubes-issues#11416][i11416] and [QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102][pr102], both open, are about the global rights only. |

See the [scripts and logs][proof] and [that day's other findings][notes]. [Advisory 84][adv84] covers the global write rights that stay after the pillar is lowered, and [advisory 89][adv89] the global reads of a limited GUI domain.

## Impact

The Salt formula of the GUI domain grants Admin API rights through the qrexec policy files in dom0. The `admin-global-permissions` key selects the lines for the two global files, one for writes and one for reads ([template-gui.jinja, lines 63-83][jinja-global]). Every mode grants `admin-local-rwx` to the GUI domain for itself and every qube it displays ([lines 55-61][jinja-local]). The default Admin API policy uses that file for device changes, including assignment and attachment, and for changes to properties, features, volumes and firewall rules. The device handler checks the policy only for the qube that receives the device, and it takes the back end, here dom0, from the call's argument ([admin.py, line 2050][assign-main]).

On #11323 a maintainer wrote: "Assigning devices is inherently privileged operation. When setting up limited Interface qube, such operations should not be granted". The same comment says that with `admin-global-permissions` disabled, sys-gui "should get only permissions necessary to use the system (but not modify its configuration, including devices)". It adds: "Something in between requires manual configuration not covered by salt formula we provide".

The test qube `test-gui` displayed `work` under the installed formula's policy:

| Setup | Lines of `test-gui` in the policy includes | Accepted | Refused |
|---|---|---|---|
| No `admin-global-permissions` key | 2 in `admin-local-rwx` | assigning dom0's PCI device `00_14.2` to `work` and to `test-gui` itself; setting the virtualization mode, the memory limit and the label of `work` | creating a qube, reading a global property, listing the devices of a qube that `test-gui` doesn't display |
| `admin-global-permissions: 'ro'` | 2 in `admin-local-rwx`, 3 in `admin-global-ro` | the same assignment to `work`; reading a global property | creating a qube |
| Control: the 2 lines moved to `admin-local-ro` | 2 in `admin-local-ro` | reading the label and the state of `work` | the same assignment, setting the label, shutting `work` down |

dom0 saved both assignments in `qubes.xml`. `work` never started, so neither passthrough nor use of the device was tested. The policy engine also allows attaching the device to a running qube, opening the console and importing a volume, for `work` and for `test-gui` itself ([proof page][proof]).

## Am I affected?

In dom0, for `sys-gui`:

```sh
grep admin-global-permissions /srv/pillar/base/qvm/sys-gui.sls
grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-local-rwx
```

You are affected if the first command doesn't print `rwx` and the second one prints lines. If the first command prints `ro`, the same calls work, but whether they should is the open question above. The trailing space excludes the GPU and VNC variants. For those, use `sys-gui-gpu` or `sys-gui-vnc` and the corresponding pillar file. In the test, without the key, the include file had these two lines for `test-gui`:

```text
/etc/qubes/policy.d/include/admin-local-rwx:11:test-gui @tag:guivm-test-gui allow target=dom0
/etc/qubes/policy.d/include/admin-local-rwx:12:test-gui test-gui allow target=dom0
```

## Workaround

Only the control setup was tested as a workaround. Move the two lines of the GUI domain from `admin-local-rwx` to `admin-local-ro`:

```sh
sudo sed -i '/^sys-gui /d' /etc/qubes/policy.d/include/admin-local-rwx
echo 'sys-gui @tag:guivm-sys-gui allow target=dom0' | sudo tee -a /etc/qubes/policy.d/include/admin-local-ro
echo 'sys-gui sys-gui allow target=dom0' | sudo tee -a /etc/qubes/policy.d/include/admin-local-ro
```

The test restored the files and added the lines without using these exact commands. Afterwards the GUI domain can still read the settings and the state of the qubes it displays. It can no longer assign devices, change settings or shut those qubes down. Start, Pause, Unpause, Suspend, Resume and Kill are local calls that execute, like Shutdown ([admin.py, lines 965-1029][lifecycle]), so they are probably refused too. No GUI session was tested, so other GUI domain tools may also fail. The formula restores both `admin-local-rwx` lines, so repeat the first command after each run.

## Verify

Run the second command of "Am I affected?" again. It should print nothing. Then, from inside the GUI domain, try to change the label of a qube it displays, here `work`:

```sh
echo -n green | qrexec-client-vm work admin.vm.property.Set+label
```

After the workaround this prints `Request refused`. Without it, the call succeeds and the label of `work` changes to green.

## Fix state

A fix awaits the maintainers' decision on which local rights a limited GUI domain keeps. [QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102][pr102], this audit's open pull request for the same macro, removes stale global lines and doesn't change the local ones.

## Technical details

| What happens | Source |
|---|---|
| The state adds the GUI domain to `admin-local-rwx` in every mode | `template-gui.jinja`, [lines 55-61 on `main`][jinja-local] and [lines 53-59 on `release4.3`][jinja-local-r43] |
| The pillar key selects only the global lines | `template-gui.jinja`, [lines 63-83][jinja-global] |
| The device call checks the policy for the receiving qube and takes the back end from its argument | `admin.py`, [line 2050 on `main`][assign-main] and [line 1562 on `release4.3`][assign-r43] |
| Start, Shutdown and the other lifecycle calls are local calls that execute | `admin.py` on `release4.3`, [lines 965-1029][lifecycle] |
| A maintainer's description of the limited setup | [QubesOS/qubes-issues#11323][c11323] |

## What was not tested

- Starting the displayed qube with the device, so neither passthrough nor what a qube could do with a dom0 device.
- Attaching a device to a running qube, which the policy engine allows.
- A `sys-gui` built by the formula, the part of the formula that runs inside the qube, and a GUI session.
- The GPU and VNC variants, which use the same macro.
- A Qubes OS 4.4 system.
- The workaround commands as written.

[c11323]: https://github.com/QubesOS/qubes-issues/issues/11323#issuecomment-7331052918
[i11423]: https://github.com/QubesOS/qubes-issues/issues/11423
[i11416]: https://github.com/QubesOS/qubes-issues/issues/11416
[pr102]: https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/102
[proof]: ../../proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__limited-gui-admin-local-rwx/README.md
[notes]: ../../docs/audits/entry-points-2026-12-17.md
[adv84]: 84-LOW-OPTIN-sys-gui-keeps-global-admin-write-access.md
[adv89]: 89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes.md
[guidoc]: https://doc.qubes-os.org/en/latest/user/advanced-topics/gui-domain.html
[jinja-local]: https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/blob/e0836d5424d984fa4e3ba69509889efd44bb7dfe/qvm/template-gui.jinja#L55-L61
[jinja-local-r43]: https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/blob/823040c351e11457354cc77341d99be059f5213c/qvm/template-gui.jinja#L53-L59
[jinja-global]: https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/blob/e0836d5424d984fa4e3ba69509889efd44bb7dfe/qvm/template-gui.jinja#L63-L83
[assign-main]: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/api/admin.py#L2050
[assign-r43]: https://github.com/QubesOS/qubes-core-admin/blob/d092db8bd99f77b08eefa6e63e39b3313c26db34/qubes/api/admin.py#L1562
[lifecycle]: https://github.com/QubesOS/qubes-core-admin/blob/d092db8bd99f77b08eefa6e63e39b3313c26db34/qubes/api/admin.py#L965-L1029

<details><summary>Models used for each step</summary>

| Step | Model |
|---|---|
| Finding the bug: reading the Admin API policy and the Salt state, and a first live check on bare metal | Claude Opus 5.5 |
| Verification: the three setups on a second bare-metal system | Gemini 4 Neon |
| Kind, priority and where to report it | Gemini 4 Neon |
| The second run of the issue's steps, the proof page and the issue text | Claude Opus 5.5, reviewed by GPT 6.3 Astra |
| This page | Claude Opus 5.5, reviewed by GPT 6.3 Astra |

</details>

Written with AI assistance: AI models found the bug, tested it and wrote this page from the logs on the proof page, with no step checked by hand.
