# PROSE-SPEC for Claude Fable/Opus Writer (EXP-U60)

This lane completed its final turn on `ai-gateway/gemini/gemini-4-neon` (refusal fallback from `openai/gpt-6.3-astra`). Per standing rules, Gemini writes internal lane notes and raw evidence only — never user-facing tracker docs, proof READMEs, or public posts. If the orchestrator wants a public tracker note or `proof-for-publish/` README covering the 15 December 2026 Xen advisories, hand this spec and `evidence/` to a Claude Fable 5.1 / Opus 5.5 writer.

## Scope and handling
- Target: tracker-only note in `faycalbaklouti/qubes-os-security-lab` (no GitHub issue, no PR on `QubesOS/qubes-vmm-xen` per `#229`/`#230`, no mail).
- Evidence tier to state plainly: source/patch-apply verification against Qubes R4.3 and R4.4 build trees, yum repository metadata, Qubes security pages, and read-only bare-metal R4.3.2 inspection (`KSM off`). No exploit run.

## Verified facts to include
1. **Default-configuration gaps (no QSB and no fixed R4.3 or R4.4 package as of 2026-12-15 12:45 UTC):**
   - **XSA-537 (`CVE-2026-119786`)**: x86 IOMMU TLB flush bug in `xenmem_add_to_physmap()`. Affects default Qubes OS R4.3 and R4.4 on both Intel VT-d (including Shared EPT) and AMD-Vi for HVM/PVH qubes with PCI passthrough (`sys-net`, `sys-usb`). No mitigation. Unpatched in `release4.3` (`9a0e6ec386ae`, `xen-hypervisor-4.19.6-7` in `security-testing` / `4.19.6-5` in `current`) and `main` (`9b0525df4bcc`, `xen-hypervisor-4.22.0-1.18` in `rdevel/current-testing`).
   - **XSA-538 (`CVE-2026-119787`)**: AMD/Hygon NPT GFN truncation in `p2m_pt_set_entry()`. Affects default Qubes OS R4.3 and R4.4 on AMD and Hygon hosts for HVM/PVH qubes (Intel hosts use EPT and are unaffected). No mitigation. Unpatched in the same R4.3 and R4.4 packages.
2. **Non-default / rare configurations:**
   - **XSA-534 (`CVE-2026-142561`)**: Intel XPTI mapcache leak; unpatched, but only affects Meltdown-vulnerable Intel hosts with > 5 TiB RAM (`CONFIG_BIGMEM` and `CONFIG_DEBUG` are off in Qubes Xen) running 64-bit PV domains (HVM Linux stubdoms `<qube>-dm` or `virt_mode=pv` qubes).
   - **XSA-540 (`CVE-2026-142560`)**: grant table v2 status frame UAF; unpatched in source, mitigated by default in Qubes via patch `1015` (`GNTTAB_MAX_VERSION=1`), exposed only if an admin sets `gnttab=max-ver:2` on the Xen command line.
3. **Not affecting Qubes OS:** XSA-533 (requires C xenstore-stubdom live update via `xen-9pfsd`; Qubes runs `xenstored` daemon in dom0), XSA-536 (Arm `dom0less` only), XSA-539 (`ms_vm_genid` disabled in libvirt `libxl` 10.5.0/12.8.0 and unused by Qubes), XSA-541 (Arm only).
4. **Related verified checks:**
   - None of XSA-533, 534, 536-541 covers `QubesOS/qubes-issues#11325` (still unfixed on `xen.git` `staging` `217b999d4264`).
   - `qubes-linux-kernel` `main` (`7.3.9`, `869282a`), `stable-6.18` (`6.18.68`), and `stable-6.12` (`6.12.122`) all include XSA-544, 545, 546, and 547 upstream, so reverting the downstream XSA-544 and XSA-546 patches left no regression.
   - R4.4 `rdevel` (`xen-hypervisor-4.22.0-1.18.fc41`) still lacks XSA-524, 525, 535, and 543 (recheck of `EXP-U16-01`).
5. **Models used line (for any resulting public note):** finding/initial checks by Claude Opus 5.5, continuation/Linux verification by GPT 6.3 Astra, final verification and internal reports by Gemini 4 Neon, public prose by <Claude writer model>.
