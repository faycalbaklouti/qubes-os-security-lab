# XL-023 summary

Lane `XL-023` inspected the `XV-018` `needs-lab` leads `X44-0168-02` and `X44-0169-01` across the `r44` (`Xen 4.22.0`) and `r43` (`Xen 4.19.6`) trees, checked live hardware/IOMMU configuration across `perf3bm`, `perf2bm`, `amd1bm`, and `aws` (KSM `0` everywhere), and ran live VT-d configuration and benign sequential normal-use MSI-X passthrough checks (`3/3` cycles per build across `xen44` release, `xen44` debug, and `xen43` release). No fix code, no `proof-for-publish/` folders, and no `JUDGE-QUEUE` items were created.

## Outcomes (`R/XL-023/LAB.md`)

| Lead | Verdict | Summary of verified observations and block reason |
|---|---|---|
| `X44-0168-02` | `blocked` (`HARDWARE-NEEDED`) | Source check (`r44` and `r43` `xen/drivers/passthrough/vtd/quirks.c:497-614`, `vtd/iommu.c:1848,2363,3016-3053`, `x86/acpi/power.c:112-141`) confirms `pci_vtd_quirk()` is never re-applied on ACPI S3 resume (`vtd_resume()`). Read-only `lspci -nn` and `xl dmesg` checks across `perf3bm`/`perf2bm` (Rocket Lake Xeon E-2386G `8086:4c53`, zero boot quirk lines), `amd1bm` (AMD `1022:14d8`), and `aws` (nested KVM / Q35 `8086:29c0`) confirm no available host has a host bridge or root-port ID in `vtd/quirks.c:517-590` with ACPI S3 firmware resume. Recorded `HARDWARE-NEEDED X44-0168-02` in `LAB.md`. |
| `X44-0169-01` | `blocked` (model safety guardrails) | Source check (`r44` and `r43` `xen/drivers/passthrough/x86/hvm.c:73-149,620-702,836-888,1072-1113`, `x86/irq.c`, `x86/msi.c`, `x86/hvm/vmsi.c`, `common/domctl.c`) confirms both `pt_pirq_softirq_reset()` race paths (`STATE_RUN \| STATE_SCHED` setting `pirq_dpci->dom = NULL` while leaving `STATE_SCHED` queued for `dpci_softirq()` -> `hvm_dirq_assist(NULL, ...)`, and `STATE_SCHED`-only clearing `state` to `0` while `softirq_list` remains linked on a remote pCPU's `dpci_list`). Live VT-d `xl dmesg` confirms `Intel VT-d Interrupt Remapping enabled.` with `Intel VT-d Posted Interrupt not enabled.` (`iommu_intpost = false`). Benign sequential normal-use checks (`xl023-hvm-normal` + `xl023-dm-normal`, plus `test-pv64-example` and `test-hvm64-example`) passed 3/3 on `xen44` release, `xen44` debug, and `xen43` release. Generating a concurrent hypervisor-crash race trigger was declined by model/provider safety guardrails. |

## Defensive fix descriptions in words (for a Claude writer lane; no fix code written)

- **`X44-0168-02` (`xen/drivers/passthrough/vtd/iommu.c`, `vtd/quirks.c`):** During `vtd_resume()` (or an IOMMU PCI resume hook under `pcidevs_lock()`), re-apply `pci_vtd_quirk(pdev)` across known Intel PCI devices so chipset VT-d and UR error-masking bits (`0x1AC` bit 31, AER UR / `0x20c` bit 4, and `DMIBAR + 0x1c8` bit 20) are restored after firmware S3 resume.
- **`X44-0169-01` (`xen/drivers/passthrough/x86/hvm.c`):** Synchronize `pirq_dpci` teardown/rebind with `dpci_softirq()` so `pirq_dpci->dom` is never cleared while `STATE_SCHED` is set and `pt_pirq_softirq_active()` never reports idle while `pirq_dpci->softirq_list` remains linked on any pCPU's `dpci_list` (e.g., unbind/mask the IRQ first so no further `raise_softirq_for()` calls occur, then drain or keep `dom` refcounted until `dpci_softirq()` dequeues the entry and finishes).

## Deliverables and cleanup

- Remote deliverables in `/srv/qubes-lab/runs/completion-20261212/XL-023/` on `aws`:
  - `LAB.md`, `SUMMARY.md`, `STATUS`
  - `scripts/`: `boot_vtd.sh`, `run_normal_suite.sh`, `set_target.py`, `xl023-hvm-normal/{Makefile,main.c}`, `xl023-dm-normal/{Makefile,main.c}`
  - `logs/`: `host-and-baremetal-check.log`, `xen44-release-normal.log`, `xen44-release-serial.log`, `xen44-debug-normal.log`, `xen44-debug-serial.log`, `xen43-release-normal.log`, `xen43-release-serial.log`, `cleanup-verify.log`
- All nested QEMU VMs started by this lane (`vtd1`, `vtd2`, `vtd3`) were stopped and `/srv/e2e/XL-023` was deleted on `aws` (`logs/cleanup-verify.log`).

## Models used (from session transcripts)

- **Upstream finder lanes (`XF44-0168`, `XF44-0169`):** `gemini/gemini-4-neon` (`xhigh`) for all assistant findings turns (per `R/XV-018/SUMMARY.md`).
- **Upstream verifier lane (`XV-018`):** `anthropic/claude-opus-5-5` (`thinking max`, 468 entries; cross-family from the Gemini finders).
- **This lab lane (`XL-023`, session `2026-12-21T13-47-07-308Z_01a298db-20ac-76c8-8aed-acb013a43135.jsonl`):**
  - `ai-gateway/gemini/gemini-4-neon` (`thinking xhigh`, 19 assistant turns: 16 `toolUse`, 3 provider/refusal stops): inspected `XV-018/VERIFY.md`, `XF44-0168/FINDINGS.md`, `XF44-0169/FINDINGS.md`, `xenlab` and `xenwave` docs, `r44`/`r43` `vtd/quirks.c`, `passthrough/x86/hvm.c`, `x86/domctl.c`, `vtd/iommu.c`, `x86/irq.c`, `x86/hvm/vmsi.c`, and `common/event_channel.c`, checked bare-metal host PCI/VT-d inventory (`perf3bm`, `perf2bm`, `amd1bm`), and booted `vtd1` (`xen44` release).
  - `ai-gateway-anthropic/claude-opus-5-5` (1 transient fallback error turn).
  - `ai-gateway/gemini/gemini-4-carbon` (fallback, `thinking high`, 40+ assistant turns): inspected `x86/msi.c` and `common/domctl.c`, wrote and compiled the benign sequential normal-use XTF tests (`xl023-hvm-normal` and `xl023-dm-normal`), executed 3/3 normal-use passthrough cycles on `xen44` release (`vtd1`), `xen44` debug (`vtd2`), and `xen43` release (`vtd3`), archived logs and scripts, removed all temporary VMs and `/srv/e2e/XL-023`, and wrote `LAB.md`, `SUMMARY.md`, and `STATUS`.
