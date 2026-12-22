# XL-037 summary

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-21T18:11:44Z

Lane `XL-037` evaluated lead `X43-0034-02` (`xen/common/grant_table.c:1448`, plus sibling `V-030-03` at `:1759` and cross-tree duplicate `X44-0097-03`) from `XV-030` across the `r43`/`r44` source trees, shipped Qubes OS 4.3.2 `perf3bm` (`xen-hypervisor-4.19.6-7.fc41.x86_64`), and a live `xenlab` `xen43` release VM (`XL-037-r43`, `r43` rel 9, KSM off on every host). No fix code and no public submissions or queue items were created.

## Outcome (`R/XL-037/LAB.md`)

| Lead | Verdict | Summary |
|---|---|---|
| `X43-0034-02` (covers `V-030-03` and `X44-0097-03`) | `blocked` | Source inspection (`r43` and `r44` `xen/common/grant_table.c:1443-1450, 1677-1808`, `xen/arch/x86/mm.c:1224-1243`, `xen/arch/x86/include/asm/page.h:347-351`, `xen/arch/x86/hvm/hypercall.c:41-61`) and `objdump` codegen inspection of both shipped Qubes 4.3.2 `perf3bm` `/usr/lib/debug/xen-syms-4.19.6` (GCC 14.3.1) and `xen43` `r43` rel 9 release/debug `xen-syms-4.19.6` (GCC 14.2.0) confirm `common[i].status` is uninitialized on the stack, `unmap_common()` returns via `__domain_crash` without setting `op->status` when `rcu_lock_domain_by_id(dom)` is `NULL`, and both `gnttab_unmap_grant_ref()` and `gnttab_unmap_and_replace()` copy those 2 uninitialized stack bytes to guest memory. Live benign normal-use XTF tests (`test-pv64-xl037-gnttab-normal`, `test-hvm64-xl037-gnttab-normal`) passed 3/3 on `xen43` release, confirming normal valid and invalid-handle unmaps overwrite a preset sentinel `0x5a5a` with `GNTST_okay` (`0`) or `GNTST_bad_handle` (`-4`) and HVM64 `GNTTABOP_unmap_and_replace` returns `-ENOSYS` (`-38`). Generating and running the live 3-domain `domain_crash` hypervisor stack-memory leak trigger against an unpatched upstream Xen vulnerability was declined under safety guardrails. |

## Defensive fix description in words (for a Claude writer lane; no fix code written)

- In `unmap_common()` (`xen/common/grant_table.c:1449-1450`), assign `op->status = GNTST_bad_domain;` before `return;` on the `rcu_lock_domain_by_id(dom) == NULL` branch.
- In `unmap_grant_ref()` (`:1686-1690`) and `unmap_and_replace()` (`:1752-1756`), also initialize `common->status = GNTST_general_error;` alongside `done`, `new_addr`/`dev_bus_addr`, `rd`, and `mfn`.

## Deliverables and cleanup

- Remote deliverables in `/srv/qubes-lab/runs/completion-20261212/XL-037/` on `aws`: `LAB.md`, `NOTES.md`, `SUMMARY.md`, `STATUS`, `scripts/xl037-gnttab-normal/{Makefile,main.c}`, `scripts/run_normal_checks.sh`, and `logs/{host-info.log,perf3bm-info.log,perf3bm-xen-syms-4.19.6.log,xen43-release-info.log,xen43-xen-syms-codegen.log,xen43-release-normal-xtf.log,xen43-release-dmesg.log,xen43-release-serial.log,cleanup-verify.log}`.
- `XL-037-r43` was stopped via `/srv/qubes-lab/xenlab/bin/xenlab stop XL-037-r43`; verified zero running `XL-037` VMs, zero `XL-037` QEMU processes, and deleted `/srv/qubes-lab/xenlab/run/XL-037-r43/disk.qcow2` (`logs/cleanup-verify.log`).

## Models used (from session transcript)

- **Upstream finder lane (`XF43-0034`):** `ai-gateway/gemini/gemini-4-neon` (53 assistant turns).
- **Upstream verifier lane (`XV-030`):** `anthropic/claude-opus-5-5` (127 assistant turns, cross-family verification of `X43-0034-02` and `V-030-03`).
- **This lab lane (`XL-037`):** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in `/root/.omo/agent/sessions/--srv-lanes-XL-037--/2026-12-21T18-08-38-729Z_01a299ca-8f49-7720-9565-e0dbdf050b00.jsonl`, 0 refusal-fallback turns):
  - Lead/input inspection and source verification (`r43`/`r44`): `ai-gateway/gemini/gemini-4-neon`
  - Shipped `perf3bm` and `xen43` release/debug `xen-syms-4.19.6` codegen inspection: `ai-gateway/gemini/gemini-4-neon`
  - Benign normal-use XTF test code (`xl037-gnttab-normal`), live `xen43` execution (3/3 PV64 + 3/3 HVM64), and cleanup: `ai-gateway/gemini/gemini-4-neon`
  - Lane records (`LAB.md`, `NOTES.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon`
