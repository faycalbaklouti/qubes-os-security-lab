# qubes-mgmt-salt-dom0-virtual-machines#101: sys-gui pillar password hash, rendered by the live dom0 Salt on bare-metal Qubes OS 4.3.2

The stock 4.3.19 sys-gui pillar file breaks pillar rendering in dom0 when the password of the first user in the qubes group is locked. That covers the password fields `!!`, `!<hash>` and `*`, once `qvm.sys-gui-vnc` is enabled as a pillar top. The error is `SaltRenderError`, "Pillar render error: Rendering SLS 'qvm.sys-gui-vnc' failed". With an empty field it renders the well-known `$1$eByLDWM4$...` hash of the password `123456`. With the file of [QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101](https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/101) at head `400dd3cbb7e2f77a5b4c4f79e71c40dd89ff7561`, every case renders as a string, and the empty case renders `!`.

As of 18 December 2026 the pull request is open. The 16 December revision (tree `56868d63`) quotes the hash and keeps the upstream result for an empty field. Only the tested head returns `!` for that case. The revision has [its own record](../QubesOS__qubes-mgmt-salt-dom0-virtual-machines__101-quote-hash/README.md). The issue is [QubesOS/qubes-issues#11389](https://github.com/QubesOS/qubes-issues/issues/11389).

## Result

Each row puts one value in the hash field that `getent shadow <first qubes member>` returns. Then `qubesctl pillar.get qvm:sys-gui-vnc-vm:password-hash` renders the pillar. The test hash is `$6$l2esalt$...`, and its locked form `!$6$l2esalt$...`.

| Hash field | Stock 4.3.19 | PR head |
|---|---|---|
| test hash | the hash | the hash |
| `!!` | render error 1 | `!!` |
| `!` + test hash | render error 2 | `!$6$...` |
| `*` | render error 3 | `*` |
| empty | the hash of `123456` | `!` |

The render errors of the stock file:

1. `SaltRenderError: did not find expected tag URI`
2. `SaltRenderError: could not determine a constructor for the tag '!$6$...'`
3. `SaltRenderError: did not find expected alphabetic or numeric character`

The hash for the empty field is `$1$eByLDWM4$RgCTKI9aKAsNSbKopFSZ11` (123456).

## Observation outside the PR's diff

`qubesctl --targets` builds the pillar of a qube with `qubesctl --dom0-only --id=<qube> pillar.items` (`qubessalt/__init__.py`, excerpt in `qubessalt-pillar.txt`). Run that way for `--id=sys-gui-vnc`, the output has no `qvm:sys-gui-vnc-vm` key at all, with the stock file and with the PR file, while `--id=dom0` has it (`t101b.log`). The pillar top assigns `qvm.sys-gui-vnc` to the `dom0` nodegroup only.

So in this test the `qvm.sys-gui-vnc-vm` state, which writes `usermod -p '<hash>' user` into the `rc.local` of the GUI qube, would use its own default `!` whatever the hash of dom0 is. The visible effect of the PR here is the dom0 render: the failures and the `123456` value in the pillar of dom0.

Whether a real `sys-gui-vnc` setup receives the hash some other way was not tested. No `sys-gui-vnc` qube or management disposable was created on this shared host. An earlier check with `salt-call --local --id=sys-gui-vnc pillar.get` (in `t101.log`) gave the same empty result.

## How the test was run

- Live dom0 Salt (`salt-3007.15-2.fc41`, `qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41`). The PR commit was cherry-picked onto `release4.3` (`5c4306b7`, applies cleanly). Only `pillar/qvm/sys-gui-vnc.sls` was swapped in place, with [`sys-gui-vnc.sls.pr101`](sys-gui-vnc.sls.pr101) and its sha256 in the log. It was restored afterwards: content identical, and `rpm -V` clean after restoring the mtime. The `sys-gui-gpu.sls` half of the PR, the same change, was not rendered.
- The real `/etc/shadow` was never read. Each case ran in a private mount namespace (`unshare -m`) with a small test file bound over `/etc/shadow`, which held only test values for the first `qubes` member.
- `qubesctl top.enable qvm.sys-gui-vnc pillar=true` before, `top.disable` after.
- The RPM build requires the Qubes builder's `Makefile.vars`, so the test copied the file instead.

## Environment

Bare-metal Qubes OS 4.3.2, dom0 kernel `6.18.64-1.qubes.fc41`, Xen 4.19.6. KSM is off in this dom0, and nothing here depends on timing or memory.

## Files

- [`t101.log`](t101.log), with colour codes removed: the render cases, stock and PR
- [`t101b.log`](t101b.log): the `qubesctl --dom0-only --id` check
- `trace-*.txt` and [`traces.md`](traces.md): the traces as quoted in the PR at the time
- [`sys-gui-vnc.sls.pr101`](sys-gui-vnc.sls.pr101), [`qubessalt-pillar.txt`](qubessalt-pillar.txt): the PR file and the excerpt of `qubessalt/__init__.py`
- [`t101.sh`](t101.sh), [`t101b.sh`](t101b.sh): the scripts
- [`tested-paragraph.md`](tested-paragraph.md): the test paragraph as posted in the PR at the time

Written with AI assistance: AI agents ran this test, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.
