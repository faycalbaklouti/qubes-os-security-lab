# XL-001 lane notes

- skills loaded: qubes-code-quality (SKILL.md, references/repos/xen.md), qubes-description-quality (SKILL.md), clear-human-communication (SKILL.md) 2026-12-21T01:47Z to 02:31Z
- guide read: xen 2026-12-21T01:48Z
- model: anthropic/claude-opus-5-5 (PI_PROVIDER=anthropic, PI_MODEL=claude-opus-5-5)
- aws2: qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636, KSM run=1 (build host only, no test ran there)
- aws (lab host): <cloud-host>, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88, KSM run=0

## Plan (written before the first run)

All four leads are r44 leads (chunks X44-0003 and X44-0004). They run on a private nested Qubes OS R4.4 lab on aws:
a full copy of the stopped PERF-855-BEN disk (installed from Qubes-devel.202612061907, Xen 4.22.0, release build),
booted under /srv/e2e/XL-001 with guest RAM not mergeable (mem-merge=off). The disk copy is ours, so tests that
crash Xen or leave zombie domains stay inside it. A release hypervisor is enough: the observations are a BUG_ON
(compiled into release builds), a domain that outlives its destruction, guest-visible interrupts and the debug-key
dumps; no lead depends on an ASSERT.

XTF upstream 453490d, four tests (scripts/xtf-tests/):

| Lead | Test | Decisive observation |
|---|---|---|
| X44-0003-01 | xl001-oldgt (pv64, 2 vCPUs) | call 3 of VCPUOP_initialise(1) returns 0 reusing the partially demoted L4 A; destroying the domain hits the BUG_ON at mm.c:2814. Control: call 3 with C, clean destroy |
| X44-0003-02 | xl001-gtleak (pv64, 2 vCPUs) | after n failed VCPUOP_initialise(1) calls the domain stays dying with nr_pages = n - 1 after destroy. Control: n = 1 |
| X44-0004-01 | xl001-dummy-b (observer) + xl001-dummy-a (sender), hvm32 as PVH, 33 vCPUs | B's vCPU 32 (no vcpu_info, callback vector set, IF=1) takes no callback interrupt before A acts and a continuous stream after A sends one event to A's own vCPU 32; q dump: B VCPU32 upcall_pend 00 -> 01 |
| V-001B-04 | same run | e dump: selector bit of B's vCPU-32 port in word 0 (A's word) 0 -> 1, B's port in word 1 stays 0 |

Preemption for X44-0003-01 is forced as upstream tests/xsa-296 does (evtchn_upcall_pending=1, mask=0 just before
SYSCALL); the event callback drops each continuation so the test controls the three steps. Both 32-bit domains of
the dummy pair latch the 32-bit shared_info layout (hvm_latch_shinfo_size at hypercall page setup), so the selector
word is port / 32 here, not port / 64.

Order per boot (the dummy bits are never cleared and the X44-0003-01 run crashes Xen): normal-use check, gtleak
control and lead runs, dummy run, oldgt control, oldgt lead run (crash, reboot). Three boots give three runs of
each reproduced lead.
