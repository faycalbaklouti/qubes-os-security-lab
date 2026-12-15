# EXP-U60 lane notes

- 2026-12-15T12:10:18.674Z start. Host aws2 (qubes-lab-aws2), boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636. Model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5).
- skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication (plus guide qubes-vmm-xen.md) 2026-12-15T12:07Z
- guide read: qubes-vmm-xen 2026-12-15T12:07Z (no code edits planned in this lane)
- Drop check: no orchestrator XSA re-check record under R/ (no XSA-RECHECK dir; tracker names XSA-533..541 only as embargoed). Lane proceeds.
- Advisories fetched from xenbits 2026-12-15T12:08Z: all eight are "version 2, Public release". sha256 of every patch file matches the advisory text (see xsa-files.sha256).
- 2026-12-15T12:22Z attempt-1 (anthropic/claude-opus-5-5, 26 toolUse turns) halted by organization suspension; resumed on openai/gpt-6.3-astra (18 toolUse turns, verified duplicate records and Linux v7.3.9/v6.18.68/v6.12.122 XSA-544/546 reverse-apply) before a provider refusal triggered fallback to ai-gateway/gemini/gemini-4-neon (thinking xhigh).
- skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-15T12:35Z (refusal-fallback turn on ai-gateway/gemini/gemini-4-neon).
- Hosts / boot_ids / KSM verified read-only:
  - aws2 (qubes-lab-aws2): boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636 (build/source host, no KVM).
  - perf3bm (bare-metal Qubes R4.3.2): boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd, KSM off (/sys/kernel/mm/ksm/run=0), xen-hypervisor-4.19.6-7.fc41, kernel-6.18.66-2.qubes.fc41, libvirt-10.5.0-3.fc41, Intel VT-d Shared EPT enabled, gnttab-v1 only.
  - aws4 (R4.4 base image host): boot_id f5499e3c-8777-430a-b19c-e05bdad32330, /srv/e2e/base/base-r44dev-20261214.qcow2 sha256 bba5bd4beff5cdb84ec065417e5159522a4083bb9e9114b6d6421305249eff1b (xen-hypervisor-4.22.0-1.18.fc41 build-id 0996e8ad9f9b3b3cc52d4f59fe29404eec3576d5 per R/EXP-U34/xsa/xsa-running-hypervisor.log).
- Re-fetched all upstream git repos, yum repomd.xml, and Qubes /security/xsa/ & /security/qsb/ pages at 2026-12-15T12:41-12:44Z (after 12:00 UTC embargo lift).
- No GitHub posts, PRs, issues, mails, tracker edits, Matrix posts, VMs, or throwaway qubes were created. Because this fallback turn ran on Gemini 4 Neon, no user-facing proof-for-publish README or public tracker prose was written; PROSE-SPEC.md holds all verified facts for a Claude writer if public tracker text is later desired.
- style-check --kind issue run on finding-01/02/03 report.md: 0 FAIL across all three (2, 2, and 3 W11/S11 identifier/parenthetical warnings answered in SUMMARY.md).
