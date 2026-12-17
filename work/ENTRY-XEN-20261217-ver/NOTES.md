# NOTES: ENTRY-XEN-20261217-ver

- Lane host aws2; repos and deliverables on aws; bare metal: Intel perf host (boot_id e9a577f1-113b-43c8-89f9-a1968ce39ff8) and AMD host (boot_id c7005865-6c32-4b5a-98f1-3b6940a6eca7), both Qubes OS 4.3.2, Xen 4.19.6-9, KSM off in dom0. aws3, aws4, e2e1 unreachable by SSH.
- R4.4 live run: throwaway nested VM on aws, overlay on the stopped PERF-855-BEN image (Qubes 4.4.1 Rdevel, xen 4.22.0-1.18, qubes-core-dom0 4.4.1-1.99), guest RAM mem-merge=off, dom0 KSM 0. boot_id e720c668-45e2-43c5-9268-caa25a8a94e3. Functional test, so KSM at L0 doesn't matter.
- Models (from out.jsonl): gemini-4-neon 37+ assistant turns (this turn included), gemini-4-carbon 24 turns, claude-opus-5-5 1 declined turn (nothing used). No fix code, no submitted prose, no user-facing docs written.
- No subagents, no posts, no mail, no Matrix, no tracker pushes.
