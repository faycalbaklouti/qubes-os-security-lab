# qubes-core-admin: `--required` block assignments skip the attach-time checks

A block device assigned with `qvm-block assign --required` is put straight into the qube's libvirt config at
start, so it never goes through the checks that `qvm-block attach` and auto-attach run. Two effects on stock
`qubes-core-dom0-4.3.53-1`:

- A device that its backend reports read-only (QubesDB `mode=r`) is attached writable. When the backend's
  read-only state is only the block-layer flag (`blockdev --setro`), the guest's write reaches the backing file.
  With `losetup -r` the loop driver itself refuses the write (`nested-lab/losetup-r-device.log`), so the effect
  depends on the backend device.
- Starting the qube takes the device away from another running qube that has it attached and mounted. The other
  qube gets I/O errors and loses the device; the two qubes never write to it at the same time.

The patch in `patch/` adds `<readonly />` when the device's mode is `r`, and refuses to start the qube with
`DeviceAlreadyAttached` (the exception the manual attach path raises) when a required device is attached
elsewhere.

| | stock | patched |
|---|---|---|
| read-only device, required: guest `xvdi` | `ro=0`, `12 bytes copied`, backing file `GUEST-WROTE` | `ro=1`, `Operation not permitted`, backing file `RW-ORIGINAL` |
| device in use by `e2e-u2v-b2`, start `e2e-u2v-fe` | starts; `e2e-u2v-b2`: `/mnt/t/more: Input/output error` | `Error: "'Device e2e-u2v-usb:loop1::1 already attached to e2e-u2v-b2'"`, `e2e-u2v-b2` keeps writing |
| normal use (regression) | | read-write and `--ro` attach, required free device (also after restart), required `--ro`, auto-attach: unchanged |

Environment of the end-to-end runs: bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel
6.18.66-2.qubes.fc41, KSM off in dom0 (`/sys/kernel/mm/ksm/run` = 0, recorded in every log header),
one dom0 boot (`boot_id ef0697c8-6fe4-404b-a5cb-a2e10a927de9`) for every run. Stock packages:
`qubes-core-dom0-4.3.53-1.fc41`, `qubes-usb-proxy-dom0-4.3.6-1.fc41`, `python3-qubesadmin-4.3.36-1.fc41`,
`qubes-core-admin-client-4.3.36-1.fc41` (signed by the Qubes release key `1c3d9b627f3fada4`, see
`bare-metal/swap-in.log`). Patched packages were built from the same release tags plus the patch in this
folder (release suffix `u2vusb`, `u2vcore`, `u2vcli`; build script and RPM checksums in `scripts/`). All
four patched packages were installed together in one swap (16:30:41 to 16:32:55 UTC) and the stock
packages were reinstalled afterwards (`bare-metal/swap-out.log`: `rpm -V` back to the pre-swap baseline,
qubesd active). Test qubes were throwaway `e2e-u2v-*` AppVMs (Fedora 44 template), removed afterwards.
The lab host name is replaced by "bare-metal host 2" in the logs.

Files:

- `bare-metal/f03-before-stock.log`, `bare-metal/f03-after-patched.log`, `bare-metal/f03-regression-patched.log`.
  In the "after" run, the `dmesg` lines of `e2e-u2v-b2` at 33.9 s are left over from the stock run on the same
  qube; the patched run adds no I/O error.
- `unit/`: the two new tests fail on unpatched upstream `main` `d6f47cb4`; `qubes.tests.devices_block` passes
  58/58 with the patch. `qubes.tests.vm.qubesvm -k libvirt_xml`, run from a source tree inside a dom0, has the
  same 7 unrelated failures (kernel command line comparison) with and without the patch.
- `nested-lab/losetup-r-device.log`: nested Qubes OS 4.3.2 lab (KSM on at L0), stock packages, shows the
  `losetup -r` case where the write is refused by the loop driver.
- `patch/`: the patch for `main` (with tests) and the variant applied to tag `v4.3.53` for the RPM build.
- `traces.md`: the runs as collapsed blocks, as pasted in the PR.

No security impact is claimed: it needs an administrator who chose `--required` for that device.
