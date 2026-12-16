Whoever controls an interface qube (`sys-gui`, `sys-gui-gpu` or `sys-gui-vnc`) keeps global write access to the Admin API in dom0 after the user lowers `admin-global-permissions` in pillar. This happens when the user changes it from `rwx` to `ro` or removes the key, then applies the state again. On Qubes OS 4.3.2 with the stock package (4.3.19-1), `sys-gui` created a qube and set a global property after the change to `ro`.

The state only appends the qube's entries to `admin-global-ro` or `admin-global-rwx`. Nothing removes the entries for the other value, so the `rwx` entries stay in dom0 while Salt reports success. The same happens if you remove the qube with `qvm-remove`, as the revert steps say, and set it up again with `ro`.

With this change, the state appends the entries for the value that pillar sets and removes the qube's entries from the other file. If pillar sets neither `ro` nor `rwx` (no key, another value or a disabled pillar top), both sets of entries are removed. In that case a new setup still gets no global permissions, as on `main`.

The two include files also hold other qubes' entries and the user's own rules. So the state removes only lines in the exact form it writes, whoever added them. A hand-written line identical to one of them is removed too, and other lines stay.

If you already lowered the permission, apply the state once more after updating, with its pillar enabled.

<details><summary><strong>Testing and verification</strong></summary>

I ran a test script on a Qubes OS 4.3.2 dom0 in a virtual machine. I installed RPMs built from `main` (4.4.0) and from this commit, and applied the state with `qubesctl --dom0-only state.highstate`. The script sets up `sys-gui` with `rwx`, lowers it to `ro`, applies the state, and then calls dom0 from `sys-gui`. With `main`, the three `rwx` lines stayed and both write calls succeeded. With this commit, the lines were removed, the read calls still worked and dom0 refused both write calls.

All 15 checks pass with this commit, and 11 fail on `main`. They cover a new `rwx` setup, a dry run, a second run with the pillar unchanged, removing the key, another value, a disabled pillar top and `ro` back to `rwx`. They also check that other lines in the include files stay.

I only rendered `sys-gui-gpu` and `sys-gui-vnc` and didn't set them up. I didn't run the in-qube part of the formula or log in to the `sys-gui` session.

All logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9bd0b3a83206efc010a06de472701941d034ebd0/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/README.md).

</details>

<details><summary>Before: main (4.4.0 RPM), after the change from rwx to ro</summary>

From [run-main-4.4.0.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9bd0b3a83206efc010a06de472701941d034ebd0/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/run-main-4.4.0.log):

```
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.highstate 2>&1 | tee /root/gui-permissions-test/2-rwx-to-ro.log; echo "exit code: ${PIPESTATUS[0]}"
[...]
Succeeded: 7 (changed=1)
Failed:    0
------------
Total states run:     7
Total run time: 879.694 ms
exit code: 0
$ qubesctl top.disable qvm.sys-gui > /dev/null
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
/etc/qubes/policy.d/include/admin-global-rwx:11:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:12:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:13:sys-gui sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:14:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:15:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:16:sys-gui sys-gui allow target=dom0
entries for sys-gui: admin-global-rwx 3, admin-global-ro 3, admin-local-rwx 2
[...]
$ printf '%s' 'name=created-from-gui label=red' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' 2>&1 | tr '\0' ' ' | sed -n 1p
0 exit code of the call: 0
dom0: qube created-from-gui exists
$ printf '%s' '6' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Set+stats_interval' 2>&1 | tr '\0' ' ' | sed -n 1p
0 exit code of the call: 0
dom0: stats_interval is 6 (was 3)
[...]
checks: 15, failed: 11
```

</details>

<details><summary>After: this commit (4.4.0 RPM), the same step</summary>

From [run-fix-4.4.0.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9bd0b3a83206efc010a06de472701941d034ebd0/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/run-fix-4.4.0.log):

```
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.highstate 2>&1 | tee /root/gui-permissions-test/2-rwx-to-ro.log; echo "exit code: ${PIPESTATUS[0]}"
[...]
Succeeded: 8 (changed=2)
Failed:    0
------------
Total states run:     8
Total run time: 884.451 ms
exit code: 0
$ qubesctl top.disable qvm.sys-gui > /dev/null
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
/etc/qubes/policy.d/include/admin-global-ro:14:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:15:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:16:sys-gui sys-gui allow target=dom0
entries for sys-gui: admin-global-rwx 0, admin-global-ro 3, admin-local-rwx 2
$ printf '%s' '' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.List' 2>&1 | tr '\0' ' ' | sed -n 1p
0 dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000000000
exit code of the call: 0
$ printf '%s' '' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Get+default_kernel' 2>&1 | tr '\0' ' ' | sed -n 1p
0 default=False type=str 6.18.64-1.fc41exit code of the call: 0
$ printf '%s' 'name=created-from-gui label=red' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' 2>&1 | tr '\0' ' ' | sed -n 1p
Request refused
exit code of the call: 126
dom0: no qube created-from-gui
$ printf '%s' '6' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Set+stats_interval' 2>&1 | tr '\0' ' ' | sed -n 1p
Request refused
exit code of the call: 126
dom0: stats_interval is 3 (was 3)
```

</details>

<details><summary>Regression: this commit, the state applied again with the pillar unchanged</summary>

From [run-fix-4.4.0.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9bd0b3a83206efc010a06de472701941d034ebd0/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/run-fix-4.4.0.log). The last line ends the script's result list.

```
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.highstate 2>&1 | tee /root/gui-permissions-test/3-unchanged.log; echo "exit code: ${PIPESTATUS[0]}"
[...]
Succeeded: 8
Failed:    0
------------
Total states run:     8
Total run time: 928.506 ms
exit code: 0
$ qubesctl top.disable qvm.sys-gui > /dev/null
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
/etc/qubes/policy.d/include/admin-global-ro:14:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:15:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:16:sys-gui sys-gui allow target=dom0
entries for sys-gui: admin-global-rwx 0, admin-global-ro 3, admin-local-rwx 2
[...]
checks: 15, failed: 0
```

</details>

Fixes QubesOS/qubes-issues#11416

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand.
