A compromised management qube controls its qrexec calls. With the optional testbed policy installed in dom0, it can open a shell outside the testbed and obtain a screenshot of a dom0 window. I showed both on bare-metal Qubes OS 4.3.2 with `main`: the management qube tagged an unrelated qube `win-idd-testbed` and opened a shell in it. `local.WinWindowShot` returned a PNG of a dom0 window. With this branch the tag call and the shell are refused, and the service returns nothing.

Either `dom0/12-install-policy-tagged.sh` or `mgmt/10-win-idd-all.policy` is required. Screenshots also require `dom0/15-install-window-screenshot-service.sh`. The packaged user RPM installs none of them. The screenshot part also needs a dom0 window whose title contains the name of a halted testbed qube.

Both policies let the management qube read and change the tags of any qube (`admin.vm.tag.*` to `@anyvm`). All grants on other qubes depend on tags, so tagging a qube extends every grant to it, including `qubes.VMShell`. If no window matches the requested qube by `_QUBES_VMNAME`, the service searches windows without that property for the qube's name in their titles. qubes-guid sets `_QUBES_VMNAME` on every window it creates for a qube, the stubdomain window of an HVM included, so the fallback can only match dom0's own windows.

mgmt/10 loses its four `@anyvm` tag rules; its per-tag rules for the kit's three tags stay. dom0/12 allows Set and Remove only on `@tag:created-by-$DEV`, and List on that tag and on `win-idd-testbed`. Only dom0 can set or remove the `created-by-<dev-qube>` tag assigned to each qube the dev qube creates. Unrestricted tag names let new test qubes join without dom0 intervention and let `quick-upgrade.sh` tag its subject `win-idd-subject`.

dom0/15 now selects windows by `_QUBES_VMNAME` alone. Guests without a GUI agent use the stubdomain window, so they need no title fallback.

The management qube can still set arbitrary tags on the qubes these rules cover, extending any other policy that trusts those tags to them. `local.WinFullScreen` (dom0/07) still returns the whole screen by design.

<details><summary><strong>Testing and verification</strong></summary>

I ran the same script on bare-metal Qubes OS 4.3.2 against `main`, this branch and this branch with both commits reverted. All calls used real qrexec from a throwaway management qube. On `main` the management qube tagged an unrelated qube and opened a shell in it, and the screenshot service returned a dom0 window for a halted testbed qube; on this branch the tag call and the shell get `Request refused`, and the service returns nothing. The management qube can still tag and untag the qube it created and shell into it, shell into a qube dom0 tagged `win-idd-testbed`, create and tag a qube with mgmt/10, and screenshot a running testbed's terminal and the stubdomain window of an HVM with no GUI agent. I did not test a Windows guest or the win-idd driver because only dom0 policy and a dom0 service change. The same 100 offline tests pass and the same 4 fail as on `main` (no `pwsh`). Commands, full logs, screenshots and the driver script: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4a8990dca651d62e004dbf09b05670b4cde2ffef/proofs/arkenoi__qubes-win-idd-driver__11-r2/README.md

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

Written with AI assistance: AI models found both bugs, wrote the patch and this text, and ran the tests on bare-metal Qubes OS 4.3.2, with nothing checked by hand.
