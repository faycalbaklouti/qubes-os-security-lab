# XEN-WAVE-TRIAGE-B7-20261222: Triage and Priority Judgement

`skills loaded: clear-human-communication, qubes-description-quality 2026-12-22T12:27Z`

Independent skeptical triage of eight live-reproduced Xen per-file review findings (`X44-0147R-02`, `X44-0147R-04`, `X44-0147R-06`, `X44-0275-01`, `V-033-01`, `X43-0013-01`, `X43-0020-01`, `X43-0112-01`) from lab lanes `XL-055`, `XL-040`, `XL-039`, `XL-035`, `XL-036`, and `XL-043`.

Every lead was verified directly against the local patched trees `r44` (`Xen 4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches) and `r43` (`Xen 4.19.6` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches), against our own partial clone of upstream `xen.git` (`staging` `779c0514aa`, `stable-4.22` `59e7e39179`, `stable-4.21` `5304bfb157`, `stable-4.20` `fd2ecf4e2b`, `stable-4.19` `f671f965a5`), and against mainline Linux PV dom0 (`arch/x86/pci/xen.c`, `drivers/pci/msi/msi.c`, `drivers/xen/xen-pciback/`) where dom0 reachability decided the severity.

Routing applies the settled 21 Dec 2026 rules:
1. Under Xen `AGENTS.md` section 5.1 and `SUPPORT.md`, true upstream Xen security issues go patchlessly to `security@xenproject.org` (`xen-security`, with an explicit reminder that all our research is public with no embargo), while stub-domain-privileged defense-in-depth bugs go publicly to `xen-devel` (`xen-devel`) or stay in our tracker (`tracker-note`) when low-impact hardening does not warrant a report under the 14 Dec non-security stop.
2. Under the 21 Dec Qubes rule, `QubesOS/qubes-issues` tickets (`qubes-issue`) are filed strictly for items graded `sec:*` under the Qubes OS threat model, never for `[bug:*]` items and never for DoS-only host crashes.

---

## Summary Table

| Lead | Verdict | Duplicate | Trees (`r44`, `r43`) | Qubes `kind:priority` | Xen policy | Lab | Route | Facts sheet |
|---|---|---|---|---|---|---|---|---|
| `X44-0147R-02` | `agree` | `none` | `r44` yes, `r43` yes | `sec:low` | `no` (stubdom `XSM_DM_PRIV`) | `not needed` (`XL-055`) | `xen-devel + qubes-issue` | `FACTS-X44-0147R-02.md` |
| `X44-0147R-04` | `agree` | `none` | `r44` yes, `r43` yes | `bug:low` | `no` (`permissive=1`/dom0 + IRTE blocked) | `not needed` (`XL-055`) | `tracker-note` | `-` |
| `X44-0147R-06` | `agree` | `none` (symmetric twin of 17 Dec `87-LOW`) | `r44` yes, `r43` yes | `bug:low` | `probably yes` (HVM builds mixed list, dom0 restore caveat) | `not needed` (`XL-055`) | `xen-security` | `FACTS-X44-0147R-06.md` |
| `X44-0275-01` | `agree` | `none` | `r44` yes, `r43` yes | `sec:low` | `yes` (cross-domain `%dr6`) | `not needed` (`XL-040`) | `xen-security + qubes-issue` | `FACTS-X44-0275-01.md` |
| `V-033-01` | `agree` (`XL-039` refutes stall) | `none` (fixed 4.20+ via `4f14d97a62`) | `r44` no, `r43` yes | `bug:low` | `no` (1 early IRQ, no stall) | `not needed` (`XL-039`) | `tracker-note` | `-` |
| `X43-0013-01` | `agree` | `none` (refutes `xenoprof-build-option` non-impact) | `r44` no, `r43` yes | `sec:low` | `no` (`EXPERT`-only 4.19-4.21, dropped 4.22+) | `not needed` (`XL-035`) | `qubes-issue` | `FACTS-X43-0013-01.md` |
| `X43-0020-01` | `agree` (hypervisor Path B, `libxl` pauses stubdom) | `none` (covers `X44-0038-01`, `X44-0108-01`) | `r44` yes, `r43` yes | `bug:low` | `no` (stubdom `XSM_TARGET` + non-`libxl` destroy) | `not needed` (`XL-036`) | `xen-devel` | `FACTS-X43-0020-01.md` |
| `X43-0112-01` | `agree` | `duplicate X44-0343-01` (B4 / B4-FIX-ASTRA) | `r44` yes, `r43` yes | `sec:mid` | `yes` (incomplete XSA-456) | `not needed` (`XL-043`) | `duplicate` (follows `X44-0343-01`: `xen-security + qubes-issue`) | `B4-FIX-ASTRA/FACTS-X44-0343-01.md` |

---

## Duplicate Searches Performed

1. **Historical and 2026 XSAs (`xsa-history.tsv` and `https://xenbits.xen.org/xsa/xsa.json`, all 550 entries through `XSA-552` on 15 Dec 2026):**
   - Checked every XSA touching `msi.c` (`XSA-129`, `XSA-237`, `XSA-337`), `physdev.c` (`XSA-13`, `XSA-16`, `XSA-21`, `XSA-46`, `XSA-87`, `XSA-237`), `pci.c` (none), `irq.c` (`XSA-36`..`XSA-458`), `debug.c` (none), `traps.c` (`XSA-260`, `XSA-444`, etc.), `pv/misc-hypercalls.c` (`XSA-444`), `vmx.c` (`XSA-156`, `XSA-454`, `XSA-518`), `apic.c` (none), `xenoprof.c` (`XSA-146`, `XSA-151`, `XSA-152`, `XSA-313`), `hvm.c` (`XSA-92`, `XSA-491`, etc.), `p2m-basic.c` (`XSA-410`), `hap.c` (`XSA-410`, `XSA-438`), `spec_ctrl.c` (`XSA-456`, `XSA-525`), and `grant_table.c` (`XSA-540`). None fixes any of the eight leads.
2. **Upstream `xen.git` branches (`origin/staging` `779c0514aa`, `origin/stable-4.22` `59e7e39179`, `origin/stable-4.21` `5304bfb157`, `origin/stable-4.20` `fd2ecf4e2b`, `origin/stable-4.19` `f671f965a5`) and 125 `RELEASE-4.*` tags:**
   - Checked all 2026 commits on every touched file and traced introducing commits:
     - `X44-0147R-02`: introduced by `4f78438b45` (`RELEASE-4.19.0`), unfixed on `staging` and `stable-4.19..4.22` (`79a7206451`, `f3a525c259`, `b4a671acf1`, and `3b5ad9efd2` leave the `d->pci_lock` vs `pcidevs_lock()` split unchanged).
     - `X44-0147R-04`: introduced by `082fdc6ce8` and `484d7c852e` (`RELEASE-4.6.0`, post-XSA-129 hardening, correcting the finder/verifier/lab attribution to XSA-237), unfixed on `staging` and `stable-4.19..4.22`.
     - `X44-0147R-06`: `pci_restore_msi_state()` single-type assumption introduced by `372900faf8` (`RELEASE-4.6.0`), unfixed on `staging` and `stable-4.19..4.22`.
     - `X44-0275-01`: present since at least `f7d457524c` (`RELEASE-4.11.0`, XSA-260) and unchanged through `54ef601a66` (`RELEASE-4.20.0`), `staging`, and `stable-4.19..4.22`.
     - `V-033-01`: fixed upstream by `4f14d97a62` (`RELEASE-4.22.0`, `staging`, `stable-4.22`), backported to `stable-4.21` (`76b359a878`) and `stable-4.20` (`207e11f04f`), unbackported to `stable-4.19` (`f671f965a5`).
     - `X43-0013-01`: `CONFIG_XENOPROF` switched to default `n` (`if EXPERT`) in `08e2372c65` (`RELEASE-4.18.0`), `xenoprof` deleted in `69e8aaf9cc` (`RELEASE-4.22.0`, `staging`, `stable-4.22`), `guest_remove_page()` special-page refusal `1c07278d90` landed on `staging` (4 Dec 2026) and is not on `stable-4.19..4.22`.
     - `X43-0020-01`: introduced by `0f2dae9006` and `be1ff5e8f0` (`RELEASE-4.2.2`), unfixed on `staging` and `stable-4.19..4.22`.
     - `X43-0112-01`: introduced by XSA-456 commit `62a1106415` (`RELEASE-4.19.0`), unfixed on `staging` and `stable-4.19..4.22`.
3. **Public `xen-devel` 2026 monthly archives (`lists.xenproject.org/archives/html/xen-devel/2026-01` through `2026-12`, 19,395 message subjects scanned, 135 matching threads inspected):**
   - Inspected `2026-01/msg00252.html` (`Drop xenoprofile support` -> `69e8aaf9cc`), `2026-04/msg00446.html` and `2026-04/msg01012.html` (`handle overflow in TMICT calculation` -> `4f14d97a62` / `207e11f04f`), `2026-10/msg01749.html` (`x86/MSI: drop redundant checking` -> `79a7206451`), `2026-12/msg00532.html` (`vpci/msix: separate out common MSI-X code`, vPCI-only), and `2026-12/msg00709.html` (`refuse to deal with special pages in guest_remove_page()` -> `1c07278d90`). Zero prior public reports exist for `X44-0147R-02`, `X44-0147R-04`, `X44-0147R-06`, `X44-0275-01`, `X43-0013-01`, `X43-0020-01`, or `X43-0112-01`.
4. **Our tracker, `docs/submissions.md`, `ACTIONS.md`, `JUDGE-QUEUE/{items,claimed,done,held}`, `RECHECK.md` / `RECHECK-rev`, `earlier-reviews.tsv`, and prior wave triage batches `XEN-WAVE-TRIAGE-B1..B6`:**
   - Found one wave-batch duplicate: **`X43-0112-01` is the exact `r43` duplicate of `X44-0343-01`**, already triaged and approved for `xen-security + qubes-issue` (`[sec:mid]`) in `XEN-WAVE-TRIAGE-B4-20261221` and updated in `XEN-WAVE-TRIAGE-B4-FIX-ASTRA/FACTS-X44-0343-01.md`.
   - Confirmed `X43-0020-01` is the canonical wave lead covering `r44` finder leads `X44-0038-01` (`XV-005`) and `X44-0108-01` (`XV-012`), neither of which appeared in `B1..B6`.
   - Confirmed `X44-0147R-02`, `-04`, and `-06` are distinct from tracker advisories `85-MEDIUM` (`msixtbl_addr_to_desc` RCU walk), `86-LOW` (`msixtbl_find_entry` after forced detach), `87-LOW` (`__pci_enable_msi` `used_entries` underflow, mailed 17 Dec: symmetric counterpart to `X44-0147R-06`), `proofs/xenproject__xen__msix-host-maskall-leak` (`msix_capability_init` early error return), and B4 `V-016-02` (`__pci_disable_msix` vs `msi_set_mask_bit` `host_maskall` race).
   - Confirmed `V-033-01` is distinct from `RECHECK.md` item 9 (`stime2tsc()` TSC-deadline CPU stall, mailed 16 Dec).
   - Confirmed `X43-0013-01` is distinct from `X43-0013-02` (advisory 45 patch 0003 `xenoprof_reset_buf` `printk` spam) and directly refutes the "no security impact" conclusion of tracker `proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option`.
5. **`QubesOS/qubes-issues` and `QubesOS/qubes-vmm-xen` (anonymous GitHub Search API from `aws` + `GITHUB-SNAPSHOT`):**
   - Searched `QubesOS/qubes-issues` for `pci_msi_conf_write_intercept` (0), `msi_set_mask_bit` (1 unrelated closed `#6859`), `pci_restore_msi_state` (0), `activate_debugregs` (0), `dr6` (14 unrelated kernel/boot panics dumping `%dr6`), `reprogram_timer` (1 unrelated closed `#5606`), `xenoprof` (5 unrelated dmesg pastes), `HVMOP_get_mem_type` (0), `BHI_DIS_S` (0), and `QubesOS/qubes-vmm-xen` for `xenoprof` (0) before hitting the anonymous API rate limit on `QubesOS/qubes-vmm-xen+reprogram_timer`. Checked `QubesOS/qubes-issues` tracker XSA table (`www.qubes-os.org/security/xsa/`) for `XSA-129` (`No`), `XSA-237` (`No`), `XSA-260` (`Yes | QSB-039`), `XSA-313` (`No`), `XSA-410` (`No`), `XSA-444` (`No`), `XSA-456` (`Yes | QSB-102`), `XSA-535` (`Yes | QSB-125`), `XSA-540` (`No`), and `XSA-549` (`No`).

---

## Per-Lead Reasoning and Grounds

### 1. `X44-0147R-02`: `xen/arch/x86/msi.c:1278` / `physdev.c:125` (`pdev->msi_list` locking mismatch)

- **Code verification (`agree`):** Verified on `r44`, `r43`, `staging`, `stable-4.22`, and `stable-4.19`. `physdev_map_pirq()` (`physdev.c:125` `r44`, `:121` `r43`) checks `xsm_map_domain_pirq(XSM_DM_PRIV, d)` and acquires only `read_lock(&d->pci_lock)` around `allocate_and_map_msi_pirq()` (`irq.c:3020-3083` `r44`), which acquires `write_lock(&d->event_lock)`, appends `struct msi_desc` to `pdev->msi_list` (`msi.c:646, 901` `r44`), and on `map_domain_pirq()` error paths (`irq.c:2283-2284, 2371-2372` `r44`) sets `msi_desc->irq = -1` and frees `msi_desc` via `msi_free_irq()` (`list_del` + `xfree`). Meanwhile `pci_conf_write_intercept()` (`pci.c:94` `r44`, `:91` `r43`) -> `pci_msi_conf_write_intercept()` (`msi.c:1270-1326` `r44`) -> `find_msi_entry()` (`msi.c:569-582`) and `PHYSDEVOP_restore_msi[_ext]` (`physdev.c:561-592` `r44`) -> `pci_restore_msi_state()` (`msi.c:1328-1435` `r44`) walk `pdev->msi_list`, write `entry->msi_attrib.guest_masked` (without `desc->lock`), and index `irq_desc[entry->irq]` under `pcidevs_lock()` only.
- **Security grounds:**
  - *Attacker and controlled inputs:* A compromised PV64 device-model stub domain (`sys-net-dm` or `sys-usb-dm`), issuing concurrent failing `PHYSDEVOP_map_pirq` calls (`XSM_DM_PRIV`) and `xen-pcifront` PCI config writes (`allow_interrupt_control=1`).
  - *Boundary:* Stub domain to Xen hypervisor Ring-0 heap and `pdev->msi_list` memory safety.
  - *Precondition:* Default Qubes OS HVM driver domain (`sys-net`, `sys-usb`) on `>= 2` pCPUs, after QEMU compromise in the stub domain.
  - *Effect:* Concurrent list mutation/traversal and Ring-0 heap UAF read/write on `struct msi_desc` (plus out-of-bounds `irq_desc[-1]` lock access if `pci_restore_msi_state()` overlaps).
- **Kind, priority, Xen policy, and route:**
  - Qubes OS: `sec:low` (Ring-0 memory corruption / heap UAF reachable from a default stub domain once compromised, lowered to `low` because it requires stub-domain compromise and `XL-055` proved lock-set disjointness and deterministic assertion failure rather than uninstrumented UAF race frequency).
  - Xen policy (`AGENTS.md` 5.1 Step 1): `no`. Reaching `allocate_and_map_msi_pirq()` requires `XSM_DM_PRIV` (`src->target == d`), and uncompromised `qemu-xen` serializes guest PCI config writes under QEMU's global lock. Stub-domain-privileged bugs are public defense-in-depth reports on `xen-devel`.
  - Evidence (`XL-055/LAB.md`): Live lock-mask proof (`pcidevs=0, pci_lock=1, event_lock=1` vs `pcidevs=1, pci_lock=0, event_lock=0` from a `permissive=0, allow_interrupt_control=1` PV64 `pcifront` domain, 3/3 cycles) and deterministic `find_msi_entry()` lock-assertion panic (3/3 boots) on `r44` debug, KSM off. `lab: not needed`.
  - Route: **`xen-devel + qubes-issue`** (`FACTS-X44-0147R-02.md`).

### 2. `X44-0147R-04`: `xen/arch/x86/msi.c:363, 1142` (`host_maskall` fallback skipped when `guest_maskall` set `MASKALL`)

- **Code verification (`agree`):** Verified on `r44` (`msi.c:363, 1142`), `r43` (`msi.c:363, 1159`), `staging` (`msi.c:363, 1131`), `stable-4.22`, and `stable-4.19`. Introduced in `082fdc6ce8` and `484d7c852e` (`RELEASE-4.6.0`, post-XSA-129 hardening, not XSA-237). When `!memory_decoded(pdev)`, both `msi_set_mask_bit()` and `__pci_disable_msix()` test `!(control & PCI_MSIX_FLAGS_MASKALL)` instead of `!maskall` (`!host_maskall`), so if `guest_maskall` already set hardware `MASKALL`, Xen leaves `host_maskall = false` without masking the MSI-X table entry, re-enabling `PCI_COMMAND_MEMORY` and clearing `guest_maskall` leaves the host-masked or freed MSI-X vector unmasked in hardware.
- **Security grounds:**
  - *Attacker:* Stub domain / passthrough guest with opt-in `permissive=1` (or dom0 clearing `PCI_COMMAND_MEMORY`). Under default `permissive=0`, `XL-055` and `drivers/xen/xen-pciback/conf_space_header.c` (`PCI_COMMAND_GUEST`) confirm neither an HVM guest (`qemu-xen` `emu_mask = 0x0743`) nor a `pcifront` stub domain (`pci_disable_device()` clears only `PCI_COMMAND_MASTER`, and FLR is blocked) can clear `PCI_COMMAND_MEMORY` without resetting MSI-X state.
  - *Boundary:* None crossed on supported IOMMU-enabled passthrough hosts (`SUPPORT.md`: *"Only systems using IOMMUs are supported"*).
  - *Precondition:* Non-default `permissive=1` (or dom0 `setpci`).
  - *Effect:* Unmapped MSI-X vector fires into its cleared IRTE (`Present = 0`) and is blocked by VT-d/AMD-Vi interrupt remapping, logging `INTR-REMAP ... reason 22` in `xl dmesg` (3/3 runs on unmodified `r44` release in `XL-055`, KSM off). No host crash, memory corruption, or cross-domain interrupt delivery.
- **Kind, priority, Xen policy, and route:** Qubes `bug:low`, Xen security policy `no`, `lab: not needed`, route **`tracker-note`** (under the 14 Dec non-security stop and 21 Dec Qubes/Xen rules).

### 3. `X44-0147R-06`: `xen/arch/x86/msi.c:1085` (`__pci_enable_msix` leaves MSI on `pdev->msi_list`, breaking `pci_restore_msi_state`)

- **Code verification (`agree`):** Verified on `r44` (`msi.c:1081-1088`, `1328-1435`), `r43` (`1100-1107`, `1346-1453`), `staging` (`1070-1077`, `1317-1424`), `stable-4.22`, and `stable-4.19`. `__pci_enable_msix()` calls `__pci_disable_msi(old_desc)` without removing `old_desc` (`PCI_CAP_ID_MSI`) from `pdev->msi_list` before `msix_capability_init()` appends `PCI_CAP_ID_MSIX`. `pci_restore_msi_state()` (hoisted in `372900faf8`, `RELEASE-4.6.0`) panics debug builds at `ASSERT(!type || type == entry->msi_attrib.type)` (`:1373` `r44`), and on release builds skips `else if (!type && ...)` (`:1380`), hitting `BUG()` (`:1404`) if `!memory_decoded(pdev)` on an unmasked MSI-X entry or writing stale MSI `control | PCI_MSIX_FLAGS_ENABLE` into `msix_control_reg` (`:1431`, clearing `MASKALL` and leaving both MSI and MSI-X enabled).
- **Dom0 reachability check (mainline Linux & `xen.git/tools`):** Zero callers of `PHYSDEVOP_restore_msi[_ext]` exist in `xen.git/tools`. In mainline Linux PV dom0 (`arch/x86/pci/xen.c:355`, `drivers/pci/msi/msi.c:524, 877`), `xen_initdom_restore_msi()` runs only when `dev->msi_enabled` or `dev->msix_enabled` is `1` in dom0's `struct pci_dev` (both remain `0` for `qemu-xen` HVM passthrough devices, while `xen-pciback` `pciback_ops.c:150, 219` blocks mixed MSI+MSI-X for PV `pcifront` guests). Other dom0 implementations or explicit restore helpers invoking `PHYSDEVOP_restore_msi[_ext]` hit the defect directly.
- **Security grounds:**
  - *Attacker:* Unprivileged HVM guest with a passed-through dual MSI + MSI-X PCI device via unmodified stock `qemu-xen`.
  - *Boundary:* HVM guest to Xen hypervisor (`pci_restore_msi_state()` `BUG()` host crash / `host_maskall` enforcement on `PHYSDEVOP_restore_msi[_ext]`).
  - *Precondition:* Dual MSI+MSI-X passthrough device (`sys-net`/`sys-usb`) plus dom0 invoking `PHYSDEVOP_restore_msi[_ext]` (and `!memory_decoded(pdev)` for Subcase B `BUG()`).
  - *Effect:* Host panic (`ASSERT` on debug, `BUG()` at `msi.c:1404` on release with decoding off) or simultaneous MSI+MSI-X enablement with `MASKALL` cleared (`MSI=0081 MSIX=8004`, 3/3 debug + 3/3 release in `XL-055`, KSM off).
- **Kind, priority, Xen policy, and route:** Qubes `bug:low` (DoS / own-device state only, and Linux PV dom0 skips `PHYSDEVOP_restore_msi[_ext]` for HVM passthrough, no `qubes-issue` per 21 Dec rule). Xen security policy `probably yes` (`AGENTS.md` 5.1 *"If steps 1 to 3 all say yes, or you cannot rule one of them out, treat it as a security issue"*, and direct symmetric twin of our open 17 Dec `security@xenproject.org` report on `__pci_enable_msi()`, `RECHECK.md` item 12 / advisory 87). `lab: not needed`. Route: **`xen-security`** (`FACTS-X44-0147R-06.md`).

### 4. `X44-0275-01`: `xen/arch/x86/debug.c:99` / `traps.c:2198` / `vmx.c:937` (stale physical `%dr6` across context switches)

- **Code verification (`agree`):** Verified on `r44`, `r43`, `staging`, `stable-4.22`, and `stable-4.19`. PV `activate_debugregs()` (`debug.c:99` `r44`, `traps.c:2241` `r43`) and `set_debugreg()` (`pv/misc-hypercalls.c:95` `r44`, `:94` `r43`) write guest `%dr6` into physical `%dr6`, `paravirt_ctxt_switch_from()` (`domain.c:1999-2011` `r44`) clears only `%dr7`. Intel VMX `vmx_save_dr()` (`vmx.c:937` `r44`, `:919` `r43`) reads physical `%dr6` without resetting it to `X86_DR6_DEFAULT`, and `paravirt_ctxt_switch_to()` (`domain.c:2022` `r44`) skips `activate_debugregs()` when incoming PV64 `DR7` is inactive. Under IDT delivery, `handle_DB_IDT()` / `do_debug()` merges the stale physical `%dr6` bits into the incoming PV64 domain's `v->arch.dr6`.
- **Security grounds:**
  - *Attacker:* Any Intel PVH/HVM qube kernel (`MOV %dr6`) or any Intel/AMD PV64 stub domain (`HYPERVISOR_set_debugreg(6, ...)` or `#DB` + `HYPERVISOR_get_debugreg(6)`).
  - *Boundary:* Untrusted PVH/HVM qube or PV64 stub domain <-> PV64 dom0 and other domains sharing a pCPU (cross-domain CPU debug-register state leak and status-bit injection into PV64 `#DB` handlers).
  - *Precondition:* Default IDT delivery (`opt_fred == 0`) and pCPU co-scheduling while the receiving PV64 vCPU has inactive `DR7` (default).
  - *Effect:* 2-6 `%dr6` status bits (`0x0000a000` `BD|BT` on Intel PVH/HVM/PV64->PV64 and AMD PV64->PV64 `TF`, `0x0000a00f` `BD|BT|B0..B3` on AMD PV64->PV64 `ICEBP`) leaked and injected across domains, reproduced 14/14 runs in `XL-040` across bare-metal Qubes OS 4.3.2 Intel `perf2bm` and AMD `amd1bm` (`xen-hypervisor-4.19.6-9.fc41`) and nested `r44`/`r43` (all KSM off). Variant `V-037-01` (Xen-context execute-breakpoint false positive) was refuted live across all 3 CPUs.
- **Kind, priority, Xen policy, and route:** Qubes `sec:low` (Minor bug report template), Xen security policy `yes` (XSA-444 class), `lab: not needed`, route **`xen-security + qubes-issue`** (`FACTS-X44-0275-01.md`).

### 5. `V-033-01`: `xen/arch/x86/apic.c:1314` in `r43` (`reprogram_timer()` non-TDT LAPIC `bus_scale * expire` overflow)

- **Code verification (`agree`, with `XL-039` impact correction):** Present in `r43` and `stable-4.19` (`apic.c:1313-1315`), already fixed publicly in `r44` / `staging` / `stable-4.22` (`4f14d97a62`), `stable-4.21` (`76b359a878`), and `stable-4.20` (`207e11f04f`).
- **Security grounds & evidence (`XL-039/LAB.md`):** Any guest on a non-TDT Xen 4.19 host (default on bare-metal AMD Zen 5 `amd1bm`, which lacks `X86_FEATURE_TSC_DEADLINE`) can wrap `APIC_TMICT` when `expire` lands in `[k*W, k*W + 2^50/bus_scale)` (3/3 repeats on `r43` release + debug matrix, KSM off). However, `XL-039` **refuted `XV-033`'s hypothesized CPU stall / `TIMER_SOFTIRQ` loop**: because `expire = timeout - NOW()` uses live hardware `rdtsc()`, after a single early LAPIC timer fire `NOW()` advances into the negative signed-product half-period (`sar $0x12` >= `0xffffc00000000000`), clamping immediately to `UINT32_MAX` (`4294967295`) with zero stall (`5/5` co-pinned probe ticks in ~1.05 s on every arm).
- **Kind, priority, Xen policy, and route:** Qubes `bug:low`, Xen security policy `no`, `lab: not needed`, route **`tracker-note`**.

### 6. `X43-0013-01`: `xen/common/xenoprof.c:193` in `r43` (`share_xenoprof_page_with_guest()` race with `put_page()` / `free_domheap_pages()`)

- **Code verification (`agree`):** Verified in `r43` and `stable-4.19..4.21` (`xenoprof.c:184-206`, `page_alloc.c:2494-2514`, `arch/x86/mm.c:487-518, 2520-2539`, `memory.c:436`), absent in `r44`, `stable-4.22`, and `staging` (`69e8aaf9cc`).
- **Upstream vs Qubes Kconfig provenance:** Upstream commit `08e2372c65` (`RELEASE-4.18.0`, Jul 2023) changed `config XENOPROF` to `bool "Xen Oprofile Support" if EXPERT` (default `n`). Because `SUPPORT.md` and `AGENTS.md` 5.1 Step 1 exclude `EXPERT` Kconfig builds from upstream security support, and `staging` / `4.22` deleted `xenoprof` (`69e8aaf9cc`) while `staging` `1c07278d90` also rejects `is_special_page()` in `guest_remove_page()`, Xen security policy is **`no`**. By contrast, Qubes OS 4.3 explicitly ships `CONFIG_EXPERT=y` and `CONFIG_XENOPROF=y` in `QubesOS/qubes-vmm-xen` `release4.3` `config:82,133`.
- **Security grounds (Qubes OS 4.3):**
  - *Attacker:* Compromised PV64 stub domain (`sys-net-dm` or `sys-usb-dm`) with a second pCPU unmapping a granted `rawbuf` page (e.g. its compromised HVM qube).
  - *Boundary:* Stub domain to Xen hypervisor Ring-0 `d->xenpage_list` memory safety and host stability.
  - *Precondition:* Stock Qubes OS 4.3 (`CONFIG_XENOPROF=y`), zero dom0 profiling required.
  - *Effect:* Live-reproduced deterministic `<= 1.0 s` release-build Ring-0 `FATAL PAGE FAULT` at `0x24` (`free_domheap_pages` -> `_rspin_lock` with `d == NULL`, 3/3 PV64+HVM64 and 1/1 PV64+PV64 in `XL-035`, KSM off), plus source-verified Ring-0 `d->xenpage_list` double-insertion list corruption (`share_xen_page_with_guest` at `mm.c:514`, XSA-26 class, not run separately). Refutes the 13 Dec "no security impact" conclusion of tracker `proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option`.
- **Kind, priority, Xen policy, and route:** Qubes `sec:low` (Minor bug report template, recommending `# CONFIG_XENOPROF is not set` in `QubesOS/qubes-vmm-xen` `release4.3` `config:82`), Xen security policy `no`, `lab: not needed`, route **`qubes-issue`** (`FACTS-X43-0013-01.md`).

### 7. `X43-0020-01`: `xen/arch/x86/hvm/hvm.c:5061` in `r43`, `:5054` in `r44` (`hvmop_get_mem_type()` unlocked foreign P2M walk across `p2m_teardown()`)

- **Code verification (`agree` on hypervisor Path B, `libxl` Path A mitigation and `p2m_pt_get_entry` CSE confirmed):** Verified across `r44`, `r43`, `staging`, `stable-4.22`, and `stable-4.19` (canonical for `r44` wave twins `X44-0038-01` and `X44-0108-01`). `hvmop_get_mem_type()` calls `get_gfn_query_unlocked(d, a.pfn, &t)` with no `p2m_lock` and no `!d->is_dying` check while `stubdom->target` keeps `d` in `domain_hash` across `p2m_teardown()` -> `hap_free()` -> `free_domheap_page(pg)`.
- **Security grounds & toolstack check (`XL-036/LAB.md` and `libxl` source audit):**
  - In `XL-036` Path B (`xc_domain_destroy(target)` while an unpaused PV64 stub domain loops `HVMOP_get_mem_type`), `ept_next_level()` read `0x5a5a5a5a5a5a5a5a` poisoned freed intermediate EPT L3/L2 pages in 3/3 `r43` boots and 1/1 `r44` boot (KSM off).
  - However, audit of every `xc_domain_destroy` / `libxl__destroy_domid` call site in `tools/libs/light/` and `XL-036` Path A (`xl destroy <target>`, `0/60` overlaps on `r43`, `0/20` on `r44`) confirms `libxl__domain_destroy()` (used by Qubes `virtxend`) always pauses the registered PV64 stub domain synchronously (`xc_domain_pause`) before target `p2m_teardown()` runs, and `/local/domain/<target>/image/device-model-domid` is owned by dom0 (`n0,r<target>`). For live (`!d->is_dying`) domains, `hap_free()` retains pages in `d->arch.paging.freelist`, and `objdump -d` confirmed GCC 14.2 CSEs `*l2e` in `p2m_pt_get_entry()` into one load.
- **Kind, priority, Xen policy, and route:** Qubes `bug:low` (mitigated in default Qubes OS by `libxl__domain_destroy()`, so no `qubes-issue` per 21 Dec rule). Xen security policy `no` (requires stub-domain `XSM_TARGET` privilege + non-`libxl` / custom `xc_domain_destroy(target)` ordering). Worth a concise public defense-in-depth bug report to **`xen-devel`** per `AGENTS.md` 5.1 and 5.5 (`FACTS-X43-0020-01.md`). `lab: not needed`.

### 8. `X43-0112-01`: `xen/arch/x86/spec_ctrl.c:2280` in `r43` (CPU 0 `xen_spec_ctrl` omits `SPEC_CTRL_BHI_DIS_S`)

- **Code verification & wave deduplication (`agree`, `duplicate X44-0343-01`):** Identical defect to `X44-0343-01` (`spec_ctrl.c:2149` before `bhi_calculations()` at `:2413` in `r44`, `:2280` before `:2546` in `r43`), already triaged and approved for `xen-security + qubes-issue` (`[sec:mid]`) in `XEN-WAVE-TRIAGE-B4-20261221` and updated in `XEN-WAVE-TRIAGE-B4-FIX-ASTRA/FACTS-X44-0343-01.md`.
- **New `XL-043` evidence complementing `XL-042` / `FACTS-X44-0343-01.md`:** In `B4-REV` / `B4-FIX-ASTRA`, `FACTS-X44-0343-01.md` noted that `XL-042`'s Part 2 read-only `rdmsrl(MSR_SPEC_CTRL)` probe had run only on `Xen 4.22.0` (`r44`), leaving `4.19.6` register values inferred from QMP memory reads. `XL-043` subsequently ran **both** Part 1 (3 unmodified `r43` `4.19.6` release boots + 1 debug boot via QMP) **and** Part 2 (3 independent `r43` `4.19.6` release reboots with the read-only `rdmsrl(MSR_SPEC_CTRL)` probe in `xen/common/kernel.c`, `spec_ctrl.c` untouched, KSM off), directly confirming `rdmsr_spec_ctrl = 0x00000003` on CPU 0 versus `0x00000403` on CPUs 1-3 right after HVM64, PVH64, and PV64 guest entries on `Xen 4.19.6` as well.
- **Route:** **`duplicate`** (follows `X44-0343-01` in `R/XEN-WAVE-TRIAGE-B4-FIX-ASTRA/FACTS-X44-0343-01.md`: `xen-security + qubes-issue`, preventing any duplicate mail or duplicate `QubesOS/qubes-issues` submission, writer lanes for `X44-0343-01` may incorporate `XL-043`'s `4.19.6` `rdmsrl` confirmation if helpful).
