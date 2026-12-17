# EXP-U70 lane notes

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-17T01:58Z
model: anthropic/claude-opus-5-5 (PI_MODEL claude-opus-5-5, PI_PROVIDER anthropic); Fable unavailable at start (family.note)
lane host: aws2 (qubes-lab-aws2) boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636
lab host: aws (ip-10-77-1-179) boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88, 32 vCPU, 123 GiB, /dev/kvm

## Hosts at lane start (2026-12-17 01:57 UTC)
- aws: up, load 31.7, 411G free on /srv
- aws3, aws4, e2e1: ssh connect timed out (as the orchestrator noted)
- aws3-lab-dom0, aws4-lab-dom0: banner timeout; dom0 alias: proxy script missing (lab rebuilt 16 Dec)
- perf2bm: dom0, boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da, xen-hypervisor-4.19.6-7.fc41
- perf3bm: perf3bm, boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd, xen-hypervisor-4.19.6-7.fc41

## Heads at lane start
- QubesOS/linux-next qubes-dev: 3d13cb0c61f3a1385a5c422e296887a648d35c62 (next-20261214-27-g3d13cb0c61f3), base next-20261214 = 18bc3012f24c
- 26 non-merge commits next-20261214..qubes-dev: 25 by Val Packett, 1 by Edgar E. Iglesias (9bfb9fa507de xen/gntdev: Add mmap support)
- Marek's xenbus commits c76cbf348c7d, b143433180ad (3 Aug 2026) are already in next-20261214 (not part of the qubes-dev delta)
- qubes-vhost-frontend origin/xenbus 2df70bc8c (2026-12-14 13:48 -0300)
- vhost origin/xen-frontend 479090d4e; rust-vmm-xen origin/virtio-pvh 96695ad21; rust-vmm origin/os-handle f811a5d05; qubes-virtgpu-host origin/main b81683f9b (all unchanged since EXP-U35)

guide read: qubes-linux-kernel (closest guide; QubesOS/linux-next, the kernel source fork, has none) 2026-12-17T03:46:40.103Z
The prototype fix follows Linux kernel coding style; it is a test diff, not a submission.

## Environment decisions
- aws3, aws4, e2e1 unreachable; aws (32 vCPU, /dev/kvm, nested=Y, KSM off) used for builds and a private nested Xen lab.
- lab-capacity.sh is not installed on aws (/srv/e2e/scripts is empty); free memory checked by hand before each boot (about 87 GiB available).
- perf2bm and perf3bm still run xen-hypervisor-4.19.6-7; the private lab runs xen-hypervisor-4.19.6-9 from the R4.3 security-testing dom0 repository, so the orchestrator's 4.19.6-9 condition for live Xen runs holds there.
- KASAN not used: arch/x86/xen has no kasan_early_init() call for PV; KFENCE, lockdep, DEBUG_LIST, DEBUG_OBJECTS, DEBUG_VM, slub_debug=FZPU instead.
- Kernel builds in a Fedora 41 container (aws has no libelf headers); privcmd built in (=y) in the test kernels.

## Timeline (UTC, 17 Dec)
- 01:56 start; 02:01 heads recorded; 02:16 worktree checked out; 02:40 tip kernel built
- 02:56-03:02 first PV remap runs (alias found; identity slot first, then dom0 RAM page with a filler guest)
- 03:08 fixed kernel built; 03:10-03:22 three alias arms; 03:24-03:40 three consequence arms
- 03:07 grant-table harness (base fails 5/5, tip passes 5/5); 03:29 evtchn eventfd stress; 03:36 dma-buf tests
- 03:44 heads re-fetched: qubes-dev 3d13cb0c61f3, frontend 2df70bc, others unchanged

## Evidence files on aws (R/EXP-U70/notes/)
- pv-remap-arm1-stock-tip.log, pv-remap-arm2-fixed.log, pv-remap-arm3-reverted.log
- pv-harm-harm-arm1-stock-tip.log, pv-harm-harm-arm2-fixed.log, pv-harm-harm-arm3-reverted.log
- pv-remap-tip-stock-run1.log, pv-remap-tip-stock-run2.log (no filler: identity slot), pv-remap-tip-stock-lowmem-run1.log
- evtfd-tip.log, dmabuf-tip.log (race loop cut off by the 240 s wait), dmabuf-tip-run2.log (complete)
- gnttab-harness/ (sources, outputs, RUN.txt)
- kbuild-tip.log, kbuild-fix.log, privcmd-pv-ioreq-mapping.diff

## Cleanup (17 Dec ~03:55 UTC)
- nested VM stopped; no lane qemu process on aws
- worktrees build/linux and build/linux-fix removed from the linux-next fork (git worktree prune; 0 lane entries)
- build outputs (out-tip, out-fix), VM rootfs dir and image, guest initramfs, kernels, Xen ELF, lab SSH key removed
- container images localhost/exp-u70-kbuild and localhost/exp-u70-rootfs removed
- harness binaries and module build files removed; sources, scripts, logs and hashes kept
- aws2 scratch: crate copy, source and diff copies, prior-lane copies and harness binaries removed
- no qubes were created on any shared or bare-metal Qubes host; perf3bm was only queried read-only
