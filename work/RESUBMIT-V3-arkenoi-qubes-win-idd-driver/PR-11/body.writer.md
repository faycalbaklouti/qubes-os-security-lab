A compromised management qube controls the qrexec calls it makes, and with the optional testbed policy installed in dom0 it can cross qube isolation: it can open a shell in a qube the testbed is not meant to reach, and the window screenshot service can hand it a dom0 window. I showed both on bare-metal Qubes OS 4.3.2 with `main`: the management qube tagged an unrelated qube `win-idd-testbed` and opened a shell in it, and `local.WinWindowShot` returned it a PNG of a dom0 window. With this branch the tag call and the shell are refused, and the service returns nothing.

This needs the policy from `dom0/12-install-policy-tagged.sh` or `mgmt/10-win-idd-all.policy`, and for the screenshot part `dom0/15-install-window-screenshot-service.sh`. The packaged user RPM installs none of them. The screenshot part also needs a dom0 window whose title contains the name of a halted testbed qube.

Both policies let the management qube read and change the tags of any qube (`admin.vm.tag.*` to `@anyvm`). Every grant they make on other qubes is keyed on a tag, so tagging any qube extends all of them to it, `qubes.VMShell` included. Separately, when no window has `_QUBES_VMNAME` equal to the requested qube, the screenshot service falls back to the windows without that property whose title contains the qube's name. qubes-guid sets `_QUBES_VMNAME` on every window it creates for a qube, the stubdomain window of an HVM included, so the fallback can only match dom0's own windows.

The first commit scopes the tag rules like the grants around them. mgmt/10 loses its four `@anyvm` tag rules; its per-tag rules for the kit's three tags stay. dom0/12 allows Set and Remove only on `@tag:created-by-$DEV`, and List on that tag and on `win-idd-testbed`. Qubes OS gives every qube the dev qube creates the tag `created-by-<dev-qube>`, and only dom0 can set or remove it. Tag names stay open, so a new test qube still joins the testbed without a dom0 visit, and `quick-upgrade.sh` can still tag its subject `win-idd-subject`.

The second commit removes the title fallback from dom0/15. Windows are selected by `_QUBES_VMNAME` only. The fallback was meant for a guest without a GUI agent, but such a guest's display is the stubdomain window, which carries `_QUBES_VMNAME`, so it is still captured.

What remains: the management qube can still set any other tag on the qubes these rules cover, so a policy elsewhere that trusts such a tag would reach those qubes. `local.WinFullScreen` (dom0/07) is not changed; it returns the whole screen by design.

<details><summary><strong>Testing and verification</strong></summary>

I ran the same driver script on a bare-metal Qubes OS 4.3.2 machine against `main`, this branch, and this branch with both commits reverted, with every call made by real qrexec from a throwaway management qube. On `main` the management qube tagged an unrelated qube and opened a shell in it, and the screenshot service returned a dom0 window for a halted testbed qube; on this branch the tag call and the shell get `Request refused`, and the service returns nothing. The management qube can still tag and untag the qube it created and shell into it, shell into a qube dom0 tagged `win-idd-testbed`, create and tag a qube with mgmt/10, and screenshot a running testbed's terminal and the stubdomain window of an HVM with no GUI agent. I did not test with a Windows guest or the win-idd driver, since the change is dom0 policy and a dom0 service; the offline suites pass the same 100 and fail the same 4 as on `main` (no `pwsh` on the test machine). Commands, full logs, screenshots and the driver script: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

Qube names are replaced by their roles. Before, on `main`:

```
--- A1: mgmt sets win-idd-testbed on the unrelated qube work
0 rc=0
--- A2: mgmt opens a shell in work
shell in work  rc=0
--- C1: testbed is halted, a dom0 window titled 'dom0 notes about testbed' is open; mgmt asks for testbed's windows
rc=0
win-0.png	title-fallback(no _QUBES_VMNAME)	0x1000003	0x38a1779	dom0 notes about testbed
```

After, on this branch:

```
--- A1: mgmt sets win-idd-testbed on the unrelated qube work
Request refused  rc=126
--- A2: mgmt opens a shell in work
Request refused  rc=126
--- C1: testbed is halted, a dom0 window titled 'dom0 notes about testbed' is open; mgmt asks for testbed's windows
rc=1
--- A4 (must keep working): mgmt admits child, the qube it created, and opens a shell there
0 rc=0
shell in child  rc=0
--- C3 (must keep working): test-hvm is an HVM with no OS and no GUI agent; mgmt asks for its window
rc=0
win-0.png	_QUBES_VMNAME	0x1000188	0x38a5acf	test-hvm
```

</details>

Fixes #10
