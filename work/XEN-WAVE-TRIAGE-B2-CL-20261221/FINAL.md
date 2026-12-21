# XEN-WAVE-TRIAGE-B2-CL-20261221: Claude judge of the B2 triage

The triage's code facts hold for all three leads. Its decisions hold for the merged X44-0020-01 + V-002-01, with `sec:mid`, a bug report to the Xen security team and a Qubes issue. They change for X44-0011-02, which becomes `bug:low` and a tracker note, because it is a non-security bug found by code analysis. Every correction the Gemini review listed checks out against the code and is applied in the final fact sheets, along with the further errors listed below.

This lane ran entirely on Claude Opus 5.5, so it is the second-family check the review asked for: the triage did its real work on Gemini 4 Neon, and the review ran on Gemini 4 Neon.

## How it was checked

- skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-21T10:04:19Z.
- Code: every cited function was read in `/srv/lanes/xenwave/trees/r44` and `r43` on aws2, and the r44 and r43 bodies were compared.
- Upstream: today's staging, master, stable-4.22 and stable-4.19 were fetched into a scratch repo that borrows objects from the local xen.git copy. The heads were staging = master 4d908c5ec815 (18 Dec), stable-4.22 59e7e3917930 and stable-4.19 f671f965a517 (both 15 Dec), the same heads the triage cited.
- That copy of xen.git (11 Dec) supplied stable-4.20, stable-4.21, the release tags and history (git blame).
- Also read: QubesOS/xen dev-qubes 119f9b8f47a2, the qubes-vmm-xen patch queues (main 9b0525df4bcc, release4.3 60777e871b5a), and qubes-core-admin `templates/libvirt/xen.xml`.
- Xen policy: upstream staging `AGENTS.md` section 5 and `SUPPORT.md`.
- Lab: `R/XL-003/LAB.md` verdict lines, versions, KSM state and the list of files in `logs/`. The raw logs and scripts were not read, as the brief says.
- Leads: `XF44-0011` and `XF44-0020` FINDINGS, `XV-002` VERIFY and VARIANTS, `XV-002B` VERIFY and VARIANTS, and the sibling verdict lines in XV-007, XV-011, XV-013 and XV-016.
- Duplicates, checked again: the tracker (HEAD 6395a7678), `docs/submissions.md` and `JUDGE-QUEUE/{items,claimed,done,held}` have no earlier item for these leads. The tracker's `work/XEN-QI-PLAN-20261221/FACTS-5-03.md` is a different `allocate_pirq()` bug (the multi-MSI count check).
- Models: the assistant-message mix of each upstream lane's transcript (`out.jsonl` on aws2), used for the model tables.

## X44-0011-02: changed to `bug:low`, tracker note

- Defect: confirmed in r44 and r43.
- `allocate_and_map_msi_pirq()` creates a host IRQ before it knows whether the mapping can happen (irq.c:3036 r44, 3014 r43). `map_domain_pirq()` returns 0 when the caller's pirq is already mapped to another IRQ (2215 r44, 2195 r43). The cleanup runs only on a non-zero result (3070-3080 r44, 3048-3058 r43), and nothing else frees an IRQ that no pirq points to.
- Reach: `physdev_map_pirq()` allows the call under `XSM_DM_PRIV` (physdev.c:112 r44, 108 r43). The dummy policy grants that to the target's device model (dummy.h:93-95).
- A guest calling for itself takes the `has_pirq` path or fails the check, so in practice only a stub domain or dom0 get there. In Qubes, the stub domains of sys-net and sys-usb qualify, because their targets have mapped passthrough pirqs.
- Effect: LAB X44-0011-02 reproduced it in 3 of 3 boots. All 1570 free MSI IRQs leaked, the leak survived the caller's destruction, and sys-net lost MSI-X after a restart.
- Kind `bug`: agree. The effect is denial of service only, which Qubes doesn't classify as a security issue.
- Priority, changed from mid to low:
  - The shown path needs a compromised stub domain, so an attacker must first break QEMU.
  - Only new MSI and MSI-X setups fail; running qubes keep their interrupts.
  - The fix exists upstream, and nobody has reported the problem.
  - D4.4 of the description skill lowers priority for code that isn't Qubes code, and the 18 Dec steer says most audit findings of this kind are minor for maintainers.
- Xen security policy `no`: agree for the shown path.
  - `AGENTS.md` 5.1 step 1 lists "the privileges of a device-model or stub domain over its target domain" as an ordinary public bug.
  - `SUPPORT.md` gives stub domains "Supported, with caveats".
  - The answer would change to yes only if an HVM qube with a passed-through MSI or MSI-X device could cause the leak through the unmodified device model. XV-002B read that possibility in QEMU's source and did not test it. Step 1 counts "a driver domain or a passed-through device", and step 3 lists "exhaustion of a shared resource".
  - Since 3b5ad9efd286 is public on staging, the only request to Xen would then be a stable backport.
- Route, changed from qubes-issue to tracker note:
  - The user stopped non-security submissions on 14 Dec.
  - The Xen wave plan (`XEN-WAVE-20261219.plan.md`, phase 6) says non-security findings become tracker notes.
  - marmarek asked on qubes-devel that non-security bugs found only by code analysis stay in our tracker.
  - The triage's Qubes issue would have broken all three.
- Lab: agree that no more lab work is needed for the note. The guest-only QEMU path is an optional check that would reopen the Xen-policy question.
- Upstream facts checked:
  - 3b5ad9efd286 is on staging and master, not on stable-4.19 through stable-4.22, and in no release tag.
  - Its message names the IRQ leak in `allocate_and_map_msi_pirq()`.
  - It has no `Fixes:` or `Backport:` tag.
  - The xen-devel statements the triage quoted were not re-read here, so the final sheet drops them.

## X44-0020-01 + V-002-01: agree, `sec:mid`, Xen security mail and Qubes issue

- Defect: confirmed in r44, r43 and every upstream head.
- For 3-level guests, `guest_l3_table_offset()` is the 9-bit `l3_table_offset()` (guest_pt.h:174 r44, 180 r43), while `GUEST_L3_PAGETABLE_ENTRIES` is 4. `guest_walk_tables_3_levels()` reads `top_map[index]` with no bound (guest_walk.c:225; 229 on staging). `hap_p2m_ga_to_gfn_3_levels()` took a reference only on the CR3 frame and added the PDPT offset of up to 0xfe0 (hap/guest_walk.c:48-78).
- Reach: any HVM or PVH guest kernel. 32-bit hypercall copies (`compat_poll()`, `compat_memory_op()` and others) widen 32-bit handles and add offsets in 64-bit arithmetic. The handle checks always pass for `paging_mode_external()` domains, so linear addresses at or above 4 GiB reach the walker.
- Effect: LAB X44-0020-01 and LAB V-002-01 reproduced both triggers in 3 of 3 boots on the shipped 4.22.0 release build, with KSM off. They showed the read 8 bytes past the PDPT page (offsets 0x00 and 0x78 of the next frame) and a result that depends on those bytes alone.
- Kind `sec`: agree. All four grounds come from evidence. The attacker is an unprivileged qube kernel, and it controls its paging mode, CR3 and hypercall arguments. The boundary is Xen reading a frame it never checked ownership of. The precondition is the default configuration. What was shown is a live read past the page on the shipped build.
- The claim stays within what was shown: the lab placed its own frame next to the PDPT page, so a foreign read and a host fault are written as not shown and not ruled out.
- Priority `mid`: agree.
  - It is not high, because no foreign read or crash was shown.
  - The tested triggers reach only offsets 0x00-0x78 of the next page, and a word there leaks only through narrow constraints: bit 0 set, 18 fixed reserved bits clear plus bits above maxphysaddr, and address bits that match a frame the guest has.
  - It is not low, because any default qube's kernel can make Xen read past its own page.
- Xen security policy `yes`: agree.
  - Step 1: the party is an unprivileged HVM or PVH guest.
  - Step 2: x86/HVM and x86/PVH domU are "Supported", and the code is in released 4.19.6, 4.22.0 and 4.22.1.
  - Step 3: disclosure of other-domain or hypervisor data, or a fatal fault, can't be ruled out, and section 5.1 says to treat that as a security issue.
- Route: agree with the bug report to security@xenproject.org (no patch, per Xen's 15 Dec answer) and the Qubes issue with the "Bug report (Markdown template)".
  - Added: send the mail first, and have the issue say the Xen security team has the report.
  - Xen's `AGENTS.md` section 5 asks reporters to keep issues private until the security team decides. Our standing rule is public research with no embargo, so the mail must say that plainly, as the triage planned.
- Merge: agree. Both triggers end in the same unbounded index, and one fix to the macro covers them and every other entry point named by the wave.

## The review's points

| # | Review point | Verdict | Code reason | Applied in |
|---|---|---|---|---|
| 1 | The triage and the review are both Gemini 4 Neon; a second-family check is needed | Accept | This lane's transcript is 100% Claude Opus 5.5; triage 22 Claude then 21 Gemini 4 Neon messages; review 29 of 29 Gemini 4 Neon | This file, SUMMARY.md |
| 2 | `(cr3 & 0xfe0) >= 0xf70` should be `>= 0xf80` (V-002-01) | Accept | The offset is a multiple of 0x20; slot 19 is at +0x98; 0xf60 + 0x98 = 0xff8 stays in the page, 0xf80 + 0x98 = 0x1018 crosses | FACTS-X44-0020-01.final.md (trigger B), FINAL.tsv |
| 3 | Highest `XENMEM_exchange` address 0x4fffffbff should be 0x4fffffff7 | Accept | Chunk = (8192 - 72) / 16 = 507; the 32-bit `end_extent` sum (memory.c:199) wraps above start 0xfffffe04; i <= 0xfffffffe; 0xffffffff + 4 * 0xfffffffe = 0x4fffffff7; XV-002's example start 0xffffff00 (with a chunk of 255) never enters the loop | FACTS-X44-0020-01.final.md, FINAL.tsv |
| 4 | r43 `PHYSDEVOP_map_pirq` is physdev.c 291-335, not 305-342 | Accept | Case at 291, call at 326, unlock at 328, `PHYSDEVOP_unmap_pirq` at 337. Also r44 is 317-361, not 317-354 | FACTS-X44-0011-02.final.md |
| 5 | Staging physdev.c is not "unchanged" | Accept | Staging line 112 calls `xsm_pirq_mapping(XSM_DM_PRIV, d, true)`, with the case at 321; same XSM_DM_PRIV meaning. Only TRIAGE.md's table said otherwise; the final sheets cite no staging physdev.c line | This file |
| 6 | QEMU citation: `xen_is_pirq_msi()` is in `hw/i386/xen/xen-hvm.c`, `msi_msix_setup()` in `hw/xen/xen_pt_msi.c` | Accept the file names | XV-002B (Claude) gives the same attribution. This lane did not re-read QEMU, so the final sheet names files and functions without line numbers | FACTS-X44-0011-02.final.md |
| 7 | r43 `l3_table_offset` is page.h 211-212 | Accept | `grep` in r43 and stable-4.19: lines 211-212; r44 and staging: 198-199 | FACTS-X44-0020-01.final.md |
| 8 | "19 reserved bits" should be 18 fixed plus bits 51 down to maxphysaddr | Accept | `GUEST_L3_PAGETABLE_RSVD` = 0xfff0000000000000 (12 bits) plus RW, USER, ACCESSED, DIRTY, PSE, GLOBAL (0x1e6, 6 bits), plus `guest_rsvd_bits()` | FACTS-X44-0020-01.final.md, priority reasoning here |
| 9 | Dedup lists miss X44-0116-08 and V-002B-01 | Accept | XV-013 line 9: "VERDICT X44-0116-08: duplicate XV-002 X44-0020-01". V-002B-01 is the GSI twin of X44-0011-02 (code-note, same fix) | Both final sheets |
| 10 | r44-only line numbers in FACTS-X44-0020-01 | Accept | r43 checked: hypercall.c 149 (r44 154), vmx.c 1620 and 4102-4104 (r44 1663 and 4204-4206), svm.c 2551 (r44 2521), setup.c direct-map loop from 1507 with the non-RAM skip at 1516 (r44 1677 and 1686-1687), page.h 211-212. The sheet now cites the loop and its RAM check instead of the map calls | FACTS-X44-0020-01.final.md |
| 11 | XSA-550 description | Accept | Commit 5bbc5247c3: "compat/memory: Skip copy-out for translated guests in XENMEM_increase_reservation" | FACTS-X44-0020-01.final.md |
| 12 | Add r43 `free_domain_pirqs()` 2496-2509 | Accept | Confirmed | FACTS-X44-0011-02.final.md |
| 13 | Disclosure table: XV-002's VERIFY.md was written on Gemini 4 Carbon | Accept, refined | XV-002's transcript: Claude Opus 5.5 x56 verified X44-0011-02 and the leads up to X44-0019-04; Gemini 4 Neon x57 saved the X44-0020-01 verdict and ran the variant search that found V-002-01; Gemini 4 Carbon x8 wrote VERIFY.md and VARIANTS.md | Both final sheets' model tables |
| 14 | Add step 3 counts | Accept | LAB.md table: run1 1 x 0 then 255 x -22; run2 and run3 256 x -22 | FACTS-X44-0011-02.final.md |
| 15 | Keep the optional follow-up internal; run1 xl-dmesg is empty; scrub names | Accept | Kept under "Internal notes" in both sheets | Both final sheets |

The review judged all core decisions sound. This lane disagrees on X44-0011-02's route and priority, for the reasons above. The review didn't weigh the standing stop on non-security submissions or the wave plan's tracker-note rule.

## Further corrections by this lane

1. X44-0011-02's route and priority: see above.
2. The xen-devel claims for 3b5ad9efd286 ("judged not 4.22 material" and the quoted reply) were not re-read, so they are dropped. The commit facts stay: no `Fixes:` or `Backport:` tag, and not on any stable branch or release tag.
3. "Other qubes and dom0 can no longer set up MSI" now marks dom0 as derived from the code, not shown.
4. The read target is "the next page in Xen's direct map, normally machine frame top_mfn + 1", because `maddr_to_virt()` accounts for pdx compression.
5. "Walk cache" is now "emulation read cache" (`hvmemul_cache_disable()`).
6. `do_poll()` and `compat_memory_op()` line citations separate function starts from copy lines.
7. The fix direction no longer asks to "also check" the L1 and L2 offsets. Those have 512 entries in PAE mode and are right, and `l3gpa` uses the same macro. It also adds that, with the index limited, the walk translates an address above 4 GiB as its low 32 bits.
8. The numbered reproduction lists are replaced by the test's design and its expected output, because the brief allows no exploit steps. The trigger conditions stay as code facts.
9. Added: stable-4.20 and stable-4.21 carry both defects (11 Dec copy), and the PAE macro alias has had its form since 2008 (c7b0916019).
10. Added for the backport of 3b5ad9efd286: on 4.19 and 4.22 the XSM call beside the changed `irq.c` line has its older name, so only the context differs.
11. Model tables are rebuilt from transcripts. XL-003's Gemini 4 Neon and Gemini 4 Carbon turns (messages 20-39) read inputs and planned the tests. Claude Opus 5.5 wrote the tests, ran the boots and wrote LAB.md.

## Notes for the orchestrator and writer lanes

- Mail and issue for X44-0020-01 + V-002-01: write them from `FACTS-X44-0020-01.final.md` only, in a Claude writer lane, with the submission council and `style-check`.
- The proof folder comes from `R/XL-003/`, scrubbed of lab, host, lane and VM names.
- The Qubes issue uses the "Bug report (Markdown template)" with `[sec:mid]`.
- X44-0011-02: a Claude writer lane writes the tracker note from `FACTS-X44-0011-02.final.md`.
- Optional lab work, not blocking:
  - For X44-0011-02, test the guest-only path through QEMU. If it is shown, triage the lead again for Xen security, as a stable backport of the public fix.
  - For X44-0020-01, a run with a frame that another domain or Xen owns after the PDPT page. It isn't needed for the report.
- This lane posted, mailed and queued nothing.
