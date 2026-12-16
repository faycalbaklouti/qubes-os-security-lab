# <a name="xen-4196-guest_physmap_add_page-missing-page-reference-race-can-corrupt-global-m2p-entries"></a>Xen 4.19.6: a race can leave a stale machine-to-physical entry for a freed page (no security impact shown)

Xen can write a bookkeeping entry for a memory page that a PV guest has just freed. You don't need to do anything: no app qube of a default Qubes OS installation can trigger it.

This bug is not shown to be a security vulnerability under the Qubes threat model. The source permits this sequence, but it was reproduced only in a model. The review found no way for the stale value to harm Xen or another domain. It needs a PV guest with two or more vCPUs, which Qubes OS does not run by default, or two compromised helper domains working together. The bug is still worth fixing in upstream Xen as a robustness issue, because the hypervisor writes a table entry for a page it holds no reference on.

| Status | 15 December 2026 |
|---|---|
| Severity | No security impact demonstrated. It was MEDIUM until 12 December 2026. |
| Threat model | Outside as shown. No default app qube can issue the call. Two compromised helper domains could. |
| Shown by | Source reading, a `pthreads` model and a sanitizer harness built from the real Xen source. Not shown on a running Xen. |
| Upstream | Not sent, because no impact was demonstrated |
| Fix | One patch in this repository, built into Xen and booted |
| Workaround | Avoid untrusted PV qubes with more than one vCPU. That does not cover the two-helper case, for which only the patch helps. |

## Plain-English summary

Xen keeps a global table that maps each machine page to a guest page number, the machine-to-physical (`M2P`) table.

In Xen 4.19.6, a PV domain can receive a page from another domain or from Xen itself. Xen makes the domain the owner of the page and then adds the page to its physical map. Between the two steps it holds no reference on the page.

For PV domains that don't sync IOMMU page tables, the second step writes the global table without taking a reference or checking the owner. The PV QEMU stubdomains of Qubes OS, `sys-net-dm` and `sys-usb-dm`, are such domains. [Technical details](#technical-details) names the functions.

Another vCPU can free that page with `XENMEM_decrease_reservation` during the narrow window between the assignment and `guest_physmap_add_page()`. It can be a second vCPU of the same PV guest, or the vCPU of the receiving helper domain while the other helper domain runs the transfer. If PV `dom0` reallocates that exact machine frame in time, the stale hypercall overwrites the M2P entry of `dom0`.

The re-check of 12 December 2026 found no path from that stale value to memory corruption or an information leak ([note][recheck]).

## <a name="am-i-affected-safe-dom0-self-check"></a>Am I affected?

This check is safe to run in dom0:

```bash
# Check Xen version, grant-table capabilities, and active PV domains/stubdomains:
xl info | grep -E 'xen_version|virt_caps'
xl list -l | grep -E '"name"|"type":'
```

Default Qubes OS 4.3.2 runs `xen-hypervisor-4.19.6` with a PV dom0. Its 1-vCPU PV stubdomains are `sys-net-dm` and `sys-usb-dm`. Standard app qubes run as `PVH` and cannot issue `GNTTABOP_transfer`.

## Who is affected

The affected package is the Xen hypervisor `4.19.6`, installed as `xen-hypervisor-4.19.6-6.fc41.x86_64`. It is built from `qubes-vmm-xen-r4.3`. XSA-535 does not fix it. XSA-543 / QSB-126 does not cover it either: the patch of this audit still applies on `4.19.6-7`.

## Why the review placed it outside

The third-pass verifier checked the code line by line against Xen 4.19.6 (`xen-hypervisor-4.19.6-6.fc41.x86_64`). It rated the finding below the bar for a bulletin for four reasons.

First, in a default Qubes OS install the app qubes run as `PVH`. So do the service qubes `sys-firewall` and `sys-whonix`. For all of them, `hvm_grant_table_op()` rejects `GNTTABOP_transfer`. The call returns `-ENOSYS`. So triggering this in a default Qubes OS install requires **two cooperating compromised 1-vCPU PV stubdomains** (`sys-net-dm` and `sys-usb-dm`). The other way is a non-default multi-vCPU qube with `virt_mode=pv`.

Second, lasting PV `dom0` corruption requires winning a **nested second-order race**. The freed page must be reallocated by `dom0` and have its M2P set *before* the stale `set_gpfn_from_mfn()` executes.

Third, Qubes Patch 1015 caps grant tables to v1 (`virt_caps: gnttab-v1`). That caps the attacker value of `gnttab_transfer` to 32-bit GFNs. The 64-bit `SHARED_M2P_ENTRY` and `INVALID_M2P_ENTRY` values exist only on one path. On that path, `memory_exchange`, Xen allocates a fresh frame whose number the guest doesn't know yet, so the verifier judged a race on that frame impractical.

Fourth, it was **not demonstrated live** on the test system, a Qubes OS 4.3.2 install in a virtual machine. There is a model and source verification only.

## How it was shown

Three things back the finding.

The first is a line-by-line source audit of Xen 4.19.6 and Linux 6.18.63.

The second is a configuration check of the hypervisor and the stubdomains on a live `dom0`. It found `xen-hypervisor-4.19.6-6.fc41`, `CONFIG_XEN_PV_DOM0=y`, `CONFIG_XSM` unset, `gnttab-v1`, and the active 1-vCPU PV stubdomains `sys-usb-dm` and `sys-net-dm`.

The third is a deterministic `pthreads` + ASan/UBSan state-machine harness: [`reproducers/H10-01-H10-02-xen-blkback-uaf-and-physmap/test_h10_02_xen_physmap_m2p_race.c`][repro] ([Trace 17][t17]). That program is a model of the race, not a test of Xen.

### Harness verification ([Trace 17](../../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt))

Compiled with `clang -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -pthread`:

```text
=== 3. H10-02: Xen 4.19.6 guest_physmap_add_page M2P race (PRE-FIX, ASan/UBSan) ===
UNPATCHED: guest_physmap_add_page rc=0, dom0 page owner=0, corrupted M2P[17]=0xfffffffffffffffe (expected 5), dom0 linux_pte=0x62 (PRESENT=0, non-zero swap-like flags=0x62)

=== 4. H10-02: POST-FIX (-DFIX_APPLIED, ASan/UBSan) ===
PASS: FIX_APPLIED rejected freed/reallocated page (rc=-22), preserved dom0 M2P=5 and PTE=0x5063.
```

## Workaround, fix, and verification

As mitigation, avoid creating untrusted multi-vCPU `virt_mode=pv` qubes. Use the default `PVH` or `HVM`. Full remediation requires patching Xen.

The permanent fix is [`h10-02-xen-419-physmap-m2p-race.patch`][patch]. It supersedes the original [`09-xen-4.19`](../../patches/third-pass/09-xen-4.19-physmap-add-page-m2p-race.patch).

The patch acquires `get_page(page, d)` before `set_gpfn_from_mfn()` inside `guest_physmap_add_page()` and releases it only afterward. When `need_iommu_pt_sync(d)` holds, it acquires `get_page_and_type()` instead. It also holds an explicit `get_page()` reference from `assign_pages()` to `guest_physmap_add_page()` in `gnttab_transfer()`, `memory_exchange()`, and `populate_physmap()`.

The patch was compiled into the Qubes OS R4.3 `xen.gz` with `-Werror` ([build](../../verification/verified-patches/xen-qemu/build-xen-hypervisor.log)) and booted in [Trace 32](../../traces/32-live-patched-xen-4196-and-kernel-61865-boot.txt). In a userspace harness built from the real Xen source, ASan went from `exit=1 -> 0`, and the harness checked the reference balance for multiple pages ([ASan](../../verification/verified-patches/xen-qemu/asan-h10-02-physmap-m2p-race.log)).

To verify, build and run `reproducers/H10-01-H10-02-xen-blkback-uaf-and-physmap/test_h10_02_xen_physmap_m2p_race.c` with and without `-DFIX_APPLIED` under `-Wall -Wextra -Werror -fsanitize=address,undefined -pthread`.

### Upstream

The patch was not sent, because no impact was demonstrated. Two things are missing before anything is sent: a user of the wrong M2P value that harms Xen or another domain, and a run on a booted Xen that hits the window ([note][recheck]).

The reasons for every unsent patch are in [unsent patches, 12 Dec](../../docs/not-sent-accounting-2026-12-12.md#3-d-xen).

## Technical details

### Root cause

Four parts combine. Xen holds no caller reference between assigning the page and adding it to the physmap. Another vCPU can free the page in between with a call the ABI allows. `guest_physmap_add_page()` then writes the M2P entry without checking the owner. The fourth part is what PV `dom0` would read from an overwritten entry.

<details>
<summary>Functions and line numbers of the four parts</summary>

The first part is the missing caller reference from `assign_pages()` to `guest_physmap_add_page()`. Three callers assign the page via `assign_pages(..., MEMF_no_refcount)` (`xen/common/page_alloc.c:2362-2440`): `xen/common/grant_table.c:2458-2516` (`gnttab_transfer`), `xen/common/memory.c:263-278` (`populate_physmap`), and `xen/common/memory.c:739-786` (`memory_exchange`). That call sets `page->count_info = PGC_allocated | 1` and `page->owner = e` without taking an extra caller reference.

For PV domains (`!paging_mode_translate(e)`), `_get_gfn_type_access` returns `_mfn(gfn)` with no `get_page()` and no `p2m` lock, and `put_gfn()` is a no-op. `grant_read_lock(e->grant_table)` serializes only the grant table, not page allocation/freeing.

The second part is the concurrent ABI-legal free via `XENMEM_decrease_reservation`. Between `assign_pages()` and `guest_physmap_add_page()`, a concurrent vCPU can execute `guest_remove_page()` (`xen/common/memory.c:294-435`) on PV transferee `e`. It looks up `mfn = _mfn(gmfn)` and acquires `get_page(owner == e)` (`1 -> 2`). It runs `put_page_alloc_ref()`, which clears `PGC_allocated` (`2 -> 1`) and passes `BUG_ON` cleanly. Then it drops the final reference (`1 -> 0`). That returns `mfn` to the Xen domheap, so PV `dom0` (`CONFIG_XEN_PV_DOM0=y`) or another domain can reallocate it.

In `gnttab_transfer`, cooperating PV sender `d` already knows the real MFN before issuing the transfer and can share it with cooperating PV transferee `e`. By contrast, `memory_exchange` allocates a fresh unknown MFN from domheap, making a blind self-race impractical.

The third part is the unchecked M2P write in `guest_physmap_add_page()` (`xen/arch/x86/mm/physmap.c:18-54`). Take `!paging_mode_translate(d)` with `!need_iommu_pt_sync(d)`. That is true for PV stubdomains `sys-net-dm` / `sys-usb-dm`, which hold no PCI devices directly. Lines `40-41` then execute `/* nothing */`, performing **no** `get_page()` or ownership check, and line `47` unconditionally writes `set_gpfn_from_mfn(mfn, gfn)`.

Even when `need_iommu_pt_sync(d)` is true, `put_page_and_type(page)` at line `43` releases the reference before line `47` writes M2P.

The fourth part is the effect on PV `dom0` that the third-pass analysis described (`linux-6.18.63/arch/x86/xen/mmu_pv.c:376-390`). When PV `dom0` maps a reallocated MFN whose M2P entry has been overwritten, `mfn_to_pfn(mfn)` reads the corrupted entry. By that analysis, in a default Qubes OS install (v1 grant tables), 32-bit GFN values corrupt the PFN bookkeeping of `dom0` (instability/crash). That effect was not shown.

With 64-bit `SHARED_M2P_ENTRY` (`0xfffffffffffffffe`) in the `memory_exchange` path, `pte_mfn_to_pfn()` clears `_PAGE_PRESENT` while keeping non-zero flag bits. That turns a live present PTE into a bogus swap-like PTE.

The re-check of 12 December 2026 notes that the next owner of the page overwrites the entry when the page is mapped. For the stale value to survive, free, reallocation and mapping by another domain all have to fit into a window of a few instructions.

</details>

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether a guest could take over the Ring -1 instruction pointer (`RIP`) of Xen through the Xen 4.19.6 hypervisor bugs checked with this page. No tested case did, before or after the fix (`PC_CONTROLLED = 0`). In the same check, Qubes OS 4.3.2 kept guests from reaching the soft-reset bug in the C `xenstored`. The check consists of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for it.

<details>
<summary>What the check covered, the proof files and the command to re-run it</summary>

`elf_cfg_check.py` on `xen-syms` (`18` core functions / `22` symbols) and `pahole -E` found `0` dynamic indirect calls or jumps. The mechanism proofs are [Proof 17b](../../verification/pc-control-proofs/proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.md) and [Proof 17e](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md).

`11327-06/07/08` are deterministic `#NM`, `NULL+0x1e` data-read, and `ud2` `BUG_ON` traps. In `11327-02`, `vcpu_time_info` is a 32-byte numeric timestamp struct with `0` function pointers. `11327-05` updates the shadow guest `regs->rip` only.

In the standalone upstream C `xenstored`, `talloc_chunk::destructor` at `-0x20` can be reached via the soft-reset use-after-free (`canary_hits = 1`). On Qubes OS 4.3.2, `XS_INTRODUCE` requires `XS_FLAG_PRIV` (`EACCES`). The Qubes `libxl` patches `0612`/`1003`/`0618` also abort `domain_soft_reset_cb()` before `xs_introduce_domain()` (`qubes_r43_cross_boundary_PC_CONTROLLED = 0`).

After the fixes (`11327-01..09`, `h10-02`, `11327-xenstored` + `p1/0010,0017,0018`), all `11/11` subtests pass with `exit = 0, canary_hits = 0, PC_CONTROLLED = 0`.

The proof index files this result as Class A1 / Class C for Ring -1 Xen: `0` indirect calls across 18 functions, and `PC_CONTROLLED = 0` before and after the fix. For the C `xenstored` it is Class B on Qubes R4.3. Soft reset is blocked across the guest to `dom0` boundary by `XS_FLAG_PRIV` + `libxl` `0612`/`1003`/`0618`, and the result is `0` after the fix even standalone.

The proof is [`lane-04-11327-xen-ring-minus1.md`](../../verification/pc-control-proofs/proofs/lane-04-11327-xen-ring-minus1.md), with its [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-04-11327-xen-ring-minus1.json). The classes and the mechanism matrix `M1` to `M12` are explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-04-11327-xen-ring-minus1/tests/run_test.py
```

</details>

## Corrections to this page

| Date | Correction |
|---|---|
| 12 December 2026 | Relabeled as a robustness issue with no security impact demonstrated. It was MEDIUM. |
| 12 December 2026 | The upstream status of the patch was added. |
| 15 December 2026 | The lead and the table said that no qube of a default installation can trigger it. Two compromised helper domains of a default installation could, as the review notes below say. |

The file name keeps its old MEDIUM label so links do not break.

## Review records

<details>
<summary>The third-pass finding, its verifier verdict and the re-check (links)</summary>

The finding ID in the third-pass ledger is `H10-02`, and the patch file is named after it. The other finding named in the reproducer folder, `H10-01`, is a dom0 kernel use-after-free.

The hunter report is [`h10-xen-kernel-tcb`](../../verification/adversarial-review/third-pass/h10-xen-kernel-tcb-result.json). The verifier from the opposite model family is [`v10-xen-kernel-tcb`](../../verification/adversarial-review/third-pass/v10-xen-kernel-tcb-verdict.json): `CONFIRMED_NON_QSB`, `MEDIUM`.

The re-check of 12 December 2026 is in this [note][recheck]. The records name the pairing of model families for the third pass, not the model of each step.

</details>

[recheck]: ../../verification/xen-recheck-2026-12-12/h10-02-physmap-m2p-race.md
[repro]: ../../reproducers/H10-01-H10-02-xen-blkback-uaf-and-physmap/test_h10_02_xen_physmap_m2p_race.c
[t17]: ../../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt
[patch]: ../../patches/verified/xen-qemu/h10-02-xen-419-physmap-m2p-race.patch

Models used: finding and verification by Claude Fable 5.2 or Claude Opus 5.5 paired with Gemini 4 Carbon or Gemini 4 Neon, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
