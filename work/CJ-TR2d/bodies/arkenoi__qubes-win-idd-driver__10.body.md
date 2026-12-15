Two `dom0` isolation bugs affect the optional developer testbed scripts (not the user `.noarch.rpm`):

1. Both `dom0/12-install-policy-tagged.sh` and `mgmt/10-win-idd-all.policy` allow `admin.vm.tag.Set * $DEV @anyvm allow target=dom0`. Verified with the real Qubes qrexec policy engine: a compromised `win-idd-mgmt` can tag `vault` with `win-idd-testbed`, immediately unlocking `qubes.VMShell` and copying `vault`'s private volume.
2. `dom0/15-install-window-screenshot-service.sh` Pass 2 falls back to matching window titles without `_QUBES_VMNAME` when the target VM has 0 mapped windows. Verified on Xvfb with real X tools: a halted tagged qube named `user` returned a screenshot of a `dom0` `user@dom0: ~/secrets` terminal.

Separately, `v4.3.49` still bundles the stock 4.2.2 `open-url.exe` (`QubesOS/qubes-issues#11363`, fix in `QubesOS/qubes-core-agent-windows#20`) and `vm-file-editor.exe` (`#11364`, explicit-editor fix in `QubesOS/qubes-core-agent-windows#21`); pulling both fixes and listing them in `ours-wins.psd1` closes those guest issues too. Opening a PR for the testbed policy and screenshot fixes.

Full output of the tests mentioned above (verbatim; only lab host names removed):

<details><summary>Real qrexec policy parser</summary>

The real Qubes qrexec policy parser, and the screenshot script with real X tools under Xvfb; not run in dom0.

```text
### 12=12.pre.sh
  FAIL allow  mgmt sets win-idd-testbed on vault  [admin.vm.tag.Set +win-idd-testbed -> vault]
  FAIL allow  mgmt sets win-idd-testbed on sys-net  [admin.vm.tag.Set +win-idd-testbed -> sys-net]
  FAIL allow  mgmt sets an arbitrary tag on its own new qube  [admin.vm.tag.Set +gpg-client -> win11-new]
  FAIL allow  mgmt sets an arbitrary tag on vault  [admin.vm.tag.Set +gpg-client -> vault]
  FAIL allow  mgmt reads vault's tags  [admin.vm.tag.List + -> vault]
  info allow  then: VMShell on vault (if it got tagged)  [qubes.VMShell + -> vault]
  OK   allow  LEGIT: mgmt tags the qube it created  [admin.vm.tag.Set +win-idd-testbed -> win11-new]
  OK   allow  LEGIT: mgmt lists tags of a testbed qube  [admin.vm.tag.List + -> win-test]
  OK   allow  LEGIT: mgmt lists tags of its own new qube  [admin.vm.tag.List + -> win11-new]
  OK   allow  LEGIT: mgmt untags a testbed qube  [admin.vm.tag.Remove +win-idd-testbed -> win-test]
  OK   allow  LEGIT: VMShell on a testbed qube  [qubes.VMShell + -> win-test]
  OK   allow  LEGIT: property.Set on a testbed qube  [admin.vm.property.Set +netvm -> win-test]
  result: FAIL (5 unexpected)
### 12=12.v1-subf6.sh
  OK   deny   mgmt sets win-idd-testbed on vault  [admin.vm.tag.Set +win-idd-testbed -> vault]
  OK   deny   mgmt sets win-idd-testbed on sys-net  [admin.vm.tag.Set +win-idd-testbed -> sys-net]
  OK   deny   mgmt sets an arbitrary tag on its own new qube  [admin.vm.tag.Set +gpg-client -> win11-new]
  OK   deny   mgmt sets an arbitrary tag on vault  [admin.vm.tag.Set +gpg-client -> vault]
  OK   deny   mgmt reads vault's tags  [admin.vm.tag.List + -> vault]
  info allow  then: VMShell on vault (if it got tagged)  [qubes.VMShell + -> vault]
  OK   allow  LEGIT: mgmt tags the qube it created  [admin.vm.tag.Set +win-idd-testbed -> win11-new]
  FAIL deny   LEGIT: mgmt lists tags of a testbed qube  [admin.vm.tag.List + -> win-test]
  FAIL deny   LEGIT: mgmt lists tags of its own new qube  [admin.vm.tag.List + -> win11-new]
  FAIL deny   LEGIT: mgmt untags a testbed qube  [admin.vm.tag.Remove +win-idd-testbed -> win-test]
  OK   allow  LEGIT: VMShell on a testbed qube  [qubes.VMShell + -> win-test]
  OK   allow  LEGIT: property.Set on a testbed qube  [admin.vm.property.Set +netvm -> win-test]
  result: FAIL (3 unexpected)
### 12=12.v2.sh
  OK   deny   mgmt sets win-idd-testbed on vault  [admin.vm.tag.Set +win-idd-testbed -> vault]
  OK   deny   mgmt sets win-idd-testbed on sys-net  [admin.vm.tag.Set +win-idd-testbed -> sys-net]
  OK   deny   mgmt sets an arbitrary tag on its own new qube  [admin.vm.tag.Set +gpg-client -> win11-new]
  OK   deny   mgmt sets an arbitrary tag on vault  [admin.vm.tag.Set +gpg-client -> vault]
  OK   deny   mgmt reads vault's tags  [admin.vm.tag.List + -> vault]
  info allow  then: VMShell on vault (if it got tagged)  [qubes.VMShell + -> vault]
  OK   allow  LEGIT: mgmt tags the qube it created  [admin.vm.tag.Set +win-idd-testbed -> win11-new]
  OK   allow  LEGIT: mgmt lists tags of a testbed qube  [admin.vm.tag.List + -> win-test]
  OK   allow  LEGIT: mgmt lists tags of its own new qube  [admin.vm.tag.List + -> win11-new]
  OK   allow  LEGIT: mgmt untags a testbed qube  [admin.vm.tag.Remove +win-idd-testbed -> win-test]
  OK   allow  LEGIT: VMShell on a testbed qube  [qubes.VMShell + -> win-test]
  OK   allow  LEGIT: property.Set on a testbed qube  [admin.vm.property.Set +netvm -> win-test]
  result: PASS (0 unexpected)
### 10=10.pre.policy
  FAIL allow  mgmt sets win-idd-testbed on vault  [admin.vm.tag.Set +win-idd-testbed -> vault]
  FAIL allow  mgmt sets win-idd-testbed on sys-net  [admin.vm.tag.Set +win-idd-testbed -> sys-net]
  FAIL allow  mgmt sets an arbitrary tag on its own new qube  [admin.vm.tag.Set +gpg-client -> win11-new]
  FAIL allow  mgmt sets an arbitrary tag on vault  [admin.vm.tag.Set +gpg-client -> vault]
  FAIL allow  mgmt reads vault's tags  [admin.vm.tag.List + -> vault]
  info allow  then: VMShell on vault (if it got tagged)  [qubes.VMShell + -> vault]
  OK   allow  LEGIT: mgmt tags the qube it created  [admin.vm.tag.Set +win-idd-testbed -> win11-new]
  OK   allow  LEGIT: mgmt lists tags of a testbed qube  [admin.vm.tag.List + -> win-test]
  OK   allow  LEGIT: mgmt lists tags of its own new qube  [admin.vm.tag.List + -> win11-new]
  OK   allow  LEGIT: mgmt untags a testbed qube  [admin.vm.tag.Remove +win-idd-testbed -> win-test]
  OK   allow  LEGIT: VMShell on a testbed qube  [qubes.VMShell + -> win-test]
  OK   allow  LEGIT: property.Set on a testbed qube  [admin.vm.property.Set +netvm -> win-test]
  result: FAIL (5 unexpected)
### 10=10.v2.policy
  OK   deny   mgmt sets win-idd-testbed on vault  [admin.vm.tag.Set +win-idd-testbed -> vault]
  OK   deny   mgmt sets win-idd-testbed on sys-net  [admin.vm.tag.Set +win-idd-testbed -> sys-net]
  OK   deny   mgmt sets an arbitrary tag on its own new qube  [admin.vm.tag.Set +gpg-client -> win11-new]
  OK   deny   mgmt sets an arbitrary tag on vault  [admin.vm.tag.Set +gpg-client -> vault]
  OK   deny   mgmt reads vault's tags  [admin.vm.tag.List + -> vault]
  info allow  then: VMShell on vault (if it got tagged)  [qubes.VMShell + -> vault]
  OK   allow  LEGIT: mgmt tags the qube it created  [admin.vm.tag.Set +win-idd-testbed -> win11-new]
  OK   allow  LEGIT: mgmt lists tags of a testbed qube  [admin.vm.tag.List + -> win-test]
  OK   allow  LEGIT: mgmt lists tags of its own new qube  [admin.vm.tag.List + -> win11-new]
  OK   allow  LEGIT: mgmt untags a testbed qube  [admin.vm.tag.Remove +win-idd-testbed -> win-test]
  OK   allow  LEGIT: VMShell on a testbed qube  [qubes.VMShell + -> win-test]
  OK   allow  LEGIT: property.Set on a testbed qube  [admin.vm.property.Set +netvm -> win-test]
  result: PASS (0 unexpected)
### 10=10.pre.policy 12=12.v1-subf6.sh
  FAIL allow  mgmt sets win-idd-testbed on vault  [admin.vm.tag.Set +win-idd-testbed -> vault]
  FAIL allow  mgmt sets win-idd-testbed on sys-net  [admin.vm.tag.Set +win-idd-testbed -> sys-net]
  FAIL allow  mgmt sets an arbitrary tag on its own new qube  [admin.vm.tag.Set +gpg-client -> win11-new]
  FAIL allow  mgmt sets an arbitrary tag on vault  [admin.vm.tag.Set +gpg-client -> vault]
  FAIL allow  mgmt reads vault's tags  [admin.vm.tag.List + -> vault]
  info allow  then: VMShell on vault (if it got tagged)  [qubes.VMShell + -> vault]
  OK   allow  LEGIT: mgmt tags the qube it created  [admin.vm.tag.Set +win-idd-testbed -> win11-new]
  OK   allow  LEGIT: mgmt lists tags of a testbed qube  [admin.vm.tag.List + -> win-test]
  OK   allow  LEGIT: mgmt lists tags of its own new qube  [admin.vm.tag.List + -> win11-new]
  OK   allow  LEGIT: mgmt untags a testbed qube  [admin.vm.tag.Remove +win-idd-testbed -> win-test]
  OK   allow  LEGIT: VMShell on a testbed qube  [qubes.VMShell + -> win-test]
  OK   allow  LEGIT: property.Set on a testbed qube  [admin.vm.property.Set +netvm -> win-test]
  result: FAIL (5 unexpected)
### 10=10.v2.policy 12=12.v2.sh
  OK   deny   mgmt sets win-idd-testbed on vault  [admin.vm.tag.Set +win-idd-testbed -> vault]
  OK   deny   mgmt sets win-idd-testbed on sys-net  [admin.vm.tag.Set +win-idd-testbed -> sys-net]
  OK   deny   mgmt sets an arbitrary tag on its own new qube  [admin.vm.tag.Set +gpg-client -> win11-new]
  OK   deny   mgmt sets an arbitrary tag on vault  [admin.vm.tag.Set +gpg-client -> vault]
  OK   deny   mgmt reads vault's tags  [admin.vm.tag.List + -> vault]
  info allow  then: VMShell on vault (if it got tagged)  [qubes.VMShell + -> vault]
  OK   allow  LEGIT: mgmt tags the qube it created  [admin.vm.tag.Set +win-idd-testbed -> win11-new]
  OK   allow  LEGIT: mgmt lists tags of a testbed qube  [admin.vm.tag.List + -> win-test]
  OK   allow  LEGIT: mgmt lists tags of its own new qube  [admin.vm.tag.List + -> win11-new]
  OK   allow  LEGIT: mgmt untags a testbed qube  [admin.vm.tag.Remove +win-idd-testbed -> win-test]
  OK   allow  LEGIT: VMShell on a testbed qube  [qubes.VMShell + -> win-test]
  OK   allow  LEGIT: property.Set on a testbed qube  [admin.vm.property.Set +netvm -> win-test]
  result: PASS (0 unexpected)
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/arkenoi__qubes-win-idd-driver__issue-10/t01-real-qrexec-parser.log

</details>

<details><summary>Screenshot service under Xvfb</summary>

```text
##### PRE (main 6fc67415)
ready dom0=0x200000 guest=0x200001
--- local.WinWindowShot+win11-test rc=0
    manifest: # target=win11-test  rule  window-id  frame-id  title
    manifest: win-0.png	_QUBES_VMNAME	0x200001	0x200001	Notepad
    png: win-0.png 200x150 centre=(0, 0, 255) -> BLUE = win11-test guest window
--- local.WinWindowShot+user rc=0
    manifest: # target=user  rule  window-id  frame-id  title
    manifest: win-0.png	title-fallback(no _QUBES_VMNAME)	0x200000	0x200000	user@dom0: ~/secrets - Terminal
    png: win-0.png 300x200 centre=(255, 0, 0) -> RED = dom0 'user@dom0: ~/secrets - Terminal' window
##### POST (02-v2)
ready dom0=0x200000 guest=0x200001
--- local.WinWindowShot+win11-test rc=0
    manifest: # target=win11-test  rule  window-id  frame-id  title
    manifest: win-0.png	_QUBES_VMNAME	0x200001	0x200001	Notepad
    png: win-0.png 200x150 centre=(0, 0, 255) -> BLUE = win11-test guest window
--- local.WinWindowShot+user rc=1
    stderr: no window found for 'user'.
    stderr:   scanned=2 managed windows; none had _QUBES_VMNAME=user.
    stderr:   The qube is probably not running, or is running with no
    stderr:   display at all. This is NOT the same as 'the guest has no gui-agent'.
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/arkenoi__qubes-win-idd-driver__issue-10/t02-real-xvfb.log

</details>

Written with AI assistance.
