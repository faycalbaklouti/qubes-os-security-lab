### Qubes OS release

R4.3 (`qubes-mgmt-salt-dom0-virtual-machines` 4.3.19-1)

### Brief summary

An attacker who controls sys-gui can still create qubes and set global properties in dom0 after you lower its global permissions to read-only. This affects users who opt into sys-gui and lower its permissions after the first setup. I reproduced this with the stock package on Qubes OS 4.3.2.

### Steps to reproduce

1. Set up `sys-gui` as in the [GUI domain documentation](https://doc.qubes-os.org/en/latest/user/advanced-topics/gui-domain.html), with the shipped pillar (`admin-global-permissions: 'rwx'`). The dom0 part is enough:

   ```sh
   sudo qubesctl top.enable qvm.sys-gui
   sudo qubesctl top.enable qvm.sys-gui pillar=True
   sudo qubesctl --dom0-only state.highstate
   sudo qubesctl top.disable qvm.sys-gui
   ```

2. Change the value to `'ro'` in `/srv/pillar/base/qvm/sys-gui.sls` and apply the state again:

   ```sh
   sudo qubesctl top.enable qvm.sys-gui
   sudo qubesctl --dom0-only state.highstate
   ```

3. Start `sys-gui` and call `admin.vm.Create.AppVM` from it:

   ```sh
   qvm-start sys-gui
   echo -n 'name=test label=red' | qvm-run -p sys-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce'
   ```

### Expected behavior

dom0 refuses the call (`Request refused`), as it does when pillar has `ro` before the first setup.

### Actual behavior

Salt reports success, and the call creates the qube `test`. The policy file `/etc/qubes/policy.d/include/admin-global-rwx` still has the three lines that the first setup wrote:

```text
sys-gui @adminvm allow target=dom0
sys-gui @tag:guivm-sys-gui allow target=dom0
sys-gui sys-gui allow target=dom0
```

### Additional information

Workaround: delete the three `sys-gui` lines from `/etc/qubes/policy.d/include/admin-global-rwx` by hand.

The lines also stay after you remove `admin-global-permissions` from pillar to get the limited `sys-gui` that [#11323](https://github.com/QubesOS/qubes-issues/issues/11323#issuecomment-7331052918) describes. In that case, also delete any `sys-gui` lines from `admin-global-ro`. A build of `main` behaves the same. The [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/001b2a063060b81f96a6f313f1fb178d2a936c50/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/README.md) has the complete runs.

<details><summary>Observed on Qubes OS 4.3.2 with the stock package</summary>

Terminal color codes are removed. Before `qvm-start`, the test script also gave `sys-gui` a longer qrexec timeout and fixed memory, because the test system is a virtual machine.

```text
$ cat /etc/qubes-release; rpm -q qubes-mgmt-salt-dom0-virtual-machines
Qubes release 4.3.2 (R4.3)
qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41.noarch

# 1. Set up sys-gui with the shipped pillar
$ grep admin-global-permissions /srv/pillar/base/qvm/sys-gui.sls
        admin-global-permissions: 'rwx'
$ sudo qubesctl top.enable qvm.sys-gui > /dev/null
$ sudo qubesctl top.enable qvm.sys-gui pillar=True > /dev/null
$ sudo qubesctl --dom0-only state.highstate > /dev/null 2>&1; echo "exit code: $?"
exit code: 0
$ sudo qubesctl top.disable qvm.sys-gui > /dev/null

# 2. Lower the permission to ro and apply the state again
$ sudo sed -i "s/admin-global-permissions: 'rwx'/admin-global-permissions: 'ro'/" /srv/pillar/base/qvm/sys-gui.sls
$ sudo qubesctl top.enable qvm.sys-gui > /dev/null
$ sudo qubesctl --dom0-only state.highstate 2> /dev/null | tail -n 8; echo "exit code: ${PIPESTATUS[0]}"

Summary for local
------------
Succeeded: 7 (changed=1)
Failed:    0
------------
Total states run:     7
Total run time: 842.320 ms
exit code: 0
$ grep '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx
sys-gui @adminvm allow target=dom0
sys-gui @tag:guivm-sys-gui allow target=dom0
sys-gui sys-gui allow target=dom0

# 3. Create a qube from sys-gui
$ qvm-start sys-gui
$ echo -n 'name=test label=red' | qvm-run -p sys-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' | tr '\0' ' '; rc=${PIPESTATUS[1]}; echo; echo "exit code: $rc"
0 
exit code: 0
$ qvm-ls --no-spinner --fields NAME,CLASS,LABEL test
NAME  CLASS  LABEL
test  AppVM  red
```

</details>

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5.

Written with AI assistance.
