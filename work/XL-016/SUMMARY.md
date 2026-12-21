# XL-016 summary

Tested all three `needs-lab` leads from `R/XV-016/` (`X44-0155-01`, `V-016-01`, `V-016-02`) in throwaway nested Xen VMs on `aws` (`xen44` release `4.22.0-1` and `xen43` release `4.19.6-9`, KSM `0`, `mem-merge=off`), captured raw logs and test sources in `R/XL-016/{logs,scripts}/`, ran normal-use checks on each setup, and removed all started VMs and overlays (`/srv/e2e/XL-016` deleted, zero `xl016` QEMU processes remaining). No fix was written, no PR/issue/mail was queued, no Matrix note was posted, and no subagents were spawned.

## Results

- `X44-0155-01`: **reproduced** 3/3 fresh-boot ACPI S3 runs + 1/1 ACPI S5 run on stock `xen44` and 1/1 ACPI S3 run on stock `xen43` (emulated AMD-Vi under QEMU TCG with `iommu=force,verbose`): `IOMMU_CONTROL` (`0xfed80018`) dropped from `0x1f40f` (`IommuEn=1`) to `0x402` (`IommuEn=0`) while `00:04.0` retained `PCI_COMMAND = 0x0006` (`BusMaster=1`), whereas identical stock `xen44` on Intel VT-d kept `DMAR_GSTS_REG.TES = 1` (`0xc1000000`). Caveat: emulated QEMU TCG AMD-Vi with `iommu=force` (not real AMD hardware); sub-millisecond DMA write during sleep entry was not timed.
- `V-016-01`: **reproduced** 3/3 runs on `xen44` with read-only diagnostic instrumentation (nested KVM Intel VT-d): 56 live `depth=2` hard-IRQ reentries of `queue_invalidate_wait()` on pCPU 1 sharing `this_poll_slot` `0x178e2d3a0`, with verbatim Xen call trace confirming `do_IRQ -> ack_maskable_msi_irq -> move_native_irq -> set_msi_affinity -> msi_msg_write_remap_rte -> iommu_flush_iec_index -> queue_invalidate_wait` interrupting outer `queue_invalidate_wait -> _spin_unlock_irqrestore`. Caveat: QEMU 8.2.2 `intel-iommu` retires QI synchronously (`sync_done=239003`, `async_pend=0`, `premature=0`), so observing `DMAR_IQH_REG` lag requires dedicated bare-metal asynchronous Intel VT-d hardware.
- `V-016-02`: **reproduced** on stock `xen44` (4 of 5 fresh boots: 300 iters, 2/3 at 1500 iters, 1/1 at 3000 iters; normal-use sequential control clean) and stock `xen43` (1/1 at 3000 iters): unprivileged 2-vCPU HVM64 passthrough guest leaked `host_maskall=1` (`setpci a2.w=0004` read back `4004`), blocking device reassignment to a new HVM guest with `-EBUSY` (`assign (0000:00:04.0) failed (-16)`). Read-only diagnostic attribution on `xen44` confirmed `__pci_disable_msix()` itself was the first site to write the leaked `host_maskall=1` (`irq=35 ctrl=0x4004`).

## Model record (from session transcript)

Transcript: `/root/.omo/agent/sessions/--srv-lanes-XL-016--/2026-12-21T12-08-32-227Z_01a29880-dee3-7cf6-87fa-789bf5266506.jsonl`.
The previous attempt (`STATUS.void-astra-20261221T120757Z`, `openai/gpt-6.3-astra`) ran no tests and was superseded; none of its output was reused.

- **Investigation, source verification, test authoring, live lab execution, read-only diagnostics, cleanup, and writing `LAB.md` / `SUMMARY.md` / `STATUS`:** primarily `ai-gateway/gemini/gemini-4-neon` (xhigh; 80 assistant turns up to deliverable write), with automatic retry-engine fallbacks to `ai-gateway/gemini/gemini-4-carbon` (23 assistant turns during `amd-r44` / `vtd-r44` setup and monitoring) and `ai-gateway-anthropic/claude-opus-5-5` (9 assistant turns during `qemu-xen` `xen_pt_msi.c` and `msi.c` source inspection).
- **Patches written:** none (test-only lane).
- **Independent review:** none in this lane (internal lab deliverable only).

skills loaded: clear-human-communication, qubes-description-quality, qubes-code-quality 2026-12-21T12:24:00Z
