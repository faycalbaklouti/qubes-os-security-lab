# Lane XK-review-carbon: Hostile Review of Nine Anonymous Xen RFC Patch Kits

Read-only review on `xen.git` `staging` `fd1959f8f6f5` (12 Dec 2026). Nothing was sent.
All 10 patches (across the 9 in-scope Xen kits; GRUB excluded) were tested first-hand with `git am`, `--whitespace=error`, and `x86_64` `CONFIG_DEBUG=y` + `CONFIG_DEBUG=n` builds (zero warnings), and all three existing harnesses (`vpic`, `libxl_qmp`, `vchan-socket-proxy`) were rerun from scratch in `/srv/qubes-lab/runs/completion-20261212/XK-review-carbon/`. Temporary `git worktree` was deleted after verification.

## Must-Fix Blockers Caught Before Mailing

1. **Two hallucinated `Fixes:` commit hashes in Group B (`unknown revision` in `xen.git`):**
   - `02-vcpu-time-remote-update`: `c2e285ea0e6c` does not exist -> real hash is **`c2e285ea0e6d`** (`"x86: update GADDR based secondary time area"`).
   - `03-gnttab-eperm`: `753cb68e653f` (in both commit body and `Fixes:`) does not exist -> real hash is **`753cb68e6530`** (`"x86/p2m: guard (in particular) identity mapping entries"`).
2. **Leaked internal bot `From:` identity in Group A VT-d cover letter:**
   - `xen-vtd-fault-regs-rmrr/0000-cover-letter.patch` has `From: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>` instead of `From: faycalbaklouti <uugzozefng@proton.me>`, plus `"found by reading the code"` and `"Not built for arm64"` on x86-only code.
3. **MISRA C Rule 20.7 & `CODING_STYLE` violation in `xen-vtd-fault-regs-rmrr` Patch 2/2:**
   - `for_each_rmrr_device(rmrr, bdf, idx)` in `xen/drivers/passthrough/vtd/dmar.h` leaves macro parameters unparenthesized and omits spaces inside `for ( ... )`. Andrew Cooper just fixed Rule 20.7 in `dmar.h` (`0c40d08f7c`), so Xen's ECLAIR CI will flag this unless written as:
     ```c
     for ( (idx) = 0; (idx) < (rmrr)->scope.devices_cnt && \
           ((bdf) = (rmrr)->scope.devices[idx]); (idx)++ )
     ```
4. **Unnecessary common-code touch in `02-vcpu-time-remote-update`:**
   - Touching `xen/common/domain.c:1953` (`map_guest_area` for `VCPUOP_register_vcpu_info`, where `v` is already paused) skips initial `vcpu_info(v, time)` population for remote vCPUs >= 32 and pulls in four ARM/common maintainers. Guarding `if ( v != current ) return true;` at the top of `update_secondary_system_time()` in `xen/arch/x86/time.c` (alongside `if ( v == current )` at the two unlocked `VCPUOP_register_vcpu_time_memory_area` sites) is cleaner, preserves `vcpu_info.time` initialization, and stays 100% inside `xen/arch/x86/`.
5. **End-to-end runtime proof (user rule, 12 Dec 2026):**
   - None of the 10 patches has booted/executed a patched Xen hypervisor or installed toolstack binary end to end yet. Every kit is feasible to test end to end on AWS (via throwaway nested QEMU/KVM Xen VMs, XTF, or `perf2bm` throwaway qubes for non-crashing userspace tools) per `verdicts.json` `e2e_plan`s; `04-msix-desc-rcu` must fall back to **HOLD** if QEMU Q35 `intel-iommu` cannot run nested HVM MSI-X passthrough teardown.
6. **Opus 5.5 prose pass:** Required on all final commit messages and `---` notes after inserting end-to-end traces.

## Group B `Cc: security@xenproject.org` Judgement

- **`01-vpic-poll-lock` — YES (after nested-KVM e2e crash/fix proof):** Unprivileged >=2-vCPU x86 HVM guest via port I/O `0x20`/`0x21` reaches `BUG_ON(irq < 0)` in `vpic_intack()`, compiled into `CONFIG_DEBUG=n` release builds (host DoS). Meets all 3 steps of Xen `AGENTS.md` §5.1 and is already public since 5 Dec 2026.
- **`02-vcpu-time-remote-update` — YES (after fixing `c2e285ea0e6d` hash and running nested-KVM e2e proof):** Unprivileged >=2-vCPU x86 guest triggers unlocked 32-byte hypervisor write through `time_guest_area.map` after `put_page_and_type(pg)` dropped page and `PGT_writable_page` references (fatal `#PF` in debug builds; write to freed/re-typed page in release builds). Meets §5.1 ("cannot rule out" cross-boundary effect) and is already public since 3 Dec 2026.
- **`03-gnttab-eperm` — NO (`xen-devel` only):** Fires `ASSERT_UNREACHABLE()` in `CONFIG_DEBUG=y` builds only; release builds return `GNTST_bad_page`. Explicitly excluded from security issues by `AGENTS.md` §5.1 step 1. (Note below `---` that `hvmemul_acquire_page()` in `xen/arch/x86/hvm/emulate.c:497` has the same missing `case -EPERM:`.)
- **`04-msix-desc-rcu` — NO as-is (unexecuted); YES once nested Q35 VT-d MSI-X passthrough e2e passes (otherwise HOLD):** Code path verified in both Xen `fd1959f8f6f5` and QEMU 9.0.2 (`xen_pt_config_init.c:1556` -> `xen_pt_msix_disable()` unmaps PIRQs one vector at a time when guest clears `PCI_MSIX_FLAGS_ENABLE`). Meets §5.1 steps 1–3 for non-shared HVM PCI passthrough, and is public since 5 Dec 2026, but mailing an unbooted `msi.c` RCU lifetime change to `security@` without runtime verification is not acceptable.

## Verdict Summary Tables

### Group A (`H2-public-fixes/kits/`)

| Kit / Patch | Verdict | Evidence Verified | Required Changes + End-to-End Requirement |
|---|---|---|---|
| `xen-hvm-mtrr-save` (1/1) | `SEND_CHANGED` | Live pre-fix `xen-hvmctx` + x86_64 dbg/rel builds | Drop x86-irrelevant arm64 note; boot patched Xen in nested KVM on AWS, run `xl save`/`xl restore` on HVM guest, attach before/after MTRR proof; Opus 5.5 pass. |
| `xen-vtd-fault-regs-rmrr` (1/2 `clear_fault_bits`) | `SEND_CHANGED` | Source + x86_64 dbg/rel builds | Fix `0000-cover-letter.patch` `From: sisyphus-dev-ai` -> `faycalbaklouti <uugzozefng@proton.me>`, drop `"found by reading"` & arm64 line; boot under QEMU Q35 `intel-iommu` built with `DMAR_FRCD_REG_NR=4` to prove `FRCD[1..3]` clear; Opus 5.5 pass. |
| `xen-vtd-fault-regs-rmrr` (2/2 `for_each_rmrr_device`) | `SEND_CHANGED` | Source + x86_64 dbg/rel builds | Fix MISRA Rule 20.7 macro parens `((idx), (rmrr), (bdf))` + `CODING_STYLE` spaces in `dmar.h`; fix cover letter; boot QEMU Q35 `intel-iommu` with `rmrr=0x100000=00:02.0` + userspace ASan macro test; Opus 5.5 pass. |
| `xen-hypfs-path-buffer` (1/1) | `SEND_CHANGED` | Source + x86_64 dbg/rel builds | Cross-build `arm64` dbg/rel; boot nested KVM Xen with >=2 dom0 vCPUs racing `XEN_HYPFS_OP_read` to show clobber pre-fix and 0 mismatches post-fix; Opus 5.5 pass. |
| `xen-libxl-qmp-early-reply` (1/1) | `SEND_CHANGED` | Reran ASan harness on real `libxenlight.a` (pre 2 fails/SIGABRT, post 3/3 pass) | Run real `xl qemu-monitor-command` + built `libxenlight.so` against early-reply QMP socket (pre SIGABRT, post protocol error) and real QEMU HVM guest regression check; Opus 5.5 pass. |
| `xen-vchan-socket-proxy-eagain` (1/1) | `SEND_CHANGED` | Reran ASan harness on real `vchan-socket-proxy.c` + `.o` build | Add author `Marek Marczykowski-Górecki <marmarek@invisiblethingslab.com>` to `Cc:`; run two real `vchan-socket-proxy` endpoints over real Xen vchan triggering shared-fd `EAGAIN` + 1 MiB transfer check; Opus 5.5 pass. |

### Group B (`H3-xen-boundary/kits/`)

| Kit / Patch | Verdict | `Cc: security@` | Evidence Verified | Required Changes + End-to-End Requirement |
|---|---|---|---|---|
| `01-vpic-poll-lock` | `SEND_CHANGED` | **Yes** (after e2e) | Reran `vpic.c` interleaving harness (pre `BUG_ON`, post pass) + x86_64 dbg/rel builds | Trim trailing dot in `Fixes: 00a70f44a68c` & use `x86/vPIC:` per `a66b02a6b6`; reproduce `BUG_ON(irq < 0)` on booted release `xen.gz` in nested KVM on AWS (2-vCPU HVM guest racing OCW3 poll read vs SMM) and verify patched survival; Opus 5.5 pass. |
| `02-vcpu-time-remote-update` | `SEND_CHANGED` | **Yes** (after e2e) | Source + x86_64 dbg/rel builds | **Fix hallucinated `Fixes:` `c2e285ea0e6c` -> `c2e285ea0e6d`**; move 3rd hunk from `common/domain.c` to `if ( v != current ) return true;` in `update_secondary_system_time()` (`x86/time.c`) and drop ARM Ccs; run 2-vCPU nested-KVM XTF race test hitting `#PF`/stale write pre-fix and passing post-fix; Opus 5.5 pass. |
| `03-gnttab-eperm` | `SEND_CHANGED` | **No** (debug-only `ASSERT`) | Source + x86_64 dbg/rel builds | **Fix hallucinated `753cb68e653f` -> `753cb68e6530` in body & `Fixes:`**; cross-build `arm64`; note `hvmemul_acquire_page()` (`x86/hvm/emulate.c:497`) below `---`; run 1-hypercall `GNTTABOP_copy(0xfee00)` on nested-KVM `CONFIG_DEBUG=y` Xen (pre `ASSERT_UNREACHABLE`, post `GNTST_bad_page`); Opus 5.5 pass. |
| `04-msix-desc-rcu` | `SEND_CHANGED` (or **`HOLD`** if e2e blocked) | **Yes only after e2e** (**No / HOLD** if unbooted) | Source (Xen + QEMU 9.0.2) + x86_64 dbg/rel builds | Add `Fixes: a35137373aa9` and `Fixes: 43147e03e8f4`; run nested QEMU Q35 `intel-iommu` + passed-through `e1000e`/`nvme` 2-vCPU HVM MSI-X disable vs MMIO table race test (if QEMU nested VT-d blocks MSI-X passthrough, **HOLD**); Opus 5.5 pass. |
