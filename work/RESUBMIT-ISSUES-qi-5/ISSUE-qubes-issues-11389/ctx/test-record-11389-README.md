# qubes-mgmt-salt-dom0-virtual-machines#101: sys-gui pillar password hash, rendered by the live dom0 Salt on bare-metal Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/101, head `400dd3cbb7e2f77a5b4c4f79e71c40dd89ff7561`.

With `qvm.sys-gui-vnc` enabled as a pillar top, the stock 4.3.19 pillar file breaks pillar rendering in dom0 when the first `qubes` group member has a locked (`!!`, `!<hash>`) or `*` password field: `SaltRenderError`, "Pillar render error: Rendering SLS 'qvm.sys-gui-vnc' failed". With an empty field it renders the well-known `$1$eByLDWM4$...` hash (password `123456`). With the PR file every case renders as a string, and the empty case renders `!`.

| `getent shadow <first qubes member>` hash field | stock 4.3.19 `qubesctl pillar.get qvm:sys-gui-vnc-vm:password-hash` | PR |
|---|---|---|
| `$6$l2esalt$...` (test hash) | the hash | the hash |
| `!!` | `SaltRenderError: did not find expected tag URI` | `!!` |
| `!$6$l2esalt$...` | `SaltRenderError: could not determine a constructor for the tag '!$6$...'` | `!$6$...` |
| `*` | `SaltRenderError: did not find expected alphabetic or numeric character` | `*` |
| empty | `$1$eByLDWM4$RgCTKI9aKAsNSbKopFSZ11` (123456) | `!` |

## Observation outside the PR's diff

`qubesctl --targets` builds a qube's pillar with `qubesctl --dom0-only --id=<qube> pillar.items` (`qubessalt/__init__.py`, excerpt in `qubessalt-pillar.txt`). Run that way for `--id=sys-gui-vnc`, the output has no `qvm:sys-gui-vnc-vm` key at all, with the stock file and with the PR file, while `--id=dom0` has it (`t101b.log`). The pillar top assigns `qvm.sys-gui-vnc` to the `dom0` nodegroup only. So in this test the `qvm.sys-gui-vnc-vm` state, which writes `usermod -p '<hash>' user` into the GUI qube's `rc.local`, would use its own default `!` whatever dom0's hash is. The PR's visible effect here is the dom0 render (the failures and the `123456` value in dom0's pillar). Whether a real `sys-gui-vnc` setup receives the hash some other way was not tested (no `sys-gui-vnc` qube or management disposable was created on this shared host). An earlier check with `salt-call --local --id=sys-gui-vnc pillar.get` (in `t101.log`) gave the same empty result.

## How the test was run

- Live dom0 Salt (`salt-3007.15-2.fc41`, `qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41`). The PR commit was cherry-picked onto `release4.3` (`5c4306b7`, applies cleanly); only `pillar/qvm/sys-gui-vnc.sls` was swapped in place (`sys-gui-vnc.sls.pr101`, sha256 in the log) and restored afterwards (content identical, `rpm -V` clean after restoring the mtime). The `sys-gui-gpu.sls` half of the PR (same change) was not rendered.
- The real `/etc/shadow` was never read: each case ran in a private mount namespace (`unshare -m`) with a small test file bound over `/etc/shadow` containing only test values for the first `qubes` member.
- `qubesctl top.enable qvm.sys-gui-vnc pillar=true` before, `top.disable` after.
- The RPM build of this repository needs the Qubes builder's `Makefile.vars`, so no RPM was built; the file was copied.

## Environment

Bare-metal Qubes OS 4.3.2, dom0 kernel `6.18.64-1.qubes.fc41`, Xen 4.19.6. KSM is off in this dom0.

## Files

`t101.log` (colour codes removed), `t101b.log` (the `qubesctl --dom0-only --id` check), `trace-*.txt`, `traces.md`, `sys-gui-vnc.sls.pr101`, `qubessalt-pillar.txt`, `t101.sh`, `t101b.sh`.
