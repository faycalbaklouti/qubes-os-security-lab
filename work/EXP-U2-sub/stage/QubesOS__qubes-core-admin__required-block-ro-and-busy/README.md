# qubes-core-admin: a `--required` block device that its backend reports read-only is attached writable

A block device whose backend reports it read-only (QubesDB `/qubes-block-devices/<dev>/mode` = `r`) can only
be attached read-only with `qvm-block attach`. With `qvm-block assign --required` the device goes straight into
the qube's libvirt config at start, and `templates/libvirt/devices/block.xml` only looks at the `read-only`
option, so the device is attached writable. When the backend's read-only state is only the block-layer flag
(`blockdev --setro`), the qube's write reaches the backing file. With `losetup -r` the loop driver itself
refuses the write (`nested-lab/losetup-r-device.log`, nested lab, stock packages), so the effect depends on the
backend device.

The fix is one template condition (`or device.mode == 'r'`) plus a unit test:
`patch/0001-block-attach-a-read-only-device-read-only-when-it-is-required.patch`.

| required assignment of a `mode=r` device | stock `qubes-core-dom0-4.3.53-1` | with the change |
|---|---|---|
| `<readonly/>` in the domain XML | no | yes |
| `/sys/block/xvdi/ro` in the qube | `0` | `1` |
| `dd` write in the qube | `12 bytes copied` | `Operation not permitted` |
| backing file afterwards | `GUEST-WROTE` | `RW-ORIGINAL` |

Regression with the patched package (`bare-metal/ro-regression-patched.log`): manual read-write attach and
write, `--ro` attach, required assignment of a free writable device (writable, also after a qube restart),
required with `--ro`, auto-attach at start. All as with the stock package.

Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41, KSM off in dom0
(`dom0_KSM_run=0` in every log header), dom0 `boot_id ef0697c8-6fe4-404b-a5cb-a2e10a927de9`. Stock
`qubes-core-dom0-4.3.53-1.fc41` (Qubes release key `1c3d9b627f3fada4`); patched package built from tag
`v4.3.53` plus only the template line (`patch/v4.3.53-build-info.txt`, `scripts/build-ro.sh`). One package
swap from 16:54:48 to 16:56:15 UTC, stock reinstalled afterwards with `rpm -V` back to the pre-swap baseline
(`bare-metal/swap-in.log`, `bare-metal/swap-out.log`). Test qubes `e2e-u2s-*` (Fedora 44) removed afterwards.
The lab host name is replaced by "bare-metal host 2".

Unit (`unit/unit-readonly-change.log`, nested Qubes OS 4.3.2 lab dom0, KSM on at L0, tests only):
`qubes.tests.devices_block` 57/57 with the change; the new test fails with the template from `main` `d6f47cb4`.

## The "device in use by another qube" part

A required assignment also takes a device away from another running qube that has it attached (that qube
gets I/O errors on its mounted filesystem). This is not in the PR: QubesOS/qubes-core-admin#840 (open,
"device busy attribute ...", commit "q-dev: refuse a required device that is not free at qube start")
already handles it. `earlier-combined-patch/` keeps the first bare-metal run, which used a larger patch with
an extra `domain-pre-start` check for that case; its read-only results are the same as above.

No security impact is claimed: it needs an administrator who chose `--required` for that device.
