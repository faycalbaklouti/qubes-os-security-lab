# Xen ordinary-bug patch series for xen-devel

Plan of 21 Dec 2026 against xen.git `staging` 28bd01fa26a3 (21 Dec 10:20 +0100). Every row of PLAN.tsv routed `xen-devel` belongs to exactly one series below. The `stubdom: pending user` series (S11 to S14) are planned the same way but wait for the user's decision on stub-domain findings. Nothing here is a security issue under Xen's AGENTS.md 5.1; the findings that are go to `security@xenproject.org` (list at the end) and must not be hinted at in any of these patches.

## Rules for the patch-writing lanes

These come from Xen's own `AGENTS.md` (read it in the tree first), `docs/process/sending-patches.pandoc` and our standing rules.

- Base: current `staging` of xen-project/xen. Re-check on the day of writing that the defect is still there; staging moves daily (two passthrough commits landed on 21 Dec).
- One logical change per patch. No style fixes, renames or moves in passing. Read the callers and the locks they hold before changing anything.
- Write fresh commits. The tracker patches (`p1-xen-419/`, `s1-xen-boot/`, the 11-13 Dec RFCs) are references only; they carry a tool co-author trailer and some target 4.19.
- Commit message as Xen wants it: `<prefix>: <what>` (prefixes in the tables, taken from `git log` of the files), body says why and how, wrapped at 75. `Fixes: <12 hex> ("<subject>")` from `git blame` or `git log -S`; the plan's candidate marked "confirm" must be checked, not copied. One sentence on why it isn't a security issue (Xen AGENTS.md 5.5), for example "Only the control domain can reach this".
- No `Signed-off-by:` from an agent, no `Assisted-by:` (dropped upstream on 9 Dec, 5a6de28c70), no co-author trailer. The human sender adds their own `Signed-off-by:` when they send; see the open decision in SUMMARY.md. Put the AI disclosure sentence below the `---` line of each patch and in the cover letter.
- Tests in their own commits after the fix they need (user rule of 15 Dec). Only S2 adds tests to xen.git; XTF tests used for proof stay in the proof folder.
- Builds: x86_64 debug and release for x86 code; add arm64 for common code (`xen/common/`), with `automation/scripts/containerize`. Say exactly what was built and run.
- Proof: before and after on the shared kit (`/srv/qubes-lab/xenlab` on aws, "Testing a patched hypervisor or toolstack": patch `/usr/src/xen-4.22.0`, rebuild, `xenlab reboot`). Name the lane in every kit VM name. Say "built on 4.22.0 with the Qubes patches, change also applies to staging" where that is what ran.
- A resend of one of our RFCs is `[PATCH v2]` with `Changes in v2:` below `---`, in a new thread, and the cover letter links the RFC.
- Recipients: To xen-devel, Cc the people listed (run `scripts/add_maintainers.pl --patchdir` on the final patches to be sure).
- Process: council (`qubes-submission-council`), shape review by another model family on the exact tree, `style-check` on every commit message, then a judge item. Code is written by Claude (Fable 5.1 or Opus 5.5 while Fable 5.2 is constrained).

## Send order

Security reports first (Xen AGENTS.md rule 1). Then send in small waves and wait for reactions after the first one, because Jan Beulich wrote on 14 Dec (2026-12/msg00976) that the project still has to work out how it takes such contributions.

1. S3 (continues the thread Jan Beulich and Stefano Stabellini answered; queue with `"priority": "maintainer"`)
2. S8 (4.22 regression that kills xenstored)
3. S1, S4
4. S2, S5, S9
5. S7, S10, S6 (S6 after a look at the unmerged urgent-count refactor)

## S1 x86/hvm: emulated platform fixes (3 patches)

Cc: Jan Beulich, Andrew Cooper, Roger Pau Monné, Teddy Astie. Independent patches; a cover letter says any can go in alone.

| # | Prefix | Purpose | Finding |
|---|---|---|---|
| 1/3 | `x86/HVM:` | Save each variable-range MTRR, not range 0 in every slot (`hvm_save_mtrr_msr()`) | p1-0016 |
| 2/3 | `x86/vpt:` | Use the PIC vector path in `pt_irq_vector()` only for ISA-sourced timers | p1-0004 |
| 3/3 | `x86/vhpet:` | Handle re-arming of a level-triggered timer while its callback runs (v2 of the 13 Dec RFC) | item 21 |

Test plan: kit xen44. 1/3: XTF hvm64 guest writes distinct variable MTRRs, `xen-hvmctx` and an `xl save`/`xl restore` read-back show slot 0 everywhere before and the written values after. 2/3: hypervisor rebuilt with `CONFIG_UBSAN=y`, an HPET timer routed to GSI 20 with the PIT running, UBSAN out-of-bounds report before, none after. 3/3: the proof folder's reproducer on the debug hypervisor, panic 3 of 3 before, none after; release build keeps the timer running. All: x86_64 debug and release builds.

## S2 x86emul: register-form and 32-bit-mode fixes (3 patches)

Cc: Jan Beulich, Andrew Cooper, Roger Pau Monné, Teddy Astie (Anthony PERARD for the test harness file).

| # | Prefix | Purpose | Finding |
|---|---|---|---|
| 1/3 | `x86emul:` | Zero-extend the register forms of PEXTRB and PEXTRW | X44-0078-03 |
| 2/3 | `x86emul:` | Ignore VEX.W outside 64-bit mode for VPCMPESTRI and VPCMPESTRM | s1-0007 |
| 3/3 | `x86emul:` | Harness cases for both (fail on the base, pass with 1/3 and 2/3) | tests |

Test plan: `make -C tools/tests/x86_emulator run` on an x86_64 host before and after each fix, with the 3/3 cases; x86_64 debug and release hypervisor builds.

## S3 VT-d: fault record and RMRR scope fixes (2 patches, v2 of the 12 Dec RFC)

Cc: Jan Beulich, Andrew Cooper, Roger Pau Monné, Teddy Astie. In-thread history: RFC 0/2 and 1/2 (2026-12/msg00926, msg00927), 2/2 never reached the list; replies msg00976 (Jan Beulich), msg01030, msg01088 (Stefano Stabellini), msg01164.

| # | Prefix | Purpose | Finding |
|---|---|---|---|
| 1/2 | `VT-d:` | Make `clear_fault_bits()` walk every fault recording register | item 22 part 1 |
| 2/2 | `VT-d:` | Check the device count before reading `scope.devices[]` in `for_each_rmrr_device()` | item 22 part 2, s1-0004 |

Test plan: build only (x86_64 debug and release), plus a read-only look at CAP.NFR on perf3bm's IOMMUs to show real hosts with several fault recording registers. Say plainly that no stale-record reproducer ran. Don't touch or mention `__do_iommu_page_fault()`: its wrap-around goes to security@.

## S4 x86 IOMMU: interrupt remapping and quarantine fixes (2 patches)

Cc: Jan Beulich, Andrew Cooper, Roger Pau Monné, Jason Andryuk, Teddy Astie.

| # | Prefix | Purpose | Finding |
|---|---|---|---|
| 1/2 | `AMD/IOMMU:` | Allocate MSI IRTEs under the requestor ID, as lookups and frees already do | s1-0001 |
| 2/2 | `IOMMU/x86:` | Don't clear MFN 0 when quarantine is set up again for an RMRR or IVMD device | item 5-06 |

Test plan: 1/2 nested Xen on aws under a custom QEMU line (`-device amd-iommu,intremap=on`, a conventional PCI NIC with MSI behind a `pcie-pci-bridge`): host crash when dom0 loads the driver before, MSI works after; fallback build only. 2/2 nested Xen with QEMU `intel-iommu` and an RMRR declared with `rmrr=` for a test device, de-assigned twice; a test-only debug print shows the MFN 0 clear before and none after. Check lab capacity first.

## S5 x86/AMD: legacy SSBD at CPU bring-up (1 patch)

Cc: Jan Beulich, Andrew Cooper, Roger Pau Monné, Teddy Astie. Prefix `x86/amd:`. Purpose: take the per-core `ssbd_ls_cfg` lock and respect the core count when a CPU comes online, so a sibling doesn't drop the SSBD its partner's guest asked for (X44-0322-01, V-009-02 through `hygon.c`).

Test plan: repeat the B3 emulated runs (EPYC and `Dhyana,vendor=HygonGenuine` CPU models, LS_CFG modelled in the VMM) on Xen built from staging, before and after; the text says "emulated CPU model, not real silicon".

## S6 xen/sched: urgent count of migrated vCPUs (1 patch)

Cc: George Dunlap, Dario Faggioli, Juergen Gross. Prefix `xen/sched:`. Purpose: move the urgent count whenever `sched_set_res()` moves a polling unit, so credit2's own placement and load balancing don't leave it on the old CPU (X44-0021-02, V-003-01).

First read the unmerged "xen/sched: refactor urgent count update" (2026-09/msg01570 and replies) and either build on it or say why not in the message. `Fixes:` still has to be found (candidates a76255b42665, 207589dbacd4).

Test plan: kit xen44 with `XEN_ARGS=credit2_runqueue=cpu`, a PV XTF guest that polls, and a test-only debug-key hunk that prints per-CPU `sched_urgent_count`: wrong CPU before, the vCPU's CPU after. Builds: x86_64 and arm64, debug and release.

## S7 hypfs: per-call path buffer (1 patch)

Cc: Juergen Gross, Daniel P. Smith. Prefix `xen/hypfs:`. Purpose: stop concurrent `XEN_HYPFS_OP_read` callers from sharing one static path buffer (p1-0015).

Test plan: kit xen44 with 4 dom0 vCPUs, two dom0 threads reading different hypfs paths in a loop: wrong answers before, none after. Builds: x86_64 and arm64.

## S8 tools/xenstored: DOMID_ANY over the socket (1 patch, v2 of the 11 Dec RFC)

Cc: Juergen Gross, Julien Grall, Anthony PERARD. Prefix `tools/xenstored:`. Purpose: don't read `conn->domain->features` for socket connections in `domain_alloc_permrefs()` (item 26). Add `Backport: 4.22`. RFC: 2026-12/msg00883.

Test plan: kit xen44, set the all-domains permission from dom0 over the socket: xenstored exits before, succeeds after.

## S9 tools/vchan: crash fixes (2 patches)

Cc: Anthony PERARD, Juergen Gross; Marek Marczykowski-Górecki as author of `vchan-socket-proxy`.

| # | Prefix | Purpose | Finding |
|---|---|---|---|
| 1/2 | `tools/libs/vchan:` | Zero the control structure before any error path can free it (v2 of the 11 Dec RFC, 2026-12/msg00784) | item 30 |
| 2/2 | `tools/vchan:` | Add only positive read results to the proxy's input size | advisory 31 bug 3 |

Test plan: 1/2 `vchan-node1` server with an LD_PRELOAD shim that fails `xengntshr_share_pages()`: SIGSEGV before, clean error after. 2/2 ASan build of the proxy with a `read()` shim that returns EAGAIN once: crash before, none after. Mention that the open QubesOS/qubes-vmm-xen#224 carries a Qubes copy of 1/2.

## S10 tools/xenconsoled: per-guest timestamp state (1 patch)

Cc: Anthony PERARD. Prefix `tools/xenconsoled:`. Purpose: keep the "next line needs a timestamp" state per domain instead of one static flag (X44-0212-05).

Test plan: kit xen44, `xenconsoled --timestamp=all`, two XTF PV guests printing partial lines: one log takes the other's state before, both independent after.

## Stub-domain series (route waits for the user)

Under Xen's rules these are ordinary bugs, because the attacker needs a device model's privileges over its target. Under the Qubes OS threat model a compromised stub domain is a real attacker. Plan them like S1 to S10; send nothing until the user decides. If the user routes them to xen-devel, the bind_pt_irq bounds fix (recheck item 4, RFC 2026-12/msg00879, Qubes grade sec:mid, outside this plan's filter) belongs at the head of S12.

### S11 x86/PoD (1 patch, v2 of the 13 Dec RFC)

Cc: Jan Beulich, Andrew Cooper, Roger Pau Monné, Teddy Astie, plus the common memory maintainers (Michal Orzel, Julien Grall, Stefano Stabellini, Anthony PERARD). Purpose: limit the MAX_ORDER exception for populate-on-demand to the control domain, or make the marking preemptible (item 7; RFC 2026-12/msg00937). Test: nested timing of one order-18 extent, 51-59 ms before, bounded after.

### S12 x86/passthrough and MSI (6 patches)

Cc: Jan Beulich, Andrew Cooper, Roger Pau Monné, Teddy Astie (Daniel P. Smith for `irq.c` and `msi.c`).

| # | Purpose | Finding |
|---|---|---|
| 1/6 | `alloc_remap_entry()` returns the start of the free block | 5-01 |
| 2/6 | `allocate_pirq()` checks the MULTI_MSI count for explicit pirqs too | 5-03 |
| 3/6 | bind and unbind refuse MSI handling for a GSI pirq | 5-04 |
| 4/6 | `msixtbl_pt_register()` copes with a device without MSI-X | 5-05 |
| 5/6 | `msix_capability_init()` clears `host_maskall` on its error paths | 5-07 |
| 6/6 | PBA end computed in bytes | 5-11 |

Test: the EXP-U39 nested VT-d harness on staging, stock against patched, debug and release; 6/6 build only.

### S13 x86/hvm device-model operations (2 patches)

Cc: Jan Beulich, Andrew Cooper, Roger Pau Monné, Teddy Astie, Daniel P. Smith.

| # | Purpose | Finding |
|---|---|---|
| 1/2 | No cache flush when a pinned cache-attribute request fails | p1-0014 residual |
| 2/2 | Validate type, vector and error code in `XEN_DMOP_inject_event` | review item 5, bug 3 |

Test: 1/2 a test-only counter of `memory_type_changed()` calls during failing pin requests on kit xen44; 2/2 the proof's unit test and kit debug and release runs.

### S14 tools/libxl QMP (1 patch)

Cc: Anthony PERARD, Juergen Gross. Purpose: don't assert when a device model answers before libxl has flushed its request (advisory 31 bug 7). Test: a fake QMP server that replies early, abort before, error after.

## Not in any series

Security reports to `security@xenproject.org`, not mailed yet (ACTIONS.md has no entry). The xen-devel patches above must not mention them:

1. X44-0020-01 with V-002-01 (3-level guest walk past the PDPT page)
2. X44-0075-01 (PV x87 store reaches the NULL `put_fpu` hook)
3. X44-0053-01 with X44-0130-02 (guest-triggered console output without rate limit)
4. s1-0002 (INVEPT skipped without VPID)
5. s1-0003 part 2 (`__do_iommu_page_fault()` reads past the fault record array)
6. item 25 (xenstored stale permissions on domain ID reuse)
7. item 24 (xenstored transaction records not charged), with the item 23 follow-up
8. item 35 (M2P write for a freed page)
9. s1-0009, s1-0010 (libxenguest part), s1-0011 (inflate part), s1-0014 (guest kernel images in the domain builder)

Items 3, 8, 9, 11, 12, 23, 27 and 29 are already with the security team. Tracker-only and already-fixed findings are in PLAN.tsv with their reasons.
