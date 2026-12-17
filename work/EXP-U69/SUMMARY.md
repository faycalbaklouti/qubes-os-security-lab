# EXP-U69 Summary: Linux Xen Back Ends After XSA-544 to XSA-547 (6.18.68 and 7.3.9)

Status: **blocked: waiting for the host Xen update** (source audit, invariant ledger, duplicate checks, and Claude patch/prose specs are 100% complete; bare-metal hosts `perf2bm` and `perf3bm` still run `xen-hypervisor-4.19.6-7.fc41.x86_64`, below `4.19.6-9`, and no hostile-frontend crash/UAF/OOB harness was created or executed).

## Scope and Evidence Tier

- Kernels audited line-by-line (all 33+ Xen driver files in scope plus the full `v6.18.68..v7.3.9` delta and Qubes out-of-tree patches):
  - Linux `v6.18.68` (`a3c82e3f4eda6662daba4bc5b67b4078cc76aa60`, Qubes `qubes-linux-kernel` `origin/stable-6.18` `bca48be27d32`, `6.18.68-1`)
  - Linux `v7.3.9` (`d88db0afbbce4f1e9d73fcd16ec4ed872b6a5bc5`, Qubes `qubes-linux-kernel` `origin/main` `869282ab7274`, `7.3.9-1`)
  - Cross-checked against `linux-next` (`qubes-dev` `3d13cb0c61f3`, `v7.4-rc6+`) so already-fixed upstream items are excluded.
- Evidence tier: **source-analysis** (static code inspection + Qubes `.config` check showing `CONFIG_PREEMPT=y`, `CONFIG_PREEMPT_RCU=y`, `CONFIG_PANIC_ON_OOPS=y`, `CONFIG_DEBUG_LIST=y`, `# CONFIG_XEN_VIRTIO is not set` + read-only `objdump` of `xen-netback.ko` on `perf3bm`).
- Dynamic runs: **none**. Both `perf2bm` and `perf3bm` remain on `xen-hypervisor-4.19.6-7.fc41.x86_64` (`kernel-6.18.64-1` and `kernel-6.18.66-2`), `aws3`/`aws4`/`e2e1` are offline per Round-5 notes, and per defensive-only constraints no hostile-frontend crash/UAF/OOB harness was written or run.

## Host Inventory Recorded

| Host | `boot_id` | Xen / Kernel | KSM | Notes |
|---|---|---|---|---|
| `aws` (`ip-10-77-1-179`) | `01ef7bf1-d7c3-428f-b267-d98f2b13ad88` | Ubuntu KVM host (32 vCPU, 123 GiB RAM) | L0 KVM host | Source inspection and lane dir only; scratch `work/` deleted before stopping |
| `perf2bm` | `2b9452b8-8c8e-474c-81a2-e988c10e27da` | `xen-hypervisor-4.19.6-7.fc41.x86_64`, `kernel-6.18.64-1` | off | Read-only RPM check only; Xen below `4.19.6-9` |
| `perf3bm` | `7824a2b8-eb42-41a8-83e8-a7c58072aefd` | `xen-hypervisor-4.19.6-7.fc41.x86_64`, `kernel-6.18.66-2` | off | Read-only RPM + `objdump` of `xen-netback.ko`; Xen below `4.19.6-9` |

## Four XSA-544 to XSA-547 Invariants

Full per-file and per-function verdicts on both `6.18.68` and `7.3.9` are in `covered-clean.md`.

1. **XSA-544 (`xen/events` `32f2d674c0`/`5c1bc78775`, `xen/blkback` `2f5d0c6f88`/`17982623c0`):** Every `xenbus_device`, backend, ring, or queue structure touched by an IRQ handler (including delayed `lateeoi` / `delayed_free_irq`), watch callback, work item, timer, kthread, or async completion callback must stay alive until after its last access, including any `wake_up()` on an embedded waitqueue, across abrupt `XenbusStateUnknown`, disconnect, or hot-unplug.
2. **XSA-545 (`xen/pciback` `9c77dbde5e`/`6e96eea17a`):** Frontend-controlled offsets, lengths, counts, and ring indices must be validated unsigned against the exact backing bound (`dev->cfg_size`, page size, ring size, array length) without signedness wraparound, overflow, or double-fetch.
3. **XSA-546 (`xen-netback` `9d9c2bcfca`/`5b8278bd00`):** Mutable state shared across queues or rings must use the same lock (or atomic/RCU protocol) across all per-queue kthreads, NAPI polls, IRQ threads, and xenwatch callbacks.
4. **XSA-547 (`xen-netback` `b3ac1cb3df`/`3aa9fd6ae6`):** Control-ring and feature configuration must be quiesced and synchronized (`synchronize_net()`, IRQ unbind, work flush) before resetting configuration or freeing dependent caches/queues across disconnect and partial-connect error paths.

## Ranked New Sibling Findings (All Present on Both 6.18.68 and 7.3.9; 0 Duplicates)

| ID | File / Function | Class | Affected Qubes Config | Tag | Evidence Tier | Route / Next Step |
|---|---|---|---|---|---|---|
| `EXP-U69-01` | `drivers/net/xen-netback/interface.c:59-68` (`xenvif_skb_zerocopy_complete`), `xenbus.c:262-276` (`backend_disconnect`) | XSA-544 | **Default** (`sys-firewall`, `sys-net`, `sys-whonix`; `CONFIG_PREEMPT_RCU=y`, `CONFIG_PANIC_ON_OOPS=y`) | `[sec:mid]` | `source-analysis` | Hold for `EXP-U69-ver` (Opus 5.5) + Claude patch/prose writer (`finding-01/PATCH-SPEC.md`); route verified security report to `security@xenproject.org` (public, no embargo) |
| `EXP-U69-02` | `drivers/xen/xen-pciback/pciback_ops.c:321-395` (`xen_pcibk_do_one_op`), `xenbus.c:273-300,485`, `pci_stub.c:279-337,650-697` | XSA-544 | **Default** HVM PCI stubdomains (`sys-net-dm`, `sys-usb-dm`) and PV PCI qubes during `qvm-pci detach` or `unbind` | `[sec:mid]` | `source-analysis` | Hold for `EXP-U69-ver` + Claude patch/prose writer (`finding-02/PATCH-SPEC.md`); route verified security report to `security@xenproject.org` (public, no embargo) |
| `EXP-U69-03` | `drivers/xen/xen-scsiback.c:200-204,604-612,1280` (`scsiback_put` vs `scsiback_remove`) | XSA-544 | **Non-default in Qubes** (`=m`, unloaded); upstream Xen PV SCSI hosts (persists after `b1af36cb2350`; widened by `TARGET_QUEUE_COMPL` in 7.3.9) | `[sec:low]` | `source-analysis` | Tracker-only for Qubes (`finding-03/PATCH-SPEC.md`); optional upstream report after verification |
| `EXP-U69-04` | `drivers/net/xen-netback/netback.c:1252-1267` (`xenvif_tx_submit` TCP-GSO on UDP + missing `xenvif_skb_zerocopy_prepare` at `:1258`) | XSA-545 | Default NetVM (bounded read inside `skb->head`/`skb_shared_info`; `udp4_ufo_fragment` rejects packet) | `[bug:low]` | `source-analysis` | Tracker-only (`finding-04/PATCH-SPEC.md`) |
| `EXP-U69-05` | `drivers/net/xen-netback/rx.c:544,647-650` (`xenvif_kthread_guest_rx` queues `1..N-1` 100% CPU spin on `vif->disabled`) | XSA-546/547 | Default multi-queue NetVM (`max_queues=2`; DoS-only) | `[bug:low]` | `source-analysis` | Tracker-only (`finding-05/PATCH-SPEC.md`) |
| `EXP-U69-06` | `drivers/xen/privcmd.c:1185,1263-1308,1374` (`alloc_ioreq` `vcpus` up to 4096 over 1 page = 128 entries, missing `vma_lookup`/`vm_ops`/`pages` check, unpinned `munmap` UAF) | XSA-544/545 | **Disabled in Qubes** (`# CONFIG_XEN_VIRTIO is not set`); coordinate with `EXP-U70` (`qubes-dev`) | `[bug:low]` | `source-analysis` | Tracker-only + handoff note to `EXP-U70` (`finding-06/PATCH-SPEC.md`) |
| `EXP-U69-07` | `drivers/block/xen-blkback/blkback.c:177,400,874,1019-1041`, `common.h:233,314-315` (multi-ring shared `drain`/`drain_complete` and unlocked `overflow_max_grants`) | XSA-546 | Default multi-queue `xen-blkback` in dom0 (ordering / KCSAN race, no memory corruption) | `[bug:low]` | `source-analysis` | Tracker-only (`finding-07/PATCH-SPEC.md`) |
| `EXP-U69-08` | `pci_stub.c:153-158` (unbind config leak), `pci_stub.c:1378` (`quirks_show` wrong lock), `xen-front-pgdir-shbuf.c:479,532-546` (OOM gref 0), `events_base.c:1154,1953-1977` (`xen_destroy_irq`/`restore_pirqs`), `xen-netback/interface.c:661`, `xenbus.c:358-359`, `xen-scsiback.c:890` | XSA-544/hygiene | Dom0-local unbind/resume/OOM or non-default `xen-front-pgdir-shbuf` | `[bug:low]` | `source-analysis` | Tracker-only (`finding-08/PATCH-SPEC.md`) |

## Security Grounds Summary (`sec` Candidates)

- **`EXP-U69-01`:** Attacker is any unprivileged qube controlling TX zerocopy packets (>128 B to a local NetVM socket) and its XenStore vif `state` node; crosses guest -> NetVM Ring-0 kernel (`sys-firewall`, `sys-net`, `sys-whonix`); default Qubes OS 4.3.2 & R4.4 (`CONFIG_PREEMPT_RCU=y`, `CONFIG_PANIC_ON_OOPS=y`); shown by source analysis (`xenvif_skb_zerocopy_complete` drops `inflight_packets` before `wake_up(&queue->dealloc_wq)` outside `rcu_read_lock()` -> vmalloc UAF after `vfree(vif->queues)`). Not yet dynamically reproduced.
- **`EXP-U69-02`:** Attacker is a compromised HVM stubdomain (`sys-net-dm`, `sys-usb-dm`) or PV PCI guest controlling `sh_info` PCI ops and `XenbusStateReconfiguring` timing; crosses stubdomain/PV-guest -> dom0 Ring-0 kernel; default Qubes OS 4.3.2 & R4.4 during PCI hot-unplug (`qvm-pci detach`) or dom0 `unbind`; shown by source analysis (`xen_pcibk_do_one_op` accesses raw `pci_dev`, `dev_data`, `config_fields`, and MSI-X IRQs without locking/refcount/flush while `pcistub_put_pci_dev` / `pcistub_remove` frees them or resets and releases the device). Not yet dynamically reproduced.
- **`EXP-U69-03`:** Attacker is a guest with a PV SCSI device; crosses guest -> PV SCSI backend Ring-0 kernel; non-default in Qubes (`xen-scsiback` `=m`, unloaded); shown by source analysis (`scsiback_put` drops `nr_unreplied_reqs` before `wake_up(&info->waiting_to_free)` -> `kfree(info)` UAF even after `linux-next` `b1af36cb2350`). Not yet dynamically reproduced.

## Duplicate Checks and `EXP-U70` Coordination

- Checked `/srv/qubes-lab/tracker/docs/submissions.md`, `advisories/` (01, 06, 28, 31, 39, 48), `verification/verified-patches/saturation/coverage-ledgers/{s3a,s3b}`, `R/GX-{blk,net,misc,privcmd}`, `R/EXP-U60/`, `R/JUDGE-QUEUE/{items,claimed,done,held}`, xenbits XSAs through XSA-552, and `linux-next` (`3d13cb0c61f3`). All eight `EXP-U69` findings are new (0 duplicates).
- Coordination with `EXP-U70`: `EXP-U69-06` (`privcmd.c` `alloc_ioreq` `vcpus > 128` OOB, missing `vma_lookup`/`vm_ops`/`pages` checks, and `munmap()` UAF) is present in `6.18.68`, `7.3.9`, and `linux-next` `qubes-dev` (`04-625da9654a88` fixes only PV `PRIV_VMA_LOCKED`, and `19-62e71d2dff60` fixes only `state` recheck). `EXP-U70` owns the new `qubes-dev` virtio commits and should review `finding-06/` alongside them.
- No maintainer reviews on our code in this area were found waiting in `GITHUB-SNAPSHOT/INDEX.json` (checked at lane start; `qubes-linux-kernel#1427` was already closed/addressed in `EXP-U60`).

## `style-check` Validation (`--kind issue`) and WARN Answers

Ran `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue` on all eight `finding-01..08/report.md` files: **0 FAIL across all 8 files**.

Remaining `WARN` answers:
- `finding-01/report.md` (0 FAIL, 4 WARN: all `W11 identifier_density` on lines 13, 17, 18): naming `backend_disconnect()`, `drivers/net/xen-netback/xenbus.c`, `CONFIG_PREEMPT_RCU=y`, `synchronize_net()`, and exact kernel version/commit SHAs is required so the verifier and patch writer can locate the exact functions and trees without ambiguity.
- `finding-02/report.md` (0 FAIL, 7 WARN: 6 `W11 identifier_density`, 1 `S11 parenthetical` on line 11): the two parentheticals on line 11 give exact `file:line` coordinates for the two distinct teardown paths (`xen_pcibk_remove_device()` and `pcistub_remove()`), and the `W11` lines name the exact racing pairs (`pci_enable_msix_exact()` vs `xen_pirq_from_irq()`, `pci_stub.c:325` vs `conf_space.c:341-353`) plus exact kernel SHAs.
- `finding-03/report.md` (0 FAIL, 4 WARN: all `W11 identifier_density` on lines 9, 11, 13, 17): required to identify `drivers/xen/xen-scsiback.c`, `scsiback_put()`, `b1af36cb2350`, and affected versions.
- `finding-04/report.md` (0 FAIL, 4 WARN: all `W11 identifier_density` on lines 10, 11, 12, 16): required to cite exact helper call chain, `skb->len - hdrlen`, `xenvif_skb_zerocopy_prepare()`, and affected versions.
- `finding-05/report.md` (0 FAIL, 1 WARN: `W11 identifier_density` on line 15): affected kernel version/SHA list.
- `finding-06/report.md` (0 FAIL, 4 WARN: all `W11 identifier_density` on lines 9, 10, 15): required to cite `privcmd_ioeventfd_assign()`, `alloc_ioreq()`, `ioeventfd_interrupt()`, `find_vma()`, and affected versions.
- `finding-07/report.md` (0 FAIL, 2 WARN: all `W11 identifier_density` on lines 10, 14): required to cite `overflow_max_grants`, `struct xen_vbd`, `blkback.c`, and affected versions.
- `finding-08/report.md` (0 FAIL, 8 WARN: all `W11 identifier_density` on lines 7–12, 16): each bullet cites the exact `file:line` and function name of one low-impact defect so a Claude patch writer can verify each site directly.

## Model Record and Independence

- **Every step performed in this lane** (setup, prior-coverage review, XSA-544..547 invariant extraction, line-by-line source audit of `6.18.68`, `7.3.9`, and `linux-next`, Qubes `.config` and read-only `objdump` verification, duplicate checks, internal `covered-clean.md`, `findings.json`, `finding-01..08/{report.md,PATCH-SPEC.md}`, `PROSE-SPEC.md`, and `SUMMARY.md`): **`ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)** — 100% of turns, **0 refusal fallbacks**.
- **Compliance with Gemini/Claude split:** 0 lines of fix code, 0 tests for a fix, 0 user-facing tracker documents/proof READMEs, and 0 `JUDGE-QUEUE` items were written. All fix designs are handed off as prose-only `PATCH-SPEC.md` files and public text guidance as `PROSE-SPEC.md` for Claude Fable 5.1 / Opus 5.5.
- **Verifier independence:** Because 100% of finder turns ran on Gemini 4 Neon with zero Claude fallback turns, the scheduled verifier lane `EXP-U69-ver` on Claude Opus 5.5 is completely independent of the finder model family.

## Cleanup

- Removed temporary kernel extraction/tarball scratch directory `/srv/qubes-lab/runs/completion-20261212/EXP-U69/work/` on `aws`.
- No VMs, qubes, dom0 swaps, or `/root/e2e/LOCK` locks were created.
