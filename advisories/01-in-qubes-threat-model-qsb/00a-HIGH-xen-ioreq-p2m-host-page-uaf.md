# Xen 4.19: a compromised stubdomain can let its qube read and write another qube's memory

A compromised device-model stubdomain can make Xen free a page of host memory while the HVM qube it serves keeps that page mapped read-write. When Xen then gives the page to another domain, the qube can read and change what that domain stores there. In a live test on Qubes OS 4.3.2, `sys-usb` read and overwrote memory of `sys-net`. After a test helper in dom0 had placed the freed page by hand, `sys-usb` also overwrote the code of a test process in dom0, and its payload ran there as root.

The attacker must already control a device-model stubdomain, such as that of `sys-net` or `sys-usb`. The tests didn't show how a qube would take over its stubdomain, so they didn't show a complete attack from a qube to dom0.

## What to do

There is no official fix yet, and no Xen boot flag or runtime setting avoids the bug. On 21 December 2026, Xen had no fix in `staging` or in the 4.19 and 4.22 stable branches, and no Xen advisory through XSA-552 covered this bug ([upstream status](../UPSTREAM-STATUS.md)). Don't disable stubdomains: QEMU would then run in dom0, which is worse. This page has a patch for Xen 4.19.6-6, tested by booting the patched Xen in Qubes OS 4.3.2 inside a KVM virtual machine.

### Am I affected?

This read-only check in dom0 shows the Xen version and the stubdomains in use:

```bash
rpm -q xen-hypervisor xen-hvm-stubdom-linux
xl info | grep -E 'xen_major|xen_minor|xen_extra|virt_caps'
xl list | grep -E 'sys-net|sys-usb|-dm'
```

The check tells you the version, not whether you are safe. `xen-hypervisor-4.19.6-6` was tested and is affected. The updates after it, up to `4.19.6-9`, change Xen only to fix other advisories:

| Xen package | Adds | Qubes bulletin |
|---|---|---|
| `4.19.6-7` | XSA-543 | QSB-126 |
| `4.19.6-8` | XSA-537 and XSA-538 | QSB-130 |
| `4.19.6-9` | XSA-552 | QSB-131 |

None of them changes the ioreq code, so by source reading they are affected too. The domains whose names end in `-dm` are the stubdomains.

No advisory in this repository is an official Qubes Security Bulletin or Xen Security Advisory.

| At a glance | Details |
|---|---|
| Affected | Xen `4.19.6-6` in Qubes OS 4.3.2, tested live. The later updates `4.19.6-7` to `4.19.6-9` don't change the ioreq code. Upstream `staging` and `stable-4.17..4.22` were still unpatched in a source check on 10 December 2026. |
| Upstream status, checked 21 December 2026 | [qubes-issues#11325][issue] is open. No [Xen advisory][xsalist] covers this bug. A source check found no fix in Xen. The Qubes maintainers said they will apply the official Xen patch when it is available. |
| Tested patch | [`11325-xen-419-ioreq-p2m-uaf.patch`][patch], with the test in [Trace 33][trace33]. |
| Rating in this repository | HIGH |

## Who is affected, and why it is in the threat model

In a default Qubes OS 4.3.2 installation, `sys-net` and `sys-usb` are HVM qubes, because a network card or a USB controller is passed through to them. Each one has its own Linux PV stubdomain that runs the QEMU device model, named `sys-net-dm` and `sys-usb-dm`. Qubes OS puts QEMU there so that even a compromised stubdomain can't reach memory that belongs to Xen, dom0 or other qubes.

This bug breaks that boundary inside Xen. It crosses from a device-model stubdomain to the hypervisor and to host memory, and every default installation has that boundary. So the bug is inside the Qubes threat model, and in the assessment of this repository it is a candidate for a Xen advisory and a Qubes bulletin.

## What was shown, and what was not

A test helper in dom0 assisted the live demonstration of code execution in dom0. It is not a finished, standalone exploit. In that run dom0 selected the reclaimed page on purpose and supplied the executable victim process. An unassisted attack needs two more things, and neither was demonstrated: a way from the qube into its stubdomain, and page placement and target discovery done by the attacker alone.

| Step of a full attack | State of the evidence |
|---|---|
| 1. The attacker has root or kernel control of `sys-usb` or `sys-net`. | Required. This is the starting point. |
| 2. The qube corrupts memory of QEMU in its stubdomain. | Not demonstrated in a live Xen stubdomain. The earlier claims for this step are [retracted][retracted00b]. |
| 3. The qube gets reliable code execution in QEMU. | Not demonstrated. This is the main remaining hurdle. |
| 4. The compromised stubdomain triggers the Xen bug. | Shown live from the real `sys-usb-dm` (`STUBDOM_UAF_RC=0`). The stubdomain needs five hypercalls for it. |
| 5. The qube reads and writes a page that now belongs to another qube. | Shown live between `sys-usb` and `sys-net`, and verified independently from dom0. |
| 6. Code of the attacker runs in dom0. | Shown live only with help from dom0, in a test process. Unassisted grooming of physical pages and target discovery remain separate work. |

Two notes on steps 2 and 3. [Advisory 46](../02-outside-threat-model-worth-fixing/46-MEDIUM-qemu-902-stubdom-stdvga-cve-ide-uas-xhci-and-scsi-hardening.md) later reproduced out-of-bounds writes in the `std VGA` device model. They are `CVE-2026-17516` and `CVE-2026-77913`. The run used a real ASan build of `qemu-system-i386` under `qtest`. That was still not a run inside a live Xen stubdomain, and no code execution in a stubdomain was demonstrated. QEMU runs as UID 0 in the stubdomain, and its `spawn=deny` seccomp filter does not block `DM_OP` ioctls issued from inside the process.

Earlier versions of this report claimed an impact for two findings in the stubdomain: in the dirty bitmap of QEMU and in the double buffer of the GUI agent. They also suggested `video-model none` as a workaround. Neither the impact nor the workaround was ever validated on a patched, running Qubes stubdomain. Don't change and restart `sys-net` or `sys-usb` on the strength of that source-only suggestion. The tests showed no complete chain from an HVM qube through its stubdomain to the host. The [correction note](../../verification/maintainer-triage/2026-12-02-qemu-and-frontends-correction.md) gives the exact limits of that evidence.

## How the bug works

A device model talks to Xen through an ioreq server. The older interface places the ioreq page of the server at a guest frame number (GFN) inside the HVM. Five hypercalls from the stubdomain, in this order, leave that page freed but still mapped:

1. `XEN_DMOP_create_ioreq_server` creates the server. The live call returned `rc=0` with `ioservid=1`.
2. `XEN_DMOP_set_ioreq_server_state(enabled=1)` enables the server before any page is mapped. The live call returned `rc=0`. Xen runs `hvm_remove_ioreq_gfn()` here, which does nothing because `iorp->gfn == INVALID_GFN`. Then `s->enabled` becomes `true`.
3. `XEN_DMOP_get_ioreq_server_info` maps the page. It returned `rc=0` with `ioreq_gfn=0xfeff0`. `ioreq_server_get_info()` allows the mapping on a server that is already enabled, and calls `prepare_ring_for_helper()`. The page now has `count_info = PGC_allocated | 2`. GFN `0xfeff0` stays mapped as `p2m_ram_rw` in the P2M of the HVM.
4. `XENMEM_decrease_reservation(ioreq_gfn=0xfeff0)` gives the page back. The live call returned `rc=1`. A stubdomain may issue this call on its target, under the rule `XSM_TARGET -> XSM_DM_PRIV` in `xen/include/xsm/dummy.h:84-95`. The call removes `0xfeff0` from the P2M and clears `PGC_allocated`. The count in `count_info` drops from 2 to 1.
5. `XEN_DMOP_destroy_ioreq_server` destroys the server. The live call returned `rc=0`. Its first part, `ioreq_server_disable(s)`, calls `hvm_add_ioreq_gfn()`. That function calls `p2m_add_page(d, 0xfeff0, mfn, 0, p2m_ram_rw)` unconditionally. The page is no longer allocated (`PGC_allocated == 0`), yet it is back in the EPT or NPT tables and the IOMMU tables of the HVM. The second part, `ioreq_server_deinit(s)`, calls `destroy_ring_for_helper()`. That ends in `put_page_and_type()`, and `count_info` drops from 1 to 0. `free_domheap_page()` then returns the page to the global free page allocator of Xen. `P2M[0xfeff0]` is still live and writable by hardware in the running HVM qube.

The two calls of steps 3 and 4 can't be disabled by a boot option. `CONFIG_XSM` is not compiled into the Qubes package `xen-hypervisor-4.19.6-6`, so an XSM policy can't block them either.

The order matters. Earlier notes gave the order `create -> get_info -> decrease -> enable -> destroy`. That order is not the working live path. It crashes the target domain, and that crash must not be described as proof of the use-after-free. An earlier `dom0-panic.log` is not evidence for this bug either, and this page does not cite it. A test helper named checkmap caused it by passing a non-privcmd VMA to `IOCTL_PRIVCMD_MMAP` (`arch/x86/xen/mmu_pv.c:2503`).

The Xen code involved:

- `xen/arch/x86/hvm/ioreq.c:135-200`
- `xen/common/ioreq.c:702-789`
- `xen/common/memory.c:377-416, 1422`
- `xen/arch/x86/mm/p2m.c:523-752`
- `xen/common/page_alloc.c:2520-2576`
- `xen/include/xsm/dummy.h:84-95`

## Evidence from the live run

The full console and Xen logs are in [`23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt`](../../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt) (Trace 23).

| Tested on | Version |
|---|---|
| Environment | Qubes OS 4.3.2 running nested inside a KVM virtual machine, as the header of Trace 23 states. The trace does not record whether KSM was on. |
| Repositories | `latest + security-testing` |
| Xen package | `xen-hypervisor-4.19.6-6.fc41.x86_64`: Xen `4.19.6`, commit `b359f28`, with XSA-515, XSA-523 and XSA-535 applied |
| dom0 kernel | `kernel-6.18.64-1.qubes.fc41.x86_64` |

### The trigger runs inside the real stubdomain

The trigger ran as root inside the real `sys-usb-dm`. Its target was `sys-usb`, which had domain ID 3 (`domid=3`):

```text
# /tmp/m501_remote uaf 3
create       rc=0
ioservid=1
enable       rc=0
get_info     rc=0
ioreq_gfn=0xfeff0
decrease     rc=1
destroy      rc=0
M5-01 alternate sequence completed target=3 stale_gfn=0xfeff0
STUBDOM_UAF_RC=0
```

### One qube reads and overwrites memory of another

Xen then reallocated the freed machine frame (MFN) to `sys-net`, which had `domid=1`. Both qubes now mapped the same frame. `sys-net` had it at GFN `0x18000`. `sys-usb` still had it at the stale GFN `0xfeff0`.

`sys-usb` read through its stale physical address `0xfeff0000`. It found the marker `0x13572468deadbeef` in the memory of `sys-net`. It then overwrote the marker with `0xfeedfacecafebeef`. A read of GFN `0x18000` of `sys-net` from dom0 confirmed the new value independently:

```text
M501_MEM: address=0xfeff0000 before0=0x13572468deadbeef
M501_MEM: address=0xfeff0000 wrote=0xfeedfacecafebeef readback=0xfeedfacecafebeef
map target=1 gfn=0x18000 ... rc=0
read[0]=0xfeedfacecafebeef
```

### With help from dom0, a write from the qube runs code in a dom0 process

The stubdomain triggered the bug on `sys-usb` again, with the same stale GFN (`stale_gfn=0xfeff0`). Then dom0 populated one page at PFN `0x100000`, which received the freed MFN `0x56e1b7`. That page was mapped into a test-only executable victim process in dom0, whose code returned `0` at first.

From inside `sys-usb`, a 144-byte syscall payload was written to the stale physical address `0xfeff0000`. It overwrote that live dom0 code page in place. The victim process then returned `0x1337` and created a marker file under `/root` as root:

```text
M501_RCE: before=0xc3c3c3c3c3c3c031 payload_bytes=144
M501_RCE: after=0xff9cbf00000101b8 expected=0xff9cbf00000101b8
EXECVICTIM_RCE_RETURN pid=5765 iteration=52850 rc=0x1337
-rw------- 1 root root 45 Dec  2 13:14 /root/m501-rce/RCE_PROOF
M5-01 stale-HVM write reached dom0 userspace
```

## The fix

[`11325-xen-419-ioreq-p2m-uaf.patch`](../../patches/verified/xen-qemu/11325-xen-419-ioreq-p2m-uaf.patch) is a standalone patch for Xen 4.19.6-6. It changes two places:

1. `ioreq_server_get_info()` in `xen/common/ioreq.c` now refuses to map the legacy GFN into a server that is already enabled. It rejects `s->enabled && !s->ioreq.page` with `-EBUSY`.
2. `hvm_remove_ioreq_gfn()` and `hvm_add_ioreq_gfn()` now record that the page was removed. The new field for this is `iorp->p2m_removed`. Before either one removes or re-inserts `iorp->gfn`, it verifies three conditions:
   - the entry is RAM: `p2m_is_ram(p2mt)`
   - the frame is still the ioreq page: `mfn_eq(mfn, page_to_mfn(iorp->page))`
   - the page is still allocated: `(iorp->page->count_info & PGC_allocated)`

| Check of the fix | Result |
|---|---|
| Build | Compiled into the Qubes R4.3 `xen.gz` and `xen.efi` with `-Werror` ([build log][buildlog]). |
| Sanitizer run on the real source | ASan `exit=1 -> 0` ([log][asanlog]). |
| Live boot test | The patched Xen booted in an isolated copy-on-write clone of the KVM virtual machine with Qubes OS 4.3.2. In [Trace 33][trace33] the probe found no stale mapping on paths A, B1 and B2 of the test: `PROBE_MAPPED=0` from dom0 and from both stubdomains. |
| Apply check | `git apply --check` passes on the Xen 4.19 source checkout of this audit. |
| Model outside Xen | [`verify_xen_fixes.c`][harness] under ASan and UBSan: `heap-use-after-free WRITE` before the fix, a clean pass after it ([Trace 18][trace18]). |

Use this patch, not the earlier snapshot [`01-xen-419-ioreq-p2m-uaf.patch`](../../patches/fourth-pass/01-xen-419-ioreq-p2m-uaf.patch), which was never built.

For upstream Xen there is a reference diff against `staging`: [`staging-01-ioreq-p2m-uaf.diff`](../../patches/verified/xen-upstream-staging/staging-01-ioreq-p2m-uaf.diff). It builds with `-Werror` for x86_64 and arm64. The [eligibility ledger](../../verification/verified-patches/xen-upstream-staging-2026-12-10.md) lists what was sent upstream.

## Upstream history

- 2 December 2026: upstream Xen `staging` was checked and found unpatched. The check read four of the files listed above, all except `page_alloc.c` and `dummy.h`.
- 2 December 2026: this audit opened [qubes-issues#11325][issue] and reported the bug privately to the Xen security team at `security@xenproject.org`.
- 10 December 2026: the audit sent the Xen security team a follow-up with the boot test of the fix and the `staging` reference diff, with no embargo requested.
- 10 December 2026: upstream was re-checked and was still unpatched. The check covered xen.git `staging` at `0bb2cc5cde1d`. It also covered the branches `stable-4.17..4.22`.
- 10 December 2026: this audit opened [`qubes-vmm-xen#227`](https://github.com/QubesOS/qubes-vmm-xen/pull/227). marmarek closed it the same day: "For stuff like this, we will apply the official patch when available."
- 11 December 2026: this audit opened [`qubes-vmm-xen#228`](https://github.com/QubesOS/qubes-vmm-xen/pull/228) with the same fix, which repeated a submission he had declined.
- 11 December 2026: the fix was posted publicly to xen-devel as `[RFC PATCH] x86/ioreq: prevent mapping freed page into guest P2M` ([list archive](https://lore.kernel.org/all/179702194587.2145632.16535361742872397876@proton.me/)). That did not follow this repository's own [Xen submission notes](../../verification/verified-patches/xen-upstream-staging-2026-12-10.md), which say unfixed vulnerabilities go to the Xen security team rather than xen-devel.
- 12 December 2026: this audit closed `qubes-vmm-xen#228` with an apology ([comment](https://github.com/QubesOS/qubes-vmm-xen/pull/228#issuecomment-7646967866)).
- 12 December 2026: this page was renamed from `00a-CRITICAL` to `00a-HIGH`.
- 12 December 2026: a source check found that upstream commit `1c07278d90` does not fix the bug. That commit is "xen/mm: refuse to deal with special pages in `guest_remove_page()`". Legacy ioreq GFN pages are ordinary guest RAM, not special pages, so `guest_remove_page()` still accepts them. `staging` `fd1959f8f6` was still unfixed. See the [Xen re-check](../../verification/xen-recheck-2026-12-12/README.md).
- 15 December 2026: Qubes published QSB-130 with Xen `4.19.6-8`, for XSA-537 and XSA-538, and QSB-131 with Xen `4.19.6-9`, for XSA-552. Neither update changes the ioreq code.
- 20 December 2026: Xen `4.19.6-9` reached the stable repository of R4.3.
- 21 December 2026: the audit asked the Xen security team whether anyone handles the report and whether an advisory is planned. The team had answered neither earlier mail.
- 21 December 2026: this audit opened [qubes-issues#11435](https://github.com/QubesOS/qubes-issues/issues/11435) for a second ioreq bug with the same effect, through a failed `XENMEM_acquire_resource`. The patch on this page doesn't fix it.

## Code execution: what was checked

The analysis found no way to redirect a branch inside Xen through this bug. The risk is the write access to the freed page. Code execution was shown only in a victim process that the test had set up in dom0 for it. The analysis classifies the bug as Class D, its class for a page shared across domains before a fix and closed after it.

| Question | Answer |
|---|---|
| Can the freed page redirect a branch inside Xen, on the ioreq path? | Not demonstrated. That code has 0 indirect calls or jumps and 0 function pointers. |
| Could the heap of Xen itself reuse the freed page? | Not tested. A hypervisor compromise before the fix can't be excluded. |
| Can the qube steer code in a victim domain? | Live only with help: in Trace 23 a test helper in dom0 mapped the freed page into an executable victim process. The standalone C model shows the same for a page reassigned to victim code or a victim callback. No unassisted run was shown. |
| And after the patch? | No stale mapping is left: `PROBE_MAPPED = 0` live, `PC_CONTROLLED = 0` in the models. |

<details>
<summary>How each answer was reached</summary>

The first answer comes from disassembling all 11 `ioreq` lifecycle symbols in `xen-syms`, which are `823` instructions. They contain `0` dynamic indirect calls or jumps. `struct ioreq_server` and `struct ioreq_page` were inspected through DWARF with `pahole -E` and hold `0` function pointers. The proof records this as `PRE_FIX_RING_MINUS_1_HYPERVISOR_RIP_CONTROLLED = 0`, for the `ioreq` path itself.

The second answer is a limit of the proof. On x86 Xen without `SEPARATE_XENHEAP`, `alloc_xenheap_pages()` draws from the same free heap pool. That pool includes `struct vcpu` pages with embedded timer callbacks. Reuse of the freed page by the heap of Xen itself was not tested. Proof 19 models that path as reaching a Xen `vcpu` timer callback before the fix. It was not tested on a live hypervisor.

The third answer has a live part and a model part. Before the fix, the five hypercalls left a freed page of physical RAM mapped writable (`p2m_ram_rw`) at GFN `0xfeff0` in the paired HVM qube. In the live run of Trace 23, a test helper in dom0 mapped that page into an executable victim process, and a write from the qube through `0xfeff0` changed the code of that process. The standalone model `test_pc_11325_xen_ioreq.c` reassigns the freed page to victim code or a victim callback instead, and records `canary_hits = 1, PC_CONTROLLED = 1`. An unassisted chain from a qube through a stubdomain to dom0 was not demonstrated.

The fourth answer has a live part and a model part. The booted `xen.gz` with the patch records `PROBE_MAPPED = 0` in [Trace 33](../../traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt). The standalone models report `-EFAULT`, `canary_hits = 0` and `PC_CONTROLLED = 0`. They are `test_pc_11325_xen_ioreq.c` on `Paths A, B1, B2, B3`, and [Proof 17e](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md) for the mechanisms `M6` and `M12`.

</details>

The [proof notes](../../verification/pc-control-proofs/proofs/lane-02-11325-xen-ioreq.md) for this bug come with a [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-02-11325-xen-ioreq.json). The [proof index](../../verification/pc-control-proofs/README.md) has the matrix of unusual mechanisms `M1` to `M12`. [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt) is the recorded run.

A [second proof](../../verification/pc-control-proofs/proofs/lane-19-chain-hvm-stubdom-xen-dom0.md) models the whole three-hop chain ([Trace 47](../../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt)). It starts from QEMU callbacks in the stubdomain (`piix3-ide`, `lsi53c895a`) and goes through this bug. It ends in callback pages of a victim domain and in `vcpu` timer structures on x86 `!SEPARATE_XENHEAP`. The model verifies that the Xen patch closes this bug against any compromised stubdomain (`PC_CONTROLLED = 0`). In the same model, the QEMU fixes remove the modeled first-stage device bugs.

To run the proof from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-02-11325-xen-ioreq/tests/run_test.py
```

## References

| Item | Where |
|---|---|
| Live run | [Trace 23][trace23] ([`.cast`][cast23]) |
| Sanitizer run of the model | [Trace 18][trace18] ([`.cast`][cast18]) |
| Test of the fix | [Trace 33][trace33] |
| Defensive test | [`verify_xen_fixes.c`][harness] |
| First report of the finding | [hunt result][hunt] |
| Hostile review | [verdict][verdict] |
| Ledger | [fourth-pass ledger][ledger] |

The verdict of the hostile review is `CONFIRMED_CRITICAL_GUEST_TO_HOST`. A content filter stopped its model run, so the review was finished by reading the source and by the live run. This repository rates the finding HIGH, for the reasons given under "What was shown, and what was not".

[issue]: https://github.com/QubesOS/qubes-issues/issues/11325
[xsalist]: https://xenbits.xen.org/xsa/
[patch]: ../../patches/verified/xen-qemu/11325-xen-419-ioreq-p2m-uaf.patch
[trace33]: ../../traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt
[trace23]: ../../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt
[cast23]: ../../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.cast
[trace18]: ../../traces/18-asan-xen-419-ring-minus-1-ioreq-grant-vcpu-compat-emul.txt
[cast18]: ../../traces/18-asan-xen-419-ring-minus-1-ioreq-grant-vcpu-compat-emul.cast
[retracted00b]: ../retracted/RETRACTED-00b-CRITICAL-qemu-stubdom-vram-overflow-and-mapcache-uaf.md
[buildlog]: ../../verification/verified-patches/xen-qemu/build-xen-hypervisor.log
[asanlog]: ../../verification/verified-patches/xen-qemu/asan-11325-ioreq-p2m-uaf.log
[harness]: ../../reproducers/fourth-pass/xen-419-ring-minus-1/verify_xen_fixes.c
[hunt]: ../../verification/adversarial-review/fourth-pass/w1-m5-xen-hypervisor-result.json
[verdict]: ../../verification/adversarial-review/fourth-pass/v-w1-m5-xen-verdict.json
[ledger]: ../../verification/adversarial-review/09-fourth-pass-memory-corruption-ledger.md

Models used: finding by Gemini 4 Neon, text by Claude Fable 5.2, with edits by Claude Opus 5.5. The [fourth-pass ledger](../../verification/adversarial-review/09-fourth-pass-memory-corruption-ledger.md) has the details of the verification. GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed the text.
