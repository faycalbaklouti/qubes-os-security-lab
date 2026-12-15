# Lane notes: RESUBMIT-CODE-vmm-xen-w2

Session model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5; family.note: the writer gate replaced Fable 5.2 with Opus 5.5 at 2026-12-15T14:13:24Z).
Host check: aws2 hostname <lab-host>, boot_id f5499e3c-8777-430a-b19c-e05bdad32330.

skills loaded: qubes-code-quality 89ff5616, qubes-description-quality f4e23140, clear-human-communication ce0062ea, qubes-submission-council c4bf7894 2026-12-15T14:18:54Z
guide read: qubes-vmm-xen (references/repos/qubes-vmm-xen.md 3ccb278c, families/packaging-system.md 21ae902a) 2026-12-15T14:18:54Z

2026-12-15T14:32:00Z route change: the retry engine moved this session from anthropic/claude-opus-5-5 to ai-gateway-anthropic/claude-opus-5-5 (same model, Anthropic family).
2026-12-15T14:47:08Z host check: this lane host ("aws2" in the brief) is the same machine as ssh aws4 (hostname <lab-host>, boot_id f5499e3c-8777-430a-b19c-e05bdad32330, 32 vCPU, /dev/kvm), so CPU-heavy work here counts against aws4's capacity.
2026-12-15T15:11:49Z lab: booting private nested Qubes OS 4.3.2 lab rcvxw2 on aws3 (CAPACITY OK 4/5 labs, load 11.3/24, need 13G); remove it before stopping.
