# Steps of qubes-issues#11389, run on 14 Dec 2026

The steps of [QubesOS/qubes-issues#11389](https://github.com/QubesOS/qubes-issues/issues/11389) as written, in dom0 of a Qubes OS 4.3.2 test install that runs in a VM, with stock `qubes-mgmt-salt-dom0-virtual-machines` 4.3.19-1 and Salt 3007.15.

| password field in the test file | `qubesctl pillar.get qvm:sys-gui-vnc-vm:password-hash` |
|---|---|
| `!!` | `SaltRenderError: did not find expected tag URI` |
| empty | `$1$eByLDWM4$RgCTKI9aKAsNSbKopFSZ11`, the hash of `123456` |

The real `/etc/shadow` was never read: the test file was bound over it in a private mount namespace. The pillar tops and `rpm -V` were the same before and after. `run.log` has the full output. Only the host lines are left out. KSM was on in the host of the VM, and the results don't depend on timing or memory.

Models used: verification by Claude Fable 5.2, text by Claude Opus 5.5.

Written with AI assistance.
