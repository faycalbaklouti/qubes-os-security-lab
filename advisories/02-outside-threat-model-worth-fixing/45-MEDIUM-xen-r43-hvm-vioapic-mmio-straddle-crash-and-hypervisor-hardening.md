# A compromised HVM qube can crash the whole computer through Xen's emulated IO-APIC (plus 17 more Xen 4.19 hardening fixes) — outside the Qubes security-bulletin bar

If the kernel inside one of your HVM qubes is compromised — by default that means `sys-net` and `sys-usb`, plus any Windows or other HVM qube — it can make the Xen 4.19 hypervisor follow a NULL pointer and stop the whole computer with every qube on it; this was shown in an isolated nested Xen 4.19.6 test machine, not on a real Qubes desktop, and it is a crash only: no data was read or changed.

> **Confidentiality & scope:** This independent audit used third-party AI services; material shared with them and published here cannot be treated as confidential ([security and disclosure guidance](../../SECURITY.md)). Per Qubes OS's official XSA policy ([qubes-os.org/security/xsa](https://www.qubes-os.org/security/xsa/)), host-crash denial-of-service bugs are outside the Qubes Security Bulletin bar (`02-outside-threat-model-worth-fixing`). The MSI-X list race `0013` is the exception: it is here only because it has not been triggered on a running hypervisor ([see below](#why-this-is-not-a-qubes-security-bulletin)).

| | |
|---|---|
| **Classification** | Outside the Qubes security-bulletin bar (`02-outside-threat-model-worth-fixing`), **HIGH upstream Xen XSA-class guest-to-host DoS** (Non-QSB under Qubes's DoS policy; historical `MEDIUM` filename retained so links do not break). Deterministic whole-host Ring -1 halt reachable from default `sys-net` / `sys-usb` / Windows HVMs with no runtime workaround; crash-only denial of service (no memory corruption, privilege gain, or leak). |
| **Closest official Qubes bulletins** | `0013` (MSI-X table race in `sys-net`/`sys-usb`): [QSB-103](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-103-2024.txt) (XSA-458), [QSB-075](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-075-2022.txt) (XSA-395) and [QSB-115](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-115-2026.txt) (XSA-491, an unsynchronised list walk); `0014` (stubdomain cache-attribute pinning): [QSB-088](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-088-2023.txt) (XSA-428, the same interface). The IO-APIC crash `0012` has none: Qubes' [XSA tracker](https://www.qubes-os.org/security/xsa/) does not count mere denial of service (it marks XSA-463 "No"). All results are source-bound or from a nested Xen test machine, not a Qubes `dom0`. |
| **Who can trigger it** | The kernel of an **HVM** qube, because only HVM qubes get an emulated IO-APIC. On a default install that is `sys-net` and `sys-usb`; Windows and other HVM standalone qubes as well. **PVH qubes** (normal AppVMs such as `work` or `personal`, `sys-firewall`, `sys-whonix`) **cannot reach it.** |
| **How it was proven** | Live in an isolated nested Xen 4.19.6 (release build, Qubes R4.3 configuration) running inside QEMU/KVM. An unprivileged HVM guest (`dom1`) made the hypervisor fault at address `0x18` and halt the machine before the fix; after the fix only `dom1` was stopped (`SHUTDOWN_crash`) and Xen and dom0 kept running ([Trace 40](../../traces/40-nested-xen-419-hvm-mmio-straddle-vioapic-pre-and-post.txt)). Also a source-bound ASan/UBSan test (3 failures → 0), the `stdvga` libFuzzer harness that found it, and `objdump` of the release binary before and after. **Not run on a real Qubes dom0.** |
| **Reviews** | **Completed `anthropic/claude-fable-5-2` review** of all 18 patches plus `s1-xen-boot/0012` ([review](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p1-xen-419-review.md), 6 December 2026): **19 of 19 PASS**, none needs to be changed or withdrawn; it rebuilt the hypervisor and `xenstored`, compared the compiled code before and after, and ran its own decompressor tests, but did no live Qubes or nested-Xen run. It left non-blocking follow-ups (`F1`: after `0007`, two crafted truncated bzip2 streams still end in an undefined shift by 32 or 36 bits; nothing is read or written out of bounds and the stream is still rejected; a tested six-line follow-up exists but is not part of the series; `F2`–`F8` are listed in the review). **`google/gemini-4-carbon`: 18 of 18 PASS** — `11/11` PASS on `0001`–`0011` ([9 December review](../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p1-xen-419-0001-0011-review.md), adding 32-bit MiniOS LZ4 `-Werror` + ASan/UBSan verification and real-object `xenstored` tests, after the 5 December run was written by `gemini-4-neon` in [`verify-carbon-p1.md`](../../verification/verified-patches/post-saturation/reviews/verify-carbon-p1.md)), `6/6` PASS on `0012`–`0017` ([review](../../verification/verified-patches/post-saturation/reviews/verify-carbon-p1b.md)), and PASS on `0018` ([final cross-check](../../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md)). Also `anthropic/claude-opus-5-5` (QA; binary-level check; placement and disclosure advice). Full record: [post-saturation verification ledger](../../verification/verified-patches/post-saturation/README.md). |
| **Fix** | Patch `0012` of the published 18-patch Xen 4.19.6 series (on top of Qubes `v4.19.6-7`) ([`patches/verified/post-saturation/p1-xen-419/`](../../patches/verified/post-saturation/p1-xen-419/)). |
| **Workaround** | None at run time for qubes that need PCI devices (they must stay HVM). Exposure reduction for other HVM qubes: [WORKAROUNDS.md, section 18](../WORKAROUNDS.md#18-post-saturation-self-checks-december-2026). |

## What goes wrong, in plain English

When a guest touches an emulated device, Xen first checks that the whole access fits inside that device's address window. The emulated IO-APIC owns a window of only 256 bytes. A repeated ("`rep`") memory access can start inside that window and run past its end.

Xen notices this and marks the guest as crashed, which is correct. But the function that does the check (`hvm_mmio_accept()`) then still answers "yes, this access is mine", so Xen goes on to hand every step of the access to the IO-APIC emulator. For the steps past the end of the window the emulator asks "which IO-APIC is this?", gets "none" (a NULL pointer), and uses it anyway: the only guard is an `ASSERT`, and release builds — including the one Qubes ships — leave `ASSERT`s out. The hypervisor itself then faults and the computer stops.

The fault is always a read or write near address 0 (`NULL + 0x18`). While Xen runs an HVM guest, that address range is not mapped, so the result is always a fatal fault. No controllable write and no information leak were found.

## The fix (patch `0012`)

1. `hvm_mmio_accept()` returns "not accepted" right after it crashes the guest, so the access never reaches the IO-APIC emulator.
2. `vioapic_read()` and `vioapic_write()` check at run time that an IO-APIC was found and otherwise refuse the access. The Gemini review removed an `ASSERT_UNREACHABLE()` from the first draft of this check: on a debug build, a PVH dom0 with two IO-APICs on the same 4 KiB page can legitimately land in the gap between them, and the first draft would have stopped Xen there (test `t12-c6-qa`: `SIGABRT` with the draft, pass with the refined patch).

The Opus review traced what happens after the fix when a device model (an "ioreq server") also covers the address: the rejected access is never forwarded half-finished, because Xen refuses to send requests for a guest that is already shutting down. That part was checked by reading the source, not by a test.

## Evidence, kept separate by kind

| What was run | Before the fix | After the fix | Kind of evidence |
|---|---|---|---|
| Nested Xen 4.19.6, unprivileged HVM guest `dom1` (QEMU/KVM, 2 CPUs) | Xen marks `dom1` crashed (`intercept.c:38`), then continues into `vioapic_write+0x90` and stops with `FATAL PAGE FAULT`, `cr2 = 0x18`; the whole machine halts | `dom1` crashed (`intercept.c:39`, flags `0x30106`, shutdown reason 3 = `SHUTDOWN_crash`); Xen and dom0 keep running; the Gemini reviewer repeated the post-fix run on its own rebuild | Live, nested and lab-assisted: a small custom PVH dom0 created the guest with raw hypercalls. No libxl, no stubdomain QEMU, no real Qubes dom0 |
| Source-bound ASan/UBSan test `t11` (release-build configuration) | FAIL: 3 crashes (forward and reverse `rep stos`, `rep movs` read) | PASS: 4 of 4 cases, 0 sanitizer reports | Unmodified Xen source in a user-space harness |
| `stdvga` libFuzzer harness (`stdvga.c` + `intercept.c` + `ioreq.c`) | Stopped at input 6,107: "MMIO handler called with a start address it did not accept" | Crash input replays cleanly; 30 s run: 1,024,742 executions, 0 crashes | Fuzzer |
| Release-build disassembly (`objdump`, Opus review) | `hvm_mmio_accept.cold` returns 1 after `__domain_crash`; `vioapic_write+0x90` is `mov %ebx,0x18(%rcx)` with `rcx = 0` | Returns 0; `vioapic_write` returns early without the store | Binary inspection |

**How to read the nested logs (Opus review):** the test harness prints `[dom0-c6] PASS … Xen hypervisor ALIVE!` in the **pre-fix** log too, because dom0 printed it on one CPU while the other CPU was already faulting. That line does not tell the two runs apart. The deciding signal is the Xen panic: present before the fix, absent after. The post-fix run powered off soon after it saw the guest crash; a longer wait would make the comparison stronger.

## Why this is not a Qubes Security Bulletin

- Qubes' own XSA tracker says: *"we do not classify mere denial-of-service (DoS) attacks as affecting the security of Qubes OS"* ([qubes-os.org/security/xsa](https://www.qubes-os.org/security/xsa/)). XSA-463, a guest-triggered hang in Xen's HVM `stdvga` emulation, was marked "not affecting Qubes" for that reason.
- The only outcome found is a fatal fault at `NULL + 0x18`: no privilege gain, no controlled memory write, no data leak.
- It was demonstrated in a nested test machine, not on a real Qubes system.

The denial-of-service rule above explains the placement of `0012` (and of `0001`, `0002`, `0003` and `0014`) only. **`0013` is different:** it is the same bug class as XSA-491 / QSB-115 (an unsynchronised list walk on a guest I/O path while the device model changes the list), for which Qubes did issue a bulletin. It is kept out of folder `01` **only because it has not been triggered on a running hypervisor** — no security impact demonstrated — not because of Qubes's denial-of-service policy.

It is still worth fixing quickly: on Xen's own scale a guest that can crash the host is XSA material, the attacker here is a qube Qubes deliberately treats as untrusted (`sys-net`, `sys-usb`), and `0012` (`Xen 4.9..staging`) along with `0001`, `0002`, and `0013` remain unfixed in upstream Xen `staging`.

## The other 17 Xen fixes in the same series

All 18 patches apply with `git am --whitespace=error` on Xen 4.19.6 with the Qubes R4.3 patch queue (`vmm-xen` `v4.19.6-7`) and this project's earlier verified Xen patches, and the hypervisor and `xenstored` build with `-Werror`. "Source-bound" means the unmodified Xen function runs inside a user-space test under sanitizers; it is not a run of Xen.

| Patch | What it fixes, in plain words | Who can reach it on Qubes R4.3 | Evidence (kind) |
|---|---|---|---|
| `0001` | Two vCPUs of an HVM guest racing on the emulated interrupt controller (PIC) can leave it in a state where Xen hits `BUG_ON` and stops the machine. Still unfixed in upstream Xen `staging`. | Kernel of an HVM qube with 2 or more vCPUs — default Qubes `sys-net` and `sys-usb` both run with 2 vCPUs. Setting `qvm-prefs <qube> vcpus 1` removes the race by construction (untested). | Forced-order user-space harness around the unmodified `vpic.c`: `BUG_ON` before, pass after; release disassembly shows the unlocked read-modify-write. **Not triggered on a running hypervisor**; the race window is 7 instructions wide. |
| `0002` | A guest kernel in 32-bit mode can make Xen print one `(XEN)` console line per hypercall without any rate limit (`XSA-141`/`XSA-152` class, reaching `dom0`'s `hypervisor.log` via `xenconsoled`). Still unfixed in upstream Xen `staging`. | Kernel of **every default Qubes PVH and HVM qube** (`untrusted`, `work`, `personal`, `sys-firewall`, `sys-whonix`, `sys-net`, `sys-usb`). | Live in nested Xen: 2,000 hypercalls → 2,000 lines before, 0 after. The caller was the test machine's own 32-bit PVH dom0, not an unprivileged guest. Growth of a real dom0's `hypervisor.log` and logrotate behavior were not measured. |
| `0003` | Same kind of unlimited console message from the old `xenoprof` interface (a case XSA-152 missed). | PV guests only; on Qubes that means a device-model stubdomain that is already compromised. | Live in nested Xen: 2,000 → 0 lines (PV dom0 caller). Better still: build Xen with `CONFIG_XENOPROF=n`; upstream deleted `xenoprof`. |
| `0004` | A timer check reads one element past a two-element array. | HVM guest kernel. | UBSan on the function cut verbatim from `vpt.c`. **No security impact demonstrated.** |
| `0005` | Backport of upstream `5b1185cf26` ("unlzma: avoid UB shift", Jan Beulich). | Boot-time decompression of dom0's own files only. | Upstream commit. |
| `0006`–`0009`, `0011` | The LZMA, bzip2 and LZ4 decompressors that Xen uses at boot read or write outside their buffers on crafted input (including a bzip2 heap write overflow, and an LZ4 multi-chunk write overflow found by the Gemini review). | **Not reachable by a guest on Qubes R4.3**: they only see dom0's own kernel and initramfs; the Linux build of `libxenguest` uses system libraries and is byte-identical before and after. | libFuzzer + ASan on the unmodified files (crash before, rejected after) and byte-for-byte round-trip tests of valid streams. This is hardening, not "decompression is now memory-safe": `unlzma()` and `bunzip2()` still trust the caller to pass a large enough output buffer (by design; the only input on Qubes is dom0's own kernel image). |
| `0010` | `xenstored` logged false "corruption detected … Missing domain" reports and re-checked the store when an HVM qube died while its stubdomain lived on. **A regression from this project's own earlier `xenstored` patch, not an upstream bug.** The Gemini review extended the fix to delayed live-update requests and to stale stubdomain target links. | Normal qube life cycle; bounded by a 20-request quota. | Stateful `xenstored` libFuzzer harness (1.57 million runs), deterministic life-cycle scenarios, and ASan/LSan fuzzing (108,490 runs on the first version and 66,550 on the refined one; 0 crashes, 0 leaks). |
| `0013` | Interrupt (MSI-X) table emulation could walk a freed `pdev->msi_list` entry (`list_del()` writes `LIST_POISON1` + `xfree()` -> Ring -1 hypervisor UAF / host crash), and in Qubes release builds (`ASSERT(msi_desc == desc->msi_desc)` compiled out) a raced IRQ reallocation could let `msixtbl_write()` mask another device's physical MSI-X vector. Still unfixed in upstream Xen `staging`. | HVM qubes with a passed-through MSI-X device (`sys-net`, `sys-usb`); narrow teardown race. | Source-bound ASan/UBSan race test only (2 failures → 0). **Not triggered live.** Same bug class as XSA-491 / QSB-115; kept out of folder `01` only because it has not been triggered on a running hypervisor (no security impact demonstrated), not because of Qubes's denial-of-service policy. |
| `0014` | Backport of upstream `d63b2c60f7` (Jan Beulich): a device-model stubdomain could pin uncachable memory types on qubes without passthrough and force all-CPU cache flushes (`WBINVD`), even for refused requests. | A compromised device-model stubdomain. | Source-bound ASan/UBSan test. Upstream author, date and `Signed-off-by` restored by both reviews. The Opus review notes the mitigation is only partial on 4.19, whose `memory_type_changed()` lacks newer upstream conditions; our extra `if ( rc ) return rc;` also closes an error-path all-pCPU `WBINVD` flood gap on `-EBUSY`/`-ENOSPC` failures for passthrough domains that upstream `d63b2c60f7` left open. |
| `0015` | `hypfs` kept the path of every concurrent read in one shared buffer, so parallel dom0 readers could look up the wrong entry. | dom0 only. | Two-thread TSan and ASan test: 10,892 of 40,000 reads wrong before, 0 after. dom0 only; no security impact demonstrated. (An earlier note here said the Opus review showed it cannot read out of bounds; the Fable review found that too strong, because the old code copied the path before checking it, so a concurrent reader might in theory read past the shared buffer. Not tested.) |
| `0016` | Saving an HVM guest stored variable MTRR range 0 in every slot (broken since Xen 4.12, commit `343eb57023c7`). | Save/restore and migration only (functional bug). | Source-bound test, all 8 slots. |
| `0017` | `xenstored` never removed orphaned transaction nodes and left queued requests on ignored connections. The Gemini review found three bugs in the first draft (memory quota charged to the wrong domain, a re-entrant store check that freed memory still in use, and a dangling live-update state) and fixed them. | `xenstored` recovery and live-update paths. | ASan/UBSan test against the real `xenstored` sources: 3 failures → 0. |
| `0018` | A live update started by a ring connection that is later ignored stayed "pending" forever and held back every new transaction (follow-up from the Opus review). | `xenstored` live update; Qubes dom0 talks to `xenstored` over a socket and does not use live update, so practical effect is low. | ASan/UBSan test with the real `xenstored` objects: fail before, pass after; passed the final `gemini-4-carbon` cross-check. |

**Optional console-flood mitigation for `0002`/`0003` (verified only in nested Xen):** adding `loglvl=warning/info` to the Xen command line rate-limits informational hypervisor messages; on the unpatched binary the same 2,000 hypercalls then produced 0 lines (`0002`) and 1 line (`0003`). It also rate-limits other informational hypervisor messages.

## Am I affected? (read-only, in dom0)

```bash
# Xen version that is actually running
xl info | grep -E '^xen_(version|major|minor|extra)'
rpm -q xen-hypervisor

# HVM qubes: only these can reach the IO-APIC crash (patch 0012) and the PIC race (0001)
for vm in $(qvm-ls --raw-list | grep -vx dom0); do
  [ "$(qvm-prefs "$vm" virt_mode 2>/dev/null)" = hvm ] && echo "HVM: $vm"
done
```

Every Xen release since 4.9, up to and including current upstream `staging`, has the IO-APIC code path (`0012`); `0001`, `0002`, and `0013` also remain unfixed in upstream Xen `staging`. Any qube printed by the loop can reach `0012` if its kernel is compromised.

## Immediate workaround

- **Qubes with PCI devices** (`sys-net`, `sys-usb`) and **Windows qubes** must stay HVM, so there is no run-time workaround for them. They are exactly the qubes Qubes already treats as likely to be compromised.
- **Other HVM qubes** that run Linux with a Qubes-provided kernel and have no PCI devices can be switched to PVH, which has no emulated IO-APIC or PIC: `qvm-prefs <qube> virt_mode pvh`, then restart the qube. This reduces exposure by construction (PVH guests are created without these emulated devices); it was not tested as a mitigation.

## Verify after updating

There is no safe end-user test: the pre-fix behaviour stops the whole computer. After installing a Xen build that contains this series, confirm the installed `xen-hypervisor` version is the one that ships it (`rpm -q xen-hypervisor`). Maintainers can re-run the nested reproducer (`tests/t11-c6-nested/run-nested-c6.sh`) on a throw-away machine; it must end with only the guest crashed and no `FATAL PAGE FAULT` from Xen.

## Limits — what was not done

- No test on a real Qubes dom0; no test with libxl, a stubdomain QEMU or an ioreq server. The behaviour after the fix in those set-ups comes from reading the source.
- Package freshness of the live Qubes OS 4.3.2 lab (`latest` + `security-testing`) was not checked by this lane or its reviewers.
- `0001` (PIC race) and `0013` (MSI race) were not triggered on a running hypervisor; `0002`/`0003` were issued from the test machine's dom0, not from an unprivileged guest.
- The `claude-fable-5-2` hostile review is now complete ([review](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p1-xen-419-review.md): 19 of 19 PASS, all correctly outside folder `01`, follow-up `F1` not blocking). It was a single-model code and policy review: no live Qubes or nested-Xen run, and it did not make the `0001` or `0013` races happen. On 9 December 2026 an independent `gemini-4-carbon` review of `0001`–`0011` ([review](../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p1-xen-419-0001-0011-review.md), 11 of 11 PASS) also completed, closing the earlier 5 December `gemini-4-neon` substitution (`verify-carbon-p1.md`) so all 18 patches now have completed dual `claude-fable-5-2` + `gemini-4-carbon` reviews. These reviews confirm the patches and the placement; they do not demonstrate any security impact, so nothing here should be promoted on their strength.

Related earlier work: [Advisory 37](37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md) (Xen `domctl_lock` leak, `bind_pt_irq` bounds and boot hardening).

Internal tracking IDs used in the review files: `P1-01`–`P1-04` = `0001`–`0004`; `0005` = upstream backport; `P1-05`–`P1-10` = `0006`–`0011`; `C6` = `0012`; `C4` = `0013`; `C3` = `0014`; `C1` = `0015`; `C2` = `0016`; `C5` = `0017`; `0018` = Opus follow-up.
