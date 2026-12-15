Title: udev: drop the export of a loop device when it is detached [bug:mid]

Repository: QubesOS/qubes-core-admin-linux, branch from main (f2120f69); applies unchanged to v4.3.26.

---

After `sudo losetup -d`, a dom0 loop device stays in `qvm-block list` and in the devices widget with its old file name (#7000). On Btrfs installs every qube volume is also a loop device, so the next qube that starts takes that loop number, and the stale entry then points at that qube's root or private volume while still showing the old file name. Attaching "your image" again gives another qube that disk.

On `losetup -d` the kernel sends a change event without the `loop/backing_file` attribute. The `ATTR{loop/backing_file}!=...` test in `00-qubes-ignore-devices.rules` never matches a missing attribute, so `QUBES_EXPORT_BLOCK_DEVICE` stays unset, `99-qubes-block.rules` skips the device, and `udev-block-add-change` never reaches its existing "empty loop device" branch that removes the QubesDB entry. This change lets an unbound whole loop device through to that branch. Qube volumes in any pool directory are still never exported, and partitions are unchanged.

Fixes QubesOS/qubes-issues#7000. marmarek's draft QubesOS/qubes-core-admin#805 ("Tests for QubesOS/qubes-issues#7000") adds tests for the same sequence.

Tested on a fresh R4.3.2 Btrfs install from the official ISO (nested lab, dom0 kernel 6.18.66-2, qubes-utils 4.3.19, systemd 256.17), with the official signed qubes-core-dom0-linux 4.3.26-1 and the same tag rebuilt with this patch (4.3.26-1.1):

| | After `losetup -d` | After a qube reuses the loop number | Attach of the stale entry to another qube |
|---|---|---|---|
| 4.3.26-1 | still listed | listed with the old file name | works; the qube reads the other qube's private volume |
| with this patch | not listed | not listed | refused: `backend vm dom0 doesn't expose block device 'loop1'` |

Normal use with the patch: an image attached with `losetup` is listed with its file name, attaches read-only and reads back its file, and disappears after `losetup -d`; starting and stopping qubes on file-reflink volumes exports none of their volumes; no errors from `udev-block-add-change`; `udevadm verify` passes. Not tested: an LVM install (there only other loops can reuse the number) and the integration test from #805 itself. Full record: <PROOF_URL>

<details><summary>Before: official 4.3.26-1</summary>

```
<A-08a-stale-export-stock-4.3.26.txt, verbatim>
```
</details>

<details><summary>After: 4.3.26-1 with this patch</summary>

```
<A-08b-stale-export-patched-4.3.26-1.1.u25.txt, verbatim>
```
</details>

<details><summary>Regression checks with the patch</summary>

```
<A-10-regression-patched.txt, verbatim>
```
</details>

Written with AI assistance.
