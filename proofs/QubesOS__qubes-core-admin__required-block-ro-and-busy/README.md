# QubesOS/qubes-core-admin#1021: a required block device that its backend reports read-only is attached writable (first version of the fix)

A block device whose backend reports it read-only can only be attached read-only by hand. A required assignment of the same device attached it writable, and on bare-metal Qubes OS 4.3.2 the write of the qube reached the backing file. With the first version of the fix, the device was attached read-only, and the write was refused. The logs are [bare-metal/ro-before-stock.log](bare-metal/ro-before-stock.log) and [bare-metal/ro-after-patched.log](bare-metal/ro-after-patched.log).

The fix is QubesOS/qubes-core-admin#1021, still open on 18 Dec 2026. Its description links [the run of the revised change](../QubesOS__qubes-core-admin__1021/README.md), from 14 Dec, instead of this page. The revision moved the check out of `devices/block.xml`, because qubesd renders that file again when it detaches a device.

No security impact is claimed, because the problem needs an administrator who chose `--required` for that device.

## What breaks

The backend reports a device read-only with the QubesDB entry `/qubes-block-devices/<dev>/mode` = `r`. `qvm-block attach` then enforces read-only access. With `qvm-block assign --required`, the device goes straight into the libvirt config of the qube at start. `templates/libvirt/devices/block.xml` looks only at the `read-only` option, so the device is attached writable.

When the read-only state of the backend is only the block-layer flag (`blockdev --setro`), the write of the qube reaches the backing file. With `losetup -r` the loop driver itself refuses the write.  The run with `losetup -r` was on a nested test system with stock packages ([nested-lab/losetup-r-device.log](nested-lab/losetup-r-device.log)).

The fix is one condition in the template, `or device.mode == 'r'`, plus a unit test: [patch/0001-block-attach-a-read-only-device-read-only-when-it-is-required.patch](patch/0001-block-attach-a-read-only-device-read-only-when-it-is-required.patch).

## Result

The stock package is `qubes-core-dom0-4.3.53-1`. The qube reads its read-only flag from `/sys/block/xvdi/ro`.

| Required assignment of a `mode=r` device | Stock | With the change |
|---|---|---|
| `<readonly/>` in the domain XML | no | yes |
| Read-only flag in the qube | `0` | `1` |
| `dd` write in the qube | `12 bytes copied` | `Operation not permitted` |
| Backing file afterwards | `GUEST-WROTE` | `RW-ORIGINAL` |

The regression run with the patched package is [bare-metal/ro-regression-patched.log](bare-metal/ro-regression-patched.log). These matched stock:

- a manual read-write attach, and a write
- an attach with `--ro`
- a required assignment of a free writable device, which stays writable, also after a restart of the qube
- a required assignment with `--ro`
- auto-attach at start

## What was tested

| | |
|---|---|
| Machine | bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41 |
| dom0 | boot_id `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`. KSM was off (`dom0_KSM_run=0` in every log header), and nothing here depends on timing or memory |
| Stock | `qubes-core-dom0-4.3.53-1.fc41`, signed with the Qubes release key `1c3d9b627f3fada4` |
| With the change | built from the tag `v4.3.53` plus only the template line |

The build is described in [patch/v4.3.53-build-info.txt](patch/v4.3.53-build-info.txt) and made by [scripts/build-ro.sh](scripts/build-ro.sh).

The single package swap ran on 12 Dec 2026 from 16:54:48 to 16:56:15 UTC. Afterwards the stock package was installed again, and `rpm -V` was back to its state before the swap ([bare-metal/swap-in.log](bare-metal/swap-in.log), [bare-metal/swap-out.log](bare-metal/swap-out.log)). The test qubes were Fedora 44 qubes with names that begin with `e2e-u2s-`, removed afterwards. The logs show the host as "bare-metal host 2".

The unit tests ran on a nested test system, with KSM on at the KVM host ([unit/unit-readonly-change.log](unit/unit-readonly-change.log)). `qubes.tests.devices_block` passed 57 of 57 with the change. The new test fails with the template from `main` at `d6f47cb4`.

## A device in use by another qube

A required assignment also takes a device away from another running qube that has it attached. That qube then gets I/O errors on its mounted filesystem. This PR doesn't handle it, because QubesOS/qubes-core-admin#840 already does. That PR is open, "device busy attribute ...", with the commit "q-dev: refuse a required device that is not free at qube start".

[earlier-combined-patch/](earlier-combined-patch/) keeps the first run on bare metal. That run used a larger patch with an extra `domain-pre-start` check for this case. Its results for the read-only part are the same as above.

## Files

- [bare-metal/](bare-metal/): the runs before and after, the regression, the package swap and the cleanup.
- [nested-lab/](nested-lab/): the run with a device from `losetup -r`, and its script.
- [patch/](patch/): the patch and the build information of the package with it.
- [scripts/](scripts/): the scripts of the runs and of the build.
- [unit/](unit/): the unit tests.
- [earlier-combined-patch/](earlier-combined-patch/): the first run, with the larger patch.
- [traces.md](traces.md): the traces written for the PR description.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
