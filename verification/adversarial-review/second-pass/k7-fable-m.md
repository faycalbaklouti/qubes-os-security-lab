# k7-fable-m: Xen 4.19 statements MA-02 to MA-08 and the proposed Xen patch commits

Sources compared (lab host, read-only):

- HEAD: upstream Xen `stable-4.19` at `b359f28` (`/srv/qubes-lab/tcb/xen-4.19`). The clone is shallow (one commit, no tags), so `git describe --tags` prints `fatal: No names found, cannot describe anything.`; `xen/Makefile:7-9` gives 4.19.6. Shipped Qubes packaging is `origin/release4.3` = `9d37765` (version 4.19.6, rel 6).
- Installed: dom0 has `xen-hypervisor-4.19.6-6.fc41` (`inventory/dom0-rpm-qa.txt`). I rebuilt that source tree in scratch from `xen-4.19.6.tar.gz` (good signature from the Xen.org key shipped as `xen.org-key.asc`, fingerprint 23E3 222C 145F 4475 FA80 60A7 83FE 14C9 57E8 2BD9) plus the 79 patches of `9d37765`, applied in spec order with `patch -p1 --fuzz=0`, which is what rpm's `%autosetup -p1` does. All 79 apply. Every line cited below was looked up in that tree as well; line numbers are the same unless a row gives a second number.
- Proposed: branch `fix/xen-tcb-hardening`, commits `aca3554`, `46f6576`, `2511303`, `d635c94` on top of `9d37765`.

Line numbers are for HEAD (`@b359f28`) unless marked "installed" or "proposed". Nothing was run on a live Qubes system and the dom0 console was not used, so every row is source evidence only.

|Claim|Statement holds at HEAD (Y/N/PARTIAL, file:line@sha)|Same in installed version|Notes on inputs|Common setup?|Evidence|Code-change review|Verdict|Severity|One-line reason|
|---|---|---|---|---|---|---|---|---|---|
| MA-02 | PARTIAL. smt handling: xen/arch/x86/setup.c:71-72, 1988-1991; xen/arch/x86/smp.c:428-430. credit2 runqueues: xen/common/sched/credit2.c:445-457, 866-870. Scheduling granularity and default pool: xen/common/sched/cpupool.c:42, 52-54, 101, 712; xen/common/sched/core.c:2919-2924. Hard affinity: xen/common/sched/core.c:1387 (all @b359f28) | Yes. All cited files are byte-identical in the rebuilt 4.19.6-6 tree | Depends on the host CPU and boot options, not on guest input. That four E-cores share one L2 cache is a hardware fact the source cannot confirm. Xen reads only the thread and core levels of CPUID leaf 0xb (xen/arch/x86/cpu/common.c:660-702), so it has no notion of an L2 cluster | Yes. Qubes adds smt=off at install (xen.spec.in:776-786@9d37765), builds credit2 as the default scheduler (config:95-98@9d37765) and uses one default pool; hybrid Intel laptops are common | SOURCE | Not touched by the proposed commits | DOWNGRADE | n/a | The smt=off, credit2 and default-pool parts match the code; "no option besides manual cpupools" is too strong, because per-vCPU hard affinity and the experimental boot option sched-gran=socket also exist (neither knows about L2 clusters) |
| MA-03 | PARTIAL. Mask and fault: xen/arch/x86/msr.c:334-342, 417-419. Feature flag: xen/include/public/arch-x86/cpufeatureset.h:328. Bit defined and used nowhere else: xen/arch/x86/include/asm/msr-index.h:44. No trap for HVM: xen/arch/x86/hvm/vmx/vmx.c:828-830, 860; xen/arch/x86/hvm/svm/svm.c:597-599; xen/tools/gen-cpuid.py:322-323 (all @b359f28) | Yes. The cited lines are identical in 4.19.6-6 | Depends on guest type. PV guest writes are trapped and checked against the mask (xen/arch/x86/pv/emul-priv-op.c:1033, installed 1052). HVM and PVH guest writes are not trapped once the guest has been told about IBRS, which is the default, so the mask is never consulted and the CPU alone accepts or rejects bit 8 | Default Qubes guests are PVH or HVM, so the untrapped path is the common one; only PV guests such as stubdomains take the trapped path | SOURCE | Patch 1203 flags DDP_CTRL for all guests and adds bit 8 to the mask (proposed msr.c:341). The generated guest masks confirm it. For HVM and PVH this only changes CPUID and the state-restore check. Gap: DDP_CTRL is not added to the IBRSB dependency list (xen/tools/gen-cpuid.py:326-327), so it can be shown to a guest that has no MSR_SPEC_CTRL | DOWNGRADE | n/a | The mask, the hidden CPUID bit and "Xen never sets it" match; "a guest write raises #GP because of the mask" is true only for trapped (PV) writes, not for default HVM and PVH guests |
| MA-04 | Y. Default choice: xen/arch/x86/spec_ctrl.c:64, 964-1037, 2276-2277. Lazy path: xen/arch/x86/i387.c:209-210, 294-298, 311; xen/arch/x86/domain.c:2009, 2027, 2033; xen/arch/x86/include/asm/xstate.h:38-40. No XGETBV trap: xen/arch/x86/include/asm/hvm/vmx/vmx.h:195; xen/arch/x86/include/asm/hvm/svm/vmcb.h:66. Feature offered: xen/include/public/arch-x86/cpufeatureset.h:181 (all @b359f28) | Yes. All cited files are byte-identical in 4.19.6-6 | Lazy switching is the default on every non-Intel CPU (AMD, Hygon and others), on Intel outside family 6, and on the listed Intel Atom and Knights models. The reader needs no privilege (XGETBV runs in guest user mode) and sees only components enabled in its own XCR0. What it sees is the state of whichever vCPU last had its FPU registers loaded on that CPU, usually the one scheduled before | AMD systems: yes. Intel Core systems: no, they default to eager switching | SOURCE | Patch 1203 replaces the body of should_use_eager_fpu() with "return true", so eager restore becomes the default on every CPU and the window closes (full restore at schedule-in, i387.c:222-225). Side effects: it also flips Intel Atom and Knights, adds a full save and restore to every context switch, drops the "Unrecognised CPU model" message and leaves docs/misc/xen-command-line.pandoc:2511-2514 out of date. spec-ctrl=no and eager-fpu=0 still select lazy | CONFIRMED | n/a | In lazy mode Xen saves the old state, sets CR0.TS and leaves the registers loaded; XGETBV is neither trapped nor affected by CR0.TS. No impact beyond a few in-use bits was shown |
| MA-05 | Y. Build option: xen/common/Kconfig:205-218. Command-line option and default: xen/arch/x86/spec_ctrl.c:68, 352-355, 2321-2322. Effect: xen/arch/x86/include/asm/nospec.h:67, 73, 79. Docs: docs/misc/xen-command-line.pandoc:2553-2556 (all @b359f28) | Yes. Identical files; the Qubes hypervisor config keeps CONFIG_SPECULATIVE_HARDEN_LOCK=y (config:73@9d37765) | Controlled only by the Xen command line (spec-ctrl=lock-harden). The package scripts add smt=off and grant-table limits but not this option (xen.spec.in:776-792@9d37765) | Yes, every default install | SOURCE | Not touched by the proposed commits | CONFIRMED | n/a | The code is built in (default y) but off at run time, so the lfence barriers are patched out unless spec-ctrl=lock-harden is given |
| MA-06 | Y. Bits Xen sets for itself: xen/arch/x86/spec_ctrl.c:1843-1844, 2144, 2160, 2169, 2182. RRSBA_DIS and IPRED_DIS appear only in the guest mask: xen/arch/x86/msr.c:337-340. EFER.AIBRSE appears only in guest handling: xen/arch/x86/hvm/hvm.c:959; xen/arch/x86/pv/emul-priv-op.c:862-863. RSB fill: xen/arch/x86/include/asm/spec_ctrl_asm.h:116-129 (all @b359f28) | Yes. Same lines in 4.19.6-6 | No guest input involved. Guests can still use these controls for themselves: IPRED_CTRL, RRSBA_CTRL and AUTO_IBRS are offered to HVM guests (cpufeatureset.h:326-327, 308) | Yes, every install | SOURCE | Not touched; patch 1203 changes only the ITS and RFDS model lists in the same file | CONFIRMED | n/a | Xen's own SPEC_CTRL value only ever gets IBRS, STIBP, SSBD, PSFD and BHI_DIS_S; Xen never sets EFER.AIBRSE for itself; the fill loop is 16 iterations of two calls, which is 32 entries |
| MA-07 | PARTIAL. Feature flags: xen/include/public/arch-x86/cpufeatureset.h:233, 338. Leaf 4 returned from the domain policy: xen/arch/x86/cpuid.c:60-65. Clean-up in Xen: xen/arch/x86/cpu-policy.c:1050-1065. Rewrite by the toolstack: tools/libs/guest/xg_cpuid_x86.c:748-757 (all @b359f28) | Yes. All cited files are byte-identical in 4.19.6-6 | Leaf 4 values come from the boot CPU through the domain's policy, not from the CPU the vCPU happens to run on. Xen zeroes reserved bits and invalid sub-leaves; for HVM and PVH guests on Intel the toolstack rewrites the two sharing fields. Cache type, level, line size, ways and sets pass through unchanged | Yes on CPUs that have the features (CLDEMOTE on recent Intel, PREFETCHI on the newest Intel and AMD parts) | SOURCE | Not touched by the proposed commits | DOWNGRADE | n/a | Both features are flagged for all guests by default; leaf 4 is not passed "without sanitizing", because reserved fields are masked and the sharing fields rewritten, and only the cache geometry is unmodified host data |
| MA-08 | Y. Patch: 1016-cpufreq-enable-HWP-by-default.patch:37-41@9d37765, unchanged on the proposed branch. HDC default and use: xen/arch/x86/acpi/cpufreq/hwp.c:22, 397-399. Driver selection: xen/arch/x86/acpi/cpufreq/cpufreq.c:636-655. TSC: xen/arch/x86/domain.c:888; xen/arch/x86/time.c:2820-2828, 2846; xen/arch/x86/hvm/vmx/vmcs.c:307, 1118-1119 (@b359f28) | Yes. The rebuilt 4.19.6-6 tree has the patched default at xen/drivers/cpufreq/cpufreq.c:67-69; the time.c logic is the same at lines 2833-2841 and 2859 | HWP needs an Intel CPU that reports it; the patch only changes the default driver, and HDC being on is upstream's default. In plain Xen native RDTSC needs a reliable host TSC. Qubes' libvirt template sets the TSC timer to native (qubes-core-admin templates/libvirt/xen.xml:106-108@74f81c2), which forces native RDTSC | Yes: Intel Skylake and later for HWP, all Qubes guests for RDTSC | SOURCE | Not touched by the proposed commits | CONFIRMED | n/a | With patch 1016 the default driver is HWP, HDC defaults to on whenever HWP is used, and the default TSC mode leaves RDTSC exiting off |
| XEN-PATCHES | PARTIAL. Final state d635c94: all 80 patches apply to the 4.19.6 tarball at fuzz 0; the hypervisor (Qubes config) and tools/include, tools/libs, tools/console, tools/xl compile with -Werror; the 10 added tests pass. Commits 46f6576 and 2511303: hunks 2 and 3 of patch 0606 are rejected at fuzz 0 | Not applicable: none of these changes are in 4.19.6-6. The "before" side of every hunk was found in the rebuilt installed tree | The apply test replays what rpm does (spec order, patch -p1 --fuzz=0). Several hunks sit on paths a guest does not feed directly: XHCI debug console (0301), dom0-only hypercall (1200), IGD passthrough set-up (1017), the console -e option (1009), a xenstore read failure (0606) | Mixed. On default paths: the eager-FPU default, the DDP_CTRL flag, the ioreq index clamp, the legacy QMP reader, libxenvchan close and write. The rest are not | SOURCE | See the four commit notes. Main points: (1) two commits do not apply on their own; (2) the console C1 filter keeps no state, so it misses a two-byte sequence split across reads, and it no longer replaces raw bytes 0x80-0x9f; (3) changes the messages do not mention: a zero-length XENMEM_get_mfn_from_pfn now fails, an IGD OpRegion address of 0 now fails domain start, eager FPU also applies to Intel Atom; (4) DDP_CTRL lacks the IBRSB dependency; (5) nothing in the tree backs the added Ice Lake and Lakefield model IDs; (6) patch 1203 names security@qubes-os.org as its author; (7) only 1 of the 10 tests fails before the fix because of the behaviour it is about | DOWNGRADE | n/a | The end state applies, builds and mostly does what the messages say, but two commits cannot be built on their own, one filter can be bypassed, and several changes go beyond or are not supported by the stated purpose |

## Notes with the decisive lines

**MA-02.** smt=off parks a CPU only when it has a thread sibling. E-cores have none, and no code groups cores by shared L2.
```
setup.c:1989-1991   (!opt_smt &&  /  cpu_data[i].compute_unit_id == INVALID_CUID &&  /  cpumask_weight(per_cpu(cpu_sibling_mask, i)) > 1) )
credit2.c:457       static int __read_mostly opt_runqueue = OPT_RUNQUEUE_SOCKET;        (choices at 450-456: cpu, core, socket, node, all)
cpupool.c:42        static enum sched_gran __read_mostly opt_sched_granularity = SCHED_GRAN_cpu;
core.c:2922-2923    case SCHED_GRAN_socket:  /  mask = per_cpu(cpu_core_mask, cpu);
xen-command-line.pandoc:2262-2263   `socket`: As many vcpus as there are cpus on a physical sockets are scheduled  /  together on a physical socket.
```
Part that fails: besides cpupools there is hard affinity (core.c:1387, `xl vcpu-pin`) and `sched-gran=socket` (Experimental, SUPPORT.md:428-434), which never runs two domains at the same time inside one socket. On a hybrid CPU with SMT on, `sched-gran=core` falls back to `cpu` (cpupool.c:143-146).

**MA-03.** The mask lacks bit 8 and the CPUID bit is hidden, but the mask only runs on trapped writes.
```
msr.c:417-419         if ( (!cp->feat.ibrsb && !cp->extd.ibrs) ||  /  (val & ~msr_spec_ctrl_valid_bits(cp)) )  /  goto gp_fault;
cpufeatureset.h:328   XEN_CPUFEATURE(DDP_CTRL,           13*32+ 3) /*   MSR_SPEC_CTRL.DDP_DIS_U */
vmx.c:828-830         if ( cp->feat.ibrsb )  /  {  /  vmx_clear_msr_intercept(v, MSR_SPEC_CTRL, VMX_MSR_RW);
vmx.c:860             __vmwrite(SPEC_CTRL_MASK, force_bhi_dis_s ? SPEC_CTRL_BHI_DIS_S : 0);
gen-cpuid.py:322-323  # However, no real hardware will exist with e.g. SSBD but not  /  # IBRSB/IBRS, and we pass this MSR directly to guests. ...
```
msr.c:334-342 lists IBRS, STIBP, SSBD, PSFD, IPRED_DIS_U/S, RRSBA_DIS_U/S and BHI_DIS_S only. `SPEC_CTRL_DDP_DIS_U` (msr-index.h:44) is referenced nowhere else under `xen/`, so Xen never sets it. For an HVM or PVH guest on a CPU that has the bit, the write goes straight to hardware and succeeds; on a CPU without it the CPU itself faults.

**MA-04.** Which CPUs are lazy, and why the old state stays visible.
```
spec_ctrl.c:970-972    if ( boot_cpu_data.x86_vendor != X86_VENDOR_INTEL ||  /  boot_cpu_data.x86 != 6 )  /  return false;
spec_ctrl.c:1008,1026  * Atom processors are not vulnerable.   * Knights processors are not vulnerable.   (both lists end in "return false"; any other Intel family 6 model returns true, 1032-1035)
spec_ctrl.c:2276-2277  if ( opt_eager_fpu == -1 )  /  opt_eager_fpu = should_use_eager_fpu();      (line 64: opt_eager_fpu = -1)
i387.c:209-210         if ( !v->arch.fully_eager_fpu && !v->arch.nonlazy_xstate_used )  /  goto maybe_stts;
i387.c:296-297         _vcpu_save_fpu(v);  /  stts();
domain.c:2027          if ( !set_xcr0(n->arch.xcr0 ?: XSTATE_FP_SSE) )
vmx.h:195              #define EXIT_REASON_XSETBV              55        (no exit reason or intercept exists for XGETBV)
cpufeatureset.h:181    XEN_CPUFEATURE(XGETBV1,       4*32+ 2) /*A  XGETBV with %ecx=1 */
```
The save uses XSAVE or XSAVEOPT (xstate.c:305-311, `XSTATE_XSAVES_ONLY` is 0 at xstate.h:40), which do not clear registers. Until the first #NM the in-use bits are therefore those of the last vCPU whose FPU state was loaded. Only the x87, SSE, AVX and AVX-512 components are lazy (xstate.h:38-39).

**MA-05.**
```
xen/common/Kconfig:205-207   config SPECULATIVE_HARDEN_LOCK  /  bool "Speculative lock context hardening"  /  default y
xen/common/Kconfig:217-218   This option is disabled by default at run time, and needs to be  /  enabled on the command line.
spec_ctrl.c:68               static bool __initdata opt_lock_harden;
spec_ctrl.c:352,355          else if ( (val = parse_boolean("lock-harden", s, ss)) >= 0 )  ...  opt_lock_harden = val;
spec_ctrl.c:2321-2322        if ( !opt_lock_harden )  /  setup_force_cpu_cap(X86_FEATURE_SC_NO_LOCK_HARDEN);
nospec.h:67                  alternative("lfence", "", X86_FEATURE_SC_NO_LOCK_HARDEN);
xen-command-line.pandoc:2555-2556   This mitigation won't be engaged by default,  /  and needs to be explicitly enabled on the command line.
```
Every lock barrier goes through the three `alternative()` sites at nospec.h:67, 73 and 79, so nothing lock-related is active by default.

**MA-06.**
```
spec_ctrl.c:1843-1844   if ( opt_bhi_dis_s )  /  default_xen_spec_ctrl |= SPEC_CTRL_BHI_DIS_S;
spec_ctrl.c:2144        default_xen_spec_ctrl |= SPEC_CTRL_IBRS;
spec_ctrl.c:2160        default_xen_spec_ctrl |= SPEC_CTRL_STIBP;
spec_ctrl.c:2169        default_xen_spec_ctrl |= SPEC_CTRL_SSBD;
spec_ctrl.c:2182        default_xen_spec_ctrl |= SPEC_CTRL_PSFD;
pv/emul-priv-op.c:863   val = read_efer() & EFER_KNOWN_MASK & ~(EFER_SVME | EFER_AIBRSE);
spec_ctrl_asm.h:116     mov $16, %ecx                   /* 16 iterations, two calls per loop */
spec_ctrl_asm.h:121     .irp n, 1, 2                    /* Unrolled twice. */
```
These five are the only writes to `default_xen_spec_ctrl`. `RRSBA_DIS` and `IPRED_DIS` occur only in msr.c:337-340 and msr-index.h. `EFER_AIBRSE` occurs only in hvm.c:959, pv/emul-priv-op.c:862-863 and msr-index.h, and the `write_efer()` callers only toggle SVME (svm.c:103, 1565) or restore after suspend (acpi/power.c:272).

**MA-07.**
```
cpufeatureset.h:233      XEN_CPUFEATURE(CLDEMOTE,      6*32+25) /*A  CLDEMOTE instruction */
cpufeatureset.h:338      XEN_CPUFEATURE(PREFETCHI,          15*32+14) /*A  PREFETCHIT{0,1} Instructions */
cpufeatureset.h:70       *   'A' = All guests.
cpuid.c:64               *res = array_access_nospec(p->cache.raw, subleaf);
cpu-policy.c:1055-1057   /* Subleaf has a valid cache type. Zero reserved fields. */  /  p->cache.raw[i].a &= 0xffffc3ffu;  /  p->cache.raw[i].d &= 0x00000007u;
xg_cpuid_x86.c:754-756   p->policy.cache.subleaf[i].cores_per_package =  /  (p->policy.cache.subleaf[i].cores_per_package << 1) | 1;  /  p->policy.cache.subleaf[i].threads_per_cache = 0;
```
Part that fails: "without sanitizing". Nothing else in Xen hides CLDEMOTE or PREFETCHI from guests, so those two parts hold. AMD's variant AMD_PREFETCHI (cpufeatureset.h:314) is flagged the same way.

**MA-08.** `1016-cpufreq-enable-HWP-by-default.patch:37-41@9d37765`:
```
-enum cpufreq_xen_opt __initdata cpufreq_xen_opts[2] = { CPUFREQ_xen,
-                                                        CPUFREQ_none };
+enum cpufreq_xen_opt __initdata cpufreq_xen_opts[2] = { CPUFREQ_hwp,
+                                                        CPUFREQ_xen };
 unsigned int __initdata cpufreq_xen_cnt = 1;
hwp.c:22            static bool __ro_after_init opt_cpufreq_hdc = true;
time.c:2820,2826    if ( tsc_mode == XEN_CPUID_TSC_MODE_DEFAULT && host_tsc_is_safe() &&  ...  d->arch.vtsc = 0;
vmcs.c:307          _vmx_cpu_based_exec_control &= ~CPU_BASED_RDTSC_EXITING;
```
Side observation from reading the source only, with no security impact claimed: the count stays 1, so the loop at acpi/cpufreq/cpufreq.c:638 tries HWP alone and never reaches the second entry. On an Intel CPU without HWP that leaves Xen with no frequency driver by default (hwp.c:651-652 returns -ENODEV). Not tested on such hardware.

**XEN-PATCHES, commit aca3554** (applies; edits patches 0301, 1009, 1017, 1200).
```
installed mm.c:5179,5191        addr = subpage_mmio_map_page(entry);  ...  writeb(*(const uint8_t*)data, addr);     (the offset is never added)
proposed  mm.c:5195             addr = (volatile uint8_t __iomem *)addr + offset;
installed main.c:402-405        }  /  case 'r':  /  replace_escape = 0;  /  break;                                  (case 'e' falls through into it)
installed mm.c:4726-4727        if (cmd_info.nr_pfns > 2048 )  /  return -ENOMEM;                                   (returns with the domain still locked)
proposed  mm.c:4726             if ( cmd_info.nr_pfns == 0 || cmd_info.nr_pfns > 2048 ) {
proposed  libxl_pci.c:2685-2686 if (fread(&igd_host_opregion, sizeof(igd_host_opregion), 1, f) != 1 ||  /  igd_host_opregion == 0) {
```
Each hunk fixes what the message names. The 0301 bug needs a sub-page read-only range, and only the XHCI debug console registers one (xhci-dbc.c:1230). The added length checks cannot trigger, because the caller only passes naturally aligned writes (proposed mm.c:5251). The hypercall is for dom0 only (mm.c:4715).
Not in the message: a zero-length request now returns -ENOMEM where it used to succeed; an OpRegion address of 0 now fails domain start where it used to grant frames 0-2; `(void)p2m` and the `(int)` cast are there only so the test harness compiles with -Wextra. The first C1 filter in this commit replaced every byte 0x80-0x9f and so broke UTF-8 text; d635c94 changes it.

**XEN-PATCHES, commit 46f6576** (does not apply; adds patch 1203).
```
patching file tools/libs/light/libxl_device.c
Hunk #2 FAILED at 1036.
Hunk #3 FAILED at 1044.
2 out of 3 hunks FAILED -- saving rejects to file tools/libs/light/libxl_device.c.rej
```
The same hunks go in only with fuzz 2, which rpm does not allow. 2511303 inherits the failure and d635c94 repairs it.
In 1203 as added here, the ioreq clamp (`id = array_index_nospec(id, MAX_NR_IOREQ_SERVERS);`, proposed ioreq.c:80) and the QMP reader change (reject NUL bytes, cap at `QMP_MAX_SIZE_RX_BUF`, `memcpy` in place of `strncat` and `libxl__strndup`, proposed libxl_qmp.c:432-457) do what the text says. The clamp in `ioreq_server_select()` (proposed ioreq.c:1120) guards an index Xen computes itself (ioreq.c:1110), so it changes nothing.
The model-list hunks add Ice Lake 0x7D, Ice Lake NNPI 0x9D and Lakefield 0x8A (proposed spec_ctrl.c:1476, 1899-1902). Upstream's lists do not have them and nothing in the tree says these parts are affected, so I could not verify that claim. The only effect is that Xen stops synthesising ITS_NO and RFDS_NO on those models.
The patch header reads `From: Qubes OS Security Audit <security@qubes-os.org>`. That is the Qubes security team's address, not the author of this patch.

**XEN-PATCHES, commit 2511303** (still does not apply, same 0606 failure; edits 0602 and 1203).
```
libxenvchan.h:72-75            union {  /  xengntshr_handle *gntshr; /* for server */  /  xengnttab_handle *gnttab; /* for client */  /  };
installed io.c:365             xengntshr_unshare(ctrl->gntshr, ctrl->read.buffer,        (also reached when ctrl is a client)
tools/libs/gnttab/linux.c:511  return munmap(start_address, count * XC_PAGE_SIZE);
installed io.c:266             pos += do_send(ctrl, data + pos, avail);                  (do_send returns -1 when the notify fails, io.c:228-229)
```
Both hunks do what the message says. The union mix-up was harmless on Linux, because the share-side call only unmaps and never reads the handle; the client now calls `xengnttab_unmap()`, which also releases the grant mapping. The write fix stops `pos` (a `size_t`) from going backwards after a failed notify. No other behaviour change found.

**XEN-PATCHES, commit d635c94** (applies, 80 of 80; hypervisor and touched tools compile with -Werror; 10 tests pass).
```
proposed main.c:260    } else if (c == 0xc2 && i + 1 < len && (unsigned char)msg[i + 1] >= 0x80 && (unsigned char)msg[i + 1] <= 0x9f) {
harness, one read  :   41 2e 2e 33 31 6d        (C2 9B replaced)
harness, two reads :   41 c2  /  9b 33 31 6d    (C2 ends one read, 9B starts the next: both pass through)
harness, raw 0x9b  :   41 9b 33 31 6d           (no longer replaced)
gen-cpuid.py:326-327   IBRSB: [STIBP, SSBD, INTEL_PSFD, EIBRS,  /  IPRED_CTRL, RRSBA_CTRL, BHI_CTRL],        (DDP_CTRL not added)
```
0606 now applies and reads correctly (proposed libxl_device.c:1047-1054). Moving `libxl_dominfo_init()` ahead of the new NULL check also fixes an existing path that disposed an uninitialised struct (installed libxl_device.c:1053-1058 against 1150).
The console filter keeps no state between reads (`char msg[512]`, proposed main.c:242-244), so a guest that splits the two bytes gets a C1 control through. Whether the dom0 terminal acts on it was not tested.
DDP_CTRL and eager FPU: see MA-03 and MA-04. In the generated guest masks, feature word 13 goes from 0x21 (PV) and 0x37 (HVM) to 0x29 and 0x3f, and the IBRSB dependency word stays 0x17.
Tests: run against the shipped patch files all 10 fail, but only the 0301 test fails on the behaviour it is about. The 1200 test fails because the unpatched function does not compile under -Wextra -Werror (sign-compare, unused variable); the rest fail on a text match or because patch 1203 does not exist yet. The C programs in the 0606 and vchan-write tests contain no patched code. The test file hard-codes `/srv/qubes-lab/tcb/xen-4.19` (line 224).

Logs and scripts are in `scratch/k7-fable-m/`: `run_all.log` (apply results per commit), `bld-base.log`, `bld-head.log`, `bld-tools.log` (builds), `t-base.log`, `t-head.log` (tests before and after), `net.diff` (source difference between the shipped and proposed patch sets), `h1009/` (console filter harness).

VERDICT_FILE_COMPLETE
