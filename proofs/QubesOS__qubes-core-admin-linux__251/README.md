# End-to-End Proof: QubesOS/qubes-core-admin-linux#251

PR head tested: `f2ca1b27a3ac0fc81cef2266375e9ea35d37e54f` (base: `a2ff2c3b286439df7f7efa8808dfd749f6ce86a0`)

## Environment

- Nested Qubes OS 4.3.2 dom0 (`Xen 4.19.6`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, `dracut` initramfs, 8 vCPU / 12 GiB QEMU/KVM lab, KSM on at L0)
- Packages built and installed in dom0:
  - Stock base `a2ff2c3b2864`: `qubes-core-dom0-linux-4.4.1-1.stock.a2ff2c3b2864.fc41.x86_64`
  - PR #251 head `f2ca1b27a3ac`: `qubes-core-dom0-linux-4.4.1-1.pr251.f2ca1b27a3ac.fc41.x86_64`
- Kernel command line tested across full dom0 initramfs rebuild (`dracut -f --hostonly --no-compress`) and reboot: `rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3` alongside `rd.qubes.hide_all_usb`

## Results

| PCI device in dom0 (`lspci -nnk` & `dmesg` after reboot) | Baseline (no `rd.qubes.hide_pci=`) | Stock `a2ff2c3b2864` (`rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3`) | PR #251 `f2ca1b27a3ac` (`rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3`) |
|---|---|---|---|
| `00:1f.2` (first `rd.qubes.hide_pci=` option, Intel ICH9 AHCI) | `ahci` | **`ahci` (not hidden; overwritten by second option)** | **`pciback` (`pciback 0000:00:1f.2: xen_pciback: seizing device`)** |
| `00:1f.3` (second `rd.qubes.hide_pci=` option, Intel ICH9 SMBus) | `i801_smbus` | `pciback` (`seizing device`) | `pciback` (`pciback 0000:00:1f.3: xen_pciback: seizing device`) |
| `00:03.0` (`rd.qubes.hide_all_usb` USB controller) | `pciback` | `pciback` | `pciback` (`pciback 0000:00:03.0: xen_pciback: seizing device`) |
| Non-hidden dom0 devices (`00:01.0` VGA, `00:02.0` SCSI, `00:04.0` console) | `bochs-drm`, `virtio-pci` | `bochs-drm`, `virtio-pci` | `bochs-drm`, `virtio-pci` |

## Scope Not Covered

Tested across real dom0 `dracut` initramfs rebuilds and reboots in a nested Qubes OS 4.3.2 VM (KSM on at L0); comma-separated single-option syntax (`rd.qubes.hide_pci=00:1f.2,00:1f.3`) and bare-metal dom0 reboot were not separately run.

## Raw Logs

- `e2e-pr251-before-stock.log`
- `e2e-pr251-after.log`

<!-- models: QubesOS/qubes-issues#11359 -->
## Models used for each step of QubesOS/qubes-issues#11359

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution) |
| verification | Claude Fable 5.2 (attribution; the end-to-end reboot test of QubesOS/qubes-core-admin-linux#251 on the proof page) |
| review | earlier: unknown (attribution); this text: GPT 6.3 Astra (council rounds 1 to 3, round-4 title reader), Gemini 4 Neon through ai-gateway, the council's fallback (round-3 and round-4 body cut and reader) |
| text | Claude Opus 5.5 (clean-context writer, prose_writer.py; writer.log model=claude-opus-5-5), cut-only edits by GPT 6.3 Astra (round 2) and Gemini 4 Neon (rounds 3 and 4, cut only, no text that ships was written by it), fact sheet, plan and restorations by Claude Opus 5.5 (this lane); the earlier body it replaces was written by Claude Opus 5.5 (attribution) |
| kind judgement | unchanged [bug:mid]; no kind-judge record (unknown in attribution) |
<!-- /models: QubesOS/qubes-issues#11359 -->
