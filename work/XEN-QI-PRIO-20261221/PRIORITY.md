# Priority judgement of the 23 planned Xen items for QubesOS/qubes-issues

Lane XEN-QI-PRIO-20261221, 21 Dec 2026, Claude Opus 5.5. This is a read-only review of the 23 actionable rows of `XEN-QI-PLAN-20261221/PLAN.tsv`. For each row it checks the fact sheet against its sources, the code and the package versions, then sets the decision, kind, priority and template. Nothing was posted, edited, queued or mailed.

Result: 10 rows to file as new issues, 3 issue edits of our own issues, 10 holds and no merges. The main change from the plan is the kind of the denial-of-service items. Qubes OS does not count denial of service as a security issue, so every item whose only demonstrated effect is a crash, hang or stall becomes `bug`, and its text must say "no security impact demonstrated". Items 1, 2 and 4 keep `sec`, because a stub domain reached memory it must not reach. Item 15 keeps `sec:low` for a cross-domain address leak, and #11420 keeps `sec:mid`.

## How the grade was set

- `sec` needs a confidentiality or integrity effect across a Qubes boundary. It must be shown live, or on upstream Xen whose code is the same in Qubes by reading, with exact steps and output. Crashes, hangs, stalls and quota bypasses are denial of service ("we do *not* classify mere denial-of-service (DoS) attacks as affecting the *security*", qubes-os.org/security/xsa), so they are `bug`. Memory corruption in Xen counts as `sec`, as in the Qubes bulletins for hypervisor corruption reachable from a malicious stub domain (QSB-088, QSB-115).
- For priority, a host crash or hang that any qube's kernel can cause is `mid`. When the attacker must first compromise QEMU in a stub domain and the effect is still only denial of service, the judge goes to `low`. The rubric says such crashes are "usually mid", so the reasons for going lower are stated here. The attacker needs a second, separate exploit; Xen's own guide calls these ordinary bugs; our audit (EXP-U39) graded them `bug:low` for Qubes; and the maintainers moved 20 of our denial-of-service reports to `P: minor` by hand on 13 Dec.
- Hold when the item isn't worth a maintainer's time now. That covers four cases: Qubes isn't affected in its default setup; the only shown effect is small or wasn't observed; the evidence is a harness for a minor effect; or the thread or a closed PR already has what we would post.
- Xen's own rule matters for items 1, 2, 4, 5-01, 5-03 and 5-05. Its contributor guide (`AGENTS.md` section 5.1, xen.git staging 4d908c5ec8) says that defects needing "the privileges of a device-model or stub domain over its target domain" are not Xen security issues: "Fixing such a defect is defence in depth: worth doing, in public, as a bug". Qubes uses stub domains as an isolation boundary, so the kind here follows the Qubes threat model. The fact sheets give Xen's rule as a fact, because it decides whether an XSA will come.
- Template: `Minor bug report (Markdown template)` for every `:low` item, `Bug report (Markdown template)` for `:mid` and `:high`.

## What was checked

- Xen: depth-1 git snapshots from xenbits of staging 4d908c5ec8, stable-4.19 f671f965a5 and stable-4.22 59e7e39179. `git ls-remote` on 21 Dec showed these heads, and stable-4.20 fd2ecf4e2b and stable-4.21 5304bfb157, unchanged since the recheck. The judge read the functions named in each filed fact sheet. xenbits gitweb now answers with a bot check, so git was used instead.
- Qubes packaging: qubes-vmm-xen `release4.3` 60777e8 (4.19.6-9) and `main` 9b0525d (4.22.0-1), unchanged since the recheck, with every patch scanned for the affected files. Also qubes-linux-kernel `main`, `stable-6.18` and `stable-6.12`, unchanged, and qubes-vmm-xen-windows-pvdrivers b3a10ee (`master` and `release4.3`), with its submodule pins and tags, plus the Windows tools installer tags.
- R4.3 repositories on 21 Dec. `current`: `xen-hypervisor-4.19.6-9`, `kernel-6.18.68-1`, `kernel-latest-7.3.9-1`, `kernel-612-6.12.122-1`, `kernel-qubes-vm-6.18.68-1`, `xen-hvm-stubdom-linux-4.3.4-1`, `qubes-windows-tools-4.2.2-1`. `current-testing` adds `qubes-windows-tools-4.3.0-1`.
- Windows PV drivers: `xenvbd` cloned from xenbits (master df4cd2c55715, unchanged) to compare the `054c2e534d01` and `db1af4dede92` pins. `xenvif` master is still c042e3b5beb1. Linux master is still 87b69755cf (v7.4).
- Tracker at 583df300, published on `origin/main`. No cited file changed in the 6 newer commits, and every permalink in PRIORITY.tsv resolves at that commit.
- GitHub: the hourly snapshot (03:28 UTC) for our three issues. Anonymous API calls: #6829 (body, comments, timeline), qubes-vmm-xen-windows-pvdrivers#9, qubes-vmm-xen#229, and 11 duplicate searches on qubes-issues, open and closed. Four searches were rate-limited at first and were repeated successfully from the lab host.

## Results

| n | Decision | Tag | Template | Post | Proposed title |
|---|---|---|---|---|---|
| 1 | update | sec:high | (existing, Bug report) | issue-edit #11325 | Compromised stub domain can keep a freed page mapped and reach other qubes' memory |
| 2 | file | sec:high | Bug report | new-issue | Compromised stub domain can leave a freed page mapped in its HVM qube |
| 3 | hold | (bug:low) | - | - | - |
| 4 | file | sec:mid | Bug report | new-issue | Compromised stub domain can corrupt Xen memory through an unchecked interrupt bind |
| 5-01 | hold | (bug:low) | - | - | - |
| 5-03 | file | bug:low | Minor bug report | new-issue | Compromised stub domain can crash Xen with a zero-vector multi-MSI request |
| 5-05 | file | bug:low | Minor bug report | new-issue | Compromised stub domain can crash Xen when its qube has an MSI-only PCI device |
| 8 | file | bug:mid | Bug report | new-issue | HVM qube with two vCPUs can crash the host through the emulated PIC |
| 9 | file | bug:mid | Bug report | new-issue | Qube can stop scheduling on a host CPU with a far single-shot timer |
| 11 | file | bug:mid | Bug report | new-issue | HVM qube with a passed-through MSI-X device can crash the host |
| 12 | hold | (bug:low) | - | - | - |
| 14 | file | bug:low | Minor bug report | new-issue | PV domain can crash Xen 4.19 with a grant-table cache flush at a page offset |
| 15 | file | sec:low | Minor bug report | new-issue | PV domain can receive other domains' page-fault addresses on R4.4 with FRED |
| 23 | hold | (bug:low) | - | - | - |
| 24 | hold | (bug:low) | - | - | - |
| 32 | update | feat:low | (existing, Feature request) | issue-edit #11369 | (title unchanged) |
| 38 | hold | (sec:mid) | - | - | - |
| 41 | hold | (bug:low) | - | - | - |
| 44 | hold | (bug:low) | - | - | - |
| 45 | file | bug:low | Minor bug report | new-issue | Qube that provides a block device can crash the qube using it |
| 55 | update | sec:mid | (existing, Bug report) | issue-edit #11420 | (title unchanged) |
| 56 | hold | (bug:low) | - | - | - |
| 57 | hold | (bug:low) | - | - | - |

A tag in brackets is the grade the item would carry if it were filed later. Every proposed title passed `style_check.py --kind issue --repo QubesOS/qubes-issues` with no FAIL or WARN for the title, only INFO lines giving 57 to 82 characters before the tag. The FAILs in that run came from the placeholder body used for the check, which had no disclosure line and no security grounds, so they say nothing about the titles. No item needs an @ben-grande mention. None concerns disposables or deferred templates. The Qubes files involved are in qubes-vmm-xen, where the last 20 commits are all by Marek Marczykowski-Górecki, and in qubes-linux-kernel, mostly his as well. The rule covers new issues only anyway, so it doesn't apply to the three edits.

## Per item

### 1: freed legacy ioreq page stays mapped (update #11325, `sec:high`)

- Attacker: a compromised QEMU in the PV stub domain of an HVM qube, making five device-model calls against its own guest.
- Boundary: stub domain, through Xen's page allocator, into other qubes' memory.
- Precondition: a prior QEMU compromise; the stub domains of the default `sys-net` and `sys-usb` exist in every install, and nothing blocks the calls.
- Shown: live on nested Qubes OS 4.3.2 (`4.19.6-6`), `sys-usb` read and overwrote a marker in `sys-net`'s memory.
- Reasoning: this is the strongest item. It breaks stub-domain containment with a cross-qube read and write. The issue is ours and has no comments, so the change is an edit in place: the current packages, the fix status, Xen's rule on stub-domain defects and the Signed-off-by obstacle, fixed permalinks, a title without the `xen-hypervisor:` prefix, and the one-sentence trailer.
- Coordination: `XEN-11325-followup-mail` to the Xen security team is in the judge queue. The edit should state the report status as it is when posted.
- Fact corrections: none of substance. The lines added are listed in FACTS-1.final.md.

### 2: failed `XENMEM_acquire_resource` frees a still-mapped page (file, `sec:high`)

- Attacker: a compromised QEMU in a stub domain, making two calls on its own ioreq server.
- Boundary: stub domain, through the page allocator, into the next owner of the page.
- Precondition: as for item 1.
- Shown: on upstream Xen staging (nested in KVM), the guest's page count dropped from 32752 to 32751 while GFN `0xfeff0` stayed mapped as RAM. The Qubes 4.19.6 binary has the same path in its disassembly. Reuse wasn't tried.
- Reasoning: it is the same freed-but-mapped primitive as item 1, through a separate error path, so cross-qube access is clearly reachable. It stays separate from #11325 because the root cause is different: the rollback in `ioreq_server_alloc_pages()` versus the re-insertion in `hvm_add_ioreq_gfn()`. Xen may fix them separately. File it before the #11325 edit, so the edit can link to it.
- Fact corrections: the evidence tier now names the XTF stand-in stub domain, and the Xen guide's rule is added.
- Duplicate check: only #11325 and the closed #11327 came up.

### 3: xenstored use-after-free after `XS_RELEASE` with a stub domain (hold)

- Attacker: the kernel of an HVM qube with a stub domain, which requests a soft reset.
- Boundary: guest, into xenstored as root in dom0.
- Precondition: upstream libxl soft reset with a stub domain. On Qubes R4.3 and R4.4, the Qubes libxl patches (0612, 0618 and 1003 on `release4.3`; 0610, 0616 and 1003 on `main`) make the soft reset fail before `XS_INTRODUCE`. On Qubes the qube then only corrupts a reference count, and the use-after-free needs a concurrent destroy from dom0 or a failed stub-domain teardown.
- Shown: the use-after-free write under ASan on upstream staging nested in KVM, with three lab workarounds. One of them bypasses exactly the save-file step that fails on Qubes. Not run on Qubes.
- Reasoning: in the default Qubes configuration the chain stops before the use-after-free, and no effect on Qubes was shown. Qubes takes xenstored fixes from upstream. An issue would describe a bug that Qubes' own patches already stop, so it isn't worth a maintainer's time. The upstream report (xen-devel RFC with the end-to-end proof) stays the right channel.

### 4: `bind_pt_irq` takes the device and INTx numbers unchecked (file, `sec:mid`)

- Attacker: a compromised QEMU in the stub domain of an HVM qube with PCI passthrough.
- Boundary: stub domain, into Xen heap memory (a chosen bit cleared up to 159 bytes past the bitmap).
- Precondition: a prior QEMU compromise, PCI passthrough (the default `sys-net` and `sys-usb`), and a release build, which is what Qubes ships.
- Shown: on upstream Xen staging (release build, QEMU with emulated VT-d), bit 63 of the `hvm_irq->dpci` pointer was cleared and Xen died with a `#GP`. On Qubes it is confirmed by source and structure layout only.
- Reasoning: this is memory corruption in Xen from a stub domain, the class of QSB-088 and QSB-115, so the kind is `sec`. It is mid, not high: only a crash was shown, the primitive is a one-bit clear, it needs a QEMU compromise, and it wasn't run on Qubes. Advisory 37 still says "no security impact was demonstrated" on Qubes. The text must say the same about Qubes and name the upstream run.
- Fact corrections: the stub domain in the test was a PVH stand-in given device-model rights, while Qubes stub domains are PV. Xen's guide rule is added.
- Duplicate check: only three closed, unrelated passthrough reports.

### 5-01: VT-d multi-vector MSI overwrites another device's remapping entry (hold)

- Attacker: a compromised QEMU in a stub domain on an Intel VT-d host, sending a two-vector multi-MSI request.
- Boundary: stub domain, into the interrupt remapping entry of a dom0 device.
- Precondition: a prior QEMU compromise, Intel VT-d, and a free block of entries directly before another device's live entry.
- Shown: on the shipped `4.19.6-7` in nested Qubes, dom0's AHCI entry got the xHCI's source ID and vector.
- Reasoning: the run script (`dm01.py`) shows that dom0 rebound its own AHCI driver at a chosen moment, so that its entry landed right after the block the stub domain then freed. The layout was lab-arranged, with a trusted domain's help. The stated effect, lost interrupts for the dom0 device, follows from the VT-d rules, but the runs didn't check interrupt delivery. The proof page grades it `bug:low`, and it hasn't been reported to Xen, whose guide calls it an ordinary public bug. Not worth a maintainer's time until the overwrite is shown without dom0's help or with an observed effect. It can go to xen-devel as a public bug report.
- Fact corrections, for a later filing: "causing VT-d source-ID validation to block the victim device's interrupts" was inferred, not observed. "AMD-Vi hosts are not affected" rests on source reading only. The lab-arranged layout must be stated.

### 5-03: multi-MSI with an explicit pirq and zero vectors crashes Xen (file, `bug:low`)

- Attacker: a compromised QEMU in the stub domain of an HVM qube with an MSI device.
- Boundary: stub domain, into Xen, with a host crash.
- Precondition: a prior QEMU compromise. The stock device model never makes this request.
- Shown: on the shipped `4.19.6-7` in nested Qubes, `GENERAL PROTECTION FAULT` in `pci_enable_msi`, from the stub domain of the default `sys-net`, with an MSI-only AHCI controller the lab assigned. A rebuild with a count check returned `-EDOM`.
- Reasoning: one hypercall from a stub domain takes down the host, on the shipped binary. Denial of service only, after a second exploit, so `bug:low`.
- Fact corrections: kind and template, the "Xen security report" wording, and the device used in the test.
- Duplicate check: old, unrelated hits only.

### 5-05: MSI bind with a table address on an MSI-only device crashes Xen (file, `bug:low`)

- Attacker: a compromised QEMU in the stub domain of an HVM qube.
- Boundary: stub domain, into Xen (NULL dereference), with a host crash.
- Precondition: a prior QEMU compromise, plus an MSI-only device and an MSI-X device in the same qube. Xen sets up MSI-X table tracking only when a device with MSI-X is assigned (`pdev_msix_assign()`).
- Shown: on the shipped `4.19.6-7`, `FATAL PAGE FAULT` in `msixtbl_pt_register` at address 0, from `sys-net`'s stub domain with a lab-assigned MSI-only AHCI controller.
- Reasoning: the same class as 5-03, with an extra device precondition. Filed because the crash was shown on the shipped binary.
- Fact corrections: the precondition "as occurs on PCI-passthrough HVM qubes" was too broad and now says that the qube needs both kinds of device. The `msixtbl_pt_unregister()` side remark was removed as unshown.

### 8: vPIC poll race crashes the host (file, `bug:mid`)

- Attacker: the kernel of any 2-vCPU HVM qube (the default `sys-net` and `sys-usb`, Windows qubes).
- Boundary: guest, into Xen, with a `BUG()` and a host panic.
- Precondition: two vCPUs and an interrupt pending on the emulated PIC. The test used the emulated serial port's IRQ4.
- Shown: on upstream Xen staging release builds nested in KVM, `Xen BUG at arch/x86/hvm/vpic.c:169` in 2 of 2 runs and again on a later staging build. A locked build survived 1,000,000 iterations.
- Reasoning: a host crash that a default qube's kernel can cause is the rubric's mid. It's not `sec` (denial of service), and on Qubes it is known by source only.
- Fact corrections: "PIT or UART" became "the test used the UART". Whether Qubes HVM qubes have that serial port wasn't checked.
- Duplicate check: 0 results.

### 9: far single-shot timer stops scheduling on a host CPU (file, `bug:mid`)

- Attacker: the kernel of any qube (PV tested for the hang, HVM for reaching the overflow, PVH by source).
- Boundary: guest, into Xen's scheduling on one host CPU, which also stalls dom0 vCPUs there.
- Precondition: Xen uses the TSC-deadline timer, its default where the CPU has one.
- Shown: on an upstream release build nested in KVM, a guest pinned to that CPU got no CPU time in 40 seconds, and dom0 stopped answering in a first run.
- Reasoning: any qube can do it, so mid. Denial of service only.
- Fact corrections: "permanently" became "for the 40 seconds the test waited". PVH was not tested. The Qubes time patches don't touch `stime2tsc()`. An "am I affected" line (`TSC deadline timer enabled`) was added.
- Duplicate check: 18 unrelated hits that mention the TSC deadline timer in logs.

### 11: MSI-X descriptor race crashes the host (file, `bug:mid`)

- Attacker: root or the kernel in `sys-net` or `sys-usb` (an HVM qube with an MSI-X device and two vCPUs).
- Boundary: guest, into Xen, with a read of freed list nodes and a host crash.
- Precondition: default `sys-net` and `sys-usb`. The attacker unbinds the device's driver first.
- Shown: 3 of 3 crashes on the shipped `4.19.6-7` in nested Qubes. An RCU build ran 1,200 seconds without a crash.
- Reasoning: the attacker is a default untrusted qube, and the crash was shown on the shipped binary, so mid. Only a crash was shown, so `bug`.
- Fact corrections: kind, and that the times are harness times.
- Duplicate check: 10 unrelated hits.

### 12: MSI enable during MSI-X use leaves the next owner without MSI-X (hold)

- Attacker: the kernel of an HVM qube with a device that has MSI and MSI-X.
- Boundary: guest, into the next domain given the device, which gets no MSI-X interrupts.
- Precondition: the device is reassigned to another qube. It recovers when dom0 hands the device back to pciback.
- Shown: on the shipped `4.19.6-7` in nested Qubes, the next qube's device model got `-ENODATA` for every vector.
- Reasoning: in Qubes, a passthrough device usually goes back to the same qube (`sys-usb` or `sys-net`) when it restarts. The attacker already controls that device, and recovery is a plain rebind in dom0. The cross-domain effect is negligible for Qubes users. Our audit graded it Qubes `bug:low`.

### 14: `GNTTABOP_cache_flush` at a page offset crashes Xen 4.19 (file, `bug:low`)

- Attacker: the kernel of a PV domain (a `virt_mode=pv` qube, or a PV stub domain after a QEMU compromise).
- Boundary: guest, into Xen, with a fatal page fault and a host reset.
- Precondition: R4.3 (Xen 4.19) and a guest page that ends a RAM region followed by a page Xen doesn't map. This was shown on one VM firmware layout, and real hosts weren't checked.
- Shown: the shipped `4.19.6-9` binary crashed in a nested VM with OVMF and S3 enabled, with an Ubuntu dom0 kernel. The backport of 5642a6055c returned `-ENOSYS`.
- Reasoning: denial of service with a narrow, unverified precondition, but upstream already removed the operation on x86 in 4.21, so Qubes has a one-commit backport to take. R4.4 isn't affected.
- Fact corrections: the memory-layout precondition is narrower than "such as UEFI", dom0 in the runs wasn't the Qubes kernel, and the kind changed.
- Duplicate check: 0 results.

### 15: FRED `ERETU` fault hands a PV guest other domains' fault addresses (file, `sec:low`)

- Attacker: someone who controls the kernel of a PV domain (a PV qube, or a PV stub domain's kernel).
- Boundary: dom0 and other PV domains on the same CPU, whose page-fault addresses leak to the attacker.
- Precondition: R4.4 only (Xen 4.22) with FRED in use (default on FRED-capable AMD, opt-in on Intel).
- Shown: in Bochs with FRED, stock 4.22.0 leaked 12 dom0 addresses in 250,000 returns, and the R4.4 development hypervisor gave 64 non-zero values, all 32 recorded ones dom0 addresses.
- Reasoning: a demonstrated leak across domains, so `sec`, with every factor pointing to low: addresses only, emulator only, an unreleased branch, rare hardware and a PV kernel needed.
- Fact corrections: "after a QEMU compromise" isn't enough, since the path was triggered only from a guest kernel. The 12 addresses came from stock 4.22.0, not from the R4.4 hypervisor. The `fred=0` claim is limited to the tests that ran on R4.4.
- Duplicate check: unrelated hits only.

### 23: watch-event duplicate scan stalls xenstored for about 30 seconds (hold)

- Attacker: any qube, as a xenstore client.
- Boundary: qube, into the xenstored shared by all qubes (qube starts, device attach, qrexec setup).
- Precondition: none beyond a running qube.
- Shown: a 30.19-second stall in a harness that links the real xenstored objects. Not on a live dom0.
- Reasoning: the fix was already offered to Qubes as qubes-vmm-xen#229, and Marek closed it on 11 Dec: "We don't support xenstore live update, and relevant XSA (and other) patches are pulled via point releases". A new issue with only a harness measurement would put the same thing in front of him again. If a live dom0 run reproduces the stall, a short `bug:low` tracking issue becomes worth filing, labelled as waiting for upstream.

### 24: transaction reads of missing nodes bypass the xenstored memory quota (hold)

- Attacker: any qube.
- Boundary: qube, into dom0 memory used by xenstored.
- Precondition: open transactions.
- Shown: in a harness, about 20 MiB of heap per qube beyond the quota.
- Reasoning: availability only, a small amount of dom0 memory, harness only, and upstream fixes reach Qubes with point releases. Not worth a maintainer's time.

### 32: lazy FPU lets a qube see AVX use by the previous qube on its core (update #11369, `feat:low`)

- Attacker: an unprivileged process in any qube.
- Boundary: another qube's activity on the same core (whether AVX state was in use, not its contents).
- Precondition: R4.3's lazy switching, the default on AMD.
- Shown: on bare-metal AMD Zen 5 with the stock `4.19.6-9`, 64 of 64 covert bits and 20 of 20 passive windows. With `spec-ctrl=eager-fpu=1`, 0 of 11,152,328,511 reads, at no measurable cost.
- Reasoning: the issue is ours, so the change is an edit, not the planned comment. The AMD results answer what the body and the 16 Dec comment called unmeasured. Keep `[feat:low]`. The issue requests a change to four defaults, and the one demonstrated effect is an activity side channel that shows no data. The lazy-FPU problem alone would be `sec:low`, and that reason covers keeping the tag below the maintainers' `security` label (description skill D4.1a).
- Fact corrections: the PV results came from raw test domains, not qubes.

### 38: changing an HVM qube's net qube leaves its stub domain on the old one (hold, nothing new)

- Attacker: untrusted software in an HVM qube on its emulated network card.
- Boundary: the qube's traffic leaves through the old net qube, around a VPN or Whonix qube.
- Precondition: changing a running emulated-NIC HVM qube's net qube.
- Shown: live on bare-metal Qubes OS 4.3.2.
- Reasoning: #6829 was opened by @icequbes1, so a change would have to be a comment. It would add nothing the thread lacks. The timeline already cross-references our qubes-vmm-xen#231, qubes-vmm-xen-stubdom-linux#78 and qubes-core-admin#1029, plus two commits of the draft, and those carry the diagnosis and the bare-metal proof. The maintainers are reviewing the PRs (Marek on 16 Dec, Ben on 17 Dec). What we owe them is answers on those PRs, not a summary on the issue.

### 41: xen-netback control-ring producer index (hold)

- Attacker: the kernel of any client qube.
- Boundary: client qube, into its net qube's CPU (a `SCHED_FIFO` IRQ thread).
- Precondition: none.
- Shown: on bare metal, one bogus event cost 26.3 seconds of CPU on one of the net qube's two vCPUs, with a mainline 7.4-rc6 kernel.
- Reasoning: the proof says pings through the backend kept working (slowest 1.30 ms), so the run "does not show other traffic through the backend being disrupted". The only effect shown is CPU time, so it isn't worth a maintainer's time.

### 44: xen-netfront reads RX responses twice (hold)

- Attacker: a compromised net qube.
- Boundary: net qube, into the kernels of its client qubes.
- Precondition: a compromised `sys-net` or `sys-firewall`.
- Shown: on bare metal with a mainline kernel, the client accepted 27 fragments that end past their page.
- Reasoning: the proof's own limit is "no leak of frontend memory back to the backend and no write past the page was shown". Our earlier frontend bundle #11329 was closed after an overclaim was retracted. Filing again without a shown effect would repeat that. Hold until a run shows what happens to the out-of-page data.

### 45: xen-blkfront `BUG` from a misbehaving backend (file, `bug:low`)

- Attacker: a compromised qube that provides a block device, such as `sys-usb` with a USB drive.
- Boundary: backend qube, into the kernel of the qube using the disk (a kernel `BUG` and panic).
- Precondition: the user attaches a block device from that qube.
- Shown: on bare metal, path 1 panicked the shipped `6.18.64-1.qubes` kernel and a mainline build. Path 2 was shown on the mainline build only.
- Reasoning: a real, user-visible crash in a common workflow (USB drives from `sys-usb`), but only one qube and only availability, so `bug:low`.
- Fact corrections: "reproduced on both" applied to path 1 only.
- Duplicate check: our closed #11329 and an unrelated report.

### 55: Windows `xenvbd` live sector-size change leaks memory (update #11420, `sec:mid`)

- Attacker: a compromised qube that provides a block device to a Windows qube.
- Boundary: Windows qube memory, out to the storage qube.
- Precondition: an opt-in Windows qube with Qubes Windows Tools and a disk attached from another qube.
- Shown: live on bare metal with QWT 4.3.0-1, one 4 KiB write delivered seven extra pages, one of them from another process.
- Reasoning: a read across qubes shown live, lowered from high for the opt-in setup. The body needs the version picture. The tested 4.3.0-1 is in `current-testing`. R4.3 `current` ships 4.2.2-1, which pins an older `xenvbd` (`054c2e534d01`, from the R4.3.0 tag of the driver repository) that also re-reads the sector size but wasn't tested.
- Fact corrections: the claim that 4.2.2-1 is affected was unproven and is removed. A QWT 4.2.2-1 run on the same setup would settle it.

### 56: Windows `xenvif` trusts backend GSO headers and ring fields (hold)

- Attacker: a compromised net qube serving a Windows qube.
- Boundary: net qube, into the Windows network driver (out-of-bounds reads).
- Precondition: an opt-in Windows qube.
- Shown: a userspace harness with the driver's C functions only, not in a live Windows kernel.
- Reasoning: the maintainer's own fix series is on win-pv-devel but not applied, and Xen doesn't security-support Windows frontends against a malicious backend. A Qubes issue now could only say "wait". File a short request to update the `xenvif` pin once the series is applied upstream.

### 57: Windows `xencrsh` trusts blkif completions and VPD replies (hold)

- Attacker: a compromised block backend of a Windows qube.
- Boundary: backend, into the Windows crash-dump driver.
- Precondition: the crash-dump path against a disk backed by a qube other than dom0, which is unusual, since the system disk is dom0's.
- Shown: harness only.
- Reasoning: Marek already closed our qubes-vmm-xen-windows-pvdrivers#9, which carried this hardening, on 11 Dec (pointing to #11361), and the maintainer's patch for fix 2 is posted upstream. Not worth a maintainer's time.

## Notes for the orchestrator

- Order: file item 2 before editing #11325, so that the edit can link to it. Then file the others in this order: 8, 9, 11, 4, 15, 14, 45, 5-03, 5-05. Ten new issues on one tracker in one day is a lot. The P: minor items can be spaced out, but that is the orchestrator's call.
- #11325: keep the edit consistent with the queued follow-up mail (`XEN-11325-followup-mail`).
- Live runs that would change a hold: item 23 on a dom0 (it would become `bug:low`), item 5-01 without dom0's help or with interrupt delivery checked, item 44 showing where the out-of-page data goes, and QWT 4.2.2-1 for #11420.
- Upstream: 5-01, 5-03 and 5-05 haven't been reported to the Xen Project. Xen's guide asks for such stub-domain bugs to be posted publicly as ordinary bugs on xen-devel.
