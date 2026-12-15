# EXP-U4-ver: Independent Verification & Defensive Regression Review of EXP-U4

## Verification Environment & Audited Baselines
- **Qubes OS R4.3.2 live packages verified (`aws4-lab-dom0`, boot_id `67a87fa9-1d40-4abe-a6a0-7488be1aa60a`):**
  - `libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64` (upstream `v10.5.0` `35ef52c` + Qubes `qubes-core-libvirt` `6075db6` patches `0001..0019`)
  - `xen-hypervisor-4.19.6-7.fc41.x86_64` (`qubes-vmm-xen` `9a0e6ec`, `# CONFIG_DEBUG is not set`, `# CONFIG_XSM is not set`, no `watchdog` on Xen cmdline)
- **Upstream HEADs audited (`aws2`, boot_id `03c1f25f-f96a-42fc-a8fb-568056a3ad7b`):**
  - `libvirt.git` `master`: `1ee0aa4abda91f1d0f28be72c6a005552ffb031a` (2026-12-12)
  - `xen.git` `staging`: `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4` (2026-12-12)
  - `xen.git` `stable-4.19`: `43da705865dda30f7edc7ed76710388f5d729e11` (2026-12-11)
- **Defensive sanitizer testbed (`aws2`, Fedora 41 container `localhost/expu4ver-fc41`, `gcc-14.3.1-4.fc41`, `xen-devel-4.19.6-7.fc41`, `glib2-devel-2.82.5-1.fc41`):**
  - Full `-Db_sanitize=address,undefined` builds of shipped `libvirt-10.5.0-3.fc41` (`lv-stock`) and patched (`lv-fix`), plus standalone ASAN/UBSAN/LSAN unit regression harnesses and full `xen-staging` (`CONFIG_DEBUG=y`, `-Werror`) hypervisor build.

## Per-Finding Verdict Summary

| ID | Component | Verdict | Tag | Shipped R4.3.2 Reachable? | Upstream Status | Upstream Recommendation |
|---|---|---|---|---|---|---|
| `EXP-U4-01` | `libvirt` `src/libxl/libxl_driver.c` (`DetachHostPCIDevice`, `DetachControllerDevice`, `DetachHostUSBDevice`) | `CONFIRMED_ASAN_HARNESS` | `[sec:mid]` | **Yes** (`qvm-pci detach` -> `qubes/ext/pci.py:506` -> `virtxend`; note `qvm-usb` uses USB/IP, not libvirt) | Unfixed on `libvirt` `master` (`1ee0aa4`) | **Submit upstream to `libvirt`** (`patches/01-libvirt-master-libxl-detach-uaf.patch`, 14 lines covering all 3 functions) AND consider `QubesOS/qubes-core-libvirt` after live dom0 E2E run |
| `EXP-U4-04` | `xen` `xen/common/memory.c` + `xen/arch/x86/mm/p2m-pod.c` (`guest_physmap_mark_populate_on_demand`) | `DOWNGRADED` | `[bug:low]` | **Yes, narrow** (compromised non-PCI HVM stubdom only; capped by HAP pool on first pass; Qubes cmdline has no NMI watchdog) | Unfixed on `xen.git` `staging` (`fd1959f8`) | **Submit improved 2-part `[RFC PATCH]` upstream to `xen-devel`** (`patches/04-xen-staging-pod-order-and-chunk.patch`: restricts `MAX_ORDER` bypass to `is_control_domain` + coalesces `chunk_order`). Do NOT patch downstream in `qubes-vmm-xen` |
| `EXP-U4-05` | `libvirt` `src/util/virpcivpd.c` (`CP` NUL + `0x82` leak) & `src/libxl/libxl_driver.c` (`libxlDiskSectorSize`) | `CONFIRMED_ASAN_HARNESS` | `[bug:low]` | **Partial / Low** (`CP` over-read needs opt-in `VIR_LOG_DEBUG`; `0x82` is in VPD-R EEPROM; `libxlDiskSectorSize` has 0 callers in `qubes-*`) | Unfixed on `libvirt` `master` (`1ee0aa4`) | **Submit upstream to `libvirt` ONLY**, split into two single-purpose patches (`patches/05a-libvirt-master-virpcivpd.patch` + `patches/05b-libvirt-master-libxl-vbd-xenstore.patch`). Do NOT patch downstream in `qubes-core-libvirt` |
| `EXP-U4-02` | `xen` `xen/arch/x86/hvm/viridian/time.c` (`start_stimer`) | `DOWNGRADED` | `[bug:low]` | **No (default R4.3.2)** (`HVMPV_stimer` is disabled in Qubes `<viridian/>`, and R4.3.2 ships `CONFIG_DEBUG=n`) | Unfixed on `xen.git` `staging` (`fd1959f8`) | **Submit `[RFC PATCH]` upstream to `xen-devel` ONLY** (`patches/02-xen-staging-viridian-stimer.patch`). Do NOT patch downstream in `qubes-vmm-xen` |
| `EXP-U4-03` | `xen` `xen/arch/x86/hvm/hpet.c` + `vpt.c` (`hpet_timer_fired`) | `DOWNGRADED` | `[bug:low]` | **Debug builds only** (2-vCPU HVM reaches race, but R4.3.2 ships `CONFIG_DEBUG=n` where `ASSERT_UNREACHABLE()` is `do {} while (0)`) | Unfixed on `xen.git` `staging` (`fd1959f8`) | **Submit `[RFC PATCH]` upstream to `xen-devel` ONLY** (`patches/03-xen-staging-hpet-isr-race.patch`). Do NOT patch downstream in `qubes-vmm-xen` |

## Detailed Skeptical Review Notes

### 1. `EXP-U4-01` — Confirmed (`CONFIRMED_ASAN_HARNESS`, `[sec:mid]`)
- Verified line-by-line on shipped `libvirt-10.5.0-3.fc41` (`lv-stock`) and upstream `libvirt` `master` (`1ee0aa4`).
- `virDomainHostdevFind(vm->def, hostdev, &detach)` (`src/conf/domain_conf.c:15541`) aliases `def->hostdevs[i]` into `detach`.
- On any failure before `virDomainHostdevRemove()` / `virDomainControllerRemove()` (`libxlIsMultiFunctionDevice()`, `libxlMakePCI()`, `libxl_device_pci_remove()`, `libxlMakeUSBController()`, `libxl_device_usbctrl_remove()`, `!found` in `libxl_device_usbdev_list()`, `libxl_device_usbdev_remove()`), `error:` / `cleanup:` calls `virDomainHostdevDefFree(detach)` / `virDomainControllerDefFree(detach)` while leaving the freed pointer inside `vm->def->hostdevs[idx]` / `vm->def->controllers[idx]`.
- **Qubes R4.3.2 correction:** `qvm-pci detach` calls `qubes/ext/pci.py:506` (`vm.libvirt_domain.detachDevice(...)`) -> dom0 root `virtxend` `libxlDomainDetachHostPCIDevice`. However, `qvm-usb detach` does **not** use libvirt (Qubes uses `qubes-app-linux-usb-proxy` over USB/IP). All 3 functions are fixed together upstream as one minimal 14-line patch.
- **ASAN/LSAN verification (`logs/log_01_stock_*.txt` vs `logs/log_01_fix_*.txt`):**
  - Stock: all 5 failing cases (`pci-fail`, `pci-multifunc`, `usbctrl-fail`, `usbdev-notfound`, `usbdev-fail`) trigger deterministic `ERROR: AddressSanitizer: heap-use-after-free` (`freed by ... libxlDomainDetachHostPCIDevice / ControllerDevice / HostUSBDevice`).
  - Patched (`lv-fix`): all 8 cases (5 failing + 3 happy-path `pci-ok`, `usbctrl-ok`, `usbdev-ok`) pass with `RC=0` under `ASAN_OPTIONS=detect_leaks=1` (0 UAF, 0 double-free, 0 leaks).

### 2. `EXP-U4-04` — Downgraded (`DOWNGRADED`, `[bug:low]`) & Patch Improved
- Confirmed unfixed on Xen `4.19.6-7` and `staging` (`fd1959f8`). Under Qubes' `# CONFIG_XSM is not set` (`dummy`), a compromised stubdomain (`curr_d->target == d`) targeting a non-PCI HVM domain passes `xsm_memory_adjust_reservation(XSM_TARGET, curr_d, d)` and bypasses `max_order(curr_d)` (`CONFIG_DOMU_MAX_ORDER = 9`) via `populate_physmap()` line 241 (`MEMF_populate_on_demand ? MAX_ORDER : max_order(curr_d)` where `MAX_ORDER = 20`). Neither `p2m->pod.count` nor `d->creation_finished` gates it.
- **Skeptical findings missed by EXP-U4:**
  1. `max_order(curr_d)` for domU/stubdom is `9` (512 pages), not `0`, and `CONFIG_CTLDOM_MAX_ORDER` is already `MAX_ORDER` (`20`).
  2. First-pass 4K PoD insertion allocates 1 L1 EPT page per 512 entries from `d->arch.paging.hap` (2,048 pages = 8 MiB for `order=20`), so small 400 MiB HVM domains hit `-ENOMEM` around ~512k iterations; >=4 GiB HVM domains complete all 1,048,576 iterations, and subsequent calls to the same 4K-PoD range allocate 0 pages.
  3. **EXP-U4's patch was bypassable:** Fixing only `p2m-pod.c` (`order <= 18` + `chunk_order` coalescing) still allows a stubdomain to pre-shatter a 1 GiB range with `order=0` and then invoke `order=18` on the 1G-aligned GFN, causing `mark_populate_on_demand()` lines 1323-1342 to loop `262,144` times while holding `gfn_lock(p2m)` continuously.
- **Refined maintainer-view fix (`patches/04-xen-staging-pod-order-and-chunk.patch`):** Restricts the `MAX_ORDER` bypass in `xen/common/memory.c:241` to `is_control_domain(curr_d)` (capping stubdomains at `max_order(curr_d) = 9`) AND fixes `guest_physmap_mark_populate_on_demand()` in `p2m-pod.c` (`order <= PAGE_ORDER_1G` + per-iteration `chunk_order` coalescing: 1,048,576 -> `-EINVAL`, `order=18` odd GFN: 262,144 -> 19 iterations). Verified full `xen.gz` `-Werror` debug build (`logs/log_xen_build_and_apply.txt`) and ASAN/UBSAN math harness (`logs/log_xen_math_ubsan.txt`).

### 3. `EXP-U4-05` — Confirmed (`CONFIRMED_ASAN_HARNESS`, `[bug:low]`) & Split into Two Patches
- `virpcivpd.c` VPD-W `"CP"` binary keyword over-read: **Confirmed under ASAN** (`logs/log_05_stock_cp_asan.txt`: `ERROR: AddressSanitizer: heap-buffer-overflow`, `READ of size 5` at 0 bytes past 4-byte allocation in `virPCIVPDResourceUpdateKeyword:349` -> `virLogMessage`). Requires opt-in `VIR_LOG_DEBUG` on `virtnodedevd`. Patched cleanly (`logs/log_05_fix_cp_asan.txt`, `FIX_RC=0`).
- `virpcivpd.c` repeated `0x82` string leak: **Confirmed under LeakSanitizer** (`logs/log_05_stock_vpd-dup-0x82-leak.txt`: `Direct leak of 10 byte(s)` in `virPCIVPDParseVPDLargeResourceString:578`). Patched cleanly (`logs/log_05_fix_vpd-dup-0x82-leak.txt`, `RC=0`).
- `libxlDiskSectorSize()`: Confirmed live on `aws4-lab-dom0` (`logs/log_05_live_xenstore_vbd.txt`) that `/local/domain/<domid>/device/vbd/51712/backend` is guest-writable `(n1,r0)`/`(n2,r0)` while `/libxl/<domid>/device/vbd/51712/backend` is dom0-only `(n0)`. However, Qubes OS R4.3.2 (`qubes-*`) has **zero** callers of `virDomainBlockStats`/`libxlDiskSectorSize`.
- **Maintainer-view split:** Split EXP-U4's combined patch into `patches/05a-libvirt-master-virpcivpd.patch` and `patches/05b-libvirt-master-libxl-vbd-xenstore.patch`. Both apply cleanly on `libvirt-master` (`1ee0aa4`).

### 4. `EXP-U4-02` (`viridian/time.c`) — Downgraded (`DOWNGRADED`, `[bug:low]`)
- Confirmed real and unfixed on Xen `4.19.6-7` and `staging` (`fd1959f8`), no covering XSA.
- On `CONFIG_DEBUG=y` with `HVMPV_stimer` enabled, `vs->count = 0x8000000000000000ULL` or periodic `vs->count = 1, missed = 2` hits `ASSERT(expiration - now > 0)` Ring -1 crash.
- On shipped Qubes OS R4.3.2: `templates/libvirt/xen.xml` uses `<viridian/>` (does **not** enable `stimer`), and Xen ships `# CONFIG_DEBUG is not set`, so `ASSERT` is a no-op and default Qubes is unaffected.
- Refined patch (`patches/02-xen-staging-viridian-stimer.patch`) uses unsigned subtraction `((uint64_t)now - (uint64_t)vs->expiration) / count` to eliminate signed-subtraction UB; verified with ASAN+UBSAN math tests and full `xen.gz` `-Werror` debug build.

### 5. `EXP-U4-03` (`hpet.c`/`vpt.c`) — Downgraded (`DOWNGRADED`, `[bug:low]`)
- Confirmed real 2-vCPU race and unfixed on Xen `4.19.6-7` and `staging` (`fd1959f8`), no covering XSA.
- `vpt.c` drops `pt_vcpu_lock(v)` before invoking `hpet_timer_fired()`, opening a lockless window where a second vCPU writing `HPET_Tn_CMP(tn)` observes `isr[tn] == 0` and re-arms the level timer; the second callback hits `ASSERT_UNREACHABLE()`.
- On shipped Qubes OS R4.3.2 (`# CONFIG_DEBUG is not set`), `ASSERT_UNREACHABLE()` compiles to `do { } while (0)` (`xen/include/xen/bug.h:146`), causing zero host impact.
- Verified minimal patch (`patches/03-xen-staging-hpet-isr-race.patch`) compiles cleanly in full `xen.gz` `-Werror` debug build.
