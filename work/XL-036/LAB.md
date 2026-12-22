# XL-036 Lab Verification Report

skills loaded: `clear-human-communication`, `qubes-description-quality` 2026-12-21T18:27Z

---

## X43-0020-01 (`xen/arch/x86/hvm/hvm.c:5061` in `r43`, `:5054` in `r44`)

LAB X43-0020-01: reproduced

### Summary

`hvmop_get_mem_type()` looks up its target with `rcu_lock_domain_by_any_id(a.domid)`, checks `xsm_hvm_param(XSM_TARGET, d, HVMOP_get_mem_type)` and `is_hvm_domain(d)`, and walks the target's host P2M through `get_gfn_query_unlocked(d, a.pfn, &t)` with neither `p2m_lock` nor a `d->is_dying` check (`hvm.c:5044-5061` in `r43`; identical at `hvm.c:5037-5054` in `r44`, covering `X44-0038-01` and `X44-0108-01` per `R/XV-029/VERIFY.md`). During `domain_kill(d)` -> `domain_relinquish_resources(d)` -> `paging_teardown(d)` -> `hap_teardown(d)` -> `p2m_teardown()`, `p2m_teardown()` clears the root L4 page and frees every non-root EPT/NPT table page under `p2m_lock(p2m)` only (`p2m-basic.c:160-192`), and for a dying domain `hap_free()` immediately returns each page to `free_domheap_page(pg)` (`hap.c:260-264`) with no RCU grace period.

Live testing with the verifier's observation design (`R/XV-029/VERIFY.md` and `R/XV-012/VERIFY.md`) confirmed both parts of the prediction across 3 independent boots of `r43` (`xen43 debug`, Xen `4.19.6`) plus 1 confirmation boot of `r44` (`xen44 debug`, Xen `4.22.0`):

1. **Hypervisor race (`Path B`, concurrent `xc_domain_destroy(target)` while an authorized PV64 stub domain loops `HVMOP_get_mem_type` on a separate physical CPU) — reproduced 3/3 times on `r43` and 1/1 on `r44`:**
   - Because `XEN_DOMCTL_set_target` (`domctl.c:527`) holds a domain reference (`stubdom->target = d`) until the stub domain itself is destroyed, `domain_destroy(d)` does not unlink `d` from `domain_hash` when `domain_kill(d)` finishes. `rcu_lock_domain_by_any_id(a.domid)` continues returning `d` throughout and after `p2m_teardown()`, while `a.mem_type` flips from `0` (`HVMMEM_ram_rw`) to `2` (`HVMMEM_mmio_dm`).
   - Every run recorded over `1.58M-2.08M` foreign `HVMOP_get_mem_type` calls passing XSM with `d->is_dying != 0`, `22,636-27,031` calls overlapping `p2m_teardown()` of the target domain, and **non-zero reads of poisoned freed intermediate EPT pages (`0x5a5a5a5a5a5a5a5a` written in `hap_free()`) inside `ept_next_level()`** at EPT `level=2` (L3 entry) and `level=1` (L2 entry):

| Run | Tree / Hypervisor | Dom0 `boot_id` | Cycles | `freed` pages | `dying` calls | `overlap` calls | `poison_next` hits |
|---|---|---|---:|---:|---:|---:|---:|
| Run 1 | `r43` (`4.19.6~debug`) | `d09d6282-afcd-4b67-822b-67bbf0e769bd` | 100 | 10,197 | 1,584,160 | 22,636 | **3** (`d100` L2, `d166` L3, `d234` L3) |
| Run 2 | `r43` (`4.19.6~debug`) | `885afb68-64af-4f4b-8971-1e0c964aadc0` | 120 | 11,917 | 1,954,193 | 25,973 | **2** (`d46` L2, `d102` L3) |
| Run 3 | `r43` (`4.19.6~debug`) | `edf3181d-089f-466d-884f-7a733cd476f5` | 120 | 11,917 | 1,936,089 | 27,031 | **1** (`d162` L3) |
| Confirm | `r44` (`4.22.0~debug`) | `b52574dd-d624-47e8-be4b-2fa210aab450` | 120 | 11,917 | 2,082,398 | 27,000 | **1** (`d126` L3) |

2. **Standard `libxl` toolstack teardown (`Path A`, `xl destroy <target>` with stub domain registered at `/local/domain/<target>/image/device-model-domid` and `/local/domain/<stub>/target`) — 0/60 overlaps on `r43` (20 cycles x 3 runs) and 0/20 on `r44`:**
   - In every `xl destroy <target>` cycle, `dying_calls = 0`, `overlap_calls = 0`, `poison_next = 0`, and `poison_leaf = 0`, and the looping stub domain paused before observing any `HVMMEM_mmio_dm` transition (`STUB_PAUSED_BY_LIBXL`).
   - Source and runtime mechanism: `libxl__domain_destroy()` (`libxl_domain.c:1140-1156`) calls `libxl__destroy_domid(egc, &dds->stubdom)` before `libxl__destroy_domid(egc, &dds->domain)`. Even when a PV64 stub domain has PCI devices listed in XenStore, `do_pci_remove()` (`libxl_pci.c:2029`) only enters asynchronous QMP/XenStore waits for `LIBXL_DOMAIN_TYPE_HVM`; for a `PV` stub domain without a stuck `pciback` state (`libxl_pci.c:246`), `libxl__multidev_prepared()` invokes `destroy_domid_pci_done()` synchronously and executes `xc_domain_pause(CTX->xch, stubdomid)` (`vcpu_pause` -> `vcpu_sleep_sync`) before `libxl__destroy_domid(&dds->domain)` starts or forks `xc_domain_destroy(target)`. Because Qubes OS `virtxend` calls `libxl_domain_destroy()` and `/local/domain/<target>/image/device-model-domid` has permissions `(n0,r<target>)` (verified read-only on `perf3bm`), normal Qubes qube shutdown pauses the stub domain before target `p2m_teardown()` runs. Reaching the hypervisor race from a stub domain requires target `XEN_DOMCTL_destroydomain` to execute without `libxl` pausing the stub domain first (for example, direct `xc_domain_destroy(target)`, missing `device-model-domid`, or an error in `libxl__destroy_domid(&dds->stubdom)` prior to `xc_domain_pause` at `libxl_domain.c:1265-1270`).

3. **Additional controls (`SCRUB_DEBUG`, `release` directmap timing, and AMD NPT `p2m_pt_get_entry` disassembly):**
   - **Zero-`hap_free`-overhead `SCRUB_DEBUG` control (`logs/r43-scrubonly-bootscrub-on/`):** Note that in stock Xen debug builds `scrub_debug` remains `false` under the default `bootscrub=idle` (`page_alloc.c:2179, 2201`) unless `bootscrub=on` is passed. Booting `xen43 debug` with `bootscrub=on` and unmodified `hap_free()` recorded `4,140,654` `dying` calls and `53,119` `p2m_teardown()` overlaps across 250 cycles (`0` slot-0 `0x3d3d3d3d3d3d3d3d` hits in 250 cycles because `poison_one_page()` poisons only byte offset 0 after acquiring `heap_lock`).
   - **Release build (`NDEBUG`) directmap walk window (`logs/r43-release-control/`):** On `debug` builds (`#ifndef NDEBUG`), `map_domain_page()` (`domain_page.c:71-165`) routes PV64 callers through the 32-entry PV `mapcache`, so cycling 64 L1 EPT tables triggers `dcache->lock` and `flush_tlb_local()` stalls (~1-5 us) mid-walk between reading `L4[0]` (before `clear_domain_page(root_pg)`) and reading `L3`/`L2` (after `hap_free()`). On `release` builds (`#ifdef NDEBUG`), `map_domain_page()` (`domain_page.c:71-74`) returns `mfn_to_virt(mfn)` directly in the 5 TiB directmap for any `mfn <= PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1))`, completing all 4 pointer loads in ~20 ns (faster than `clear_domain_page(root_pg)` zeroes the remaining 4,088 bytes of `root_pg`, producing 0 crashes in 200 cycles unless an interrupt or host preemption stalls the walking pCPU mid-walk; conversely, if a mid-walk stall hits a reused page containing an unmapped directmap MFN `<= 0x50000000`, `mfn_to_virt(mfn)` faults directly in Ring 0).
   - **AMD NPT `p2m_pt_get_entry()` double-read check (`logs/p2m_pt_get_entry_r43.asm`, `logs/r44-confirm/p2m_pt_get_entry_r44.asm`):** Finder leads `XF43-0020`, `XF44-0038`, and `XF44-0108` noted that `p2m_pt_get_entry()` (`p2m-pt.c:874, 901`) writes `*l2e` twice in C (`l2e_get_flags(*l2e)` and `l2e_get_mfn(*l2e)`), and asked whether GCC emits two memory loads in release builds. `objdump -d --disassemble=p2m_pt_get_entry` on `xen-syms-4.19.6`, `xen-syms-4.19.6~debug`, and `xen-syms-4.22.0` shows GCC 14.2.0 CSEs each level (`*l4e`, `*l3e`, `*l2e`, `*l1e`) into a single 64-bit register load on the normal walk path (for L2 in `xen-syms-4.19.6`: one `mov (%r12),%rax` at `ffff82d0402e2f22`, extracting both flags and MFN from `%rax` without reloading `(%r12)`).

---

### Where it ran

- **Lab host:** `aws` (KVM nested virtualization on Intel Family 6 Model 173 Stepping 1, `boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`), driving throwaway `xenlab` VMs (`-machine q35,accel=kvm,mem-merge=off`, 4 vCPUs, 8192 MiB RAM):
  - `XL-036-r43` (`xen43 debug` and `release`, tree `r43`)
  - `XL-036-r44` (`xen44 debug`, tree `r44`)
- **How `xenlab` differs from a bare-metal Qubes OS machine (and what matters here):**
  1. Xen runs nested under KVM (4 vCPUs, no IOMMU). Nested scheduling and VM-exit latency affect exact race hit rates, while the hypervisor locking/lifetime paths (`hvmop_get_mem_type`, `p2m_teardown`, `hap_free`, `ept_get_entry`) are identical.
  2. Dom0 is Debian 13.8 with the `xl`/`libxl` toolstack built from the same Qubes-patched Xen tree (`make install-tools`) rather than Qubes Fedora 41 dom0 with `qubesd` and `virtxend` (which calls `libxl_domain_destroy()`, reaching the same `libxl__domain_destroy()` code tested in Path A).
  3. The kit compiles with Debian `gcc 14.2.0` rather than Fedora `gcc 14.3.1`; `xen/.config` differs from installed `xen-hypervisor-4.19.6-7.fc41` on `perf3bm` only in `CONFIG_GCC_VERSION`. `r43` corresponds to `xen-hypervisor-4.19.6-9.fc41` (installed on `amd1bm`, `release4.3` `60777e871b5a`, 84 patches; `perf3bm` has `-7.fc41`, which differs only in four unrelated XSA patches `0511`..`0514`).

---

### Versions

- **`XL-036-r43` (`xen43`, tree `r43`: `RELEASE-4.19.6` `54ee7c511a` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` patches):**
  - Base image: `xen43.qcow2` (`sha512` `6cc2b0cfaabb7ea9cc74bddde5440e81f9f60d24d671984ce773722687f448a477429def91ddf524d2cd0f7807da4fc6f18e4d322248d2cd8e06e29305c907bd`).
  - `xl info`: `xen_version : 4.19.6`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`.
  - Stock debug `build_id`: `5ad638fc94337b900b63772a1e8d43bb559474b1`; instrumented debug (`xen_instrument.patch`) `build_id`: `037c3a80c2c0f76c6f7d98ff4ddd55ca70f25605`; `xen_scrubonly.patch` debug `build_id`: `54e37f5e75e45c70ea7e987633d87107c7337200`; `xen_release_pf.patch` release `build_id`: `e991645c4fac46f284362e2fa55ba4f6c1cb276e`.
  - `rpm -q xen-hypervisor`: N/A on Debian 13.8 `xenlab` dom0 (installed from `r43` source via `make install-tools`; bare-metal Qubes OS 4.3.2 reference hosts Checked read-only: `amd1bm` has `xen-hypervisor-4.19.6-9.fc41.x86_64`, `perf3bm` has `xen-hypervisor-4.19.6-7.fc41.x86_64`).
  - Dom0 kernel: `6.12.122+deb13-amd64`, XTF `453490df6f65`.
- **`XL-036-r44` (`xen44`, tree `r44`: `RELEASE-4.22.0` `d45d5687f1` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches):**
  - Base image: `xen44.qcow2` (`sha512` `78fc8a0fd36dd1abaf5d5319fa665cb21c7ac60141dcaaa7d0ea496e3f26d6d667fa7968b35e0361836481f7e69e9388bdd389bd11ac7c4a7921d5bab0e159f3`).
  - `xl info`: `xen_version : 4.22.0`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, instrumented debug `build_id`: `c0748ee1f8f9f1ac29b5245cafcedc84708bb923`.
  - Dom0 kernel: `6.12.122+deb13-amd64`, XTF `453490df6f65`.

---

### KSM state

- Lab host `aws` (`boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`): `/sys/kernel/mm/ksm/run` = `0`, and every `xenlab` QEMU VM runs with `mem-merge=off`.
- `XL-036-r43` dom0 across all boots (`b7dfd93e-a2c7-4de5-ba68-30c1e900f449`, `d09d6282-afcd-4b67-822b-67bbf0e769bd`, `885afb68-64af-4f4b-8971-1e0c964aadc0`, `edf3181d-089f-466d-884f-7a733cd476f5`, `8bfb8fd0-9301-4ea7-9b6e-775e59f0206d`, `a2ef9aed-fe4d-4805-b30b-f483dbfce891`, `4942ff16-2ed9-40a9-9155-18012d38a891`): `/sys/kernel/mm/ksm/run` = `0`.
- `XL-036-r44` dom0 (`b52574dd-d624-47e8-be4b-2fa210aab450`): `/sys/kernel/mm/ksm/run` = `0`.

---

### Commands (exact commands to reproduce and to test a fix)

```bash
# On aws (with R=/srv/qubes-lab/runs/completion-20261212/XL-036 and X=/srv/qubes-lab/xenlab/bin/xenlab):
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 12
$X start XL-FIX-r43 xen43 debug

$X copy XL-FIX-r43 $R/scripts/xl036-stub /opt/xtf/tests/
$X copy XL-FIX-r43 $R/scripts/xl036-target /opt/xtf/tests/
$X copy XL-FIX-r43 $R/scripts/xl036_xc.c /root/xl036_xc.c
$X copy XL-FIX-r43 $R/scripts/run_xl036_suite.sh /root/run_xl036_suite.sh
$X copy XL-FIX-r43 $R/scripts/xen_instrument.patch /root/xen_instrument.patch

# Build XTF tests, dom0 libxenctrl helper, and instrumented debug hypervisor
# (to test a candidate fix, apply the fix patch alongside xen_instrument.patch):
$X ssh XL-FIX-r43 '
  set -euo pipefail
  make -C /opt/xtf -j4
  gcc -O2 -Wall -Wextra -Werror -o /root/xl036_xc /root/xl036_xc.c -lxenctrl
  chmod +x /root/run_xl036_suite.sh
  cd /usr/src/xen-4.19.6
  patch -p1 < /root/xen_instrument.patch
  make -C xen O=/usr/src/xen-build/debug -j4
  cp /usr/src/xen-build/debug/xen.gz "/boot/xen-4.19.6~debug.gz"
  cp /usr/src/xen-build/debug/xen-syms "/usr/lib/debug/xen-syms-4.19.6~debug"
  cp /usr/src/xen-build/debug/xen-syms.map "/usr/lib/debug/xen-syms-4.19.6~debug.map"
' < /dev/null

$X reboot XL-FIX-r43 debug

# Run normal-use checks, Path A (xl destroy, 20 cycles), and Path B (xc_domain_destroy, 120 cycles):
$X ssh XL-FIX-r43 '
  bash /root/run_xl036_suite.sh normal 1
  bash /root/run_xl036_suite.sh libxl 20
  bash /root/run_xl036_suite.sh race 120
  xl dmesg | grep -E "XL036_POISON|XL036_TEARDOWN" | tail -n 25
' < /dev/null

# Pre-fix result: XL036_POISON_NEXT > 0, overlap > 0, dying > 0.
# Expected post-fix result (with locked get_gfn_query/put_gfn + is_dying rejection):
#   normal-use check passes (SUCCESS), and Path B reports pnext=0 pleaf=0 overlap=0 (and dying=0 after d->is_dying is set).

$X stop XL-FIX-r43
```

---

### Decisive lines, verbatim

#### 1. `r43` (`xen43 debug`, Xen `4.19.6`) — poisoned freed EPT table reads and `p2m_teardown` overlaps across 3 independent boots

Run 1 (`logs/r43-run1/poison.log`, `logs/r43-run1/teardown-nonzero.log`):
```text
(XEN) [   69.186655] XL036_POISON_NEXT cnt=1 caller=d101 target=d100 dying=1 td=100 level=1 gfn_rem=0x7000 epte=0x5a5a5a5a5a5a5a5a
(XEN) [   69.188499] XL036_TEARDOWN d100 delta(freed=74 dying=48 overlap=47 pnext=1 pleaf=0) total(freed=4005 dying=445879 overlap=6159 pnext=1 pleaf=0)
(XEN) [  110.036907] XL036_POISON_NEXT cnt=2 caller=d167 target=d166 dying=1 td=166 level=2 gfn_rem=0x6e00 epte=0x5a5a5a5a5a5a5a5a
(XEN) [  110.038758] XL036_TEARDOWN d166 delta(freed=74 dying=47 overlap=47 pnext=1 pleaf=0) total(freed=6843 dying=974852 overlap=13405 pnext=2 pleaf=0)
(XEN) [  152.372095] XL036_POISON_NEXT cnt=3 caller=d235 target=d234 dying=1 td=234 level=2 gfn_rem=0x1e00 epte=0x5a5a5a5a5a5a5a5a
(XEN) [  152.373941] XL036_TEARDOWN d234 delta(freed=74 dying=51 overlap=50 pnext=1 pleaf=0) total(freed=9767 dying=1506124 overlap=21465 pnext=3 pleaf=0)
(XEN) [  158.689548] XL036_TEARDOWN d244 delta(freed=0 dying=1 overlap=1 pnext=0 pleaf=0) total(freed=10197 dying=1583737 overlap=22636 pnext=3 pleaf=0)
```

Run 2 (`logs/r43-run2/poison.log`, `logs/r43-run2/teardown-nonzero.log`, `logs/r43-run2/pathB-race.log`):
```text
pathB iter=1 target=46 stub=47 [2026-12-21 19:12:11] RACE_DONE target=46 calls=20204 ok=20204 esrch=0 other_err=0 last_err=0 mt=[16108,0,4096,0,0,0,0,0] mt_other=0
(XEN) [   36.317609] XL036_POISON_NEXT cnt=1 caller=d47 target=d46 dying=1 td=46 level=1 gfn_rem=0x6800 epte=0x5a5a5a5a5a5a5a5a
(XEN) [   70.550737] XL036_POISON_NEXT cnt=2 caller=d103 target=d102 dying=1 td=102 level=2 gfn_rem=0x7e00 epte=0x5a5a5a5a5a5a5a5a
(XEN) [  183.604496] XL036_TEARDOWN d284 delta(freed=74 dying=222 overlap=222 pnext=0 pleaf=0) total(freed=11917 dying=1954193 overlap=25973 pnext=2 pleaf=0)
```

Run 3 (`logs/r43-run3/poison.log`, `logs/r43-run3/teardown-nonzero.log`):
```text
(XEN) [  108.690240] XL036_POISON_NEXT cnt=1 caller=d163 target=d162 dying=1 td=162 level=2 gfn_rem=0x7e00 epte=0x5a5a5a5a5a5a5a5a
(XEN) [  185.264033] XL036_TEARDOWN d284 delta(freed=0 dying=0 overlap=1 pnext=0 pleaf=0) total(freed=11917 dying=1936089 overlap=27031 pnext=1 pleaf=0)
```

#### 2. `r43` Path A (`xl destroy <target>` with registered stub domain, 20 cycles per boot x 3 boots = 60/60 cycles with 0 overlaps)

From `logs/r43-run2/pathA-libxl.log` and `logs/r43-run1/teardown-nonzero.log` (Run 2 and Run 3 produced the exact same `dying=0 overlap=0 pnext=0 pleaf=0` totals after `d44`):
```text
pathA iter=1 target=6 stub=7 STUB_PAUSED_BY_LIBXL
pathA iter=20 target=44 stub=45 STUB_PAUSED_BY_LIBXL
(XEN) [   35.109291] XL036_TEARDOWN d44 delta(freed=74 dying=0 overlap=0 pnext=0 pleaf=0) total(freed=1608 dying=0 overlap=0 pnext=0 pleaf=0)
```

#### 3. `r44` (`xen44 debug`, Xen `4.22.0`) confirmation (`logs/r44-confirm/poison.log`, `logs/r44-confirm/teardown-nonzero.log`)

```text
(XEN) [   43.892521] XL036_TEARDOWN d44 delta(freed=74 dying=0 overlap=0 pnext=0 pleaf=0) total(freed=1608 dying=0 overlap=0 pnext=0 pleaf=0)
(XEN) [  110.510858] XL036_POISON_NEXT cnt=1 caller=d127 target=d126 dying=1 td=126 level=2 gfn_rem=0x3e00 epte=0x5a5a5a5a5a5a5a5a
(XEN) [  239.499709] XL036_TEARDOWN d284 delta(freed=74 dying=197 overlap=197 pnext=0 pleaf=0) total(freed=11917 dying=2082398 overlap=27000 pnext=1 pleaf=0)
```

#### 4. Disassembly of `p2m_pt_get_entry` L2 walk in release `xen-syms-4.19.6` (`logs/p2m_pt_get_entry_r43.asm`)

```text
ffff82d0402e2f22:	49 8b 04 24          	mov    (%r12),%rax
ffff82d0402e2f26:	49 89 c0             	mov    %rax,%r8
ffff82d0402e2f29:	89 c2                	mov    %eax,%edx
...
ffff82d0402e3055:	48 c1 e0 0c          	shl    $0xc,%rax
ffff82d0402e305f:	48 c1 e8 18          	shr    $0x18,%rax
ffff82d0402e3076:	48 89 44 24 08       	mov    %rax,0x8(%rsp)
...
ffff82d0402e309d:	48 8b 7c 24 08       	mov    0x8(%rsp),%rdi
ffff82d0402e30a2:	e8 b9 d1 01 00       	call   ffff82d040300260 <map_domain_page>
```

---

### Normal-use check

Executed at the start of every boot (`logs/r43-run2/normal.log`, `logs/r43-run3/normal.log`, `logs/r44-confirm/normal.log`, and on unmodified stock `xen43 debug` prior to instrumentation):
1. Upstream XTF `test-hvm64-example` and `test-pv64-example` both booted and exited `SUCCESS`.
2. `xl036-target` (256 MiB HVM64 domain) booted and split 64 2-MiB superpages (`TARGET_READY split_ok=64/64 base=0x1000 stride=0x200`).
3. Unauthorized PV64 domain (`xl036-norm-u`, without `XEN_DOMCTL_set_target`) called `HVMOP_get_mem_type` on `xl036-target` and received `-1` (`-EPERM`), exiting `SUCCESS`.
4. Authorized PV64 stub domain (`xl036-norm-s`, bound via `xc_domain_set_target`) queried mapped 4 KiB RAM (`gfn=0x1000` -> `rc=0 mt=0`, `HVMMEM_ram_rw`), the unmapped 4 KiB hole created by `XENMEM_decrease_reservation` (`gfn=0x1001` -> `rc=0 mt=2`, `HVMMEM_mmio_dm`), and an out-of-range GFN (`gfn=0x100000` -> `rc=0 mt=2`, `HVMMEM_mmio_dm`), exiting `SUCCESS`:

```text
Combined test results:
test-hvm64-example                       SUCCESS
Combined test results:
test-pv64-example                        SUCCESS
[2026-12-21 19:11:47] TARGET_READY split_ok=64/64 base=0x1000 stride=0x200
[2026-12-21 19:11:47] UNAUTH target=3 gfn=0x1000 rc=-1 mem_type=0
[2026-12-21 19:11:47] Test result: SUCCESS
[2026-12-21 19:11:47] NORMAL target=3 gfn=0x1000 rc=0 mt=0; gfn+1 rc=0 mt=2; gfn=0x100000 rc=0 mt=2
[2026-12-21 19:11:47] Test result: SUCCESS
```

---

### Evidence tier

- **Live instrumented debug hypervisor reproduction (`xenlab` nested KVM, trees `r43` and `r44`):** direct observation of unlocked foreign `HVMOP_get_mem_type` walks passing XSM with `d->is_dying != 0`, overlapping `p2m_teardown()`, and reading poisoned (`0x5a5a5a5a5a5a5a5a`) intermediate EPT pages inside `ept_next_level()` after `hap_free()` returned them to `free_domheap_page()` (3/3 independent boots on `r43`, 1/1 on `r44`).
- **Live toolstack (`libxl`) gating observation (`xenlab`, trees `r43` and `r44`):** direct observation across 60/60 `r43` cycles and 20/20 `r44` cycles that `xl destroy <target>` (`libxl__domain_destroy()`) synchronously pauses a registered PV64 stub domain (`xc_domain_pause`) before target `p2m_teardown()` runs (`0` dying/overlapping calls).
- **Binary `objdump` observation (`xen-syms-4.19.6`, `xen-syms-4.19.6~debug`, `xen-syms-4.22.0`):** direct disassembly proof that GCC 14.2.0 CSEs `*l2e` into a single 64-bit load on the normal walk path of `p2m_pt_get_entry()`.
