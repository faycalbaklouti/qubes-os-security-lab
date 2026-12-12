# Ring -1 Xen 4.19 host physical page use-after-free, cross-domain read/write, and lab-assisted dom0 code execution via `ioreq` GFN P2M re-insertion

> **Scope & verification summary:** Live Qubes OS 4.3.2 testing demonstrated the Ring -1 page-lifetime failure, cross-domain HVM read/write (`sys-usb` ↔ `sys-net`), real `sys-usb-dm` trigger execution, and **lab-assisted** `dom0` userspace execution ([Trace 23](../../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt); not an unassisted guest-to-`dom0` chain). The standalone Xen 4.19.6-6 fix ([`11325-xen-419-ioreq-p2m-uaf.patch`](../../patches/verified/xen-qemu/11325-xen-419-ioreq-p2m-uaf.patch)) was compiled into `xen.gz`, booted in an isolated CoW Qubes 4.3.2 VM, and live-verified from `dom0`, `sys-usb-dm`, and `sys-net-dm` (`PROBE_MAPPED=0`, [Trace 33](../../traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt)).

> **Upstream (12 December 2026):** not fixed by upstream `1c07278d90` ("xen/mm: refuse to deal with special pages in `guest_remove_page()`"). Legacy ioreq GFN pages are ordinary guest RAM, not special pages, so `guest_remove_page()` still accepts them. Still unfixed in `staging` `fd1959f8f6`. Source reading; see the [Xen re-check](../../verification/xen-recheck-2026-12-12/README.md).

A compromised Qubes OS 4.3.2 HVM device-model stubdomain (`sys-net-dm` or `sys-usb-dm`) can force Xen 4.19.6-6 (and upstream Xen `staging`) to free a host physical RAM page back to Xen's global page allocator while keeping that page mapped read-write in its paired HVM qube's hardware EPT/NPT and IOMMU tables — live-demonstrated on Qubes OS 4.3.2 with cross-domain HVM read/write (`sys-usb` ↔ `sys-net`), real `sys-usb-dm` trigger execution, and lab-assisted dom0 userspace code execution.

| | |
|---|---|
| **Finding ID** | `XEN-419-M5-01` |
| **Upstream** | [#11325](https://github.com/QubesOS/qubes-issues/issues/11325) is open. Reported privately to `security@xenproject.org` on 10 December 2026; no reply is recorded. marmarek closed our Qubes PR [`qubes-vmm-xen#227`](https://github.com/QubesOS/qubes-vmm-xen/pull/227) the same day: "For stuff like this, we will apply the official patch when available." We then opened [`qubes-vmm-xen#228`](https://github.com/QubesOS/qubes-vmm-xen/pull/228) with the same fix on 11 December, which repeated a submission he had declined. We closed it on 12 December with an apology ([comment](https://github.com/QubesOS/qubes-vmm-xen/pull/228#issuecomment-7646967866)). On 11 December the fix was also posted publicly to xen-devel as `[RFC PATCH] x86/ioreq: prevent mapping freed page into guest P2M` ([`<179702194587.2145632.16535361742872397876@proton.me>`](https://lore.kernel.org/all/179702194587.2145632.16535361742872397876@proton.me/)), one day after the private report. That did not follow this repository's own [Xen submission notes](../../verification/verified-patches/xen-upstream-staging-2026-12-10.md), which say unfixed vulnerabilities go to `security@xenproject.org` rather than xen-devel. No Xen fix or XSA exists yet. |
| **Severity** | **HIGH** (renamed from `00a-CRITICAL` on 12 December 2026). The cross-domain page read/write from a compromised device-model stubdomain was shown live. The `dom0` code execution step needed deliberate lab page-placement help, and the stubdomain compromise this starts from was not shown (the `00b` first stage is retracted). No Xen advisory exists yet. |
| **Packages / Versions tested** | `xen-hypervisor-4.19.6-6.fc41.x86_64`, `kernel-6.18.64-1.qubes.fc41.x86_64` on live Qubes OS 4.3.2 (`latest + security-testing`, Xen `4.19.6` commit `b359f28` with XSA-515/523/535 applied); also verified unpatched on upstream Xen `staging` as of 2026-12-02 (`xen/arch/x86/hvm/ioreq.c`, `xen/common/ioreq.c`, `xen/arch/x86/mm/p2m.c`, `xen/common/memory.c`; re-checked 10 December 2026 against `xen.git` `staging` `0bb2cc5cde1d` and `stable-4.17..4.22`: still unpatched upstream; Xen `4.19.6-7` / QSB-126 adds only XSA-543; booted post-fix verification and `x86_64`/`arm64` `-Werror` `staging` reference diff sent to `security@xenproject.org` on 10 December 2026 with no embargo requested: [`staging-01-ioreq-p2m-uaf.diff`](../../patches/verified/xen-upstream-staging/staging-01-ioreq-p2m-uaf.diff), [eligibility ledger](../../verification/verified-patches/xen-upstream-staging-2026-12-10.md); Qubes hypervisor PR [`qubes-vmm-xen#227`](https://github.com/QubesOS/qubes-vmm-xen/pull/227) opened and closed by maintainer on 10 December 2026 noting Qubes will apply the official Xen Project XSA patch when issued) |
| **Threat-model placement** | **Inside the Qubes threat model (QSB / XSA candidate)** — crosses the PV device-model stubdomain (`sys-net-dm` / `sys-usb-dm`) -> Ring -1 Xen / host physical RAM isolation boundary on every default Qubes OS 4.3.2 installation. The once-proposed [`00b` HVM-to-stubdomain first stage has been RETRACTED](../retracted/RETRACTED-00b-CRITICAL-qemu-stubdom-vram-overflow-and-mapcache-uaf.md), so this record does **not** establish an unassisted `sys-net`/`sys-usb` → stubdomain → host chain. |
| **Reporting posture & claim boundary** | **Live-verified Ring -1 host physical-page use-after-free with cross-domain read/write (`sys-usb` ↔ `sys-net`), live trigger from `sys-usb-dm`, and lab-assisted stubdom-originated dom0 userspace code execution ([Trace 23](../../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt)).** This is a **lab-assisted guest-to-dom0 RCE demonstration, not a finished standalone exploit**: `dom0` deliberately selected the reclaimed page and supplied an executable victim. Unassisted exploitation would require a **separately demonstrated** guest-to-stubdomain transition (the old `QSTUB-01`/`03` claims were retracted) and attacker-only page placement/target discovery. |
| **Proof method** | **1) Live on Qubes OS 4.3.2 ([Trace 23](../../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt)):** two-way same-MFN alias (`0x18000` ↔ stale `0xfeff0`), cross-domain HVM read & write (`sys-usb` read `0x13572468deadbeef` from `sys-net` via stale `0xfeff0000` and wrote `0xfeedfacecafebeef`, verified independently from `dom0`), trigger executed as root inside real `sys-usb-dm` against `sys-usb` (`STUBDOM_UAF_RC=0`), and lab-assisted dom0 userspace payload execution (`EXECVICTIM_RCE_RETURN pid=5765 iteration=52850 rc=0x1337`, `/root/m501-rce/RCE_PROOF`). **2) ASan/UBSan C harness ([Trace 18](../../traces/18-asan-xen-419-ring-minus-1-ioreq-grant-vcpu-compat-emul.txt)):** `pre-fix` ASan `heap-use-after-free WRITE` -> `post-fix` clean pass. |
| **Hostile reviewer** | Hunter [`w1-m5-xen-hypervisor`](../../verification/adversarial-review/fourth-pass/w1-m5-xen-hypervisor-result.json) -> Hostile verifier [`v-w1-m5-xen`](../../verification/adversarial-review/fourth-pass/v-w1-m5-xen-verdict.json) (`CONFIRMED_CRITICAL_GUEST_TO_HOST`) + Live lab verification (`rce-poc-m5-01`) |
| **Defensive test** | [`reproducers/fourth-pass/xen-419-ring-minus-1/verify_xen_fixes.c`](../../reproducers/fourth-pass/xen-419-ring-minus-1/verify_xen_fixes.c) |
| **Traces** | [`23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt`](../../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt) ([`.cast`](../../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.cast)) & [`18-asan-xen-419-ring-minus-1-ioreq-grant-vcpu-compat-emul.txt`](../../traces/18-asan-xen-419-ring-minus-1-ioreq-grant-vcpu-compat-emul.txt) ([`.cast`](../../traces/18-asan-xen-419-ring-minus-1-ioreq-grant-vcpu-compat-emul.cast)) |
| **Booted & live-verified Xen 4.19.6-6 fix** | [`11325-xen-419-ioreq-p2m-uaf.patch`](../../patches/verified/xen-qemu/11325-xen-419-ioreq-p2m-uaf.patch) (compiled into Qubes R4.3 `xen.gz`/`xen.efi` with `-Werror` + real-source ASan `exit=1 -> 0` + booted in isolated CoW Qubes 4.3.2 VM with `PROBE_MAPPED=0` from `dom0`, `sys-usb-dm`, and `sys-net-dm` in [Trace 33](../../traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt): [build](../../verification/verified-patches/xen-qemu/build-xen-hypervisor.log), [ASan](../../verification/verified-patches/xen-qemu/asan-11325-ioreq-p2m-uaf.log); earlier draft [`01-xen-419`](../../patches/fourth-pass/01-xen-419-ioreq-p2m-uaf.patch)) |
| **Master ledger** | [`09-fourth-pass-memory-corruption-ledger.md`](../../verification/adversarial-review/09-fourth-pass-memory-corruption-ledger.md) |

*(None of the advisories in this repository is an official Qubes Security Bulletin or Xen Security Advisory.)*

## How a Qubes OS user is affected

In a default Qubes OS 4.3.2 installation, both `sys-net` (PCI NIC passthrough) and `sys-usb` (PCI USB controller passthrough) run as HVM qubes paired with dedicated Linux PV device-model stubdomains (`sys-net-dm` and `sys-usb-dm`). Qubes isolates QEMU inside these stubdomains specifically so that even a compromised stubdomain cannot access memory belonging to Xen, `dom0`, or other qubes.

This Xen 4.19 defect breaks that stubdomain isolation boundary directly in Ring -1:

### Working live 5-hypercall lifecycle order

1. `XEN_DMOP_create_ioreq_server` (`rc=0`, `ioservid=1`)
2. `XEN_DMOP_set_ioreq_server_state(enabled=1)` (`rc=0`) — **enable before mapping** so `hvm_remove_ioreq_gfn()` runs while `iorp->gfn == INVALID_GFN` (a no-op) and `s->enabled` becomes `true`.
3. `XEN_DMOP_get_ioreq_server_info` (`rc=0`, `ioreq_gfn=0xfeff0`) — `ioreq_server_get_info()` permits mapping the GFN into an already-enabled server, calling `prepare_ring_for_helper()` (`count_info = PGC_allocated | 2`) while leaving `0xfeff0` mapped `p2m_ram_rw` in the HVM P2M.
4. `XENMEM_decrease_reservation(ioreq_gfn=0xfeff0)` (`rc=1`, permitted from the stubdomain via `XSM_TARGET -> XSM_DM_PRIV` in `xen/include/xsm/dummy.h:84-95`) — removes `0xfeff0` from the P2M, clears `PGC_allocated`, and drops `count_info` from `2` to `1`.
5. `XEN_DMOP_destroy_ioreq_server` (`rc=0`) — calls `ioreq_server_disable(s)` -> `hvm_add_ioreq_gfn()`, which unconditionally calls `p2m_add_page(d, 0xfeff0, mfn, 0, p2m_ram_rw)` (re-inserting the unallocated `PGC_allocated == 0` MFN into the target HVM's hardware EPT/NPT and IOMMU!), and then calls `ioreq_server_deinit(s)` -> `destroy_ring_for_helper()` -> `put_page_and_type()`, dropping `count_info` `1 -> 0` and returning the MFN to Xen's global free page allocator (`free_domheap_page()`) **while `P2M[0xfeff0]` remains live and hardware-writable in the running HVM guest**.

> **Explicit correction to earlier lifecycle order:** The older order `create -> get_info -> decrease -> enable -> destroy` is **not** the successful live path (its target-domain crash must not be described as proof of the UAF). Similarly, an earlier `dom0-panic.log` from `checkmap` passing a non-privcmd VMA to `IOCTL_PRIVCMD_MMAP` (`arch/x86/xen/mmu_pv.c:2503`) is not M5-01 evidence and is not cited.

## Live Qubes OS 4.3.2 Verification (`Trace 23`)

Full verbatim console and Xen logs are in [`23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt`](../../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt):

### 1. Live trigger executed inside real `sys-usb-dm` against `sys-usb` (`domid=3`)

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

### 2. Live two-way same-MFN alias & cross-domain read/write (`sys-usb` ↔ `sys-net`)

After the freed MFN was reallocated into `sys-net` (`domid=1`), `sys-usb` (`domid=3`) directly read `sys-net`'s marker (`0x13572468deadbeef`) through its stale physical address `0xfeff0000`, and overwrote it with `0xfeedfacecafebeef` (independently confirmed by `dom0` reading `sys-net` GFN `0x18000`):

```text
M501_MEM: address=0xfeff0000 before0=0x13572468deadbeef
M501_MEM: address=0xfeff0000 wrote=0xfeedfacecafebeef readback=0xfeedfacecafebeef
map target=1 gfn=0x18000 ... rc=0
read[0]=0xfeedfacecafebeef
```

### 3. Live lab-assisted dom0 userspace code execution

After `sys-usb-dm` triggered the UAF on `sys-usb` (`stale_gfn=0xfeff0`), `dom0` populated one page at PFN `0x100000` (receiving the freed MFN `0x56e1b7`) and mapped it into a test-only dom0 executable victim process initially returning `0`. From inside `sys-usb`, writing a 144-byte syscall payload to stale physical address `0xfeff0000` overwrote the live `dom0` code page in place, causing the `dom0` process to return `0x1337` and create `/root/m501-rce/RCE_PROOF` as `root`:

```text
M501_RCE: before=0xc3c3c3c3c3c3c031 payload_bytes=144
M501_RCE: after=0xff9cbf00000101b8 expected=0xff9cbf00000101b8
EXECVICTIM_RCE_RETURN pid=5765 iteration=52850 rc=0x1337
-rw------- 1 root root 45 Dec  2 13:14 /root/m501-rce/RCE_PROOF
M5-01 stale-HVM write reached dom0 userspace
```

### 4. First-stage (`sys-usb` -> `sys-usb-dm`) **not demonstrated**; old `00b` retracted

| Stage | Status |
|---|---|
| Root or kernel control of `sys-usb` / `sys-net` | Required before triggering Stage 1 |
| Guest-triggered QEMU memory corruption in `sys-usb-dm` / `sys-net-dm` | **NOT demonstrated in a live Xen stubdomain.** The historical [`QSTUB-01`/`03` stage is retracted](../retracted/RETRACTED-00b-CRITICAL-qemu-stubdom-vram-overflow-and-mapcache-uaf.md). Separately, [Advisory 46](../02-outside-threat-model-worth-fixing/46-MEDIUM-qemu-902-stubdom-stdvga-cve-ide-uas-xhci-and-scsi-hardening.md) later reproduced `std VGA` out-of-bounds writes (`CVE-2026-17516`/`CVE-2026-77913`) in real ASan `qemu-system-i386` `qtest` (still not run inside a live Xen stubdomain, and no stubdomain code execution was demonstrated). |
| Reliable QEMU code execution | Not demonstrated; principal remaining Stage-1 hurdle (note QEMU runs as UID 0 in stubdom and `spawn=deny` seccomp does not block issuing `DM_OP` ioctls in-process) |
| `XEN-419-M5-01` `DM_OP` trigger after stubdom compromise | Straightforward and **live-verified from `sys-usb-dm`** (`STUBDOM_UAF_RC=0`) |
| Unassisted `dom0` compromise | Cross-domain R/W and **lab-assisted** dom0 code execution live-verified; unassisted physical-page grooming and target discovery remain separate work (the live post-fix Xen boot test completed in [Trace 33](../../traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt): `PROBE_MAPPED=0` from `dom0`, `sys-usb-dm`, and `sys-net-dm` across Paths A/B1/B2) |

## Am I affected?

Run this read-only check in `dom0`:

```bash
rpm -q xen-hypervisor xen-hvm-stubdom-linux
xl info | grep -E 'xen_major|xen_minor|xen_extra|virt_caps'
xl list | grep -E 'sys-net|sys-usb|-dm'
```

## Immediate Workaround / Mitigation

1. **For `XEN-419-M5-01` itself:** There is **no Xen boot flag or runtime configuration workaround** (`XEN_DMOP_get_ioreq_server_info` and `XENMEM_decrease_reservation` cannot be disabled by a boot option, and `CONFIG_XSM` is not compiled into Qubes `xen-hypervisor-4.19.6-6`). **Do NOT disable stubdomains** (running QEMU in `dom0` is strictly worse). Use the standalone `-Werror`-compiled and CoW-boot-verified replacement [`11325-xen-419-ioreq-p2m-uaf.patch`](../../patches/verified/xen-qemu/11325-xen-419-ioreq-p2m-uaf.patch) ([Trace 33](../../traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt)), rather than the earlier unbuilt snapshot [`01-xen-419-ioreq-p2m-uaf.patch`](../../patches/fourth-pass/01-xen-419-ioreq-p2m-uaf.patch).
2. **Withdrawn stage-one claim:** Historical `QSTUB-01`/`QSTUB-05` QEMU impact and a `video-model none` workaround were never validated on a patched running Qubes stubdomain. Do **not** change and restart `sys-net` or `sys-usb` on the strength of this source-only suggestion; no complete HVM-to-stubdomain-to-host chain was demonstrated. [Correction with the exact evidence limits](../../verification/maintainer-triage/2026-12-02-qemu-and-frontends-correction.md).

## Technical Details & Fix Summary

- **Upstream files:** `xen/arch/x86/hvm/ioreq.c:135-200`, `xen/common/ioreq.c:702-789`, `xen/common/memory.c:377-416, 1422`, `xen/arch/x86/mm/p2m.c:523-752`, `xen/common/page_alloc.c:2520-2576`, `xen/include/xsm/dummy.h:84-95`.
- **Verified Xen 4.19.6-6 fix ([`11325-xen-419-ioreq-p2m-uaf.patch`](../../patches/verified/xen-qemu/11325-xen-419-ioreq-p2m-uaf.patch), replacing earlier snapshot [`01-xen-419-ioreq-p2m-uaf.patch`](../../patches/fourth-pass/01-xen-419-ioreq-p2m-uaf.patch)):**
  1. In `ioreq_server_get_info()` (`xen/common/ioreq.c`), rejects `s->enabled && !s->ioreq.page` with `-EBUSY` before an already-enabled server can map the legacy GFN.
  2. Tracks `iorp->p2m_removed` and verifies `p2m_is_ram(p2mt)`, `mfn_eq(mfn, page_to_mfn(iorp->page))`, and `(iorp->page->count_info & PGC_allocated)` before removing or re-inserting `iorp->gfn` in `hvm_remove_ioreq_gfn()` / `hvm_add_ioreq_gfn()`.
  3. Passes `git apply --check` cleanly against `/srv/qubes-lab/tcb/xen-4.19` and passes ASan/UBSan verification in [`verify_xen_fixes.c`](../../reproducers/fourth-pass/xen-419-ring-minus-1/verify_xen_fixes.c) ([Trace 18](../../traces/18-asan-xen-419-ring-minus-1-ioreq-grant-vcpu-compat-emul.txt)).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class D (Ring -1 Xen hypervisor `RIP` control not demonstrated — `0` indirect branches in `ioreq`, modeled in Proof 19 as reaching a Xen `vcpu` timer callback before the fix, not tested on a live hypervisor; lab-assisted cross-domain page alias pre-fix -> `PROBE_MAPPED = 0` live in Trace 33 and `PC_CONTROLLED = 0` in standalone model post-fix)
- **What the proof shows:** Disassembling all 11 `ioreq` lifecycle symbols in `xen-syms` (`823` instructions) and inspecting `struct ioreq_server` / `struct ioreq_page` via DWARF `pahole -E` confirms **`0` dynamic indirect calls/jumps and `0` function pointers** (`PRE_FIX_RING_MINUS_1_HYPERVISOR_RIP_CONTROLLED = 0` on the `ioreq` path itself). *(Note: on x86 Xen without `SEPARATE_XENHEAP`, `alloc_xenheap_pages()` draws from the same free heap pool — including `struct vcpu` pages with embedded timer callbacks — and reuse of the freed page by Xen's own heap was not tested, so hypervisor compromise cannot be excluded pre-fix.)* Before the fix, the 5-hypercall sequence left a freed physical RAM page mapped writable (`p2m_ram_rw`) at `GFN 0xfeff0` in the paired HVM qube; **only when the lab deliberately reassigned that freed page to a victim code/callback page** did writing through `0xfeff0` divert victim execution (`canary_hits = 1, PC_CONTROLLED = 1` in `test_pc_11325_xen_ioreq.c`, matching lab-assisted `Trace 23`; an unassisted `guest → stubdomain → dom0` chain was not demonstrated). With `11325-xen-419-ioreq-p2m-uaf.patch` applied, live booted `xen.gz` records `PROBE_MAPPED = 0` ([Trace 33](../../traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt)), and standalone models (`test_pc_11325_xen_ioreq.c` `Paths A, B1, B2, B3` + [Proof 17e](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md) `M6`/`M12`) report `-EFAULT`, `canary_hits = 0`, and `PC_CONTROLLED = 0`.
- **Proof artifacts & recorded trace:** [`lane-02-11325-xen-ioreq.md`](../../verification/pc-control-proofs/proofs/lane-02-11325-xen-ioreq.md) (JSON verdict: [`lane-02-11325-xen-ioreq.json`](../../verification/pc-control-proofs/verdicts/lane-02-11325-xen-ioreq.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Multi-step chain verification (`HVM → Stubdomain → Xen #11325 → Victim / !SEPARATE_XENHEAP vcpu timer`):** [`lane-19-chain-hvm-stubdom-xen-dom0.md`](../../verification/pc-control-proofs/proofs/lane-19-chain-hvm-stubdom-xen-dom0.md) ([Trace 47](../../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt)) models the 3-hop chain from QEMU stubdomain callbacks (`piix3-ide`/`lsi53c895a`) through `#11325` into both victim-domain callback pages and x86 `!SEPARATE_XENHEAP` `vcpu` timer structs, and verifies that the `11325` Xen patch closes `#11325` against any compromised stubdomain (`PC_CONTROLLED = 0`), while the QEMU fixes remove the modeled Stage-1 device bugs.
- **Reproduce from a clone of this repository:**
  ```bash
  PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-02-11325-xen-ioreq/tests/run_test.py
  ```

