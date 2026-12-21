# Findings for X44-0267 (`xen/arch/x86/cpu/mcheck/mce.c:1-1261`)

No attacker-reachable security issues were found in chunk X44-0267 under the Qubes OS threat model. All 39 functions remain class D0 (dom0-only via `do_mca()` behind `xsm_do_mca(XSM_PRIV)`, host hardware `#MC`/CMCI/poller handlers, or boot/hotplug/S3-resume initialization).

Five clear memory-safety defects (covering 6 functions in `LEDGER.tsv`) were identified in dom0-only or hardware-event paths and are recorded below as `code-note` entries (not security issues).

## LEAD X44-0267-01 | xen/arch/x86/cpu/mcheck/mce.c:668 | [code-note] mca_cap_init() frees old mca_allbanks immediately after xchg() without reader synchronization

- Classification: `code-note` (not security; boot/dom0 CPU hotplug only).
- Path:
  - `xen/arch/x86/platform_hypercall.c` (`XENPF_cpu_online`, gated by `xsm_platform_op(XSM_PRIV)`) or boot SMP bringup -> `xen/arch/x86/smpboot.c:207` (`smp_store_cpu_info`) -> `xen/arch/x86/cpu/common.c:641` (`identify_cpu`) -> `xen/arch/x86/cpu/mcheck/mce.c:758` (`mcheck_init`) -> `xen/arch/x86/cpu/mcheck/mce.c:668` (`mca_cap_init`).
  - Concurrent lockless readers of `mca_allbanks`: `mcheck_cmn_handler()` (`xen/arch/x86/cpu/mcheck/mce.c:446` -> `mcheck_mca_logout()` -> `mcabanks_test()`), `mce_amd_checkregs()` (`xen/arch/x86/cpu/mcheck/amd_nonfatal.c:75` -> `mcheck_mca_logout()`), `do_mca()` (`xen/arch/x86/cpu/mcheck/mce.c:1473,1548,1578`), and `set_poll_bankmask()` (`xen/arch/x86/cpu/mcheck/mce.c:630`).
- Defect:
  ```c
  /* xen/arch/x86/cpu/mcheck/mce.c:658-669 */
  /* mcabanks_alloc depends on nr_mce_banks */
  if ( bsp || nr > mca_allbanks->num )
  {
      unsigned int i;
      struct mca_banks *all = mcabanks_alloc(nr);

      if ( !all )
          return -ENOMEM;
      for ( i = 0; i < nr; i++ )
          mcabanks_set(i, all);
      mcabanks_free(xchg(&mca_allbanks, all));
  }
  ```
  When an AP comes online with more MCA banks (`nr`) than `mca_allbanks->num`, `mca_cap_init()` atomically swaps the global `mca_allbanks` pointer and immediately frees the previous `struct mca_banks` and its `bank_map` via `mcabanks_free()`. None of the readers (`mcheck_cmn_handler()`, `mce_amd_checkregs()`, `do_mca()`) hold a lock or RCU read section around `mca_allbanks`, and `#MC` handlers cannot block on locks. Any CPU already holding the previous pointer can dereference freed memory (`bankmask->num` and `bankmask->bank_map`).
- Preconditions (Qubes defaults):
  - `opt_mce = true` (default).
  - Heterogeneous MCA bank counts across CPUs so an AP coming online reports `nr > mca_allbanks->num` while another CPU is already running `#MC`, the AMD non-fatal poller (`amd_nonfatal.c`), or dom0 `do_mca()` (for example, an AP withheld at boot via `maxcpus=` or hot-added at runtime, or a hardware `#MC` arriving during SMP boot).
  - Untrusted guests cannot trigger CPU hotplug (`xsm_platform_op(XSM_PRIV)` with `CONFIG_XSM=n`).
- Duplicate search:
  - Upstream `QubesOS/xen` (`119f9b8f47`, `xen/arch/x86/cpu/mcheck/mce.c:658-669`): identical, still unfixed. `git log -L 658,669:xen/arch/x86/cpu/mcheck/mce.c` shows `532988dccc` ("x86/mcheck: fix mca_allbanks updating"), `c3e759967a`, and `560cf418c8` ("x86/mcheck: allow varying bank counts per CPU").
  - `xsa-history.tsv`: no XSAs listed for `xen/arch/x86/cpu/mcheck/mce.c`.
  - Tracker (`/srv/qubes-lab/tracker`): no prior report for `mca_cap_init`.
  - `r43` (`xen/arch/x86/cpu/mcheck/mce.c:658-668`): same `mcabanks_free(xchg(&mca_allbanks, all))` pattern.
- Variants checked: `xenidx.py similar` returned `mcheck_init`, `intel_init_mce`, `intel_init_mca`, `mca_init_bank`, and `cpu_bank_alloc`; none of those replace a globally read heap pointer via `xchg` + immediate free.
- Ratings:
  - `defect: medium` - immediate use-after-free of `mca_allbanks` and `mca_allbanks->bank_map` if replaced concurrently with lockless readers.
  - `trigger under Qubes defaults: low` - requires a CPU with strictly more MCA banks than the BSP coming online concurrently with an `#MC`, AMD MCE poller, or dom0 `do_mca` call; dom0/boot/hardware only.

## LEAD X44-0267-02 | xen/arch/x86/cpu/mcheck/mce.c:835 | [code-note] x86_mcinfo_reserve() adds sizeof(struct mc_info) to mi->mi_data, allowing an 8-byte write past struct mc_info

- Classification: `code-note` (not security; hardware MCE/CMCI/poller or dom0 `do_mca` injection only).
- Path:
  - `mcheck_mca_logout()` (`xen/arch/x86/cpu/mcheck/mce.c:331`) / `mca_init_bank()` (`mce.c:175`) / `intel_get_extended_msrs()` (`mce_intel.c:209`) / `amd_f10_handler()` (`mce_amd.c:224`) / `mci_action_add_pageoffline()` (`mcaction.c:16`) -> `x86_mcinfo_reserve()` (`xen/arch/x86/cpu/mcheck/mce.c:821-853`).
- Defect:
  ```c
  /* xen/arch/x86/cpu/mcheck/mce.c:829-848 */
  mic_index = mic_base = x86_mcinfo_first(mi);

  /* go to first free entry */
  for ( i = 0; i < x86_mcinfo_nentries(mi); i++ )
      mic_index = x86_mcinfo_next(mic_index);

  /* check if there is enough size */
  end1 = (unsigned long)((uint8_t *)mic_base + sizeof(struct mc_info));
  end2 = (unsigned long)((uint8_t *)mic_index + size);

  if ( end1 < end2 )
  {
      mce_printk(MCE_CRITICAL,
                 "mcinfo_add: No space left in mc_info\n");
      return NULL;
  }

  /* there's enough space. add entry. */
  x86_mcinfo_nentries(mi)++;

  memset(mic_index, 0, size);
  ```
  In `xen/include/public/arch-x86/xen-mca.h:226-231`, `struct mc_info` has an 8-byte header (`uint32_t mi_nentries; uint32_t flags;`) followed by `uint64_t mi_data[95]` (`760` bytes), for `sizeof(struct mc_info) == 768`. Because `mic_base = x86_mcinfo_first(mi)` points to `mi->mi_data` at offset `+8`, computing `end1 = (uint8_t *)mic_base + sizeof(struct mc_info)` sets `end1 = (uint8_t *)mi + 776`, which is 8 bytes past the end of `struct mc_info` (`(uint8_t *)mi + 768`).
  With the existing entry sizes (`mcinfo_global` 32B, `mcinfo_extended` 520B, `mcinfo_bank` 48B, `mcinfo_recovery` 24B), a telemetry record containing 1 global (32B) + 1 extended (520B) + 4 banks (192B) + 1 recovery (24B) totals exactly `768` bytes inside `mi_data` (`end2 == (uint8_t *)mi + 776 == end1`), so `end1 < end2` is false. `x86_mcinfo_reserve()` and `mci_action_add_pageoffline()` then write 8 bytes past `struct mc_info` (bytes `[768..775]`). In `mctelem_init()` (`mctelem.c:337`), `datasz` happens to be rounded up from 768 to `(768 & ~0xf) + 0x10 = 784` bytes, so adjacent `mctelem` slots are not overwritten, but the write still overflows `struct mc_info`, leaves the final 8 bytes (`rec->action_info.page_retire.status`) silently truncated when `do_mca(XEN_MC_fetch)` copies `sizeof(struct mc_info)` (768 bytes) to dom0, and removes any zero terminator inside `mi` (triggering LEAD X44-0267-03).
- Preconditions (Qubes defaults):
  - `opt_mce = true` (default).
  - A host MCE (or dom0-injected MCE via `do_mca` behind `xsm_do_mca(XSM_PRIV)`) that populates `mcinfo_global`, `mcinfo_extended`, 4 valid MCA banks, and a `mcinfo_recovery` entry in one `mc_info` record.
  - Untrusted guests cannot reach `x86_mcinfo_reserve()`.
- Duplicate search:
  - Upstream `QubesOS/xen` (`119f9b8f47`, `xen/arch/x86/cpu/mcheck/mce.c:814-846`): identical, still unfixed. `git log -L 814,846:xen/arch/x86/cpu/mcheck/mce.c` shows only `be808800d1`, `2bb81abf04`, and `8188148385`.
  - `xsa-history.tsv`: no XSAs listed for `xen/arch/x86/cpu/mcheck/mce.c`.
  - Tracker (`/srv/qubes-lab/tracker`): no prior report for `x86_mcinfo_reserve`.
  - `r43` (`xen/arch/x86/cpu/mcheck/mce.c:823-855`): identical code at line 837.
- Variants checked: `xenidx.py similar` returned `mctelem_reserve`, `mcinfo_clear`, `cpu_mcabank_alloc`, `is_mmconf_reserved`, and `mctelem_init`; only `x86_mcinfo_reserve` manages `mc_info` entry reservation.
- Ratings:
  - `defect: medium` - deterministic 8-byte out-of-bounds write past `struct mc_info` and silent data truncation on `XEN_MC_fetch`, partially cushioned inside `mctelem`'s slab only by the 16-byte `datasz` roundup.
  - `trigger under Qubes defaults: low` - requires a multi-bank hardware MCE (with extended MSRs and page-offline recovery) or dom0 MCE injection; not guest-triggerable.

## LEAD X44-0267-03 | xen/arch/x86/cpu/mcheck/mce.c:943 | [code-note] x86_mcinfo_dump() walks past struct mc_info into uninitialized mctelem padding when mi is full

- Classification: `code-note` (not security; hardware MCE/CMCI/poller/panic or dom0 `do_mca` injection only).
- Path:
  - `x86_mcinfo_dump_panic()` (`mce.c:1677`), `mce_delayed_action()` (`mce.c:1802,1814`), `mce_amd_checkregs()` (`amd_nonfatal.c:92`), `mce_checkregs()` (`intel-nonfatal.c:52`), or `cmci_discover()`/`cmci_interrupt()`/`intel_mce_post_reset()` (`mce_intel.c:570,662,814`) -> `x86_mcinfo_dump()` (`xen/arch/x86/cpu/mcheck/mce.c:898-947`).
- Defect:
  ```c
  /* xen/arch/x86/cpu/mcheck/mce.c:921-946 */
  x86_mcinfo_lookup(mic, mi, MC_TYPE_BANK); /* finds the first entry */
  do {
      if ( mic == NULL )
          return;
      if ( mic->type != MC_TYPE_BANK )
          goto next;
      ...
   next:
      mic = x86_mcinfo_next(mic); /* next entry */
      if ( (mic == NULL) || (mic->size == 0) )
          break;
  } while ( 1 );
  ```
  `x86_mcinfo_dump()` uses `x86_mcinfo_lookup()` (which bounds by `mi->mi_nentries`) only to find the first `MC_TYPE_BANK` entry, then walks forward with `mic = x86_mcinfo_next(mic)` without checking `mi->mi_nentries` or `(uint8_t *)mi + sizeof(struct mc_info)`. Termination depends solely on reading a zero `mic->size` past the final entry. However, `mctelem_init()` (`mctelem.c:337-341`) allocates `datarr` with `xvmalloc_array(char, MC_NENT, datasz)` (uninitialized memory, `datasz == 784`), while `mcinfo_clear()` (`mce.c:817`) zeroes only `sizeof(struct mc_info)` (`768` bytes), leaving bytes `[768..783]` uninitialized. When entries fill `mi_data` to `760` bytes (or `768` bytes via LEAD X44-0267-02), `x86_mcinfo_next(mic)` steps past `struct mc_info` (to offset `768` or `776`) and reads `mic->size` out of bounds from uninitialized `datarr` padding; if non-zero, the loop walks across adjacent `mctelem` slots or past the end of `datarr`.
- Preconditions (Qubes defaults):
  - `opt_mce = true` (default).
  - A full `mc_info` buffer (760B or 768B via LEAD X44-0267-02) passed to `x86_mcinfo_dump()` (for example during a fatal MCE panic or when dom0 has not enabled `VIRQ_MCA`).
  - Untrusted guests cannot reach `x86_mcinfo_dump()`.
- Duplicate search:
  - Upstream `QubesOS/xen` (`119f9b8f47`, `xen/arch/x86/cpu/mcheck/mce.c:891-940`): identical, still unfixed. `git log -L 891,940:xen/arch/x86/cpu/mcheck/mce.c` shows only `be808800d1`, `157c9f4a18`, and `789bec4724`.
  - `xsa-history.tsv`: no XSAs listed for `xen/arch/x86/cpu/mcheck/mce.c`.
  - Tracker (`/srv/qubes-lab/tracker`): no prior report for `x86_mcinfo_dump`.
  - `r43` (`xen/arch/x86/cpu/mcheck/mce.c:923-948`): identical code at line 945.
- Variants checked: `mce_action()` (`xen/arch/x86/cpu/mcheck/mce.c:1760-1761`, in chunk X44-0268) has the exact same unbounded `for ( ; bank_result != MCER_RESET && mic && mic->size; mic = x86_mcinfo_next(mic) )` traversal. `x86_mcinfo_lookup()` (`xen-mca.h:299-316`) is properly bounded by `x86_mcinfo_nentries(mi)`.
- Ratings:
  - `defect: medium` - out-of-bounds read of uninitialized `xvmalloc_array` memory past `struct mc_info` that can walk past the `mctelem` slot or allocation end.
  - `trigger under Qubes defaults: low` - requires a full `mc_info` record dumped via `x86_mcinfo_dump()`; hardware/dom0 only.

## LEAD X44-0267-04 | xen/arch/x86/cpu/mcheck/mce.c:973 | [code-note] do_mc_get_cpu_info() overflows log_cpus heap buffer when dom0 passes ncpus < num_online_cpus()

- Classification: `code-note` (not security; dom0-only via `do_mca()` behind `xsm_do_mca(XSM_PRIV)`).
- Path:
  - PV64 dom0 `__HYPERVISOR_mca` (`hypercall-defs.c:294`) -> `do_mca()` (`xen/arch/x86/cpu/mcheck/mce.c:1337,1362` `xsm_do_mca(XSM_PRIV)`, `case XEN_MC_physcpuinfo` at `mce.c:1441-1457`) -> `on_each_cpu(do_mc_get_cpu_info, log_cpus, 1)` -> `do_mc_get_cpu_info()` (`xen/arch/x86/cpu/mcheck/mce.c:949-1011`, write at line 973).
- Defect:
  ```c
  /* xen/arch/x86/cpu/mcheck/mce.c:1443-1457 (caller in X44-0268) */
  nlcpu = num_online_cpus();

  if ( !is_pv_32bit_vcpu(v)
       ? !guest_handle_is_null(mc_physcpuinfo.nat->info)
       : !compat_handle_is_null(mc_physcpuinfo.cmp->info) )
  {
      xen_mc_logical_cpu_t *log_cpus;

      if ( mc_physcpuinfo.nat->ncpus <= 0 )
          return x86_mcerr("do_mca cpuinfo: ncpus <= 0",
                           -EINVAL);
      nlcpu = min(nlcpu, (int)mc_physcpuinfo.nat->ncpus);
      log_cpus = xzalloc_array(xen_mc_logical_cpu_t, nlcpu);
      if ( log_cpus == NULL )
          return x86_mcerr("do_mca cpuinfo", -ENOMEM);
      on_each_cpu(do_mc_get_cpu_info, log_cpus, 1);

  /* xen/arch/x86/cpu/mcheck/mce.c:955-975 (this chunk) */
  log_cpus = v;
  c = &cpu_data[cpu];
  cindex = 0;
  cpn = cpu - 1;

  while ( cpn >= 0 )
  {
      if ( cpu_online(cpn) )
          cindex++;
      cpn--;
  }

  xcp = &log_cpus[cindex];
  ```
  `do_mca()` caps the heap allocation `log_cpus` to `nlcpu = min(num_online_cpus(), (int)mc_physcpuinfo.nat->ncpus)` entries (`sizeof(xen_mc_logical_cpu_t) == 304` bytes), then passes only the raw `log_cpus` pointer to `on_each_cpu(do_mc_get_cpu_info, log_cpus, 1)` without passing `nlcpu` and without holding `get_cpu_maps()`. `do_mc_get_cpu_info()` runs on every online CPU, computes `cindex` in `0 .. num_online_cpus() - 1`, and writes a full 304-byte `xen_mc_logical_cpu_t` to `log_cpus[cindex]` with no bounds check. Whenever dom0 supplies a non-null `info` handle with `0 < ncpus < num_online_cpus()` on any SMP host (or a CPU comes online between line 1443 and line 1457), every online CPU with `cindex >= nlcpu` writes 304 bytes out of bounds past `log_cpus` into the Xen heap.
- Preconditions (Qubes defaults):
  - `CONFIG_PV=y` (dom0 is PV64), `CONFIG_XSM=n` (dummy XSM allows only `is_control_domain()` / dom0 via `xsm_do_mca(XSM_PRIV)` at `mce.c:1362`), SMP host (`num_online_cpus() > 1`).
  - Privileged dom0 invokes `XEN_MC_physcpuinfo` with a non-null `info` handle and `0 < ncpus < num_online_cpus()`, or concurrent CPU hotplug increases `num_online_cpus()` during the hypercall.
  - Untrusted guests, PV64 stub domains, and HVM/PVH driver domains are rejected with `-EPERM` (PV) or `-ENOSYS` (HVM/PVH) before reaching `XEN_MC_physcpuinfo`.
- Duplicate search:
  - Upstream `QubesOS/xen` (`119f9b8f47`, `xen/arch/x86/cpu/mcheck/mce.c:942-1004` and `1434-1456`): identical, still unfixed. `git log -L 942,1004:xen/arch/x86/cpu/mcheck/mce.c` shows `a94c5fd829`, `c74230bdce`, and `4ea76ad847`.
  - `xsa-history.tsv`: no XSAs listed for `xen/arch/x86/cpu/mcheck/mce.c`.
  - Tracker (`/srv/qubes-lab/tracker`): no prior report for `do_mc_get_cpu_info`.
  - `r43` (`xen/arch/x86/cpu/mcheck/mce.c:951-1013`): identical code at line 974.
- Variants checked: `xenidx.py similar` returned `x86_mc_get_cpu_info`, `get_cpu_info`, `show_mca_info`, `collect_cpu_info`, and `x86_mcinfo_dump`; none take an unbounded per-CPU array via `on_each_cpu`.
- Ratings:
  - `defect: high` - deterministic Xen heap buffer overflow (`304 * (num_online_cpus() - ncpus)` bytes written past `log_cpus`) on a normal public hypercall parameter (`ncpus < num_online_cpus()`).
  - `trigger under Qubes defaults: low` - strictly dom0-only (`xsm_do_mca(XSM_PRIV)`), and normal dom0 callers query `ncpus` first (`info == NULL`) unless a CPU is onlined concurrently or a caller passes a smaller buffer.

## LEAD X44-0267-05 | xen/arch/x86/cpu/mcheck/mce.c:1132 | [code-note] missing MC_MSRINJ_MAXMSRS upper bound on mcinj_count causes stack OOB reads in x86_mc_msrinject_verify() and x86_mc_msrinject()

- Classification: `code-note` (not security; dom0-only via `do_mca()` behind `xsm_do_mca(XSM_PRIV)`).
- Path:
  - PV64 dom0 `__HYPERVISOR_mca` (`hypercall-defs.c:294`) -> `do_mca()` (`xen/arch/x86/cpu/mcheck/mce.c:1337,1362` `xsm_do_mca(XSM_PRIV)`, `case XEN_MC_msrinject` at `mce.c:1472-1544`) -> `x86_mc_msrinject_verify()` (`mce.c:1537` -> `mce.c:1127-1203`, loop at line 1132) and `on_selected_cpus(..., x86_mc_msrinject, mc_msrinject, 1)` (`mce.c:1542` -> `mce.c:1226-1255`, loop at line 1239).
- Defect:
  ```c
  /* xen/include/public/arch-x86/xen-mca.h:357-366 */
  #define MC_MSRINJ_MAXMSRS       8
  struct xen_mc_msrinject {
      uint32_t mcinj_cpunr;
      uint32_t mcinj_flags;
      uint32_t mcinj_count;
      domid_t  mcinj_domid;
      uint16_t _pad0;
      xen_mcinfo_msr_t mcinj_msr[MC_MSRINJ_MAXMSRS];
  };

  /* xen/arch/x86/cpu/mcheck/mce.c:1132-1135 */
  for ( i = 0; i < mci->mcinj_count; i++ )
  {
      uint64_t reg = mci->mcinj_msr[i].reg;

  /* xen/arch/x86/cpu/mcheck/mce.c:1239-1250 */
  for ( i = 0, msr = &mci->mcinj_msr[0]; i < mci->mcinj_count; i++, msr++ )
  {
      ...
      if ( intpose )
          intpose_add(mci->mcinj_cpunr, msr->reg, msr->value);
      else
          wrmsrl(msr->reg, msr->value);
  }
  ```
  `mc_msrinject` points into the stack-allocated `struct xen_mc curop` inside `do_mca()` (`mce.c:1340,1476`), whose `mcinj_msr` array holds only `MC_MSRINJ_MAXMSRS == 8` entries (`sizeof(struct xen_mc_msrinject) == 144`, `offsetof(mcinj_msr) == 16`). `do_mca()` checks `mc_msrinject->mcinj_count == 0` (`mce.c:1489`) but never checks `mcinj_count <= MC_MSRINJ_MAXMSRS`. Consequently:
  1. `x86_mc_msrinject_verify()` (`mce.c:1132-1134`) reads `mci->mcinj_msr[i].reg` out of bounds past `curop` on the Xen hypervisor stack for all `i >= 8` (and prints the out-of-bounds stack qwords via `printk` at line 1197). In addition, `i` is a signed `int` compared against `uint32_t mci->mcinj_count`, causing signed overflow if `mcinj_count > INT_MAX`.
  2. `x86_mc_msrinject()` (`mce.c:1239-1250`) similarly iterates `msr` out of bounds past `curop` on the Xen stack when `mcinj_count > 8`, passing out-of-bounds stack `reg`/`value` pairs to `intpose_add()` or `wrmsrl()`.
  3. In chunk X44-0268, `do_mca()` itself (`mce.c:1513-1531`) has the same unbounded loop under `MC_MSRINJ_F_GPADDR` and writes `msr->value = ...` out of bounds directly onto the Xen hypervisor stack.
- Preconditions (Qubes defaults):
  - `CONFIG_PV=y`, `CONFIG_XSM=n` (`xsm_do_mca(XSM_PRIV)` restricts `do_mca` to dom0), `opt_mce = true` (`mca_allbanks != NULL`).
  - Privileged dom0 invokes `XEN_MC_msrinject` with `mcinj_count > MC_MSRINJ_MAXMSRS` (8).
  - Untrusted guests, PV64 stub domains, and HVM/PVH driver domains cannot reach `x86_mc_msrinject_verify()` or `x86_mc_msrinject()`.
- Duplicate search:
  - Upstream `QubesOS/xen` (`119f9b8f47`, `xen/arch/x86/cpu/mcheck/mce.c:1120-1196` and `1219-1248`): identical, still unfixed. `git log -L` shows `c74230bdce`, `560cf418c8`, `4ea76ad847`, `4aedd96d8d`, and `be808800d1`.
  - `xsa-history.tsv`: no XSAs listed for `xen/arch/x86/cpu/mcheck/mce.c`.
  - Tracker (`/srv/qubes-lab/tracker`): no prior report for `x86_mc_msrinject_verify` or `x86_mc_msrinject`.
  - `r43` (`xen/arch/x86/cpu/mcheck/mce.c:1133-1209` and `1232-1261`): identical code at lines 1138 and 1245.
- Variants checked: `xenidx.py similar` flagged `x86_mc_msrinject` (`mce.c:1226`, covered above) and `do_mca` (`mce.c:1337`, where `MC_MSRINJ_F_GPADDR` at `mce.c:1513-1531` in X44-0268 performs an out-of-bounds stack write using the same unchecked `mcinj_count`).
- Ratings:
  - `defect: high` - missing upper-bound check on array count `mcinj_count` against fixed 8-element stack array `mcinj_msr[MC_MSRINJ_MAXMSRS]`, causing unbounded stack OOB reads in X44-0267 (and stack OOB writes in `do_mca` in X44-0268).
  - `trigger under Qubes defaults: low` - strictly dom0-only (`xsm_do_mca(XSM_PRIV)`), and the manual dom0 utility `tools/misc/xen-mceinj.c` does not exceed `MC_MSRINJ_MAXMSRS`.
