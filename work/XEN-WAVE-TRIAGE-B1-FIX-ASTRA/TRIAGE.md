# B1: ten Xen findings, 22 December 2026

All ten findings remain low-priority bugs. No B1 item goes to `QubesOS/qubes-issues`.
The 21 December decision reserves upstream Xen tracking there for
security-sensitive items. Log noise alone doesn't qualify.

| Lead | Decision | Current disposition |
|---|---|---|
| X44-0021-02 and V-003-01 | Agree, merged | One tracker-note on credit2 |
| X44-0053-01 | Agree | Tracker-note, guest evidence pending for S3 |
| X44-0130-02 | Agree, duplicate | Existing advisory 45, guest evidence pending for S3 |
| X44-0216-03 | Agree on leak, qualify reach | Tracker-note |
| X44-0202-01 | Agree | Tracker-note |
| X44-0159-01 | Agree, duplicate | Follow V-001B-01 with XV-017 attached |
| X44-0133-01 and X44-0159-02 | Agree, merged | One tracker-note on reserved memory |
| X44-0212-05 | Agree | Tracker-note |

`xen_security_policy` is `no` on the evidence for each row. Only the two
S3 rows need a lab result before a change of route. No Qubes patch is
the source of a defect here.

## Scope and records

Source references use r44 first, then r43. These are the pinned trees
under `/srv/lanes/xenwave/trees`, not a new upstream checkout.

| Tree | Xen | qubes-vmm-xen snapshot recorded by B1 |
|---|---|---|
| r44 | 4.22.0 | main, `9b0525df4bcc` |
| r43 | 4.19.6 | release4.3, `60777e871b5a`, rel 9 |

The [original B1 record](../XEN-WAVE-TRIAGE-B1-20261221/TRIAGE.md)
compares both releases with staging `4d908c5ec8`. It also covers
stable-4.22 `59e7e39179` and stable-4.19 `f671f965a5`.
The [B1 review](../XEN-WAVE-TRIAGE-B1-REV-20261221/REVIEW.md)
supplemented the Patchwork search with the Xen archives after lore
blocked the original search. The review found no missed submission or XSA.
Those are historical results, not a new duplicate search.

## X44-0053-01 and X44-0130-02: hypervisor log output

These are separate upstream defects under one [S3 record, rows 60 and 61](../XEN-DEVEL-PLAN-FIX2-SOL/REPORTS.md).
The current route is `tracker-note` for each unverified guest effect.
Only after guest-side lab evidence may the corresponding finding go to
`xen-security` under S3. Neither goes to xen-devel or the Qubes issue tracker.
The [shared facts](FACTS-X44-0053-01.md) distinguish the two evidence levels.

### X44-0053-01 (B): vLAPIC warning

Xen can warn while handling a batched write to the emulated xAPIC page.
The warning site is `vlapic.c:511` in both trees. XV-006 confirmed the
source path. There is no guest observation in B1.

Intel `apicv=0` does **not** disable VMX APIC-access virtualisation.
Xen requests `SECONDARY_EXEC_VIRTUALIZE_APIC_ACCESSES` in the initial
optional mask and keeps it when supported. The switch controls three
other bits, not that one.

| Check under `xen/arch/x86/hvm/` | r44 | r43 |
|---|---|---|
| `vmx/vmcs.c`: option registration | 43-44 | 41-42 |
| APIC-access request in `opt` | 326 | 329 |
| TPR shadow and `opt_apicv_enabled` condition | 353-357 | 356-360 |
| `vmx/vmx.c`: allocation check and mapping | 3551, 605-620 | 3446, 592-607 |
| `emulate.c`: direct-page exclusions for MOVS and STOS | 2019-2021, 2231-2232 | 2013-2015, 2225-2226 |

Where the capability is exposed, Xen maps the xAPIC frame as
`p2m_mmio_direct`. The two string helpers decline to batch that mapping.
The lab gate requires an emulated page, `p2m_mmio_dm`. Suitable cases
are AMD hardware such as `amd1bm`, nested AMD SVM, or nested Intel Xen
with L0 masking the APIC-access bit (QEMU `-cpu host,-vmx-apicv-xapic`).
If the L1 VMX feature list shows `APIC MMIO access virtualisation`, a
negative result doesn't test B.

### X44-0130-02 (A): compat exchange diagnostic

XV-014 confirmed the source site at `xen/common/compat/memory.c:193` in
both trees. The diagnostic uses the default log level rather than the
guest rate limit. The host restriction for B doesn't apply to A.

This duplicates `p1-xen-419/0002` in advisory 45. Its earlier nested run
used 32-bit PVH dom0, not an unprivileged PVH or HVM guest. Keep the
existing note and its evidence limitation. Don't open a second item.

### Effect and decision

The shared effect is noise in the Xen ring and its dom0 log copy. Qubes
patch 1004 enables the copy, not the underlying diagnostics. No host
stall, other-domain outage or disk growth rate was demonstrated. Xen
`AGENTS.md` 5.2 distinguishes unthrottled output that stalls the host
from log volume alone. Reassess if evidence shows a stall. S3 is a
conditional route, not a finding of security impact.

## X44-0216-03: one saved configuration lost on failed soft reset

An unprivileged HVM guest can reach early exit 6 without compromising
a stub domain or QEMU. Both PVH and HVM guests own the suspend-channel
node. Access to the node and access to the leaking function are separate.

1. Libvirt handles `SHUTDOWN_soft_reset` by retrieving the configuration
   and calling `libxl_domain_soft_reset()`. The wrapper checks the saved
   build type before calling `do_domain_soft_reset()`. It returns
   `ERROR_INVAL` for a non-HVM configuration. PVH is a distinct type.
2. The HVM path copies `libxl_domain_config` into `guest_config_saved`.
   Six early returns through `out` bypass normal disposal. Exit 6 is
   the failure of `libxl__domain_suspend_init()`.
3. The inner initializer gets the port from `xs_suspend_evtchn_port(domid)`.
   It reads `/local/domain/<domid>/device/suspend/event-channel`. The
   domain owns that node through `rwperm`. A failed bind returns an
   error before normal completion. No device-model privilege is required.
4. Libvirt destroys the guest after a failed reset. Its cleanup disposes
   of the caller's configuration, not the separate saved copy.

| Evidence under `tools/libs/` | r44 | r43 |
|---|---|---|
| `light/libxl_types.idl`: HVM and PVH values | 85, 87 | 84, 86 |
| `light/libxl_create.c`: HVM check before the only call | 2480-2483 | 2502-2505 |
| Same file: node ownership and creation | 864-865, 893-900 | 886-887, 915-922 |
| Same file: copy, exit 6 and failure return | 2296-2298, 2357-2359, 2365-2366 | 2318-2320, 2379-2381, 2387-2388 |
| Same file: normal disposal | 2128 | 2150 |
| `light/libxl_dom_suspend.c`: initialization and return | 22-69, 75-116 | 22-69, 75-116 |
| `store/xs.c`: node read | 1447-1473 | 1387-1413 |
| `guest/xg_suspend.c`: bind and error propagation | 159-202 | 159-202 |

Libvirt `src/libxl/libxl_domain.c` handles soft reset at 566-590 in
12.8.0 and 495-519 in 10.5.0. The failure branches are 582-588 and
511-517 respectively.

Xen 5.1 Step 1: **YES**. An unprivileged guest suffices. Step 3: **NO**.
The failed reset ends that run. The guest cannot repeat the leak without
another admin-initiated VM start. At most one small configuration copy
is lost per start. Its byte size wasn't measured. No shared resource
exhaustion was shown. This is why the answer is `no`, not the stub-domain
exclusion. Keep `bug:low` and `tracker-note`. No lab is needed.

The cleanup belongs on the early failure path. Cross-reference X44-0226-04
for the separate resource question and V-023-02 for the restore path.
Neither is another count of this copy.

## X44-0159-01: duplicate of V-001B-01

The device-group error can reveal domain metadata before the XSM check.
The relevant return is at `drivers/passthrough/iommu.c:634` on r44 and
633 on r43. The earlier absent-domain result differs between releases.
No disclosure of another guest's contents was shown.

Keep the [V-001B-01 variant](../XV-001B/VARIANTS.md#L7) and
[XV-017 verification](../XV-017/VERIFY.md#L153) together. The latter
also records the matching PCI-side duplicate at line 231. XV-017 used
Claude Opus 5.5 for 88/88 assistant turns. XV-001B mixed Claude and
Gemini, so it does not replace that independent check of the Gemini
finding. Related: X44-0005-05, X44-0018-01, XV-002B:113 and XV-028:74.
Follow the existing tracker note. No new item or lab is needed.

## Remaining six rows: four tracker notes

These decisions carry forward B1 and the review. All six are upstream
code on both trees. No lab is needed for these dispositions.

| Leads | Reason and scope | Reference |
|---|---|---|
| X44-0021-02, V-003-01 | A polling vCPU can move without its urgent count following it. Idle CPUs can remain limited to C1. This needs multiple credit2 runqueues and affects power and wake latency. | XV-003, `sched/core.c:1041-1070` and `credit2.c:2616-2681` on r44 |
| X44-0202-01 | The debug-port log level can change, but the domain prefix and guest rate limit remain. | XV-021, `hvm/hvm.c:593` and `drivers/char/console.c:879-910` on r44 |
| X44-0159-02, X44-0133-01 | The reserved-memory map exposes static firmware ranges. Keep the separate AMD walk cost under X44-0157-02. Reassess only if it shows a stall. | XV-014 and XV-017, `common/memory.c:1995-2020` and `common/compat/memory.c:382-407` on r44 |
| X44-0212-05 | One timestamp flag serves all guest logs. It affects formatting, not the contents of another guest's output. Patch 1004 enables timestamps. | XV-022, `tools/console/daemon/io.c:73,287,351,474` on both trees |

The reserved-memory note also covers X44-0162-02, X44-0130-04,
X43-0046-03 and the XV-032 observation at line 49. The original B1
sections retain the comparison details and proposed remedies in words.

Written with AI assistance: GPT-6.3 Astra checked the disputed source references and revised the internal decisions without manual or live testing.
