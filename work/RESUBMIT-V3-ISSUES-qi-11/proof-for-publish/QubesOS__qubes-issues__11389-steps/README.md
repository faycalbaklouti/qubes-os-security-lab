**qubes-issues#11389: the issue's steps, run as written**

These are the steps of [QubesOS/qubes-issues#11389](https://github.com/QubesOS/qubes-issues/issues/11389), run exactly as the issue gives them on 14 Dec 2026. They ran as root in dom0 of a Qubes OS 4.3.2 test install inside a VM, with stock `qubes-mgmt-salt-dom0-virtual-machines` 4.3.19-1 and Salt 3007.15.

| Password field in the test file | `qubesctl --show-output pillar.get qvm:sys-gui-vnc-vm:password-hash` |
|---|---|
| `!!` | `SaltRenderError: did not find expected tag URI`, then `Pillar render error: Rendering SLS 'qvm.sys-gui-vnc' failed` |
| empty | `$1$eByLDWM4$RgCTKI9aKAsNSbKopFSZ11`, the hash of `123456` |

The real `/etc/shadow` was never read. Instead, a test file was bound over it in a private mount namespace. The enabled pillar tops were the same before and after, and `rpm -V qubes-mgmt-salt-dom0-virtual-machines` was clean both times. KSM was on in the host of the VM. These results don't depend on timing or memory.

[`run.log`](run.log) has the full output, with only the host lines left out.

The same failure was also seen on a bare-metal Qubes OS 4.3.2 dom0. That record also covers the `!$6$...` and `*` fields, and the results with the fix in [QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101](https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/101). In that test, the pillar computed for the `sys-gui-vnc` qube itself had no password-hash key, because the pillar top assigns this file to dom0 only.

Record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c84ea573daa4da5c63a3a0e43e673b6e66fe322f/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__101/README.md

Written with AI assistance: AI models ran these steps in the test install and wrote this page, with nothing checked by hand.
