### Qubes OS release

R4.3 (qubes-mgmt-salt-dom0-virtual-machines 4.3.19-1). A build of main behaves the same.

### Brief summary

Someone who controls sys-gui keeps global write access to the dom0 Admin API, even after the user lowers its global permissions to read-only. With that access sys-gui can still create qubes and set global properties. The user lowers the permission in pillar and applies the state again, and Salt reports success. This affects only users who opted into sys-gui and lowered its permission after the first setup. It also affects users who removed the key to get the limited sys-gui described in #11323. I tested the stock qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41 package on Qubes OS 4.3.2. After I changed the value to `ro`, sys-gui created a qube with `admin.vm.Create.AppVM`.

### Steps to reproduce

1. Set up sys-gui as in the [GUI domain documentation](https://doc.qubes-os.org/en/latest/user/advanced-topics/gui-domain.html), with the shipped pillar (`admin-global-permissions: 'rwx'`). The dom0 part is enough:
   ```
   sudo qubesctl top.enable qvm.sys-gui
   sudo qubesctl top.enable qvm.sys-gui pillar=True
   sudo qubesctl --dom0-only state.highstate
   sudo qubesctl top.disable qvm.sys-gui
   ```
2. Change the value to `'ro'` in `/srv/pillar/base/qvm/sys-gui.sls` and apply again:
   ```
   sudo qubesctl top.enable qvm.sys-gui
   sudo qubesctl --dom0-only state.highstate
   ```
3. Call the Admin API from sys-gui:
   ```
   qvm-start sys-gui
   echo -n 'name=test label=red' | qvm-run -p sys-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce'
   ```

### Expected behavior

dom0 refuses the call (`Request refused`), as it does when pillar already has `ro` before the first setup.

### Actual behavior

Salt reports success, the call creates the qube `test`, and `admin-global-rwx` still has the three sys-gui lines.

### Additional information

- Cause: the state appends the policy lines for the current value of `admin-global-permissions`, but it never removes the lines of the other value. The rwx lines from the first setup stay in `/etc/qubes/policy.d/include/admin-global-rwx`.
- Workaround: delete the three sys-gui lines from `/etc/qubes/policy.d/include/admin-global-rwx` by hand. If you removed `admin-global-permissions` from pillar, also delete any sys-gui lines from `admin-global-ro`.
- Fix: QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102 (open). With it, the state also removes the lines of the other value.
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/001b2a063060b81f96a6f313f1fb178d2a936c50/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/README.md
- Related: #11323

<details><summary>Decisive lines (stock 4.3.19-1, after the change to ro and the second highstate)</summary>

```
$ grep '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx
sys-gui @adminvm allow target=dom0
sys-gui @tag:guivm-sys-gui allow target=dom0
sys-gui sys-gui allow target=dom0
$ echo -n 'name=test label=red' | qvm-run -p sys-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' | tr '\0' ' '; rc=${PIPESTATUS[1]}; echo; echo "exit code: $rc"
0 
exit code: 0
$ qvm-ls --no-spinner --fields NAME,CLASS,LABEL test
NAME  CLASS  LABEL
test  AppVM  red
```

</details>

Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text; no person re-ran them by hand.
