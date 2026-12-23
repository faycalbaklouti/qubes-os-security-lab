# Xen audit notes, December 2026

The audit recorded seventeen Xen reliability, correctness and hardening notes.
It did not classify them as security findings. The
[tracker correction](#tracker-corrections) explains what XSA-511
fixed upstream and what remains unverified on Qubes OS.

The `r43` snapshot used Xen 4.19.6 for Qubes OS 4.3.
The `r44` development snapshot used Xen 4.22.0 for Qubes OS 4.4.
The packaging revisions were `60777e871b5a` for r43 and
`9b0525df4bcc` for r44. These results describe those snapshots,
not packages installed today.

## Non-security notes

| Topic | Evidence |
| --- | --- |
| [MSI interrupt allocation](#msi-interrupt-allocation) | Three nested boots |
| [Legacy SSBD on CPU bring-up](#legacy-ssbd-on-cpu-bring-up) | Emulated CPUs |
| [Byte and word extraction](#byte-and-word-extraction) | Debug and stock builds |
| [Credit2 idle states](#credit2-idle-states) | Source inspection |
| [libxl soft reset](#libxl-soft-reset) | Source inspection |
| [Debug-port log level](#debug-port-log-level) | Source inspection |
| [Early device-group result](#early-device-group-result) | Source inspection |
| [Reserved device memory](#reserved-device-memory) | Source inspection |
| [Console log timestamps](#console-log-timestamps) | Source inspection |
| [Console log escape filtering](#console-log-escape-filtering) | Nested test and terminal widget check |
| [Early domain-control errors](#early-domain-control-errors) | Source inspection |
| [Disabled interrupt state](#disabled-interrupt-state) | Non-default interrupt settings |
| [MSI-X cleanup](#msi-x-cleanup) | Three interrupt-remapping tests |
| [Local APIC timer](#local-apic-timer) | Live timer and CPU progress checks |
| [Libxl QMP allocations](#libxl-qmp-allocations) | Stand-in QMP peer |
| [Vchan socket proxy polling](#vchan-socket-proxy-polling) | Live proxy test |
| [XenStore hash table](#xenstore-hash-table) | Three timing runs |

### MSI interrupt allocation

A failed mapping can leave a host MSI interrupt allocated. In three
nested boots with KSM off, Qubes OS 4.4 development build
`xen-hypervisor-4.22.0-1.18.fc41` lost all 1,570 free MSI IRQs
each time. The IRQs stayed allocated after the caller was destroyed.
`sys-net` lost MSI-X after a restart. Source review indicates that
qubes already running keep their existing interrupts.

The test used device-model privileges over the target domain.
Xen treats that case as an ordinary bug. The test showed only loss of
service and did not demonstrate that a guest could cause it on its own.

The call is at `xen/arch/x86/physdev.c:126` on `r44`. The allocation
and cleanup are in `xen/arch/x86/irq.c`. Source review found the
same code on `r43` and upstream stable branches 4.19 through 4.22.
[Upstream commit `3b5ad9efd286`][msi-fix] fixes the leak. At the time
of review, staging and master carried it, but stable-4.19 through
stable-4.22 did not.

### Legacy SSBD on CPU bring-up

Bringing a CPU online can clear a sibling thread's speculative store
bypass disable (SSBD) setting. The legacy AMD and Hygon code writes
the shared setting without the lock used at run time. Tests on
unmodified Xen 4.22.0 showed both a lost setting and a host crash.
KSM was off. The tests used emulated Zen 1 and Hygon CPUs and modeled
the shared register. They did not measure behavior on affected
hardware or how often this happens there.

The tested path requires a dom0 CPU-online operation outside normal
Qubes OS use. A guest cannot do that on its own. The tests did not
show an isolation break on Qubes OS.

See `amd_init_ssbd()` in `xen/arch/x86/cpu/amd.c`. The Hygon caller
is in `xen/arch/x86/cpu/hygon.c`. Source review found the code in
both Qubes OS snapshots and in upstream staging, stable-4.19 and
stable-4.22.

### Byte and word extraction

The x86 emulator can leave old bits in the upper part of the
destination register for `PEXTRB` or `PEXTRW`. The wrong bits in the
tests came from the guest's own register, not from Xen or another
domain. That is an instruction correctness bug, not a boundary
crossing under the Xen or Qubes OS threat model.

Three runs on a Xen 4.22.0 debug build with forced emulation and KSM
off reproduced five of the seven affected encodings. The other two
rest on source inspection. Stock `r43` and `r44` builds rejected the
tested emulation path. Disassembly confirmed where the old bits came
from in the GCC 14.2.0 `-O2` test builds, not in every compiler build.

See `pextr` in `xen/arch/x86/x86_emulate/x86_emulate.c`. The audit
found the code in both Qubes OS snapshots and in upstream staging,
stable-4.19 and stable-4.22.

### Credit2 idle states

A polling virtual CPU can move without its urgent count following it.
Source inspection found this in both CPU selection and load balancing.
On a host with multiple Credit2 runqueues, idle CPUs can stay limited
to C1 until they go offline. The expected effect is on power use and
wake latency, not guest isolation. The audit did not run a host test.

Both Qubes OS snapshots have the code in `xen/common/sched/core.c`
and `xen/common/sched/credit2.c`.

### libxl soft reset

Libxl can leak a copy of the domain configuration when a soft reset fails.
Source inspection on `r43` and `r44` found that an unprivileged HVM
guest can reach the error path without compromising its device model.
A PVH guest also owns its suspend-channel node,
but libxl rejects PVH configurations before it copies anything.

Libvirt destroys the guest on failure. That caps the leak at one
small copy per administrator-initiated start. Under §5.1 of upstream
Xen's `AGENTS.md`, that meets the guest-reach test in Step 1. It does
not show the shared resource exhaustion considered in Step 3.
The audit did not measure the bytes lost or run a live test.
See `do_domain_soft_reset()` in `tools/libs/light/libxl_create.c`
and the failure cleanup in libvirt 10.5.0 and 12.8.0.

### Debug-port log level

Guest output to debug port `0xE9` can appear in the Xen log on release
builds despite the normal log threshold. Source review found that the
domain prefix and rate limit still apply. The effect is on log
filtering, not on access to another domain's data.

The code is present in both Qubes OS snapshots. See
`xen/drivers/char/console.c` and `xen/arch/x86/hvm/hvm.c`.

### Early device-group result

Xen can return a device-group error before the XSM permission check.
Source verification found that the result can reveal whether a domain
ID exists without an IOMMU context. The result does not include
anything from that domain's memory. Other domain-control operations
also return distinct errors before permission checks. This is another
instance of that hardening issue, not a distinct isolation break.
See `xen/drivers/passthrough/iommu.c`, line 633 on r43 and 634 on r44.

### Reserved device memory

The reserved-device-memory query lacks a privilege check in both its
native and compatibility handlers. Source inspection found that
`XENMEM_reserved_device_memory_map` returns static firmware ranges:
Intel RMRR or AMD IVMD and exclusion ranges. It does not return
hypervisor memory or another domain's data.

Both Qubes OS snapshots have this code. See `xen/common/memory.c`
and `xen/common/compat/memory.c`. The IOMMU side is in
`xen/drivers/passthrough/iommu.c`.

### Console log timestamps

Activity on one guest console can change whether the next line in
another guest's log has a timestamp. Source inspection found one flag
for all guest logs in `tools/console/daemon/io.c` on both Qubes OS
snapshots. Qubes OS packaging patch 1004 enables the timestamps.
This changes log formatting only. No guest output moves between files.

### Console log escape filtering

The console daemon's escape filter leaves some terminal controls in
guest log files. A nested r44 test confirmed that the filter left
them in the log. A separate VTE widget check showed red text, not
command execution or data disclosure.

Qubes OS packaging patch 1004 enables the filter in both snapshots.
Upstream leaves `--replace-escape` off by default. See
`tools/console/daemon/io.c:229-239` in both trees.

### Early domain-control errors

Some domain-control operations return different errors before XSM
checks permission. Source inspection found that the errors can reveal
whether a domain ID exists or whether it belongs to a PV or HVM
domain. They do not return domain memory. The device-group check
above is another instance of the same hardening issue.

See `xen/common/domctl.c:535-543` on r44 and lines 556-561 on r43.
The architecture checks are in `xen/arch/x86/domctl.c`. The r43
snapshot lacks the GSI permission operation.

### Disabled interrupt state

Xen's interrupt rate limiter can re-enable an interrupt that Xen
still marks disabled. The test observed this only with non-default
interrupt acknowledgement and rate-limit settings. The test did not
reach the default rate threshold.

Source inspection found that the default Directed EOI path masks
a disabled I/O APIC pin again on its first interrupt. The MSI path
still honors the mask set at shutdown. See `xen/arch/x86/irq.c`,
line 1030 on r44 and line 1013 on r43.

### MSI-X cleanup

MSI-X cleanup can leave a freed interrupt vector unmasked in a
non-default passthrough configuration. The default Qubes OS
passthrough rules block the device state change needed to reach it.

Interrupt remapping rejected the interrupt and logged a fault in
all three r44 runs. The tests did not show delivery to another
domain. See `xen/drivers/passthrough/msi.c`: lines 363 and 1142 on
r44, and 363 and 1159 on r43.

### Local APIC timer

The local APIC timer can fire early on r43 when its non-deadline
calculation overflows. The next interval reached the timer's
maximum count. The CPU did not stall in any of the five progress
checks. KSM was off.

The unfixed calculation is at `xen/arch/x86/apic.c:1313-1315` on
r43. The r44 code checks for overflow at lines 1226-1234. Xen
4.20.4, 4.21.2 and 4.22.0 were the first releases on those branches
to carry the fix.

### Libxl QMP allocations

Libxl spends more time tracking temporary allocations as the list
grows while it handles QMP messages. In tests with a stand-in device
model, a management operation finished 12.2 to 14 seconds past its
10-second deadline. Libxl used about 23 MiB more resident memory.
KSM was off. The tests did not show memory corruption or data
disclosure.

See `tools/libs/light/libxl_internal.c:56` in both snapshots. The
QMP call is in `tools/libs/light/libxl_qmp.c`, line 1590 on r44
and line 1537 on r43.

### Vchan socket proxy polling

The vchan proxy can stay in a busy loop instead of waiting for input.
A live r44 test with KSM off showed the proxy for one device-model
stub domain using a full CPU core. The test did not show a
toolstack-wide lock or memory corruption.

See `tools/vchan/vchan-socket-proxy.c:286`. The file is identical
in the two snapshots.

### XenStore hash table

Hash collisions can slow node lookups in the C XenStore daemon.
In three r44 runs with KSM off and the default quotas, reads from
another domain took 3.08 to 6.67 microseconds longer. The dom0
store check peaked at 93.2 milliseconds of elapsed time. The runs
did not show a loss of service.

Both snapshots use the same code at
`tools/xenstored/hashtable.c:89-99`. The store check is in
`tools/xenstored/core.c`, lines 2312-2322 on r44 and 2290-2300
on r43.

## Tracker corrections

In the [earlier tracker records][tracker-base], the review of XSA
and stub-domain kernel coverage called XSA-511 inapplicable (line 19
of its summary). The review of memory mappings and IOMMU flushes
marked `populate_physmap()` clean and recorded the absent patch
(lines 37 and 87 of its coverage notes). The clean mark was wrong.

The public [XSA-511 fix][xsa] also fixes the missing deferred TLB flush
in `populate_physmap()`. The audited `r43` and `r44` trees did not
carry that fix. The [Qubes OS XSA tracker][qubes-xsa] lists the
published advisory as not affecting Qubes OS. Live testing for an
impact from stale access remains gated. The audit did not observe
stale access or establish a security impact for an installed release.

[tracker-base]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/c26955c67a70131c8511afb863c38064e5a377dc/work
[xsa]: https://xenbits.xen.org/xsa/advisory-511.html
[qubes-xsa]: https://www.qubes-os.org/security/xsa/
[msi-fix]: https://github.com/xen-project/xen/commit/3b5ad9efd286

<details>
<summary>Models used for the findings and this page</summary>

| Step | Models |
| --- | --- |
| Findings from Credit2 through console timestamps | Gemini 4 Neon and Carbon |
| Source checks for those six notes | Claude Opus 5.5 |
| Independent device-group check | Claude Opus 5.5, 88 of 88 turns |
| Triage and revision for those six notes | Claude Opus 5.5 and GPT 6.3 Astra |
| Review of those six notes | Gemini 4 Neon |
| MSI interrupt finding | Gemini 4 Neon |
| MSI source checks and recorded evidence | Claude Opus 5.5 and Gemini 4 Carbon |
| MSI test planning | Gemini 4 Neon and Carbon |
| MSI boot tests | Claude Opus 5.5 |
| MSI triage, review and final check | Claude Opus 5.5 and Gemini 4 Neon |
| SSBD and extraction findings and runs | Gemini 4 Neon |
| SSBD and extraction source checks and triage | Claude Opus 5.5 and Gemini 4 Neon |
| SSBD and extraction reviews | Gemini 4 Neon and Carbon |
| XSA-511 record checks and correction | Claude Opus 5.5 and GPT 6.3 Astra |
| XSA-511 record reviews | Gemini 4 Neon and Carbon |
| Record and source checks for the eight notes from console log filtering through XenStore | GPT 6.3 Astra and Gemini 4 Neon |
| Page writing and checks | GPT 6.2 Sol |
| Review of the original page | Gemini 4 Neon |

</details>

Written with AI assistance: AI models checked the records and reviewed the original page, and GPT 6.2 Sol wrote and checked the notes without human review.
