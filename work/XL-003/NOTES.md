# XL-003 lane notes

- skills loaded: qubes-code-quality (SKILL.md, references/repos/xen.md), qubes-description-quality (SKILL.md), clear-human-communication (SKILL.md) 2026-12-21T08:16Z (read earlier in this session, still in context)
- guide read: xen 2026-12-21T08:16Z
- aws2 (lane host, builds only): qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636, KSM run=1. No test ran here.
- aws (lab host): <cloud-host>, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88, KSM run=0. `lab-capacity.sh 16` said `CAPACITY OK host=<cloud-host> private_labs=2/5 load=1.10/24 mem_avail=88G need=16G`.
- Earlier attempts of this lane (attempt-1, attempt-2) only read inputs; they started no VM, build or lock.

## Plan (written before the first lab run)

All three leads are in both r43 and r44 (same code); I test r44, the tree the verifier's line numbers refer to. Lab: a private nested Qubes OS R4.4 VM on aws under /srv/e2e/XL-003, booted from my own qcow2 overlay on the stopped PERF-855-BEN disk (/srv/e2e/p855/vm/p855.qcow2, read-only backing file; Qubes-devel.202612061907 install, xen-hypervisor 4.22.0 release build). Same machine layout as p855 (e1000e passthrough to sys-net, qemu-xhci passthrough to sys-usb, emulated VT-d), mem-merge=off. Release hypervisor as shipped: the observations are hypercall results and counts, not assertions, so a debug build isn't needed.

XTF upstream 453490d, two tests (scripts/xtf-tests/):

| Lead | Test | Decisive observation |
|---|---|---|
| X44-0020-01 | xl003-pae-l3, hvm32pae as PVH | SCHEDOP_poll with ports at 0xfffffffc, nr_ports 2: the result changes with the content of PDPT slot 4 (a slot PAE doesn't have), -EFAULT when empty, -EINVAL when it points at tables leading to an invalid port. Arm A1: PDPT at page offset 0 (slot 4 at +0x20, same page). Arm A2: PDPT at page offset 0xfe0 of a machine-contiguous 2-page allocation of the test (slot 4 = first 8 bytes of the next page). |
| V-002-01 | same binary | XENMEM_exchange with nr_exchanged = S, nr_extents = S + 1, extent_start = B: B1 (S 0x40000000, B 0) reaches slot 4; B2 (S 0xfffffe00, B 0xfffffff0, VA 0x4fffff7f0) reaches slot 19; B3 is B2 with the PDPT at offset 0xfe0 (slot 19 in the next page). S 0xfffffe00 keeps start + 507 below 2^32 (xlat chunk 507 with COMPAT_ARG_XLAT_SIZE 8192), so the compat loop runs. |
| X44-0011-02 | xl003-msileak, pv64 | dom0 makes the PV test domain the device-model domain of sys-usb (xc_domain_set_target, as libxl does for a stub domain). PHYSDEVOP_map_pirq type MSI, index -1, on a pirq already mapped on sys-usb: every call returns 0 until no host IRQ is left, then -EINVAL; a second test domain after the first is destroyed gets -EINVAL from the first call. Control: an unmapped pirq gives -ENODEV on every call and consumes nothing (the lead run after it still gets its full count). |

Normal-use checks on the same boot: start `vault`, run a command in it, shut it down; the PAE test's own below-4-GiB calls (poll and exchange reading BAD_VALUE normally, expected -EINVAL). For X44-0011-02 also restart sys-net after the pool is used up and record what its MSI setup does.

Order per boot: normal use, PAE test, msileak control, lead, second lead, control again, sys-net check, power off. Three boots give three runs of each lead. Every lab command runs inside the nested VM I start; nothing runs on bare metal.

No fix is written. The PAE test keeps every access in the test domain's own memory: the tables the extra slot points at are test pages, and the cross-page arms make their two pages one allocation first, so the read past the PDPT page lands in the test's own next page. I don't try to place the PDPT before a frame the domain doesn't own.
