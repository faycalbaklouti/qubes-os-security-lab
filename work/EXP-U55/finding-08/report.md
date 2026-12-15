# EXP-U55-01 (EXP-U39-08): Guest-triggered Xen host crash via non-RCU `msi_free_irq()` racing `msixtbl_addr_to_desc()`

## Classification & Security Grounds

- **Under Xen Project threat model (`SUPPORT.md` / `AGENTS.md` §5.1):** Security issue (unprivileged HVM guest -> Xen hypervisor host panic / DoS on supported x86 HVM non-shared PCI passthrough; potential post-`xfree` heap UAF).
- **Under Qubes OS / audit lane rules (`EXP-RULES.md`, `qubes-description-quality` D4.2):** DoS-only host crash without demonstrated cross-qube confidentiality or integrity break (`bug:mid` under Qubes audit rules; tracker-only for Qubes, plain bug report candidate for `xen-devel` / `security@xenproject.org` per Xen's 15 Dec bug-report-only policy after Fable/Opus writer & independent Opus 5.5 verifier review).
- **Four grounds (explicit):**
  1. **Attacker & control:** An unprivileged HVM qube with at least 2 vCPUs and a passed-through MSI-X PCI device (such as `sys-net` or `sys-usb` in a default Qubes OS R4.3.2 install). No stubdomain compromise and no raw hypercalls are required.
  2. **Boundary crossed:** Unprivileged HVM guest -> Xen hypervisor Ring 0 memory safety (dereference of unlinked/freed `struct msi_desc`).
  3. **Precondition:** Default Qubes OS R4.3.2 configuration (`sys-net` / `sys-usb` HVM with passed-through MSI-X device having >= 2 vectors and >= 2 vCPUs).
  4. **What was shown:** Unassisted live `GENERAL PROTECTION FAULT` host panics on unmodified shipped-config release Xen 4.19.6-7 (`debug=n Not tainted`, `xen-hypervisor-4.19.6-7` `9a0e6ec`) in **30 seconds** on 16-vector xHCI (`00:05.0`, pure-read mode) and **110 seconds** on 5-vector `e1000e` (`00:04.0`, mixed mode), plus unassisted `debug=y` panics in **75s** (`xhci`) and **180s** (`e1000e`). Every crash dereferenced `LIST_POISON1` (`0x0100100100100100`, `rax=0x01001001001000f0`) at `msixtbl_addr_to_desc` (`xen/arch/x86/hvm/vmsi.c:217`). With the H3 RCU fix (`h3fixed-rel`), both workloads survived the full 180-second budget cleanly (1,750+ xHCI toggles / 504,150+ reads; 5,000+ `e1000e` toggles / 462,561+ reads + 43,565+ writes). No cross-qube memory read or heap reuse beyond the `LIST_POISON1` crash was demonstrated.

## Affected Versions (Source-Verified 2026-12-15)

| Tree | Commit / Version | `msi_free_irq()` non-RCU `list_del` + `xfree` | `list_add_tail` non-RCU | `msixtbl_addr_to_desc()` non-RCU walk | `msixtbl_write()` double-read `irq` + `ASSERT` |
|---|---|---|---|---|---|
| Qubes R4.3.2 shipped (`xen-hypervisor-4.19.6-7`) | `QubesOS/qubes-vmm-xen` `release4.3` `9a0e6ec` (80 patches) | `xen/arch/x86/msi.c:564-565` | `msi.c:646, 920` | `xen/arch/x86/hvm/vmsi.c:216` | `vmsi.c:509-521` |
| Qubes R4.4 (`main`, Xen 4.22.0) | `RELEASE-4.22.0` (`d45d5687f144`) | `xen/arch/x86/msi.c:564-565` | `msi.c:646, 901` | `xen/arch/x86/hvm/vmsi.c:216` | `vmsi.c:467-479` |
| Upstream Xen `staging` | `e1b61f9f54f747f54d9e22de7eb3b0dad59ed1c0` (2026-12-14) | `xen/arch/x86/msi.c:564-565` | `msi.c:645, 900` | `xen/arch/x86/hvm/vmsi.c:216` | `vmsi.c:467-479` |

## Guest-Only Trigger Sequence on Qubes R4.3.2

1. In Qubes R4.3.2 stubdomain QEMU 9.0.2 (`QubesOS/qubes-vmm-xen-stubdom-linux` `release4.3` `45b6b86`), patch `0007-Conditionally-disable-MSI-X-cap.patch` keeps MSI-X enabled because Xen 4.19.6-7 sets `XENFEAT_dm_msix_all_writes` (`xen/common/kernel.c:640`). Patch `0006` removes `/dev/mem` access without altering config-space MSI-X teardown.
2. Guest enables `N >= 2` MSI-X vectors on its passed-through device (`e1000e`: 5 vectors; `nec-usb-xhci`: 16 vectors). QEMU binds each vector (`xc_physdev_map_pirq_msi` + `xc_domain_update_msi_irq`), leaving `msixtbl_entry->refcnt == N` on `d->arch.hvm.msixtbl_list` and `N` `struct msi_desc` nodes on `pdev->msi_list`. Xen excludes the MSI-X table BAR page (`gfn=f10c0` on `e1000e`) from EPT so all guest MMIO accesses trap into `msixtbl_mmio_ops`.
3. Guest vCPU 0 writes PCI config space `msix_cap + 2` clearing `PCI_MSIX_FLAGS_ENABLE` (`0x8000`). QEMU `xen_pt_msixctrl_reg_write()` (`hw/xen/xen_pt_config_init.c:1510-1511`) calls `xen_pt_msix_disable()` (`hw/xen/xen_pt_msi.c:386-401`), which loops `i = 0 .. N-1` calling `msi_msix_disable()` (`xen_pt_msi.c:195-230`):
   - For vector `i = 0` (and `1 .. N-2`), `xc_domain_unbind_msi_irq()` decrements `msixtbl_entry->refcnt` from `N` to `N-1 >= 1` (`msixtbl_entry` stays live!).
   - Next, `xc_physdev_unmap_pirq()` -> `unmap_domain_pirq()` (`xen/arch/x86/irq.c:2490`) -> `msi_free_irq()` (`xen/arch/x86/msi.c:564-565`) executes `list_del(&entry->list); xfree(entry);` under `pcidevs_lock()` and `d->event_lock`.
   - `list_del()` (`xen/include/xen/list.h:186`) unconditionally writes `entry->next = LIST_POISON1` (`0x0100100100100100UL` per `xen/arch/x86/include/asm/config.h:83`) in **both debug and release builds**.
   - `xfree(entry)` (`xen/common/xmalloc_tlsf.c:474`) immediately returns the 72-byte block (`sizeof(struct msi_desc) == 72`, `list` at offset `0x10`) to `xenpool`, overwriting offsets `0..15` (`msi_attrib`..`pi_desc`) with TLSF `free_ptr`.
4. Concurrently, guest AP vCPUs read the tail MSI-X vector-control DWORD (`nr_entry = N - 1`), entering `msixtbl_range()` and `msixtbl_read()` under `rcu_read_lock(&msixtbl_rcu_lock)` only (holding neither `pcidevs_lock()` nor `d->event_lock`) and traversing `pdev->msi_list` from entry `0` through `N - 1` via `msixtbl_addr_to_desc()`.
5. When an AP vCPU stands on node `i` as `msi_free_irq()` executes `list_del(&entry->list)`, the next loop step loads `LIST_POISON1` (`0x0100100100100100`), subtracts `offsetof(struct msi_desc, list) = 0x10` (`0x01001001001000f0`), and faults on `cmpb $0x11, (%rax)` (`desc->msi_attrib.type == PCI_CAP_ID_MSIX`) with `Panic on CPU N: GENERAL PROTECTION FAULT`.

## Verification Results (Nested KVM + Emulated VT-d on `aws3`)

- **L0 host:** `aws3` (`<lab-host>`, `boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, `KSM on at L0`, `ksm_run=1`, QEMU Q35 + `intel-iommu,intremap=on,caching-mode=on,snoop-control=on`, `-smp 6`, dom0 pinned to pCPUs `0-1`, 4-vCPU HVM guest pinned to pCPUs `2-5`).
- **Bare-metal note:** Because the unassisted race reproduced 4/4 times on unmodified stock release and debug Xen 4.19.6-7 in the nested lab, we did not run crash-inducing toggles on shared bare-metal `perf2bm`/`perf3bm` (avoiding host panics on shared test hosts; `perf3bm` also has `EXP-U57` volumes present).

### A. Assisted Diagnostic Arm (labelled assisted — test-only `udelay` patch)

| Sub-test | Build (`xen.gz` sha256) | Diagnostic delay params | dom0 `boot_id` | Result |
|---|---|---|---|---|
| 2A writer-only | `assist-stock-dbg` (`3d247c8dbf0de748`) | `u55_delay_us=200` (between `list_del` and `xfree` only) | `0988a0f5-af3f-476c-9c01-1330d219376d` | `NO_CRASH` (500 toggles, 62,804 reads; `prev->next = next` already ran before delay) |
| 2B Arm 1 (stock) | `assist-stock-dbg` (`3d247c8dbf0de748`) | `u55_delay_us=50 u55_reader_us=200` | `670c5790-0171-4b63-b617-a6c1b566ab90` | **CRASH_OBSERVED**: `GENERAL PROTECTION FAULT` CPU 4 (`d1v3`) `RIP=0xffff82d0402c9e2c` (`msixtbl_addr_to_desc+0x88`, `vmsi.c:227`), `rbx=0x01001001001000f0` (`LIST_POISON1 - 0x10`) via `msixtbl_read` |
| 2B Arm 2 (H3 fixed) | `assist-h3fixed-dbg` (`c7cfa5f45e473af4`) | `u55_delay_us=50 u55_reader_us=200` | `4cf5cc47-3124-4696-a676-41377821ed39` | **NO_CRASH**: survived 200/200 toggles (12,524 reads, `Test result: SUCCESS`) |
| 2B Arm 3 (reverted) | `assist-reverted-dbg` (`6f04ffb3f34715e9`) | `u55_delay_us=50 u55_reader_us=200` | `d5e257e2-b605-4f16-9dff-6f0a61617a0a` | **CRASH_OBSERVED**: simultaneous `GENERAL PROTECTION FAULT` on CPU 2 (`d1v1`, `r13=4`) and CPU 3 (`d1v2`), `RIP=0xffff82d0402c9e2c` (`vmsi.c:227`), `rbx=0x01001001001000f0` |
| 2D zero writer delay | `assist-stock-dbg` (`3d247c8dbf0de748`) | `u55_delay_us=0 u55_reader_us=200` | (see log `step2-2D-postxfree-assist-stock-dbg.log`) | **CRASH_OBSERVED**: `GENERAL PROTECTION FAULT` CPU 4 (`d1v3`) `RIP=0xffff82d0402c9e2c` (`vmsi.c:227`), `rbx=0x01001001001000f0` via second path `msixtbl_range+0x107` |

### B. Unassisted Arm (UNMODIFIED stock Xen 4.19.6-7 vs H3-fixed release build, zero diagnostic delays)

| Run | Build (`xen.gz` sha256) | Config | Device (MSI-X vecs) | Mode | Budget | dom0 `boot_id` | Result |
|---|---|---|---|---|---|---|---|
| 3.1 | `stock-rel` (`03dfe4ae06c55412`) | `debug=n` (shipped R4.3.2) | `00:04.0` e1000e (5) | `m` (mixed) | 180s | `030e56d8-1261-4d9d-a619-976fc4c38b82` | **CRASH_OBSERVED at 110s**: `GENERAL PROTECTION FAULT` CPU 2 (`d1v1`), `RIP=0xffff82d0402c68dd` (`msixtbl_addr_to_desc+0x4d`, `vmsi.c:217`), `rdx=0100100100100100`, `rax=01001001001000f0`, `rsi=4` |
| 3.2 | `stock-rel` (`03dfe4ae06c55412`) | `debug=n` (shipped R4.3.2) | `00:05.0` xHCI (16) | `r` (read-only) | 180s | `00d3e9a6-4f2c-4b0b-aca4-11e3a448a64a` | **CRASH_OBSERVED at 30s**: `GENERAL PROTECTION FAULT` CPU 2 (`d1v1`), `RIP=0xffff82d0402c68dd` (`msixtbl_addr_to_desc+0x4d`, `vmsi.c:217`), `rdx=0100100100100100`, `rax=01001001001000f0`, `rsi=0xf` |
| 3.3 | `stock-dbg` (`ebdb40a7f4b0db99`) | `debug=y` | `00:04.0` e1000e (5) | `m` (mixed) | 180s | `36153813-a0d2-4209-ae19-a2cdcbd8e570` | **CRASH_OBSERVED at 180s**: `GENERAL PROTECTION FAULT` CPU 3 (`d1v2`), `RIP=0xffff82d0402c9bd4` (`msixtbl_addr_to_desc+0x54`, `vmsi.c:217`), `rdx=0100100100100100`, `rax=01001001001000f0`, `rsi=4` |
| 3.4 | `stock-dbg` (`ebdb40a7f4b0db99`) | `debug=y` | `00:05.0` xHCI (16) | `r` (read-only) | 180s | `70973460-2c72-454d-8740-2089237fd1b6` | **CRASH_OBSERVED at 75s**: `GENERAL PROTECTION FAULT` CPU 2 (`d1v1`), `RIP=0xffff82d0402c9bd4` (`msixtbl_addr_to_desc+0x54`, `vmsi.c:217`), `rdx=0100100100100100`, `rax=01001001001000f0`, `rsi=0xf` |
| 3.5 | `h3fixed-rel` (`a00060e308bac113`) | `debug=n` + H3 RCU fix | `00:05.0` xHCI (16) | `r` (read-only) | 180s | `b46b59d7-b375-4b6f-b51b-cf76bf01f50d` | **NO_CRASH_IN_BUDGET** (`wall_sec=194`): survived 1,750+ toggles (`504,150+` reads, >28,000 unmaps) |
| 3.6 | `h3fixed-rel` (`a00060e308bac113`) | `debug=n` + H3 RCU fix | `00:04.0` e1000e (5) | `m` (mixed) | 180s | `1e3292fd-7826-4c02-8059-1a68ab75f570` | **NO_CRASH_IN_BUDGET** (`wall_sec=194`): survived 5,000+ toggles (`462,561+` reads, `43,565+` writes, >25,000 unmaps) |

## Step 5 Normal-Use Regression Results (`aws3`, Linux HVM + `e1000e` `0000:00:04.0`, 3 MSI-X vectors)

| Build (`xen.gz` sha256) | dom0 `boot_id` | Linux `e1000e` MSI-X boot + `ping` + shutdown | Rapid assign/deassign | `xl dmesg` errors |
|---|---|---|---|---|
| `h3fixed-dbg` (`a87f4c017aebcb29`) | `819dde7b-ca6b-4a99-a55f-fdb1f7f18f53` | **3/3** (0% packet loss, 3 MSI-X vecs, `timeout 120`) | **6/6** | 0 |
| `bothfixed-rel` (`700264a664f11d97`) | `17acca3b-cb03-4222-aee7-7866cab8b145` | **3/3** (0% packet loss, 3 MSI-X vecs, `timeout 120`) | **6/6** | 0 |
| `h3fixed-rel` (`a00060e308bac113`) | `195eda26-81a6-4616-a3f0-52c7c557530b` | 2/3 (Cycles 1 & 3 0% loss; Cycle 2 cut by initial `timeout 60` after `Link is Up`) | **6/6** | 0 |

## Raw Evidence Logs (`R/EXP-U55/logs/`)

- `step1-trace.log`, `step1-trace-serial.log`
- `step2-2A-writer200-assist-stock-dbg.log`, `step2-2A-writer200-assist-stock-dbg-serial.log`
- `step2-2B-listwalk-assist-{stock,h3fixed,reverted}-dbg.log` (+ `-serial.log`)
- `step2-2C-postlookup-assist-stock-dbg.log`, `step2-2C-postlookup-assist-stock-dbg-serial.log`
- `step2-2D-postxfree-assist-stock-dbg.log`, `step2-2D-postxfree-assist-stock-dbg-serial.log`
- `step3-unassist-{stock-rel,stock-dbg,h3fixed-rel}-{0000_00_04_0-m,0000_00_05_0-r}.log` (+ `-serial.log`)
- `step5-reg-{h3fixed-dbg,h3fixed-rel,bothfixed-rel}.log` (+ `-serial.log`)
