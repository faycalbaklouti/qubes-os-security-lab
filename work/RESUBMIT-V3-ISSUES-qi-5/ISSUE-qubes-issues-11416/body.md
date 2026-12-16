### Qubes OS release

R4.3.2 (qubes-mgmt-salt-dom0-virtual-machines 4.3.19-1.fc41). A build of main behaves the same.

### Brief summary

An attacker controlling sys-gui keeps global write access to the dom0 Admin API after the user lowers its global permissions to read-only. sys-gui can still create qubes and set global properties. This affects only users who opted into sys-gui and then lowered its permissions or removed the key for the limited setup described in #11323. Its GPU and VNC variants use the same state. Shown with the stock package: sys-gui created a qube after the switch to `ro`.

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

dom0 refuses the call (`Request refused`), as it does with `ro` set before initial setup.

### Actual behavior

Salt reports success, the call creates the qube `test`, and `admin-global-rwx` still has the three sys-gui lines.

### Additional information

- Cause: the state appends policy lines for the current `admin-global-permissions` value but never removes old ones.
- Workaround: delete the three sys-gui lines from `/etc/qubes/policy.d/include/admin-global-rwx` by hand. If you removed `admin-global-permissions` from pillar, also delete any sys-gui lines from `admin-global-ro`.
- Fix: QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102 (open) removes the leftover lines.
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9bd0b3a83206efc010a06de472701941d034ebd0/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/README.md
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

Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with no step done by hand.
