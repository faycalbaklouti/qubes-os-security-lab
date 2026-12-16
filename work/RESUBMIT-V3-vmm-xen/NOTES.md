# Lane notes: RESUBMIT-V3-vmm-xen

Session model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5, PI_PROVIDER=anthropic); the writer gate ran this Fable lane on Claude Opus 5.5.
skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council (clear-human-communication via the description skill) 2026-12-16T04:45:45Z
guide read: qubes-vmm-xen (references/repos/qubes-vmm-xen.md) 2026-12-16T04:45:45Z

## Council (item RESUBMIT-V3-vmm-xen-PR-224)
- round 1 plan: GPT 6.3 Astra, blocking 4 -> option A (calloc only) replaced by B (calloc plus buffer tests in close()).
- round 2 patch: GPT 6.3 Astra, blocking 3 -> guards reordered to order-first (client error path), messages rewritten, proof to be redone for this tree.
- round 3 shape: GPT 6.3 Astra, ship, tree d2559619c6bf6a5df135fbdef484d079b324d393.

## Hosts (16 Dec)
- aws3, aws4 and aws3-lab-dom0 timed out on ssh; e2e1 CAPACITY WAIT. Build on aws2 in a Fedora 41 container at nice 19 and 6 CPUs; test on perf3bm (bare metal, KSM off) under /root/e2e/LOCK with throwaway qube e2e-rv3x224-work.
