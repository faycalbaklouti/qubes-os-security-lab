# EXP-U2-ver: adversarial verification of the six EXP-U2 candidates

Verifier lane for `EXP-U2` (12 Dec 2026). Every candidate was attacked first, then re-tested on real systems.
Two of six survive as real bugs with a fix proven on bare metal, one survives but is already reported upstream
by someone else, and three are downgraded. Nothing here is a QSB-class issue. Nothing was posted anywhere.

## Result

| ID | Verdict | What is really true | Tag | Recommendation |
|---|---|---|---|---|
| EXP-U2-01 | CONFIRMED_E2E, but a duplicate; sub-claims DOWNGRADED | A non-hex `interfaces` value from a USB backend breaks `qvm-usb list` and stops qubes with a USB assignment from starting. Already open upstream as QubesOS/qubes-issues#11339 (4 Dec, another reporter, `P: default`). The "`devices_denied` bypass" is not a boundary. | `[bug:mid]` | PR only, as a fix for #11339. No new issue. |
| EXP-U2-02 | DOWNGRADED | The missing `system.devices` on perf3bm is our own lab change (`INFRA2/prep-image.sh` deletes it). Stock installs have the file and dom0 lvm does not read the guest PV. EXP-U2's patch does not build. | none (hardening at most) | Tracker only. |
| EXP-U2-03 | CONFIRMED_E2E, with two corrections | A `--required` block assignment skips the attach-time checks: a device the backend marks read-only is attached writable, and starting the qube takes the device away from another running qube that has it mounted. | `[bug:mid]` | PR only (the PR carries the explanation). |
| EXP-U2-04 | DOWNGRADED | The XPath on `main` is wrong, but `Storage.attach()`/`detach()` have no caller in any audited repo. Dead code, `main` only. | none | Tracker only. |
| EXP-U2-05 | CONFIRMED_E2E | `Pool.ephemeral_volatile` in `qubesadmin` returns `True` for every pool. No in-tree consumer. | `[bug:low]` | PR only (one line plus a test). |
| EXP-U2-06 | DOWNGRADED | The glob drop is real, but it only affects the description of a rarely visible device. No injection is possible. | none | Tracker only. No PR. |

Where things ran:

- Bare metal: `perf3bm`, Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.66-2, boot_id `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`,
  KSM off in dom0. Stock `qubes-core-dom0-4.3.53-1`, `qubes-usb-proxy-dom0-4.3.6-1`, `python3-qubesadmin-4.3.36-1`.
- Nested lab: `aws4-lab-dom0`, same package versions, boot_id `67a87fa9-1d40-4abe-a6a0-7488be1aa60a`, KSM on at L0.
  Used for the dry run of every script, the unit suites, and the checks that don't need bare metal.
- Upstream heads checked live on GitHub at 16:40 UTC: qubes-core-admin `main` `d6f47cb4`, `release4.3` `a6704af8`;
  qubes-app-linux-usb-proxy `main` `4591e95c`, `release4.3` `ae8b6034`; qubes-core-admin-client `main` `9bd168a0`,
  `release4.3` `57a4b6c6`. The affected code of findings 01, 03 and 05 is unchanged on all of them.

Patched packages for the bare-metal runs were built from the release tags plus the lane patch (`v4.3.6`, `v4.3.53`,
`v4.3.36`; release tag `u2vusb`, `u2vcore`, `u2vcli`). One swap under `/root/e2e/LOCK` from 16:30:41 to 16:32:55 UTC,
logged in `/root/e2e/SWAP.log`. Stock packages are back, `rpm -V` shows only `/var/run/qubes` (mode, present before
the swap too), qubesd is active, no suspended dm devices, all `e2e-u2v-*` qubes removed on both hosts.

## EXP-U2-01: malformed USB `interfaces` value (confirmed, duplicate of qubes-issues#11339)

Stock, bare metal (`proof/finding-01/bare-metal/f01-before-stock.log`):

```
[e2e-u2v-usb]# qubesdb-write /qubes-usb-devices/1-1/interfaces ':zz0101:'
$ qvm-usb list
Error: Failed to list 'usb' devices, this device type either does not exist or you do not have access to it.
$ qvm-start e2e-u2v-fe
Error: Got empty response from qubesd. See journalctl in dom0 for details.
e2e-u2v-fe|Halted
qubesd: ERROR: vm.e2e-u2v-fe: Start failed: Invalid characters in interface encoding
```

Patched `qubes-usb-proxy-dom0` (`f01-after-patched.log`):

```
$ qvm-usb list
e2e-u2v-usb:1-1  ?******: Manuf Serial1
$ qvm-start e2e-u2v-fe
[exit 0]
e2e-u2v-fe|Running
```

Regression in the same logs: a well-formed value still lists as `Keyboard: Manuf Serial1` and the qube with the
assignment starts, before and after.

What was wrong in the EXP-U2 write-up:

- It is not new. qubes-issues#11339 describes the same `ProtocolError`, the same listing failure and the same
  start failure, with a suggested patch in the issue text and no PR. EXP-U2 only searched our tracker.
- The global `qvm-usb list` fails, and listing the broken backend fails. Listing another backend by name still
  works (`proof/finding-01/nested-lab/two-backends.log`: `qvm-device usb list e2e-u2v-b2` returned its device).
- "`devices_denied` bypass" is not a boundary. The interface list is whatever the backend says it is. With
  `devices_denied=ue0****`, a backend that reports `:E00101:` gets past the check, and so does one that simply
  reports `:ff0000:` (`proof/finding-01/nested-lab/devices-denied-check.log`). The upper-case trick adds nothing
  the backend could not already do. A real device cannot trigger it either: the agent takes the value from udev.
- It is a denial of service by a compromised USB qube against qubes that have an assignment from it. Restarting
  the USB qube clears it. That is a bug, not a `MEDIUM` security finding.

Patch review. EXP-U2 changed three repositories and made `DeviceInterface` raise in more cases, which would add
new ways for the same crash. The lane patch touches only the loader of the untrusted value, in the style of the
regexes already at the top of `core3ext.py`: a value that is not six lower-case hex digits becomes
`DeviceInterface.unknown()`. One file, 8 lines added and 4 removed, plus one test on `main`. Unit: new test fails on unpatched `main`
(`ProtocolError`), `TC_30_USBProxy_core3` 16/16 pass with the patch.
Patches: `patches/qubes-app-linux-usb-proxy-main.patch` (with test), `...-v4.3.6.patch` (what was built and run).

## EXP-U2-02: dom0 lvm and guest-written PV headers (downgraded)

- perf3bm has no `/etc/lvm/devices/system.devices` because our image script removes it:
  `INFRA2/prep-image.sh:41: sudo rm -f "$R/etc/lvm/devices/system.devices"`. perf2bm, the kickstart install it
  was cloned from, has the file. EXP-U2 presented the perf3bm state as evidence for "image installs".
- On perf3bm in that state, dom0 lvm does read a PV a guest wrote on its own file-pool volume
  (`proof/finding-02/perf3bm-no-devices-file-d.log`):
  ```
  $ pvs --nohints -o pv_name,vg_name
    /dev/loop8     u2v_guestvg
    /dev/nvme0n1p4 qubes_dom0
  ```
  A plain `pvs` right after the write did not show it, because lvm's hint file was still valid. It shows up after
  the device list changes (any qube start or stop). The PV used a harmless VG name. Nothing was activated and
  `qubes_dom0` metadata was never touched.
- Control on a stock Anaconda LVM install (`stock-install-control.log`, nested lab): same guest write, and
  `pvs --nohints` shows only the real PV. With `--config devices/use_devicesfile=0` the guest PV appears. So the
  devices file is the protection, and it is there by default.
- History: this is the QSB-078 (2022) problem. Back then Qubes patched lvm2's default `global_filter`
  (qubes-issues#7344 is a user whose setup that patch broke). R4.3 ships Fedora's lvm2 and relies on the devices
  file. `qubes-dist-upgrade-r4.3.sh` stage 5 creates it (`vgimportdevices --all`), so the maintainers know.
  `git log -S global_filter` in qubes-core-admin-linux is empty: it was never set there.
- "Default on Btrfs installs" is not verified. No Btrfs install was tested by EXP-U2 or by this lane. If the file
  is missing there, the effect is that an occasional dom0 lvm command parses guest data. No pool uses lvm on such
  a system, so there is nothing to confuse.
- The `UDISKS_IGNORE` part has no demonstrated effect (udev properties of the guest loop device already show
  `UDISKS_IGNORE=1`, and no guest data reaches udisks).
- EXP-U2's patch cannot be built: the spec hunk adds a bare `/usr/lib/qubes/qubes-lvm-filter-setup` line to
  `%install`, which runs a file that does not exist. It is also a denylist edited into `lvm.conf` with `sed`,
  the approach that caused #7344. Its "pre-fix fail, post-fix pass" test only ran `lvmconfig --validate`.

Not run on purpose: the "VG named `qubes_dom0` on a guest disk" test. It would break lvm for every lane on a
shared host, and QSB-078 already documents that outcome for systems without the filter.

Lab note for the orchestrator: perf3bm differs from a stock install here. `vgimportdevices --all` (with no test
qubes running) would restore the stock state; I did not change it.

## EXP-U2-03: `--required` block assignments skip the attach-time checks (confirmed)

A. Device its backend marks read-only (`blockdev --setro`, QubesDB `mode=r`), stock, bare metal
(`proof/finding-03/bare-metal/f03-before-stock.log`):

```
$ qvm-block attach e2e-u2v-fe e2e-u2v-usb:loop1 -o read-only=no
Error: This device can be attached only read-only
$ qvm-block attach e2e-u2v-fe e2e-u2v-usb:loop1          -> xvdi ro=1, dd: Operation not permitted
$ qvm-block assign --required e2e-u2v-fe e2e-u2v-usb:loop1 ; qvm-start e2e-u2v-fe
xvdi ro=0
12 bytes copied
backing file starts with: GUEST-WROTE
```

B. Writable device mounted in `e2e-u2v-b2`; `e2e-u2v-fe` has a required assignment for it and is started:

```
[16:25:13] before: [e2e-u2v-b2 (attached: read-only=no, frontend-dev=xvdi)]  vbd in e2e-u2v-b2: 1  vbd in e2e-u2v-fe: 0
$ qvm-start e2e-u2v-fe      [exit 0]
[16:25:28] after:  [e2e-u2v-fe (attached)]  vbd in e2e-u2v-b2: 0  vbd in e2e-u2v-fe: 1
[e2e-u2v-b2] /mnt/t/more: Input/output error
[e2e-u2v-b2] JBD2: I/O error when updating journal superblock for xvdi-8.
```

Patched `qubes-core-dom0` (`f03-after-patched.log`):

```
A: <readonly/> in the domain XML, xvdi ro=1, dd: Operation not permitted, backing file starts with: RW-ORIGINAL
B: $ qvm-start e2e-u2v-fe
   Error: "'Device e2e-u2v-usb:loop1::1 already attached to e2e-u2v-b2'"
   e2e-u2v-b2 keeps the device and writes to its mounted filesystem
```

Regression with the patched package (`f03-regression-patched.log`): manual read-write attach and write, `--ro`
attach, required assignment of a free writable device (writable, survives a qube restart), required with `--ro`,
auto-attach at start. All as before.

Corrections to the EXP-U2 claim:

- Read-only: the frontend always gets a writable vbd, but the write only lands when the backend's read-only state
  is a flag (`blockdev --setro`). With `losetup -r` the loop driver itself refuses the write
  (`nested-lab/losetup-r-device.log`: `I/O error, dev loop0 ... WRITE`, file unchanged).
- "Simultaneous dual-VM read-write attach" is not what happens. The second qube gets the device and the first
  one loses it within seconds, with a mounted filesystem. That is a data-loss risk for the first qube, not shared
  write access.
- It needs an admin who chose `--required` for a block device and it is not attacker-triggered by itself. Bug,
  not `MEDIUM` security.
- The "option validation at assign time" and `devices_cache` parts were not shown to cause anything and are not
  in the patch.

Patch review. EXP-U2 added two handlers and moved validation into a helper (about 60 lines). The lane patch is
one template condition (`or device.mode == 'r'`) and a 15-line `domain-pre-start` handler in the block extension
that raises the same `DeviceAlreadyAttached` the manual path raises. The PCI extension uses the same event for
its own pre-start work. Unit on `main`: two new tests fail without the patch, `qubes.tests.devices_block` 58/58 pass with
it; `qubes.tests.vm.qubesvm -k libvirt_xml` has the same 7 unrelated failures with and without the patch when run
from a source tree in dom0.
Patches: `patches/qubes-core-admin-main.patch` (with tests), `...-v4.3.53.patch` (built and run).
Open design question to put in the PR: is refusing to start the qube the reaction maintainers want when a
required block device is in use elsewhere? I did not check what happens for a busy required PCI device.

## EXP-U2-04: XPath in `Storage.attach()`/`detach()` on `main` (downgraded: dead code)

`proof/finding-04/check.log`. The expression from commit `25814c59` never matches (`[]` in lxml), and `v4.3.54`
does not have it. But nothing calls `Storage.attach()`, `Storage.detach()` or `_is_already_attached()` on `main`
or in any of the 204 audited repositories. Unreachable code is on our "don't report" list. If someone touches that
file anyway, the one-line fix is `disk[source/@dev=concat('/dev/', $vid)]`.

## EXP-U2-05: `Pool.ephemeral_volatile` is always `True` (confirmed)

Stock, bare metal (`proof/finding-05/bare-metal/f05-before-stock.log`), then patched `python3-qubesadmin`:

```
before: vm-pool: config['ephemeral_volatile']='False'  Pool.ephemeral_volatile=True
after:  vm-pool: config['ephemeral_volatile']='False'  Pool.ephemeral_volatile=False
after:  e2e-u2v-pool: config['ephemeral_volatile']='True'  Pool.ephemeral_volatile=True
```

`qvm-pool info`, `qvm-pool set` and pool add/remove work the same with the patched package. No code in the
audited repos reads this property, so the effect today is limited to third-party scripts. The fix is the
comparison `== 'True'` that `Volume` already uses in the same file, plus one test (fails before with
`True is not False`, 30/30 after). Patches: `patches/qubes-core-admin-client-main.patch`, `...-v4.3.36.patch`.

## EXP-U2-06: unquoted `$launch_env` in `udev-block-add-change` (downgraded: cosmetic)

`proof/finding-06/label-glob-check.log` (Fedora 44 qube, real udev properties, the shipped function text): a label
`A*B?C[1] D` loses `ID_FS_LABEL` on the way through `refresh_another()`. That function only re-runs the script
for a partition's parent disk or a dm device's slaves. A parent disk with partitions has no filesystem label, and
a slave that is in use is removed from QubesDB anyway. Every word starts with a literal `KEY=`, so a glob can only
match a file with that name in `/`; there is no way to inject a variable or a command. Not worth a maintainer's
time, and PRs #143 and #144 are open on the same file.

## Files

- `verdicts.json`: machine-readable verdicts.
- `patches/`: the three verified patches, each for `main` (with tests) and for the release tag that was built.
- `proof/finding-NN/`: raw logs and the scripts that produced them; `proof/scripts/` has the shared run scripts,
  patch generators, the RPM build script and the RPM checksums.
- `rpms/`: the stock and patched RPMs used.

## Notes for the orchestrator

- EXP-U2's "NEW" duplicate checks looked only at our tracker. Finding 01 was on qubes-issues for eight days.
- The reinstall of stock `qubes-core-dom0` on perf3bm also removed four stale `.pyc` lines that an earlier lane
  had left in `rpm -V` (they were in my pre-swap baseline, `proof/finding-01/bare-metal/swap-out.log`).
- The `Traceback` lines in the finding-01 journal extracts are the failed `qubes.USBAttach` of the fake test
  device (there is no real USB device behind the QubesDB entry). They appear before and after the patch.
- Any public text (PR bodies for 01, 03, 05) still needs the prose, clarity, priority and maintainer-view lanes.
  This lane wrote none.
