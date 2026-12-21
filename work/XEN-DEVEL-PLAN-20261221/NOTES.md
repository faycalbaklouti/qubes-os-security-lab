# XEN-DEVEL-PLAN-20261221 lane notes (aws2 scratch)

skills loaded: qubes-code-quality (with references/repos/xen.md), qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-21T11:24Z
guide read: xen 2026-12-21T11:24Z (planning only, no code edits)
model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5, reasoning max), host aws2 (qubes-lab-aws2) boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636; lab host aws boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88

## Upstream clone
- /srv/lanes/XEN-DEVEL-PLAN-20261221/src/xen, GitHub mirror xen-project/xen, full history, fetched 2026-12-21 ~11:25Z
- staging 28bd01fa26a3 (2026-12-21 10:20 +0100), master 4d908c5ec815, stable-4.19 f671f965a517, stable-4.21 5304bfb1577b, stable-4.22 59e7e3917930
- Xen AGENTS.md: 16f1eff127 (7 Dec, Roger Pau Monne), 5a6de28c70 (9 Dec, Stefano: drop Assisted-by: tag)

## Xen AGENTS.md key rules used
- 5.1 step 1 NOT security: control domain/hardware domain/admin; boot-time input (cmdline, firmware tables, DT, boot modules); device-model or stub-domain privileges over its target; debug/verbose options or DEBUG/EXPERT builds (debug-only ASSERT); debug key handlers.
- step 2: SUPPORT.md; dev-branch-only defects are public.
- step 3: hypervisor memory corruption/escalation; disclosure of hypervisor/other-domain data; DoS of host or another domain (crash, BUG, deadlock, livelock, unbounded loop w/o preemption, shared-resource exhaustion); guest user -> own kernel. Effect inside the causing domain = bug.
- "If steps 1 to 3 all say yes, or you cannot rule one of them out, treat it as a security issue."
- 5.2 patterns incl. "messages a guest can cause without rate limiting, when they are printed in a context that stalls the host"; stale translations without flush.
- Patches: no agent Signed-off-by; the human signs off and sends; no Assisted-by tag (dropped 9 Dec); Fixes: 12 digits + subject from git log -S/blame; v2 with "Changes in v2" below ---; To xen-devel, Cc get_maintainer/add_maintainers.pl; cover letter for >1 patch; 5.5: say in the commit message why it has no security impact.

## Our earlier Xen mails (manifest docs/audit-completion-and-submission-manifest-2026-12-11.md + ACTIONS.md)
- xen-devel RFCs 11 Dec: kit-04 ioreq (msg?), hvm-mmio (superseded XSA-549), pt-irq (msg00879); kit-06 xenstored ta-mem, watch-stall, stale-perms (msg00882), domid-any (msg00883), xsa514-pad (msg00884); kit-07 xenconsoled log-cap; libxenvchan (msg00784, 11 Dec 08:00)
- 12 Dec: xenstored release/stubdom UAF RFC 0/2 Cc security@ (msg00908, follow-up msg00919); replies adding security@ Cc to watch-stall and xsa514-pad threads (msg00912 for pad); viridian start_stimer RFC Cc security@ (21:10); VT-d 0/2 + 1/2 (msg00926/927; 2/2 never sent); Jan Beulich reply msg00976 (14 Dec), Stefano msg01088 (15 Dec): no patches without real-person SoB
- 13 Dec: vhpet RFC (msg00936), PoD RFC (msg00937)
- security@ 16 Dec: vPIC, stime2tsc, ioreq alloc_pages, libxl eject (acked 16 Dec); 17 Dec: msi enable/MSI-X next guest, vmsi MSI-X race, vmsi old owner mask, FRED ERETU, FRED ibpb-entry; 18 Dec: GNTTABOP_cache_flush; 21 Dec 08:52: ioreq #11325 follow-up
- Not mailed anywhere (tracker only): p1-xen-419 0002-0011, 0013-0019; s1-xen-boot 0001-0011, 0013-0015; advisory 22 h10-02; B1/B3 leads.

## SUPPORT.md facts (staging)
- C xenstored: Supported; Liveupdate: Supported. Pygrub: security supported only when run de-privileged. Direct-boot kernels bzImage/ELF supported.
- Linux device model stubdomains: Supported with caveats (issue in the stubdomain affecting only its guest or itself is not security).
- Kconfig: EXPERT and DEBUG not security supported; other options only if the feature is listed. xenoprof not listed (4.19, 4.21); dropped from staging by 69e8aaf9cc (4.22).
- sync_console and debug keys: not security supported. PCI passthrough: devices sharing resources not security supported.

## Code checks on staging 28bd01fa26a3 (done so far)
- hpet.c:222 ASSERT_UNREACHABLE in hpet_timer_fired still there (item 21).
- mtrr.c hvm_save_mtrr_msr: loop writes m->var_ranges->base/mask (element 0) to every slot (p1/0016) - present.
- vmx.c:4937 `if ( !cpu_has_vmx_vpid ) goto out;` skips the EPT invalidate block; p2m-ept.c ept_sync_domain_mask relies on vmx_vmenter_helper (s1/0002) - present -> security@ (can't rule out stale translations; vpid is a documented non-debug option).
- vtd/iommu.c:2418 clear_fault_bits: end = reg + cap_num_fault_regs() (count as byte offset) - present.
- vpt.c:80 pt_irq_vector reads vpic[isa_irq >> 3] for src==pic without checking pt->source (p1/0004); vpic[2] is embedded in struct hvm_domain (domain.h:72) -> read stays in own domain struct -> ordinary.
- tools/xenstored/domain.c:1784 domain_alloc_permrefs derefs conn->domain for DOMID_ANY (item 26) - present (4.22 + staging only per review).
- hypfs.c:685 static path buffer, read lock shared (p1/0015) - present; dom0 only (XSM_PRIV).

## Routing decisions so far (Xen 5.1)
- security@ (not mailed): X44-0130-02 / p1-0002 (compat XENMEM_exchange printk, XSA-152 class), X44-0053-01 (vlapic WARN per instruction, no rate limit), s1-0002 (INVEPT skipped without VPID), item 25 (stale perms on domid reuse, XSA-322 gap), item 24 (xenstored ta-mem quota bypass, not Cc'd to security@).
- security@ (already with the team): X44-0020-01 + V-002-01? (check ACTIONS), X44-0075-01? (check), items 3 (Cc 12 Dec), 8, 9, 11, 12, 13?, 14 (18 Dec), 23 (Cc 12 Dec), 27 (Cc 12 Dec), 29 (16 Dec acked).
- stubdom: pending user: item 7 PoD, 5-01/03/04/05/06/07/10/11, p1-0014 residual, X44-0011-02 (already fixed 3b5ad9efd286 -> drop).
- ordinary candidates: item 21 vhpet, 22 VT-d (+ s1-0003/0004), 26 DOMID_ANY, 30 vchan, p1-0004 vpt, p1-0015 hypfs, p1-0016 MTRR, B3 X44-0078-03 PEXTR, s1-0007 VPCMPESTR, B3 X44-0322-01 SSBD, B1 X44-0021-02 credit2, X44-0216-03 libxl soft reset, X44-0212-05 xenconsoled ts, X44-0202-01 0xE9 level.
- tracker note only: p1-0003 xenoprof (gone from staging, unlisted), X44-0159-01 (generic domctl oracle), X44-0159-02/X44-0133-01 (static firmware data), p1-0010 (our own patch), p1-0017/0018 (recovery/live-update niche), p1-0005/0012 (already upstream).
- NOTE: tracker patches carry 'Co-authored-by: sisyphus-dev-ai' trailers: lanes must write fresh commits, never reuse them.

## Final (written before STATUS)
- PLAN.tsv 82 rows: xen-devel 18 (17 patches, 10 series), security@ 22 (14 not mailed -> 9 reports; 8 already with the team), stubdom: pending user 12 (10 patches, 4 series; 2 tracker notes), tracker note only 24, already fixed 5, not upstream 1.
- Changed from earlier triage: X44-0053-01 and X44-0130-02 to security@ (B1 said no); s1-0002, s1-0003 part 2, items 24, 25, 35 and the libelf/libxenguest group to security@.
- Archive pages fetched for the duplicate check were moved to /var/tmp/XEN-DEVEL-PLAN-20261221 on aws2 (comment-checker hook) and deleted at the end.
