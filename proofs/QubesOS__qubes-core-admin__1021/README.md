# Required read-only block device: run of the revised change for QubesOS/qubes-core-admin#1021

A block device that its backend reports read-only is attached writable when it comes from a required
assignment (`qvm-block assign --required`) that doesn't say `read-only=yes`. The revised change sets
`read-only=yes` for such a device where `templates/libvirt/xen.xml` renders required devices. This
folder has the run of that change on Qubes OS 4.3.2 from 14 Dec 2026: the stock package, the package
with the change, and the stock package again.

The first version of the change put the check into `devices/block.xml`. qubesd renders that file
again when it detaches a device, so the check moved. The earlier runs are in
[`QubesOS__qubes-core-admin__required-block-ro-and-busy`](../QubesOS__qubes-core-admin__required-block-ro-and-busy/README.md).

## What was installed

| Run | Package | `xen.xml` (sha256, first 8) |
|---|---|---|
| stock, before and after | `qubes-core-dom0-4.3.53-1.fc41` from the `current` repository | `6957aa19` |
| with the change | the same version rebuilt from tag `v4.3.53` plus the three template lines of the patch in this folder (release `1.pr1021`) | `aecbb127` |

The rebuilt package differs from an unmodified rebuild of the same tag in `xen.xml` only. The patch
file is the commit for `main` (tree `3fda70f6`). Its three template lines are the ones in the
rebuilt package.

## Environment

Qubes OS 4.3.2 runs in a virtual machine here (nested, on KVM), with Xen 4.19.6 and dom0 kernel
6.18.64-1.qubes.fc41. KSM is off in dom0 and on in the outer host, and no result here depends on
timing.

The run uses two throwaway PVH qubes made from the `debian-13-xfce` template. One of them, `backend`,
offers a 64 MB loop device. The other, `frontend`, gets it. The logs use these role names in place
of the lab's own qube names, and `/root/test` in place of its working directory.

## Result

| Case | stock 4.3.53 | with the change | stock again |
|---|---|---|---|
| A2: required assignment of a device its backend made read-only with `blockdev --setro` | writable, and the write from `frontend` reaches the backing file | `<readonly/>` in the running qube's libvirt config, the write fails with "Operation not permitted", and the backing file is unchanged | as on stock |
| A3: the same assignment with `-o read-only=no` | writable, and the write reaches the file | read-only, and the write fails | as on stock |
| A1: `qvm-block attach` of the same device, for comparison | read-only, and `-o read-only=no` is refused | the same | not run |

## Normal use, checked before and after

Each of these gives the same result with both packages (section R of the first two logs):

1. Attach a writable device to a running qube, write to it, detach it.
2. Attach with `--ro`, detach.
3. Attach read-write, let the backend mark the device read-only, detach.
4. Required assignment of a writable device: it is writable, also after a restart of the qube.
5. Required assignment with `--ro` of a writable device: it is read-only.
6. An auto-attach assignment attaches at qube start.

## Unit tests

The new test `test_617_libvirt_xml_required_block_read_only` passes on the branch, where the whole
module has 103 passed and 7 skipped. It fails with the template of `main`. It also fails with three
wrong variants of the change. The first leaves `read-only=no` alone. The second changes the stored
options of the assignment. The third makes every required device read-only. The results are in
`unit-arms.txt`.

`lint.txt` has black, pylint and mypy on the branch. pylint reports only the Sphinx imports that the
test container lacks, as it does on `main`.

## Not covered

- Real hardware in this run. The first version was also run on bare metal on 12 Dec.
- A backend whose device is read-only in another way. With `losetup -r` the loop driver refuses the
  write by itself, with or without the change.
- HVM qubes.
- A package built from `main`: the run used a 4.3.53 package with the same template lines.

## Files

| File | What it is |
|---|---|
| `block-stock-before.log` | the run with the stock package |
| `block-patched.log` | the run with the change |
| `block-stock-after.log` | cases A2 and A3 again, after the stock package was restored |
| `package-swap.log` | installing each test package and restoring the stock one. The session also tested the packages of two other pull requests. The part for this one starts at "install v4.3.53 with the xen.xml change". |
| `scripts/` | what ran |
| `0001-ext-block-attach-required-read-only-devices-read-onl.patch` | the change |
| `unit-arms.txt`, `lint.txt` | unit test and lint results |

Models used: finding by Gemini 4 Carbon, verification by Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2.

Written with AI assistance.

<!-- models: QubesOS/qubes-core-admin#1021 -->
## Models used for each step of QubesOS/qubes-core-admin#1021

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (lane EXP-U2, 12 Dec; attribution.json) |
| verification | Claude Fable 5.2 (lane EXP-U2-ver, 12 Dec; attribution.json); Claude Fable 5.2 (14 Dec lab run of this fix and unit arms, lane RESUBMIT-CODE-core-admin-w2c); Claude Opus 5.5 (this lane, RESUBMIT-V3-core-admin-6, 16 Dec): unit arms and CI commands on the split commits, before and after the shape removals |
| code | Claude Opus 5.5 wrote the PR's original commit 5a27130c (replaced; attribution.json); Claude Fable 5.2 wrote the xen.xml fix and test_617 (lane RESUBMIT-CODE-core-admin-w2c, transcripts attempt-1 and attempt-3 on aws2); Claude Opus 5.5 (this lane, RESUBMIT-V3-core-admin-6, 16 Dec): the split, the new fix subject, the tests commit message and the shape round's removals in test_617 (DeviceAssignment.new(), no fixed UUID, no netvm line) |
| review | unknown (no pre-posting review recorded in attribution.json), GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (council RESUBMIT-CODE-core-admin-w2c-PR1021, rounds 1-5, 14-15 Dec), GPT 6.3 Astra (this lane: plan round 1, shape round 2 shrink, shape round 3 ship on tree 71e4a59a, prose round 1) |
| text | Claude Opus 5.5 (prose_writer.py in a clean context; the writer gate ran it on Opus 5.5 because Fable is constrained); cuts and reader check by GPT 6.3 Astra; the lane's edits before and after the cut and the disclosure sentence by Claude Opus 5.5 (this lane, RESUBMIT-V3-core-admin-6, 16 Dec) |
| kind judgement | bug:low unchanged: the cross-family check of the kind sweep of 14 Dec (SEC-KIND-SWEEP-20261214-QubesOS-qubes-core-admin-1021) and GPT 6.3 Astra in this lane's plan round 1 |
<!-- /models: QubesOS/qubes-core-admin#1021 -->
