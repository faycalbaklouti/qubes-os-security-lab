# XL-011 lane notes

skills loaded: qubes-code-quality (references/repos/xen.md), clear-human-communication (SKILL.md) 2026-12-21T12:45:00Z
lane host: aws2 (Ubuntu x86_64, 16 cores)
lab host: aws (aws_boot_id=01ef7bf1-d7c3-428f-b267-d98f2b13ad88, KSM=0)
bare-metal read-only checks: perf3bm (xen-hypervisor-4.19.6-7.fc41.x86_64, KSM=0), perf2bm (xen-hypervisor-4.19.6-9.fc41.x86_64, KSM=0), amd1bm (xen-hypervisor-4.19.6-9.fc41.x86_64, KSM=0)

xenlab VMs booted and stopped during this run:
- XL-011-xen44-cfg (xen44 release, dom0_boot_id=edc5e336-3596-4e93-9125-183efb2b93f5, dom0_ksm=0) -> stopped, overlay deleted
- XL-011-xen43-cfg (xen43 release, dom0_boot_id=939c8ecc-8405-44e7-9d55-3fd0ae230501, dom0_ksm=0) -> stopped, overlay deleted
- XL-011-xen44-norm (xen44 release, dom0_boot_id=fabe2809-2862-4c1a-a5fa-ba33b592875a, dom0_ksm=0) -> stopped, overlay deleted
- XL-011-xen43-norm (xen43 release, dom0_boot_id=8cff2d3f-cabf-44a0-9db1-1b7906b20ea3, dom0_ksm=0) -> stopped, overlay deleted

No fix code or public queue items written (lane brief writes no fix; active turn ran on refusal-fallback Gemini 4 Carbon).
