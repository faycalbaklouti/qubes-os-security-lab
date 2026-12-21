# XV-008 lane notes

skills loaded: qubes-code-quality (SKILL.md and references/repos/xen.md), xenwave README 2026-12-21T02:46Z. This lane writes internal review records only (no patch, commit message, submitted text, tracker note or proof README), so the description skills were not needed.

Model: Claude Opus 5.5 throughout this run (`anthropic/claude-opus-5-5`, then `ai-gateway-anthropic/claude-opus-5-5` after a retry-engine route switch). Writer gate note (family.note): Fable unavailable at start.

Earlier attempt (attempt-1, 01:52-02:36Z): most turns ran on Gemini 4 Neon/Carbon through the refusal fallback, and it ended after 20 proxy errors. Its notes and data files stay on aws2 under /srv/lanes/XV-008/scratch/out/ (MECH_DATA.json, REMOTE_CHECKS*.txt, xenidx-runs.txt from that run). They were not used for any verdict. This run fetched the ten lane folders again (identical) and redid every check.

Hosts: aws2 `qubes-lab-aws2` boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636; lab host `<cloud-host>` boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88.

References used:
- r44 `/srv/lanes/xenwave/trees/r44`, r43 `/srv/lanes/xenwave/trees/r43` (aws2).
- dev-qubes 119f9b8f47 (2026-11-22) in /srv/qubes-lab/repos/xen; it has no release tags, so newer code was compared by reading each lead's lines there.
- qubes-vmm-xen main 9b0525df4bcc (patch files: 0500-xsa515 only), release4.3 60777e871b5a (up to 0514-xsa552-4.19-2).
- Tracker 583df300cd (2026-12-21 02:23Z): work/N1-xen-fresh/xsa-mapping.md (XSA-551 row), ops/completion-2026-12-12/TRACKER-CORRECTIONS-PENDING.md:92.
- One release build binary for a disassembly look: R/EXP-U67/builds/xen-stable-4.22-release/xen-syms (`objdump --disassemble=x86emul_fpu`, fnstsw after the stub call).

Upstream commit found while checking newer code: 7d48ef45b6 "x86/emul: Adjust handling of CR8_LEGACY" (Andrew Cooper, 2026-07-10) fixes X44-0073-04.
