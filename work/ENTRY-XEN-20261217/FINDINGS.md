# ENTRY-XEN-20261217 — Findings, Leads, and Code Notes

Ranked by worst plausible severity under the Qubes OS threat model. All items are reported to the verifier lane (`ENTRY-XEN-20261217-ver`); nothing was queued or submitted.

---

## Rank 1 — FINDING-02: R4.4 `xenstored` makes `@releaseDomain` world-readable with `WATCHDEPTH`, exposing real-time shutdown/destruction timestamps and sequential domids of all other qubes

- **Affected trees**: Qubes R4.4 (`QubesOS/qubes-vmm-xen` `main` `9b0525d` / Xen `RELEASE-4.22.0`, `QubesOS/xen` `dev-qubes` `119f9b8f47`, upstream `xen.git` `staging` `bc0508cfb9`). **Not affected**: Qubes R4.3 (Xen `4.19.6`, where `@releaseDomain` has `{ dom0, XS_PERM_NONE }`).
- **Location**:
  - `tools/xenstored/core.c:2328-2350` (`setup_structure()`, upstream commit `258263a4fb`, *"tools/xenstored: allow @releaseDomain watch for all domains"*, 29 Apr 2026): creates `@releaseDomain` with `{ priv_domid: XS_PERM_NONE, DOMID_ANY: XS_PERM_READ }`.
  - `tools/xenstored/domain.c:46-48` (`XENSTORE_FEATURES`): enables `XENSTORE_SERVER_FEATURE_WATCHDEPTH` by default for every domain.
  - `tools/xenstored/domain.c:645-663, 685, 719` (`fire_special_watches()`, `destroy_domain()`, `do_check_domain()`): fires `@releaseDomain/<domid>` (`WATCH_DOM`, `MATCH_DEPTH`) whenever **any** domain shuts down or is destroyed.
  - `tools/xenstored/watch.c:147-179, 231-267` (`fire_watches()`, `do_watch()`): `watch_permitted()` checks only read permission on the `@releaseDomain` node (now true for `DOMID_ANY`), and `MATCH_DEPTH` delivers `"@releaseDomain/<domid>"` to any connection with `XS_WATCH("@releaseDomain", token, "1")`, regardless of whether the watcher had any relationship to `<domid>`.
- **Four security grounds**:
  1. **Attacker and control**: Any compromised unprivileged qube (AppVM or DispVM) that can send XenStore requests over its own xenbus ring (all default Qubes qubes).
  2. **Boundary crossed**: Untrusted qube -> cross-qube / dom0 lifecycle metadata (isolation regression from R4.3 to R4.4).
  3. **Precondition**: Default Qubes OS R4.4 configuration running Xen 4.22 C `xenstored` with unmodified upstream `@releaseDomain` permissions and `WATCHDEPTH` enabled. No user interaction, PCI passthrough, or stubdomain required.
  4. **What was shown**: An unprivileged domain (`dom10`) registering `XS_WATCH("@releaseDomain", "tok1", "1")` receives `"@releaseDomain/20"` on both shutdown and destruction of an unrelated domain (`dom20`) on unmodified R4.4 `tools/xenstored`, whereas unmodified R4.3 `tools/xenstored` delivers zero events to `dom10`. Combined with Qubes Patch `1011` (strictly sequential, non-reused domids), this leaks exact shutdown/teardown timing for every qube on the system, total domain creation count since boot, disposable VM completion timing (e.g., split-gpg/split-ssh/DispVM tasks), and consecutive domid pairs identifying HVM + `-dm` stubdomains.
- **Intended-design caveat**: Upstream commit `258263a4fb` intentionally made `@releaseDomain` world-readable so unprivileged driver/backend domains can watch peer teardown without dom0 changing permissions, and `qubes-core-vchan-xen` commit `866285a` uses `@releaseDomain/<domid>` on Xen 4.22+ (though its comment assumed only privileged callers received it). No qube names, memory contents, or guest data are exposed — only numeric domids and lifecycle timestamps.
- **Evidence tier**: **Source-bound ASan/UBSan test** on unmodified `RELEASE-4.19.6` (R4.3) and `RELEASE-4.22.0` (R4.4) `tools/xenstored` (with `xenmanage`/`xengnttab`/`xenevtchn` mocked in `scripts/xs-test/`). Not yet run in a live booted R4.4 Xen 4.22 dom0.
- **Raw logs & scripts**:
  - `logs/xs-r43-releaseDomain.log` (R4.3 control: 0 cross-domain events to `dom10`)
  - `logs/xs-r44-releaseDomain.log` (R4.4: `[guest10-after-dom20-shutdown] ... body=@releaseDomain/20|tok1|` and `[guest10-after-dom20-dead] ... body=@releaseDomain/20|tok1|`)
  - `scripts/xs-test/{core_wrap_r43.c,core_wrap_r44.c,stubs_r43.c,stubs_r44.c,build_and_run.sh}`
- **Duplicate search**: Searched `/srv/qubes-lab/runs/completion-20261212/` (all lanes and `JUDGE-QUEUE/`), `/srv/qubes-lab/tracker/` (`advisories/`, `proofs/`, `docs/submissions.md`), and GitHub (`QubesOS/qubes-issues`, `QubesOS/qubes-vmm-xen`) for `DOMID_ANY`, `manual_node_perms`, and `releaseDomain`. Zero prior findings or issues cover this R4.4 regression.
- **Proposed `kind:priority`**: **`[sec:low]`** (real cross-qube metadata/timing disclosure regression under Qubes' compartment-isolation model, low impact because only numeric domids and shutdown timestamps are revealed; verifier to confirm whether Qubes classifies this as `[sec:low]` or `[bug:low]` hardening).
- **Direction for a future Claude fix (not written here)**: In Qubes R4.4 `xenstored` (or a Qubes boot/policy hook), keep `@releaseDomain` restricted to `priv_domid` by default (matching R4.3) or restrict unprivileged `@releaseDomain/<domid>` watches to peer domids explicitly granted access, while checking whether unprivileged vchan/backend domains (`sys-net`, `sys-usb`, `sys-gui`) need explicit per-domain permission.

---

## Rank 2 — FINDING-01: R4.3 HVM with PCI passthrough triggers unconditional all-pCPU `WBINVD` on every guest MTRR write even with VT-d `iommu_snoop`

- **Affected trees**: Qubes R4.3 (`xen-hypervisor-4.19.6-7` live on `perf3bm`, `QubesOS/qubes-vmm-xen` `release4.3` `60777e8` / `4.19.6-9`). **Already fixed in R4.4**: Xen `4.22.0` (`qubes-vmm-xen` `main`) carries upstream commits `50bbacacb8`, `3125ca0da2`, and `2d779cabdd` (2025, Roger Pau Monne), which restrict `memory_type_changed()` flushes to domains with cache-flush permission on CPUs lacking self-snoop or IOMMUs lacking snoop control.
- **Location**: `xen/arch/x86/hvm/mtrr.c:779-787` (`memory_type_changed()`, called from `mtrr_def_type_msr_set()` and `mtrr_var_range_msr_set()` on every effective MTRR MSR write). Contrast with `xen/arch/x86/hvm/vmx/vmx.c:3761-3770` (`vmx_wbinvd_intercept()`), which skips the flush whenever `iommu_snoop` is true.
- **Four security grounds (and why this is availability-only / non-security under Qubes)**:
  1. **Attacker and control**: Kernel of any compromised HVM qube with an assigned PCI device or I/O resource (default Qubes `sys-net`, `sys-usb`, or any PCI-passthrough HVM) writing `MSR_MTRRdefType` (or variable-range MTRR MSRs).
  2. **Boundary crossed**: Compromised passthrough HVM -> host-wide physical CPU cache / dom0 & sibling-qube CPU performance (availability / performance interference only; no confidentiality or integrity break).
  3. **Precondition**: Qubes R4.3 (Xen 4.19.6) on standard Intel VT-d / AMD-Vi hardware with snoop control enabled (default on modern Qubes systems where `sys-net` and `sys-usb` are HVMs with PCI devices).
  4. **What was shown**: Live on bare-metal Qubes OS 4.3.2 (`perf3bm`, Xeon E-2386G, 6 pCPUs, `smt=off`, VT-d Snoop Control enabled, KSM off in dom0, shipped `xen-hypervisor-4.19.6-7.fc41`, `boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd`). Because `libxl` refuses `passthrough="enabled"` on x86 PVH guests, an unused I/O-port grant (`ioports = [ "2e8-2ef" ]`) was used on the PVH XTF domain so `cache_flush_permitted(d)` is true (identical predicate to an HVM with PCI passthrough):
     - Control (`passthrough="disabled"`, `cache_flush_permitted == false`): `1,439,206` and `1,379,645` `MTRRdefType` toggles (`0x806 <-> 0x800`) in 1.5 s (`avg 1,042–1,087 ns`). Concurrent dom0 8 MiB buffer sum (`cachebench`) stayed flat: `720.6` passes/100 ms outside window vs `727.5` inside (`min 577`).
     - With I/O resource (`cache_flush_permitted == true`): `1,731` toggles in 1.5 s (`avg 870,158 ns`, ~800x slower due to all-pCPU `flush_all(FLUSH_CACHE)` IPIs). Concurrent dom0 `cachebench` throughput dropped >50%: `695.2` passes/100 ms outside window vs `333.4` inside (`min 174`).
- **Evidence tier**: **Live bare-metal Qubes OS 4.3.2** (shipped `xen-hypervisor-4.19.6-7`, KSM off in dom0, with I/O-port grant stand-in for PCI passthrough on PVH XTF guest).
- **Raw logs & scripts**:
  - `logs/perf3bm/e2e-entryxen-mtrr-nopt-20261217T201859Z.log`, `logs/perf3bm/e2e-entryxen-mtrr-nopt-20261217T201950Z.log`
  - `logs/perf3bm/e2e-entryxen-mtrr-pt-20261217T201957Z.log` (and `201906Z` documenting the `passthrough="enabled"` PVH refusal)
  - `logs/perf3bm/cachebench-nopt.txt`, `logs/perf3bm/cachebench-pt.txt`
  - `scripts/xtf/exp-entryxen-mtrr/{main.c,Makefile}`, `scripts/run/{cachebench.c,e2e-entryxen-mtrr-nopt.cfg,e2e-entryxen-mtrr-pt.cfg,run-mtrr.sh}`
- **Duplicate search**: Distinct from tracker advisory 45 patch `0014` (which backported `d63b2c60f7` for stubdomain `XEN_DMOP_pin_memory_cacheattr`; the Opus review on `0014` briefly noted 4.19's `memory_type_changed()` lacked newer upstream conditions, without testing or reporting guest MTRR MSR writes). Distinct from `XK-e2e2` (`hvm_save_mtrr_msr`). GitHub search (`QubesOS/qubes-issues` `MTRR`, `wbinvd`, `author:faycalbaklouti MTRR`) returned 0 duplicates.
- **Proposed `kind:priority`**: **`[bug:low]`** (non-security availability/performance interference on R4.3 only; already fixed in upstream Xen 4.22 / R4.4; tracker-only per the 14 Dec non-security rule).

---

## Rank 3 — FINDING-03: R4.4 / upstream `staging` `xenstored` NULL-pointer dereference (`SIGSEGV`) in `domain_alloc_permrefs()` on dom0 socket `XS_SET_PERMS` with `DOMID_ANY`

- **Affected trees**: Qubes R4.4 (`QubesOS/qubes-vmm-xen` `main` `9b0525d` / Xen `RELEASE-4.22.0`, `QubesOS/xen` `dev-qubes` `119f9b8f47`) and upstream `xen.git` `staging` HEAD (`bc0508cfb9`, 17 Dec 2026). **Not affected**: Qubes R4.3 (Xen `4.19.6`, before `DOMID_ANY` support).
- **Location**: `tools/xenstored/domain.c:1774-1788` (`domain_alloc_permrefs()`, introduced in upstream commit `42aeed3b53`, 29 Apr 2026), called from `do_set_perms()` (`tools/xenstored/core.c:1844`).
  ```c
  if (domid == DOMID_ANY) {
      if (!(conn->domain->features &
            XENSTORE_SERVER_FEATURE_DOMID_ANY))
          perms->p[i].perms |= XS_PERM_IGNORE;
      continue;
  }
  ```
  Every dom0 Unix-socket client (`add_socket_connection()` in `posix.c:327`) has `conn->domain == NULL`. Contrast with `feature_available()` (`domain.c:395-402`), which explicitly handles `!conn->domain`.
- **Four security grounds (and why this is non-security)**:
  1. **Attacker and control**: dom0 privileged client over `/run/xenstored/socket` sending `XS_SET_PERMS` with `DOMID_ANY` (`0x7FF5` = `32757`, e.g., `xenstore-chmod /path n0 r32757`). Unprivileged guests always connect via shared ring (`conn->domain != NULL`) and **cannot** trigger this NULL dereference.
  2. **Boundary crossed**: None (dom0 -> dom0 `xenstored` daemon crash). Not a security vulnerability under the Qubes or Xen threat model.
  3. **Precondition**: Xen 4.22+ C `xenstored`; any dom0 socket call setting a `DOMID_ANY` node permission (for example, restoring or modifying `@releaseDomain`'s default `n0, r32757` permissions).
  4. **What was shown**: Source-bound ASan/UBSan test on unmodified `RELEASE-4.22.0` `tools/xenstored` crashed immediately with `runtime error: member access within null pointer of type 'struct domain'` and `AddressSanitizer: SEGV on unknown address 0x000000000014` in `domain_alloc_permrefs()` at `domain.c:1784` -> `do_set_perms()` at `core.c:1844`.
- **Evidence tier**: **Source-bound ASan/UBSan test** on unmodified R4.4 `tools/xenstored`.
- **Raw logs & scripts**:
  - `logs/xs-r44-domid-any-segv.log`
  - `scripts/xs-test/{core_wrap_r44.c,stubs_r44.c,build_and_run.sh}`
- **Duplicate search**: Searched all lanes, `JUDGE-QUEUE/`, tracker, `submissions.md`, and GitHub (`author:faycalbaklouti domain_alloc_permrefs`), plus verified unfixed in upstream `xen.git` `staging` `bc0508cfb9`. Zero duplicates.
- **Proposed `kind:priority`**: **`[bug:low]`** (non-security upstream Xen 4.22 / `staging` functional crash, dom0-only trigger; tracker-only / upstream non-security bug note).
- **Direction for a future Claude fix (not written here)**: Replace `!(conn->domain->features & XENSTORE_SERVER_FEATURE_DOMID_ANY)` in `domain_alloc_permrefs()` with `!feature_available(conn, XENSTORE_SERVER_FEATURE_DOMID_ANY)` (matching `watch.c:241`).

---

## Rank 4 — LEAD-01 (Downgraded to Code Note): Unbounded accessed-bit `cmpxchg` retry loop in `task_switch_load_seg()`

- **Affected trees**: R4.3 (`4.19.6-9`), R4.4 (`4.22.0-1`), and `staging` (`bc0508cfb9`).
- **Location**: `xen/arch/x86/hvm/hvm.c:2918-2973` (`task_switch_load_seg()`, from `623e837167` in 2007). Loops `do { ... } while (!(desc.b & 0x100) && writable && cmpxchg(&pdesc->b, desc.b, desc.b | 0x100) != desc.b)` with no preemption check. By contrast, the instruction emulator's `protmode_load_seg()` (`x86_emulate.c:1020-1044`) was changed in `3aaa72b3f1` (2018) to return `X86EMUL_RETRY` so the vCPU re-enters the guest and stays preemptible.
- **Live bare-metal test result (`perf3bm`, Xeon E-2386G, KSM off, shipped `xen-hypervisor-4.19.6-7`)**:
  - XTF 32-bit HVM/PVH test (`exp-entryxen-tsrace`, 1 BSP + 3 tight-loop descriptor-writer APs pinned to 4 online pCPUs 8/4/6/10, 300 ms bounded runs, `logs/perf3bm/e2e-entryxen-tsrace-20261217T201826Z.log` & `201827Z.log`):
  - Control (writers idle): `56,692` and `61,237` switches, best `7,526`/`7,512` cycles, `>1 ms` tails: `7` and `2`, worst `12.0M`/`10.3M` cycles.
  - Race (3 writers continuously flipping descriptor bits with A=0): `36,403` and `35,117` switches, best `7,550`/`7,520` cycles, avg cost roughly doubled (`9,254 -> 19,408` cycles), `>1 ms` tails: `7` and `8`, worst `8.7M`/`7.9M` cycles (`2.3–2.5 ms`) — smaller than the control worst-case scheduling tails.
  - **Outcome**: The `cmpxchg` loop converges after a few retries on real x86 hardware; a long pCPU stall was **not reproduced**. Downgraded from security lead to a non-security hardening code note (`[bug:low]`, tracker-only).
- **Evidence tier**: **Live bare-metal Qubes OS 4.3.2** (refuting practical stall impact) + source reading.
- **Raw logs & scripts**: `logs/perf3bm/e2e-entryxen-tsrace-20261217T201446Z..201827Z.log`, `scripts/xtf/exp-entryxen-tsrace/`, `scripts/run/{e2e-entryxen-tsrace.cfg,run-one.sh}`.
- **Duplicate search**: Zero duplicates in tracker, lanes, or GitHub (`QubesOS/qubes-issues "task switch" xen`, `author:faycalbaklouti "task switch"`).

---

## Latent & Previously Known Items Confirmed During Audit (Not Claimed as New Findings)

1. **`xen/arch/x86/hvm/io.c:308` (`relocate_portio_handler`)**: writes `(handler->portio.size = size)` instead of `==` (present in R4.3, R4.4, `staging`). Latent coding bug only — all callers pass the registered size, so no runtime effect.
2. **`xen/arch/x86/hvm/intercept.c:229-240` (`hvm_next_io_handler`)**: post-increments `d->arch.hvm.io_handler_count` past `NR_IO_HANDLERS` (`32`) on failure. Unreachable — HVM domUs register 16–17 handlers with no guest-driven registration path.
3. **`xen/arch/x86/hvm/domain.c:189-248` (`arch_set_info_hvm_guest`)**: R4.3 does not mask RFLAGS reserved bits (fixed in R4.4 via `dbd936248f`); CR0/CR3 reserved bits unchecked in both. Only causes `domain_crash()` of the calling guest on VM entry.
4. **Known earlier/upstream items confirmed still present**:
   - **XSA-510 (`xen/arch/x86/hvm/emulate.c:292-303`)**: `hvmemul_do_io()` `BUG()`s on `X86EMUL_RETRY` from `g2m_portio_{read,write}` (I/O-BAR passthrough HVM). Unpatched in both `release4.3` (`4.19.6-9`) and `main` (`4.22.0-1`); already recorded as DoS-only / NOT-INCLUDED in Qubes' XSA tracker and `EXP-U24/xsa-table.md` (corrects `EXP-U39`'s note that only vPCI returns `RETRY`).
   - **Advisory 45 (`0001` `vpic.c` poll RMW race, `0004` `vpt.c` `pt_irq_vector` `vpic[isa_irq >> 3]`)**: confirmed still present in both R4.3 and R4.4.
   - **Advisory 06 (`qubes/qmemman/algo.py:56` 310-digit `OverflowError`)**: confirmed still unfixed in `qubes-core-admin` HEAD.
   - **`XK-e2e2` (`mtrr.c:711-715` `hvm_save_mtrr_msr` copies `var_ranges[0]` for every index)**: still present in R4.3, R4.4, and `staging`; save/restore unused in Qubes.
   - **R4.4 `qubes-vmm-xen` `main` (`4.22.0-1`) XSA gap (including XSA-514 in `tools/xenstored/watch.c:356` and XSAs `535`/`537`/`538`/`543`/`552`)**: already tracked in `EXP-U56` N02 and `proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/`.
