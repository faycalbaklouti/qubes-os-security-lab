# qubes-core-admin-linux#251: repeated rd.qubes.hide_pci options

When `rd.qubes.hide_pci=` appears more than once on the dom0 kernel command line, the stock dracut hook hides only the devices of the last occurrence. With QubesOS/qubes-core-admin-linux#251 it hides the devices of every occurrence. This page shows two runs: a dom0 reboot on 12 Dec and a check of the hook's option handling on 16 Dec.

## Code tested

| Name | Commit | Tree |
|---|---|---|
| Stock | `a2ff2c3b2864`, the base of #251 | `946808bc9287` |
| #251 | `d6baf43a8091`, the commit to be pushed | `5ba87bf29a6b` |
| #251 as on 12 Dec | `f2ca1b27a3ac`, the PR head then (same code, older commit message) | `5ba87bf29a6b` |
| Reverted | #251 with its commit reverted | `946808bc9287`, the same as stock |

The hook is the same on main `3cddca7`: `git diff a2ff2c3 3cddca7 -- dracut/` prints nothing.

## 1. dom0 reboot (12 Dec)

A Qubes OS 4.3.2 dom0 ran in a KVM virtual machine. RPMs were built from stock and from `f2ca1b27a3ac` and installed in turn. After each install, the hostonly initramfs was rebuilt with `dracut -f --hostonly --no-compress`, and dom0 rebooted with `rd.qubes.hide_all_usb rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3` on its command line.

| dom0 PCI device | Stock | #251 |
|---|---|---|
| `00:1f.2` AHCI, in the first `rd.qubes.hide_pci=` | `ahci` | `pciback` |
| `00:1f.3` SMBus, in the second `rd.qubes.hide_pci=` | `pciback` | `pciback` |
| `00:03.0` USB, from `rd.qubes.hide_all_usb` | `pciback` (kernel log) | `pciback` (kernel log) |
| `00:01.0` VGA, `00:02.0` SCSI, `00:04.0` console, not hidden | not queried | `bochs-drm`, `virtio-pci`, `virtio-pci` |

Stock, after the reboot: these lines from lines 35-53 of the stock log in the [12 Dec proof folder](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c65497103b472490aa47339c40a58a7549a82b01/proofs/QubesOS__qubes-core-admin-linux__251/README.md):

```
qubes-core-dom0-linux-4.4.1-1.stock.a2ff2c3b2864.fc41.x86_64
00:1f.2 (first rd.qubes.hide_pci= arg):
	Kernel driver in use: ahci
00:1f.3 (second rd.qubes.hide_pci= arg):
	Kernel driver in use: pciback
Dec 12 17:06:45 dom0 kernel: pciback 0000:00:03.0: xen_pciback: seizing device
Dec 12 17:06:45 dom0 kernel: pciback 0000:00:1f.3: xen_pciback: seizing device
```

#251, after the reboot: these lines from lines 17-49 of the log with the change, in the same folder:

```
qubes-core-dom0-linux-4.4.1-1.pr251.f2ca1b27a3ac.fc41.x86_64
00:1f.2 (first rd.qubes.hide_pci= arg):
	Kernel driver in use: pciback
00:1f.3 (second rd.qubes.hide_pci= arg):
	Kernel driver in use: pciback
Dec 12 17:21:23 dom0 kernel: pciback 0000:00:03.0: xen_pciback: seizing device
Dec 12 17:21:23 dom0 kernel: pciback 0000:00:1f.2: xen_pciback: seizing device
Dec 12 17:21:23 dom0 kernel: pciback 0000:00:1f.3: xen_pciback: seizing device
```

The full logs, with the command lines and the GRUB entries, are in the [12 Dec proof folder](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c65497103b472490aa47339c40a58a7549a82b01/proofs/QubesOS__qubes-core-admin-linux__251/README.md).

## 2. The hook's option handling in no-hostonly images (16 Dec)

A Fedora 41 container with `dracut-103-4.fc41`, the dracut of the Qubes OS 4.3 dom0. For each tree, `dracut --no-hostonly --no-kernel --force` built an initramfs with that tree's `90qubes-pciback` module. The script unpacked each image and took the lines of the hook from `manual_pcidevs=` to the device list check. It ran them in a chroot of that image, with the dracut library and tools of the image, once per kernel command line. In this run `warn` prints WARN and `die` prints DIE, instead of logging and stopping the boot. Script: [harness.sh](harness.sh). Full output: [harness.log](harness.log).

| Kernel command line | Stock and reverted | #251 |
|---|---|---|
| `rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3` | `00:1f.3` | `00:1f.2 00:1f.3` |
| `rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci` | nothing | `00:1f.2` |
| `rd.qubes.hide_pci=zz rd.qubes.hide_pci=00:1f.3` | `00:1f.3` | WARN, DIE |
| `rd.qubes.hide_pci=rd.qubes.hide_pci` | WARN, DIE | nothing |

Six other command lines give the same result in all three images. They are no option, one device, one comma-separated list, a bare `rd.qubes.hide_pci`, a bare one followed by a device, and a device followed by the invalid value `zz` (WARN, DIE).

The third row is a behaviour change of #251: an invalid value in an earlier occurrence is no longer ignored. The last row is the one exception to it. dracut's `getargs` prints the option name both for an occurrence without a value and for the value `rd.qubes.hide_pci`, so #251 skips both, as stock skips an occurrence without a value:

```
   [rd.qubes.hide_pci]                                     -> getarg rc=0 [] getargs rc=0 [rd.qubes.hide_pci] 
   [rd.qubes.hide_pci=rd.qubes.hide_pci]                   -> getarg rc=0 [rd.qubes.hide_pci] getargs rc=0 [rd.qubes.hide_pci] 
```

The hook file of the #251 tree has the sha256 prefix `f19ca0b302f455ac`. Stock and reverted have `8d9edf9fad555e28`.

## Not covered

- The no-hostonly images were not booted. This run checks how the hook reads the option, not `lspci` or binding the devices to `pciback`. The reboot of 12 Dec covers those with a hostonly initramfs.
- A dom0 reboot on bare metal.
- A unified kernel image wasn't built or booted.
- KSM was on in the KVM host of the reboot and on the container host. Nothing here depends on timing or memory.

Written with AI assistance: AI models ran these tests and wrote this page, with nothing checked by hand.

<!-- models: QubesOS/qubes-core-admin-linux#251 -->
## Models used for each step of QubesOS/qubes-core-admin-linux#251

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution record: found in the 9-12 Dec expansion passes, no record names the model) |
| verification | Claude Opus 5.5 (dom0 reboot of 12 Dec, lane L8-e2e-build-boot; attribution record), Claude Fable 5.2 (named in the review field of tracker advisory 32; attribution record), Claude Opus 5.5 (dracut 103 harness of 15 Dec, lane RESUBMIT-CODE-core-admin-linux-w2) and Claude Opus 5.5 (dracut 103 harness of 16 Dec on this tree, this lane) |
| code | Claude Opus 5.5 (this lane, 16 Dec: the change written again with the edit tool, byte-identical to the PR head tree 5ba87bf2, and the new commit message); the earlier code was by Claude Opus 5.5 in a workstation session whose transcript is not on aws2 |
| review | Gemini 4 Carbon and Claude Opus 5.5 (10 Dec; attribution record), GPT 6.3 Astra and Gemini 4 Neon (council RCALW2-251, 15 Dec), GPT 6.3 Astra (this lane: plan round 1, patch round 2, shape round 3 ship on tree 5ba87bf2; council RESUBMIT-V3-core-admin-linux-2-PR-251), GPT 6.3 Astra (this lane: cut and reader test, prose round 1, clean; council RESUBMIT-V3-core-admin-linux-2-PR-251-prose) |
| text | Claude Fable 5.1 (prose_writer.py in a clean context; /srv/prose-writer/RESUBMIT-V3-core-admin-linux-2-PR-251/MODEL.txt), cuts by GPT 6.3 Astra; Claude Opus 5.5 (this lane) restored the scope of one testing sentence and added the disclosure sentence; proof README by Claude Opus 5.5 |
| kind judgement | [bug:mid], the same tag as QubesOS/qubes-issues#11359 (its original judge is not recorded); checked by Claude Opus 5.5 (this lane, PLAN.md) and GPT 6.3 Astra (plan round 1) |
| decision, plan, facts, harness run, push steps and item | Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-core-admin-linux#251 -->
