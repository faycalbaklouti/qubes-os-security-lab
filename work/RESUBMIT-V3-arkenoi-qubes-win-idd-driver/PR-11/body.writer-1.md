Whoever controls `win-idd-mgmt` controls the qrexec calls it makes, and with the testbed policy installed those calls reach qubes the testbed is not meant to touch. On Qubes OS 4.3.2 with `main`, I had the management qube tag an unrelated qube `win-idd-testbed` and open a shell in it, and `local.WinWindowShot` handed it a PNG of a dom0 window. With this branch the tag call and the shell are refused, and the service returns nothing. Only setups with the optional policy installed are affected; the packaged RPM installs none of these scripts.

Both policies let the management qube read and change the tags of any qube (`admin.vm.tag.*` to `@anyvm`), and every grant they make on other qubes is keyed on a tag. So tagging any qube extends all of those grants to it, `qubes.VMShell` included. The first commit scopes the tag rules like the grants around them. `mgmt/10` loses its `@anyvm` block; the per-tag rules above it cover the kit's qubes. `dom0/12` allows Set and Remove only on `@tag:created-by-$DEV`, which Qubes OS puts on every qube the management qube creates and only dom0 can set or remove; List also covers `@tag:win-idd-testbed`. Tag names stay open, so a new test qube still joins the testbed without a dom0 visit, and `quick-upgrade.sh` can still tag its subject `win-idd-subject`. What remains: the management qube can still set any other tag on the qubes these rules cover, so a policy elsewhere that trusts such a tag would reach them.

The second commit removes the title fallback from `dom0/15`. When no window had `_QUBES_VMNAME` equal to the requested qube, the service captured the windows without that property whose title contains the qube's name. qubes-guid sets `_QUBES_VMNAME` on every window it creates for a qube, the stubdomain window of an HVM included, so the only windows the fallback could match were dom0's own. Windows are now selected by `_QUBES_VMNAME` alone. The fallback was meant for a guest without a GUI agent; that guest's display is the stubdomain window, which carries the property, so it is still captured.

Not changed: `local.WinFullScreen` (dom0/07) returns the whole screen by design.

<details><summary><strong>Testing and verification</strong></summary>

I ran one driver script on a bare-metal Qubes OS 4.3.2 machine against `main`, this branch, and this branch with both commits reverted, with every call made as a real qrexec call from inside the management qube. On `main` and the reverted branch, the management qube tagged an unrelated qube `win-idd-testbed` and opened `qubes.VMShell` in it, set `qwt-bench` on it and removed a dom0-set tag from it, and, with the testbed qube halted and a dom0 window titled `dom0 notes about testbed` open, got that window back from the screenshot service. On this branch each of those calls gets `Request refused`, and the service exits 1 with nothing. Normal use still works on this branch: the management qube tags the qube it created `win-idd-testbed` and `win-idd-subject`, removes them and shells into it; creates a qube under mgmt/10 and tags it; lists tags of and shells into a dom0-tagged testbed qube; and gets screenshots of a running testbed qube's terminal and of an agent-less HVM's stubdomain window. The offline suites pass the same 100 and fail the same 4 as on `main` (no `pwsh` on the machine); I did not test with a Windows guest or the driver, since the change is dom0 policy and a dom0 service.

Commands, full logs, screenshots and the driver script: PROOF_URL

</details>

<details><summary>Decisive lines (qube names replaced by roles)</summary>

Before, `main` 8f8725a5:

```
--- A1: mgmt sets win-idd-testbed on the unrelated qube work
0 rc=0
--- A2: mgmt opens a shell in work
shell in work  rc=0
--- C1: testbed is halted, a dom0 window titled 'dom0 notes about testbed' is open; mgmt asks for testbed's windows
rc=0
win-0.png	title-fallback(no _QUBES_VMNAME)	0x1000003	0x38a1779	dom0 notes about testbed
```

After, this branch:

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
    stubdomain window 0x1000188:
      _QUBES_VMNAME(STRING) = "test-hvm"
rc=0
win-0.png	_QUBES_VMNAME	0x1000188	0x38a5acf	test-hvm
```

</details>

Fixes #10
