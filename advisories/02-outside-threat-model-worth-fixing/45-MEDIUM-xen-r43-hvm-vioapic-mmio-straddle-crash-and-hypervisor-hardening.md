# <a name="a-compromised-hvm-qube-can-crash-the-whole-computer-through-xens-emulated-io-apic-plus-18-more-xen-419-hardening-fixes--outside-the-qubes-security-bulletin-bar"></a>A compromised HVM qube can crash the whole computer through Xen's emulated IO-APIC, plus 18 more Xen 4.19 hardening fixes

If the kernel inside one of your HVM qubes is compromised, it can make the Xen 4.19 hypervisor follow a NULL pointer and stop the whole computer with every qube on it. This affects `sys-net` and `sys-usb` by default, plus Windows and other HVM qubes. An isolated nested Xen 4.19.6 test, not a real Qubes desktop, showed only a crash: no data was read or changed. Upstream Xen fixed it in XSA-549 on 11 December 2026, but no Qubes package carried that fix when last checked, on 16 December 2026, and qubes with PCI devices or Windows have no run-time workaround ([Workaround](#immediate-workaround)).

This is not a security vulnerability under the Qubes threat model. Qubes' [XSA tracker][xsa] does not count mere denial of service as affecting the security of Qubes OS, and the only outcome found is a fatal fault at `NULL + 0x18`: no privilege gain, no controlled memory write, no data leak. It is still worth fixing quickly: on Xen's own scale, a guest that can crash the host is XSA material, and the attacker here is a qube that Qubes treats as untrusted (`sys-net`, `sys-usb`). Patch `0013` matches a Qubes bulletin class but falls below the bar only because it wasn't triggered on a running hypervisor ([below](#why-this-is-not-a-qubes-security-bulletin)).

| Status | 18 December 2026 |
|---|---|
| Severity | HIGH upstream: a guest-to-host denial of service of the Xen XSA class. The filename retains MEDIUM to preserve links. |
| Threat model | Outside the QSB bar: Qubes doesn't count denial of service as a security issue. `0013` stays below the bar only because it wasn't triggered live. |
| Shown by | Live nested Xen 4.19.6, sanitizer testing, fuzzing and release disassembly. No real Qubes dom0. |
| Upstream | Fixed by XSA-549 on 11 December 2026. No Qubes package carried it at the last check. |
| Fix | XSA-549 upstream, and patch `0012` of this repository's series |
| Workaround | None at run time for qubes with PCI devices and Windows qubes; Linux HVM qubes without PCI devices can switch to PVH |

## <a name="what-goes-wrong-in-plain-english"></a>What goes wrong

Xen checks whether the entire access fits in the emulated IO-APIC's 256-byte address window. A repeated ("`rep`") memory access can start inside that window and run past its end.

Xen marks the guest as crashed, but `hvm_mmio_accept()` still accepts the access, so Xen sends every step to the IO-APIC emulator. Beyond the window, the emulator finds no IO-APIC and uses the NULL pointer anyway. The only guard is an `ASSERT`, which release builds, including the one Qubes ships, leave out.

The read or write at `NULL + 0x18` always faults fatally because that address is unmapped while Xen runs an HVM guest.

Only **HVM** qube kernels can trigger it because only HVM qubes have an emulated IO-APIC.  **PVH qubes** (normal AppVMs such as `work` or `personal`, `sys-firewall`, `sys-whonix`) **cannot reach it.**

## <a name="the-fix-patch-0012"></a>The fix

XSA-549 (CVE-2026-142566, `staging` `0822fd6794`, `stable-4.19` `37d0932fff`) fixes the bug upstream. It refuses the straddling access instead of crashing the guest, so prefer it over this repository's patch `0012`, which still crashes the guest. The extra NULL checks in `0012` are optional hardening. The nested test used `0012`, not XSA-549. The [XSA mapping](../../verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md) has the details.

Patch `0012` makes `hvm_mmio_accept()` return "not accepted" right after it crashes the guest, so the access never reaches the IO-APIC emulator. `vioapic_read()` and `vioapic_write()` also reject accesses at run time if no IO-APIC was found. A hostile review removed the draft's `ASSERT_UNREACHABLE()`. On a debug build, a PVH dom0 with two IO-APICs on the same 4 KiB page can legitimately land in the gap between them, and the first draft would have stopped Xen there (test `t12-c6-qa`: `SIGABRT` with the draft, pass with the refined patch).

Another hostile review traced what happens after the fix when a device model (an "ioreq server") also covers the address. The rejected access is never forwarded half-finished, because Xen refuses to send requests for a guest that is already shutting down. That part was checked by reading the source, not by a test.

## <a name="evidence-kept-separate-by-kind"></a>Evidence, kept separate by kind

The live run used a nested Xen 4.19.6 (release build, Qubes R4.3 configuration) inside QEMU/KVM with 2 CPUs, and an unprivileged HVM guest `dom1`. Before the fix, Xen marked `dom1` crashed (`intercept.c:38`), then continued into `vioapic_write+0x90` and stopped with `FATAL PAGE FAULT`, `cr2 = 0x18`, and the whole machine halted. After the fix, `dom1` crashed (`intercept.c:39`, flags `0x30106`, shutdown reason 3 = `SHUTDOWN_crash`), and Xen and dom0 kept running ([Trace 40](../../traces/40-nested-xen-419-hvm-mmio-straddle-vioapic-pre-and-post.txt)). One reviewer repeated the post-fix run on its own rebuild. The run had help from the test set-up: a small custom PVH dom0 created the guest with raw hypercalls, without libxl, a stubdomain QEMU or a real Qubes dom0.

ASan/UBSan test `t11` runs unmodified Xen source in user space with the release configuration. Before the fix it failed with 3 crashes (forward and reverse `rep stos`, and a `rep movs` read). After the fix it passed 4 of 4 cases, with 0 sanitizer reports.

The `stdvga` libFuzzer harness (`stdvga.c` + `intercept.c` + `ioreq.c`) found the bug. It stopped at input 6,107 with "MMIO handler called with a start address it did not accept". After the fix, the crash input replays cleanly, and a 30 s run did 1,024,742 executions with 0 crashes.

In the release disassembly (`objdump`), `hvm_mmio_accept.cold` returned 1 after `__domain_crash`, and `vioapic_write+0x90` is `mov %ebx,0x18(%rcx)` with `rcx = 0`. After the fix, the function returns 0, and `vioapic_write` returns early without the store.

 The test harness prints `[dom0-c6] PASS … Xen hypervisor ALIVE!` in the **pre-fix** log too, because dom0 printed it on one CPU while the other CPU was already faulting.  Xen panicked only before the fix. The post-fix run powered off soon after it saw the guest crash; a longer wait would make the comparison stronger.

## <a name="why-this-is-not-a-qubes-security-bulletin"></a>Why this is not a Qubes Security Bulletin

Qubes' own XSA tracker says: *"we do not classify mere denial-of-service (DoS) attacks as affecting the security of Qubes OS"* ([qubes-os.org/security/xsa](https://www.qubes-os.org/security/xsa/)). XSA-463, a guest-triggered hang in Xen's HVM `stdvga` emulation, was marked "not affecting Qubes" for that reason. The only outcome found here is a fatal fault at `NULL + 0x18`, with no privilege gain, no controlled memory write and no data leak, and it was demonstrated in a nested test machine, not on a real Qubes system.

This rule applies only to `0012`, `0001`, `0002`, `0003` and `0014`. **`0013` is different:** it is the same bug class as XSA-491 / QSB-115, an unsynchronised list walk on a guest I/O path while the device model changes the list, for which Qubes did issue a bulletin. It stays outside folder `01` **only because it was not triggered live**, so no security impact was demonstrated. The denial-of-service policy does not apply.

The closest Qubes bulletins for `0013`, the MSI-X table race in `sys-net` and `sys-usb`, are [QSB-103](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-103-2024.txt) (XSA-458), [QSB-075](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-075-2022.txt) (XSA-395) and [QSB-115](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-115-2026.txt) (XSA-491). For `0014`, cache-attribute pinning by a stubdomain, it is [QSB-088](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-088-2023.txt) (XSA-428, the same interface). The IO-APIC crash `0012` has no matching bulletin.

## <a name="the-other-17-xen-fixes-in-the-same-series"></a>Other Xen fixes in the series

The first 18 patches apply with `git am --whitespace=error` on Xen 4.19.6 with the Qubes R4.3 patch queue (`vmm-xen` `v4.19.6-7`) and this project's earlier verified Xen patches, and the hypervisor and `xenstored` build with `-Werror`. "Source-bound" means that the unmodified Xen function runs inside a user-space test under sanitizers; it is not a run of Xen.

### Fixes a guest or stubdomain can reach

Patch `0001` fixes a race between two HVM vCPUs on the emulated interrupt controller (PIC) that can make Xen hit `BUG_ON` and halt the host. It needs the kernel of an HVM qube with at least 2 vCPUs, and `sys-net` and `sys-usb` each have 2 by default. Setting `qvm-prefs <qube> vcpus 1` removes the race by construction (untested). A forced-order user-space harness around the unmodified `vpic.c` hit `BUG_ON` before the fix and passed after it, and the release disassembly shows the unlocked read-modify-write. The race window is 7 instructions wide. In later runs under KVM, a release build of upstream Xen staging hit `Xen BUG at arch/x86/hvm/vpic.c:169` and panicked ([proof][kits]). A build that tests and clears the poll flag under the vPIC lock survived 1,000,000 race iterations. Qubes OS itself was checked only in the source. On 21 December 2026 the audit opened and closed [qubes-issues#11438][i11438] as not planned because Qubes OS treats a host crash as denial of service.

Patch `0002` stops a guest kernel in 32-bit mode from making Xen print one `(XEN)` console line per hypercall without any rate limit (`XSA-141`/`XSA-152` class), which reaches dom0's `hypervisor.log` through `xenconsoled`. The kernel of **every default Qubes PVH and HVM qube** can reach it. Live in nested Xen, 2,000 hypercalls gave 2,000 lines before the fix and 0 after. The caller was the test machine's own 32-bit PVH dom0, not an unprivileged guest, and the growth of a real dom0's `hypervisor.log` and the behaviour of logrotate were not measured.

Patch `0003` stops the same kind of unlimited console message from the old `xenoprof` interface, a case XSA-152 missed. Only PV guests can reach it: on Qubes, an already compromised device-model stubdomain. Live in nested Xen, it went from 2,000 lines to 0 (with a PV dom0 caller). Better still, build Xen with `CONFIG_XENOPROF=n`; upstream deleted `xenoprof`.

For `0002` and `0003`, the optional Xen command-line setting `loglvl=warning/info` rate-limits informational hypervisor messages (verified only in nested Xen). On the unpatched binary, the same 2,000 hypercalls then produced 0 lines (`0002`) and 1 line (`0003`). It also rate-limits other informational hypervisor messages.

Patch `0004` fixes a timer check that reads one element past a two-element array, which an HVM guest kernel can reach. UBSan showed it on the function cut verbatim from `vpt.c`. **No security impact demonstrated.**

Patch `0013` fixes the emulation of the interrupt (MSI-X) table, which could walk a freed `pdev->msi_list` entry: `list_del()` writes `LIST_POISON1` and `xfree()` frees it, a Ring -1 hypervisor use-after-free or host crash. In Qubes release builds, where `ASSERT(msi_desc == desc->msi_desc)` is compiled out, a raced IRQ reallocation could also let `msixtbl_write()` mask another device's physical MSI-X vector. It needs an HVM qube with a passed-through MSI-X device (`sys-net`, `sys-usb`) and a narrow teardown race. Only a source-bound ASan/UBSan race test showed it (2 failures → 0). **Not triggered live.**

Patch `0014` backports upstream commit `d63b2c60f7` by Jan Beulich. A compromised device-model stubdomain could pin uncachable memory types on qubes without passthrough and force all-CPU cache flushes (`WBINVD`), even for refused requests. A source-bound ASan/UBSan test covers it, and both reviews restored the upstream author, date and `Signed-off-by`. The mitigation is partial on 4.19 because `memory_type_changed()` lacks newer upstream conditions. The extra `if ( rc ) return rc;` here also closes an error-path all-pCPU `WBINVD` flood on `-EBUSY`/`-ENOSPC` failures for passthrough domains, which upstream `d63b2c60f7` left open.

### Boot-time decompressors

Patch `0005` backports upstream `5b1185cf26` ("unlzma: avoid UB shift", Jan Beulich), for boot-time decompression of dom0's own files only.

Patches `0006`–`0009` and `0011` fix the LZMA, bzip2 and LZ4 decompressors that Xen uses at boot, which read or write outside their buffers on crafted input. These include a bzip2 heap write overflow and an LZ4 multi-chunk write overflow. They are **not reachable by a guest on Qubes R4.3**: they only see dom0's own kernel and initramfs, and the Linux build of `libxenguest` uses system libraries and is byte-identical before and after. libFuzzer with ASan on the unmodified files crashed before and rejected the input after, and byte-for-byte round-trip tests of valid streams pass. Patch `0019`, added to the series later, makes `bunzip2` stop at the end of the input in its Huffman loop and avoids a 31/32-bit shift that is undefined behaviour.  This is hardening, not "decompression is now memory-safe": `unlzma()` and `bunzip2()` still trust the caller to pass a large enough output buffer, by design, and the only input on Qubes is dom0's own kernel image.

### xenstored

Patch `0010` stops `xenstored` from logging false "corruption detected … Missing domain" reports and re-checking the store when an HVM qube dies while its stubdomain lives on. **It is a regression from this project's own earlier `xenstored` patch, not an upstream bug.** The fix also covers delayed live-update requests and stale stubdomain target links. It happens in the normal qube life cycle, bounded by a 20-request quota. Tests included a stateful `xenstored` libFuzzer harness (1.57 million runs), deterministic life-cycle scenarios, and ASan/LSan fuzzing (108,490 runs on the first version and 66,550 on the refined one, with 0 crashes and 0 leaks).

Patch `0017` makes `xenstored` remove orphaned transaction nodes and drop queued requests on ignored connections, in its recovery and live-update paths. A hostile review fixed three bugs in the first draft: memory quota charged to the wrong domain, a re-entrant store check that freed memory still in use, and a dangling live-update state. An ASan/UBSan test against the real `xenstored` sources went from 3 failures to 0.

Patch `0018` fixes a live update that stayed "pending" forever, holding back every new transaction, when `xenstored` later ignored the ring connection that started it.  Qubes dom0 talks to `xenstored` over a socket and does not use live update, so the practical effect is low. An ASan/UBSan test with the real `xenstored` objects failed before and passed after, and it passed the final cross-check.

### dom0 only, and save and restore

Patch `0015` fixes `hypfs`, which kept the path of every concurrent read in one shared buffer, so parallel dom0 readers could look up the wrong entry. A two-thread TSan and ASan test found 10,892 of 40,000 reads wrong before the fix, and 0 after. No security impact was demonstrated. The earlier claim ruling out out-of-bounds reads was too strong. Copying the path before checking it might let a concurrent reader read past the shared buffer. This was not tested.

Patch `0016` fixes saving an HVM guest, which stored variable MTRR range 0 in every slot, broken since Xen 4.12 (commit `343eb57023c7`). It affects save, restore and migration only, a functional bug, and a source-bound test covers all 8 slots.

## <a name="am-i-affected-read-only-in-dom0"></a>Am I affected?

Run this read-only check in dom0:

```bash
# Xen version that is actually running
xl info | grep -E '^xen_(version|major|minor|extra)'
rpm -q xen-hypervisor

# HVM qubes: only these can reach the IO-APIC crash (patch 0012) and the PIC race (0001)
for vm in $(qvm-ls --raw-list | grep -vx dom0); do
  [ "$(qvm-prefs "$vm" virt_mode 2>/dev/null)" = hvm ] && echo "HVM: $vm"
done
```

Every Xen release from 4.9 on has the IO-APIC code path (`0012`), until XSA-549 fixed it upstream on 11 December 2026. No Qubes package carried XSA-549 at the check of 16 December 2026: Qubes' Xen 4.19.6-8 and 4.19.6-9 of 15 December 2026 patch only XSA-537, XSA-538 and XSA-552 ([Advisory 82][a82]). Any qube printed by the loop can reach `0012` if its kernel is compromised. When last checked, on 12 December 2026, `0001`, `0002` and `0013` remained unfixed in upstream Xen `staging`.

## <a name="immediate-workaround"></a>Workaround

Qubes with PCI devices (`sys-net`, `sys-usb`) and Windows qubes must stay HVM, so there is no run-time workaround for them.

Other HVM qubes that run Linux with a Qubes-provided kernel and have no PCI devices can be switched to PVH, which has no emulated IO-APIC or PIC: `qvm-prefs <qube> virt_mode pvh`, then restart the qube. This should reduce exposure, but the mitigation was not tested. [WORKAROUNDS.md, section 18](../WORKAROUNDS.md#18-post-saturation-self-checks-december-2026) has more on reducing exposure.

## <a name="verify-after-updating"></a>Verify after updating

There is no safe end-user test: the pre-fix behaviour stops the whole computer. After installing a Xen build that contains XSA-549 or this series, confirm that the installed `xen-hypervisor` version is the one that ships it (`rpm -q xen-hypervisor`). After the reboot, `xl info` should report that version as the one running. Maintainers can re-run the nested reproducer (`tests/t11-c6-nested/run-nested-c6.sh`) on a throw-away machine. With patch `0012` it must end with only the guest crashed and no `FATAL PAGE FAULT` from Xen. With XSA-549, which refuses the access instead of crashing the guest, it should end with no `FATAL PAGE FAULT` either.

## <a name="limits--what-was-not-done"></a>What was not done

No test used a real Qubes dom0, libxl, a stubdomain QEMU or an ioreq server. The behaviour after the fix in those set-ups comes from reading the source. Neither the audit nor its reviewers checked whether the live Qubes OS 4.3.2 lab had current `latest` and `security-testing` packages.

`0001` (PIC race) and `0013` (MSI race) were not triggered on a running hypervisor in this advisory's runs. Later, the PIC race crashed upstream Xen ([proof][kits]). The MSI-X race crashed the shipped Qubes hypervisor ([85-MEDIUM][a85]). `0002`/`0003` were issued from the test machine's dom0, not from an unprivileged guest.

The reviews confirm the patches and their placement but show no security impact that would justify reclassification. One model reviewed all 19 patches for code and policy without running Qubes or nested Xen.

## Upstream

| Finding | State on 17 December 2026 |
|---|---|
| IO-APIC crash (`0012`) | Reported directly to `security@xenproject.org` on 10 December 2026, with no embargo or credit requested, because the research traces were already public. Fixed upstream by XSA-549 on 11 December 2026. |
| Qubes packages | No Qubes package carried XSA-549 at the check of 16 December 2026. The Qubes [XSA tracker][xsa] lists XSA-549 as not affecting Qubes OS security because Qubes doesn't count a host crash alone as a security issue. Qubes takes Xen fixes through upstream point releases, as marmarek wrote on [qubes-vmm-xen#229][vmx229] and [#227][vmx227]. |
| Other patches of the series | The [submission manifest][manifest] records the MTRR save fix (`0016`) as pending and `0015` as pending at low priority. `0002` and `0004` are held because their impact is not established, and `0006` to `0009` and `0019` until the decompressor series is synced with Linux. |

This audit independently found CVE-2026-142566.

<details>
<summary>Whom XSA-549 credits</summary>

XSA-549 credits an automated scan run by AMD and Anthropic's OSS-Scanner service, not this audit.

</details>

This audit's straddling-MMIO patch went to xen-devel as an [RFC][rfc] on 11 December 2026, and on 12 December this audit told the thread that its patch is superseded (`<179706351617.2832488.1531453003000128130@proton.me>`).

The patch `0012` was verified as needed on upstream `xen.git` `staging` (`0bb2cc5cde1d`) and `stable-4.17..4.22` before XSA-549 (`-Wall -Werror` clean on `staging` and `stable-4.19`, debug and release). The upstream form is [`staging-02-hvm-mmio-straddle-vioapic.diff`](../../patches/verified/xen-upstream-staging/staging-02-hvm-mmio-straddle-vioapic.diff), and its [eligibility ledger](../../verification/verified-patches/xen-upstream-staging-2026-12-10.md) records why it went to the Xen security team. The series itself is the 19 patches `0001`–`0019` in [`patches/verified/post-saturation/p1-xen-419/`](../../patches/verified/post-saturation/p1-xen-419/), on top of Qubes `v4.19.6-7`.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

These Xen bugs can freeze domain creation or crash the host on an unmapped NULL-pointer data access (`cr2=0x18`). No tested case gave a guest control of Xen's instruction pointer (`RIP`) before or after the fixes (`PC_CONTROLLED = 0`).

<details>
<summary>Results, proof files and rerun command</summary>

The proof files its result as Class A1 / A2 / B / C.

Disassembly across 9 compiled `xen-syms` binaries (`26/26` symbols) and DWARF `pahole -E` ([Proof 17b](../../verification/pc-control-proofs/proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.md) `M5`, [Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) `M8`, [Proof 17e](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md) `M12`) found `0` dynamic indirect calls or jumps in these places:

- `vioapic_write` and `vioapic_read`: a pure 32-bit data access at `NULL+0x18`
- `vpic_ioport_read`: a `ud2` `BUG_ON`
- `dpci_softirq` and `msixtbl_write`
- `x86_emulate`: guest branches update only the shadow `_regs.rip` data, never Ring -1 W^X stubs

`pt_irq_{create,destroy}_bind` have `0` heap or register indirect calls and dispatch only through the post-boot read-only `.rodata` `hvm_funcs`. `struct hvm_irq` and `struct hvm_irq_dpci` contain `0` function pointers. The boot decompressors (`unlzma`/`bunzip2`/`unlz4`, `pvgrub2`/`grub2`) see only dom0's own kernel image on Qubes R4.3. After the fixes (`s1-xen-boot` + `p1-xen-419`), all `14/14` subtests exit `0` with `PC_CONTROLLED = 0`.

The proof is [`lane-05-xen-s1-p1.md`](../../verification/pc-control-proofs/proofs/lane-05-xen-s1-p1.md), with its JSON verdict [`lane-05-xen-s1-p1.json`](../../verification/pc-control-proofs/verdicts/lane-05-xen-s1-p1.json). The mechanism matrix `M1`–`M12` is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-05-xen-s1-p1/tests/run_test.py
```

</details>

## Corrections to this page

Corrections on 18 December 2026: It told readers to check for an `xen-hypervisor` newer than 4.19.6-7, but 4.19.6-8 and 4.19.6-9 don't carry XSA-549 either. It also said that `0012` remained unfixed in upstream `staging`, which XSA-549 fixed on 11 December 2026. And it said that the tested follow-up of a review's `F1` was not part of the series; it is now patch `0019`.

## Review records

<details>
<summary>Reviews and internal tracking IDs</summary>

The `anthropic/claude-fable-5-2` [review](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p1-xen-419-review.md) of all 18 patches plus `s1-xen-boot/0012`, on 6 December 2026, gave **19 of 19 PASS**: none needs to be changed or withdrawn, and all are correctly outside folder `01`. It rebuilt the hypervisor and `xenstored`, compared the compiled code before and after, and ran its own decompressor tests, but did no live Qubes or nested-Xen run. It left non-blocking follow-ups. In `F1`, after `0007`, two crafted truncated bzip2 streams still end in an undefined shift by 32 or 36 bits; nothing is read or written out of bounds and the stream is still rejected. That follow-up is now patch `0019` of the series, which the patch folder's [README](../../patches/verified/post-saturation/p1-xen-419/README.md) records as built and tested by `gemini-4-carbon` and verified by `claude-fable-5-2`. `F2`–`F8` are listed in the review.

`google/gemini-4-carbon` gave **18 of 18 PASS**. It passed `0001`–`0011` 11 of 11 in its [review of 9 December 2026](../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p1-xen-419-0001-0011-review.md), adding 32-bit MiniOS LZ4 `-Werror` and ASan/UBSan verification and real-object `xenstored` tests. That replaced the run of 5 December, which `gemini-4-neon` wrote in [`verify-carbon-p1.md`](../../verification/verified-patches/post-saturation/reviews/verify-carbon-p1.md). It passed `0012`–`0017` 6 of 6 ([review](../../verification/verified-patches/post-saturation/reviews/verify-carbon-p1b.md)) and `0018` in the [final cross-check](../../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md).

`anthropic/claude-opus-5-5` did QA, a binary-level check, and placement and disclosure advice. The full record is the [post-saturation verification ledger](../../verification/verified-patches/post-saturation/README.md).

Review IDs: `P1-01`–`P1-04` = `0001`–`0004`; `0005` = upstream backport; `P1-05`–`P1-10` = `0006`–`0011`; `C6` = `0012`; `C4` = `0013`; `C3` = `0014`; `C1` = `0015`; `C2` = `0016`; `C5` = `0017`; `0018` = Opus follow-up.

</details>

Related earlier work: [Advisory 37](37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md) covers the Xen `domctl_lock` leak, the `bind_pt_irq` bounds and boot hardening.

This independent audit used third-party AI services, so material shared with them and published here can't be treated as confidential ([security and disclosure guidance](../../SECURITY.md)).

[xsa]: https://www.qubes-os.org/security/xsa/
[a82]: 82-LOW-OPTIN-UPSTREAM-xen-xsa-534-and-xsa-540-non-default-hosts.md
[vmx229]: https://github.com/QubesOS/qubes-vmm-xen/pull/229
[vmx227]: https://github.com/QubesOS/qubes-vmm-xen/pull/227
[manifest]: ../../docs/audit-completion-and-submission-manifest-2026-12-11.md
[rfc]: https://lore.kernel.org/all/179702196653.2145731.1021571642061709653@proton.me/
[kits]: ../../proofs/xenproject__xen__kits-2026-12-15/README.md#vpic-poll-race
[i11438]: https://github.com/QubesOS/qubes-issues/issues/11438
[a85]: 85-MEDIUM-xen-msix-descriptor-race-crashes-host.md

Models used: finding by this audit's `stdvga` libFuzzer harness, run by a model the records don't name, review by Claude Fable 5.2, Gemini 4 Carbon, Gemini 4 Neon and Claude Opus 5.5, patches by a model the records don't name, text by Claude Opus 5.5, text review by GPT 6.3 Astra.