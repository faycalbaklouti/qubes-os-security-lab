# Xen: a 32-bit PAE guest can make Xen read past its PDPT page

A guest kernel in 32-bit PAE mode can make Xen read past its top-level page table, the 4-entry PDPT. If the PDPT sits at the end of its page, Xen reads 8 bytes from the next page of host memory. Xen never checks who owns that page, and if the value looks like a valid entry, the page walk goes on with it. The lab reproduced the read on all three boots of the Qubes OS R4.4 hypervisor.

On Qubes OS R4.3 and R4.4, every qube is an HVM or PVH guest by default, so the kernel of any qube can do this with no other privilege. Qubes normally run 64-bit kernels, but a kernel can switch to 32-bit PAE paging at will. The trigger is a 32-bit hypercall with a buffer that reaches past 4 GiB. The test put one of its own pages after the PDPT page, so it showed neither a read of memory that another qube or Xen owns nor a host crash. Neither can be ruled out.

Upstream Xen and Qubes OS R4.3 and R4.4 have no fix yet.

## Results

Each of five test arms makes the same 32-bit hypercall twice, changing only one PDPT slot past the fourth. The slot starts empty, then points through the test's own page tables to a value Xen rejects. A correct walk never reads that slot, so the result shouldn't change. The A arms call `SCHEDOP_poll` and the B arms call `XENMEM_exchange`.

| Arm | Slot read | Empty | Set |
|---|---|---|---|
| A1, poll | 4, PDPT page | -14 | -22 |
| A2, poll | 4, next page at 0x00 | -14 | -22 |
| B1, exchange | 4, PDPT page | -14 | -22 |
| B2, exchange | 19, PDPT page | -14 | -22 |
| B3, exchange | 19, next page at 0x78 | -14 | -22 |

In A2 and B3, the PDPT sits in the last 32 bytes of its page, so the slot is in the next page. With the slot empty, the walk stops and the call fails with EFAULT (-14). With the slot set, Xen follows it and rejects the value it finds with EINVAL (-22). The same value in a buffer below 4 GiB also gets -22, so -22 shows that Xen read the value through the slot.

<details>
<summary>Boot 1 log, lines 1-2 and 22-34: versions, KSM state and the test console</summary>

From [`logs/run1/pae-l3-run1.log`](logs/run1/pae-l3-run1.log). All four runs printed identical console lines. `Test result: FAILURE` means the defect showed. `HVM 32bit` names the test environment. The domain ran as PVH.

```text
== 2026-12-21T08:25:48Z host=dom0 boot_id=722eb38e-1788-4e6c-bfc3-056affd81eb0
== xen-hypervisor-4.22.0-1.18.fc41.x86_64 dom0_ksm_run=0
```

```text
--- Xen Test Framework ---
Environment: HVM 32bit (PAE 3 levels)
PAE PDPT slots beyond 3
port 3, pdpt gfn 0x124, pair gfns 0x122-0x123 (one order-1 allocation), marker 0x120001
normal path below 4 GiB: poll -> -22, exchange -> -22
A1 poll, slot 4, same page: cr3 0x124000, slot at 00124020: empty -> -14, set -> -22: Xen used the slot
A2 poll, slot 4, next page: cr3 0x122fe0, slot at 00123000: empty -> -14, set -> -22: Xen used the slot
B1 exchange, slot 4, same page: cr3 0x124000, slot at 00124020: empty -> -14, set -> -22: Xen used the slot
B2 exchange, slot 19, same page: cr3 0x124000, slot at 00124098: empty -> -14, set -> -22: Xen used the slot
B3 exchange, slot 19, next page: cr3 0x122fe0, slot at 00123078: empty -> -14, set -> -22: Xen used the slot
5 arms changed with the slot, 0 didn't
Fail: Xen used 5 PDPT slots beyond the 4 PAE entries
Test result: FAILURE
```

</details>

[`logs/`](logs/) contains all four runs: one per boot and a trial on the first. In these copies, the internal run name and finding numbers were removed from the domain name and the test title, and replaced in the file paths. Nothing else changed.

## Test setup

The test ran on 21 December 2026, in a Qubes OS R4.4 development install nested in KVM.

| Part | Version or setting |
|---|---|
| Xen | `xen-hypervisor-4.22.0-1.18.fc41.x86_64`, the R4.4 package as shipped, release build (`debug=n`) |
| dom0 | Linux `6.18.68-1.qubes.34.fc41` |
| CPU | Intel family 6 model 173 with VMX and hardware-assisted paging |
| KSM | Off on the KVM host and in dom0 (`dom0_ksm_run=0` in each log) |
| Test domain | A 32-bit PAE guest from the Xen Test Framework, run as an unprivileged PVH domain with 32 MiB and 1 vCPU |
| Boots | Three, with dom0 boot IDs `722eb38e`, `4b2211e3` and `0acc5d7b` |

The test observed hypercall results without instrumenting Xen. For the next-page arms, the test allocated its PDPT page and the page after it as one 2-page block, so they sit next to each other in host memory.

See the [lab notes](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5b54687a32004d601eb13208aa6fb8cfdfdca12f/work/XL-003/LAB.md) at commit `5b54687a32` for the remaining setup.

## Why it happens

For 3-level guests, `GUEST_L3_PAGETABLE_ENTRIES` is 4, but `guest_l3_table_offset()` is the 4-level index, which runs from 0 to 511. The 3-level walk in `xen/arch/x86/mm/guest_walk.c` reads the entry at that index from the mapped PDPT page with no bound.

`hap_p2m_ga_to_gfn_3_levels()` takes a reference only on the guest's CR3 page, and the PDPT can start anywhere in it up to offset 0xfe0. So an index of 4 or more can step past that page. In the Xen direct map, the next page is normally machine frame `top_mfn + 1`.

For a 32-bit vCPU, the hypercall copy helpers add offsets to a 32-bit buffer address in 64-bit arithmetic. Their handle checks always pass for HVM and PVH guests. So a buffer that reaches past 4 GiB sends an address of 4 GiB or more into the walk, which gives an index of 4 or more.

The walk goes on only if the value read has its present bit set and no reserved bit set. It then looks the value up as a frame number in the P2M of the guest. So the hypercall result depends on whether that frame exists in the guest and on what the guest's page tables there hold.

The test used two ways into the walk: the port list of `SCHEDOP_poll` and the extent list of `XENMEM_exchange`. In the source, other 32-bit hypercalls and instruction emulation reach the same walk. Emulation can produce index 511, which reaches almost the whole next page. One change to the index macro covers all of them.

Qubes OS gives every HVM and PVH qube the PAE CPU flag, and its Xen is built with the 32-bit hypercall layer and uses hardware-assisted paging.

## Affected versions

Checked on 21 December 2026.

| Where | State |
|---|---|
| Xen staging, `28bd01fa26` | Not fixed |
| Xen master, `4d908c5ec8` | Not fixed |
| Xen stable-4.22, `59e7e39179` | Not fixed |
| Xen stable-4.21, `5304bfb157` | Not fixed |
| Xen stable-4.20, `fd2ecf4e2b` | Not fixed |
| Xen stable-4.19, `f671f965a5` | Not fixed |
| Qubes OS R4.4 in development, Xen 4.22.0 | Not fixed, and reproduced above |
| Qubes OS R4.3, Xen 4.19.6-9 | Not fixed. Same code, not booted |

No XSA covers it, and the released Xen 4.19.6, 4.22.0 and 4.22.1 have the code. The index macro has had this form since 2008, when commit `c7b0916019` moved it into `guest_pt.h`.

A fix would define the index for 3-level guests from the 3-level shift and entry count, so every read stays inside the 32-byte PDPT. The walk would then translate an address above 4 GiB as its low 32 bits, as a 32-bit CPU does. The Xen maintainers can decide whether 32-bit hypercall buffers should also wrap or be refused at 4 GiB.

## Not tested

The test didn't put a page that another domain or Xen owns after the PDPT page, and it didn't leave a hole in the Xen direct map there. So it showed neither a read of foreign memory nor a Xen fault, and neither can be ruled out. The test didn't run on AMD, bare metal or Qubes OS R4.3. On AMD, the source shows the CR3 value reaching the same walk. The other ways into the walk are known from the source only. No fixed build exists to test.

## Steps and models

Fallback models took over after refusals or errors.

<details>
<summary>Models by step</summary>

| Step | What was done | Model |
|---|---|---|
| Finding | A review of `compat_poll()` in the Xen 4.22.0 source of Qubes OS R4.4 found the unbounded read | Gemini 4 Neon |
| Verification | Checked the finding in the source and asked for a lab test. A search for variants found the `XENMEM_exchange` path | Claude Opus 5.5 began it. Gemini 4 Neon, a fallback, finished it and ran the search. Gemini 4 Carbon, a second fallback, wrote the report |
| Second verification | Rechecked the finding and its variants in the R4.4 and R4.3 sources | Claude Opus 5.5 |
| Lab test | Wrote the test, ran it in three boots and wrote the lab notes | Claude Opus 5.5. Before that, Gemini 4 Neon and Gemini 4 Carbon, as fallbacks, read the inputs and the source and planned the test |
| Triage | Checked the code again and judged the security grounds and the priority. A separate review checked the triage | Claude Opus 5.5 set it up, and Gemini 4 Neon, a fallback, did the checks. The review: Gemini 4 Neon |
| Judge | Rechecked the R4.4, R4.3 and upstream code, corrected the triage and wrote the final fact sheet | Claude Opus 5.5 |
| This page | Written from the fact sheet, the lab notes and the logs, with the upstream state checked again | Claude Opus 5.5, reviewed by GPT 6.3 Astra |

</details>

Written with AI assistance: AI models did every step in the table above, Claude Opus 5.5 wrote this page and GPT 6.3 Astra reviewed it, and no person checked it by hand.
