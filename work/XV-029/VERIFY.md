VERDICT X43-0019-01: duplicate X44-0037-01 (XV-004 code-note; same code in r43, r44 and dev-qubes; my reading: code-note)
VERDICT X43-0019-02: duplicate X44-0037-02 (XV-004 code-note, also X44-0041-02 in XV-005; my reading: code-note)
VERDICT X43-0019-03: duplicate X44-0037-03 (XV-004 code-note; my reading: code-note)
VERDICT X43-0019-04: duplicate EXP-U19-03 (tracker proofs/xenproject__xen__hvm-s3-vioapic-dmop-hardening; r44 copy X44-0037-04 in XV-004; my reading: code-note)
VERDICT X43-0019-05: duplicate X44-0037-05 (XV-004 code-note; my reading: code-note; the IDENT_PT lock side is gone in dev-qubes 1bb05cbdf6)
VERDICT X43-0020-01: needs-lab (same root cause as X44-0038-01 and X44-0108-01, whose verdicts name each other as duplicates, so this verdict stands for all three)
VERDICT X43-0020-02: duplicate X44-0038-02 (XV-005 code-note; altp2m is off unless Xen boots with `altp2m`; my reading: code-note)
VERDICT X43-0020-03: duplicate X44-0038-03 (XV-005 code-note; my reading: code-note)
VERDICT X43-0020-04: duplicate X44-0038-04 (XV-005 code-note, same site as V-015-03; my reading: code-note)
VERDICT X43-0020-05: duplicate X44-0038-05 (XV-005 code-note; my reading: code-note)
VERDICT X43-0020-06: duplicate X44-0038-06 (XV-005 code-note; my reading: code-note)
VERDICT X43-0020-07: refuted
VERDICT X43-0022-01: duplicate X44-0065-01 (XV-007 code-note; my reading: code-note)
VERDICT X43-0022-02: duplicate EXP-11369-SIDECHAN (tracker work/EXP-11369-SIDECHAN with its bare-metal proof and comment for QubesOS/qubes-issues#11369; audit/tcb/novel-microarchitectural-flaws-qubes-xen.md finding 04)
VERDICT X43-0024-01: duplicate X44-0060-02 (XV-007 code-note; XV-008 X44-0069-01 agreed; my reading: code-note)
VERDICT X43-0025-01: duplicate X44-0070-01 (XV-008 code-note; my reading: code-note; see V-029-01 for two more caches with the same gap)
VERDICT X43-0102-01: duplicate X44-0322-01 (XV-009 needs-lab; identical code in r43, r44 and dev-qubes; my reading: code-note under Qubes defaults, see below)

# XV-029: second review of the leads in X43-0019 to X43-0026, X43-0102 and X43-0103

The ten finder lanes ran on Gemini 4 Neon only (every assistant message in their transcripts on aws2 is `gemini/gemini-4-neon`). This review ran on Claude Opus 5.5 (`claude-opus-5-5`, all 176 assistant messages of this session). I read every lead against the r43 tree (`/srv/lanes/xenwave/trees/r43`), compared it with r44 and with QubesOS/xen dev-qubes at 119f9b8f47 on the lab host, and checked `xsa-history.tsv`, the public XSA list up to XSA-552 (15 Dec 2026), the tracker and the earlier XV lanes. Line numbers are r43 unless a tree is named.

Sixteen of the seventeen leads are the r43 copies of r44 leads that XV-004, XV-005, XV-007, XV-008 and XV-009 already judged, or of tracker items. In each case the r43 code is the same as the r44 code those lanes read, so I mark them duplicates and give my own reading in the verdict line. The two places where I go further than the earlier lanes are X43-0020-01 (the r44 pair has no verdict of its own) and X43-0102-01 (I weigh the reach lower than XV-009 did).

Qubes facts used below: HVM qubes run QEMU in a single-vCPU PV64 stub domain (`tools/libs/light/libxl_dm.c:2329`), XSM is off so the dummy policy applies, the hypervisor is a release build (`CONFIG_DEBUG` off), and libxl's default limit is 1023 event channels (`libxl_create.c:312-313`). The Qubes OS 4.3.2 host perf3bm (boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd, Xen 4.19.6) boots with `placeholder console=com1,vga com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 no-real-mode edd=off` (read-only `xl info`; the console options belong to the lab), so neither `altp2m` nor `asid=0` nor `unrestricted_guest=0` is set.

## X43-0019-01 | hvm.c:3621, 3628 | fixed-range MTRR reads clamp the index with the byte size of the array

Defect: `hvm_msr_read_intercept()` reads the fixed-range MTRRs through `fixed_range_base`, a `uint64_t *` over `fixed_ranges[NUM_FIXED_RANGES]`. That array holds 88 bytes, so 11 elements (`asm/mtrr.h:35-36`). Both clamps pass `ARRAY_SIZE(v->arch.hvm.mtrr.fixed_ranges)`, which is 88 (hvm.c:3620-3621, 3627-3628). Under misprediction the index can reach 87, up to 696 bytes from the start of the array, inside the vCPU's own structure.

Reach: any HVM or PVH qube through RDMSR (`vmx_vmexit_handler`, `svm_do_msr_access`, `hvmemul_read_msr`). The case labels keep the architectural index at 1-2 and 3-10 (3615, 3623).

Effect: speculative only. The loaded word goes into `*msr_content` and from there into the guest's RAX and RDX; no later load depends on it, so there is no disclosure gadget. The clamp is still wrong and should be `NUM_FIXED_MSR`.

Newer code: unchanged in r44 (3595-3605) and dev-qubes (3598, 3605). No XSA.

Earlier reports: X44-0037-01, XV-004 code-note. I agree.

## X43-0019-02 | mtrr.c:413, 445 | MTRR writes index the tables with no speculation clamp

Defect: the write side has no `array_index_nospec()`. `mtrr_fix_range_msr_set()` loads `fixed_range_base[row]` and compares it with the guest's value (mtrr.c:413). `mtrr_var_range_msr_set()` checks `index / 2` against the VCNT field (439), then loads `var_range_base[index]` and compares (445). A guest's variable-range array has 8 pairs (`hvm_vcpu_cacheattr_init()`, mtrr.c:105-123), while the case range at hvm.c:3765 covers `MTRR_VCNT_MAX` (40) pairs.

Reach: any HVM or PVH qube through WRMSR (hvm.c:3748-3773).

Effect: speculative only. A mispredicted bound check loads one of up to 80 entries of a 16-entry xmalloc allocation, or further on a mispredicted switch, and branches on equality with a value the guest chose. That is a compare oracle on a full 64-bit word with no second load. It's a hardening gap with no disclosure shown.

Newer code: unchanged in r44 and dev-qubes (mtrr.c:417, 449). No XSA.

Earlier reports: X44-0037-02 (XV-004 code-note) and X44-0041-02 (XV-005, duplicate of X44-0037-02). I agree.

## X43-0019-03 | hvm.c:3963-3986 | has_32bit_shinfo is latched from the calling vCPU's mode at run time

Defect: `hvm_latch_shinfo_size()` rewrites `d->arch.has_32bit_shinfo` from the calling vCPU's execution mode whenever the guest sets `HVM_PARAM_CALLBACK_IRQ` (4265) or writes the hypercall page MSR (3990). That flag sets `BITS_PER_EVTCHN_WORD()` (sched.h:66), so the 2-level port limit changes between 4096 and 1024 while ports may already be bound. `evtchn_2l_set_pending()`, `evtchn_2l_clear_pending()` and `evtchn_2l_unmask()` don't check the limit (event_2l.c:19-68); `evtchn_2l_is_pending()` and `evtchn_2l_is_masked()` assert it (76, 87).

Reach: any HVM or PVH qube, on its own domain. Ports of 1024 and above need `max_evtchn_port >= 1024`. With libxl's default of 1023, which Qubes doesn't raise, every port stays below 1024 and the switch changes nothing.

Effect: with a raised limit, the bit operations stay inside the guest's own shared_info page (the compat pending bits end at 0x9ff and the mask bits at 0xa7f) and its own vcpu_info slot. The asserts exist only in debug builds.

Newer code: unchanged in r44 (3927-3952) and dev-qubes (3940). XSA-342 made the limit computed on each use; nothing later touches this.

Earlier reports: X44-0037-03, XV-004 code-note. I agree.

## X43-0019-04 | hvm.c:4113-4123 | hvm_s3_resume() runs without the domain lock

Defect: `hvm_s3_suspend()` takes the domain lock and sets `is_s3_suspended` before it resets the vCPUs and the emulated devices (4077-4111). `hvm_s3_resume()` clears the flag and unpauses the domain without the lock (4113-4123). A resume that runs during a suspend unpauses the domain while the resets are still going on.

Reach: only callers with privilege over the target can set `HVM_PARAM_ACPI_S_STATE`; the guest itself gets -EPERM (`hvm_allow_set_param()`, 4213-4219). Under Qubes defaults both transitions come from the stub domain's QEMU. The suspend follows the guest's ACPI write, and libxl wakes a qemu-xen guest by sending QMP `system_wakeup` (libxl_domain.c:2200-2201); it calls `xc_hvm_param_set()` only for qemu-traditional (2192-2193). The stub domain has one vCPU and the call has no continuation, so two calls can't overlap unless dom0 issues one itself.

Effect: a host hang or corrupted emulated-device state if two callers race. Not reachable under Qubes defaults.

Newer code: unchanged in r44 and dev-qubes (4079-4089).

Earlier reports: EXP-U19-03 in the tracker (proofs/xenproject__xen__hvm-s3-vioapic-dmop-hardening); XV-004 marked X44-0037-04 a duplicate of it. V-007-01 covers the lockless vIOAPIC and HPET resets in the same suspend path. My reading is code-note.

## X43-0019-05 | hvm.c:4236-4240, 4340-4353 | write-once ioreq params accept their current value again

Defect: the write-once check lets a write of the current value through (4238). For `HVM_PARAM_NR_IOREQ_SERVER_PAGES` the setter then sets the free bits again (4349-4351), including the bits of gfns that ioreq servers already hold, so `hvm_alloc_ioreq_gfn()` (ioreq.c:71-87) can give the same gfn to a second server. `HVM_PARAM_IOREQ_PFN` and `HVM_PARAM_BUFIOREQ_PFN` set their legacy bits again the same way (4356-4364). The other half of the lead, that the stub domain may set parameters meant for the toolstack, is how the dummy XSM policy works: `XSM_TARGET` lets the device model act on its target, and the default case refuses only the guest itself (4213-4219).

Reach: the stub domain on its own target, or dom0.

Effect: two ioreq servers of the same device model share a gfn; removing it from the p2m a second time fails and Xen crashes the target domain (ioreq.c:179-180). Page references stay per server, so Xen's own accounting holds. The stub domain can also take the global domctl lock again and again through `HVM_PARAM_IDENT_PT` on Intel hosts with HAP (4276-4306). That lock is a trylock with a continuation (domctl.c:129-148), so it only delays dom0's domctls. Apart from that contention, the effects stay with the device model's own target.

Newer code: dev-qubes commit 1bb05cbdf6 ("x86/vmx: Avoid pausing on HVM_PARAM_IDENT_PT in additional cases") no longer takes the lock when the vCPU has unrestricted guest; r43 and r44 still take it on every Intel HAP host (r44 4245). The same-value rewrite is unchanged (dev-qubes 4204). XSA-492 is about unfair acquisition of this lock in general, and `domctl_lock_acquire()` is the same trylock in r43 and dev-qubes.

Earlier reports: X44-0037-05, XV-004 code-note. I agree.

## X43-0020-01 | hvm.c:5061 | HVMOP_get_mem_type walks a foreign p2m with no lock, also while the target is torn down

Defect: `hvmop_get_mem_type()` takes an RCU reference on any domain (5044) and passes `XSM_TARGET` (5048), so a stub domain may query its target. It then calls `get_gfn_query_unlocked()` (5061), which walks the host p2m without the p2m lock, and nothing checks `is_dying`. During `XEN_DOMCTL_destroydomain`, `domain_relinquish_resources()` runs `paging_teardown()` (domain.c:2463), which reaches `p2m_teardown()`. That function clears the root (p2m-basic.c:171) and frees every other table page under the p2m lock only (179), and for a dying domain `hap_free()` gives each page straight back to the heap (hap.c:260-262). The RCU reference keeps `struct domain` alive but not these pages. `ept_next_level()` maps whatever MFN the entry it read holds (p2m-ept.c:357) without checking it.

Reach: a stub domain while its target is being destroyed. `libxl__domain_destroy()` starts the stub domain's destroy chain and the target's one after the other without waiting for either (libxl_domain.c:1137-1157), so a compromised stub domain can keep calling into its target's teardown.

Effect: a walk that read an upper-level entry just before the root was cleared can read a freed table page. If the page was reused, the walk follows arbitrary data, maps an arbitrary MFN and reads from it. That is a read of freed memory inside Xen, and a Xen page fault (host crash) if the MFN isn't mapped. The window lies between two loads of one walk, so source review can't say how often it can be hit.

What a test should observe: on an instrumented debug build, while an HVM qube is destroyed and its stub domain loops `HVMOP_get_mem_type` on it, count the calls that pass the XSM check with `d->is_dying` set and overlap `p2m_teardown()` of the same domain. Poison pages freed by `hap_free()` for dying domains and check for the poison in `ept_next_level()`. A non-zero count of poisoned table reads shows the effect; zero overlapping calls would show the window isn't reachable from the stub domain.

Newer code: unchanged in r44 (5054) and dev-qubes (5069, `hap_free()` at 254-270). XSA-535 (stale guest TLB entries after page freeing) is a different problem.

Earlier reports: X44-0038-01 (XV-005: duplicate X44-0108-01) and X44-0108-01 (XV-012: duplicate X44-0038-01, with XV-012's own reading needs-lab). The two r44 records point at each other, so neither carries a verdict of its own. This needs-lab covers all three.

## The altp2m leads, X43-0020-02 to X43-0020-07

Reach for all six: `do_altp2m_op()` and `compat_altp2m_op()` return -EOPNOTSUPP before reading the request unless Xen booted with `altp2m` on a CPU that supports it (`opt_altp2m_enabled` at hvm.c:104-105 clears `caps.altp2m` at 191-192; checks at 4604 and 4974). Qubes doesn't set it (perf3bm command line above). The domain also needs a mode other than disabled in `HVM_PARAM_ALTP2M` (4657-4663), which only the domain's creator can set. With altp2m on, `xsm_hvm_altp2mhvm_op()` (4665) lets the stub domain call in external mode and the guest call some operations in limited or mixed mode. dev-qubes also puts the function behind a new `CONFIG_ALTP2M` option. All six sites are unchanged in r44 and dev-qubes.

### X43-0020-02 | hvm.c:4686-4705 | set_domain_state on a dying domain dereferences the freed EPTP array

Defect: no `is_dying` check. `hap_teardown()` frees `altp2m_eptp` and leaves the pointer NULL (hap.c:590). `HVMOP_altp2m_set_domain_state` is allowed while altp2m is inactive, and calls `p2m_init_altp2m_by_id(d, 0)` (4695), which reads `d->arch.altp2m_eptp[idx]` (altp2m.c:396), a NULL dereference in Xen.

Effect: a Xen crash, only on hosts where dom0 turned altp2m on. Earlier report X44-0038-02 (XV-005 code-note); I agree.

### X43-0020-03 | hvm.c:4686-4705 | set_domain_state flips altp2m_active without a lock

Defect: the state flips after `domain_pause_except_self()` with no lock. A caller that is a vCPU of the target is serialised by the pause, so two callers can only be inside together if both are foreign: two stub-domain vCPUs (libxl gives one) or dom0 plus the stub domain. The target's altp2m bookkeeping then becomes inconsistent. Earlier report X44-0038-03 (XV-005 code-note); I agree.

### X43-0020-04 | hvm.c:4720-4732, 4742-4754 | the notify operations index d->vcpu[] directly

Defect: both check `vcpu_id < max_vcpus` and then read `d->vcpu[vcpu_id]` without `domain_vcpu()`, so there is no speculation clamp. A NULL entry isn't possible, because every vCPU below `max_vcpus` exists before a stub domain or the guest runs. The disable path reads the `enable_notify` member of the union (4754); `vcpu_id` is the first field of both structures, so the value is the same. Earlier reports X44-0038-04 (XV-005) and V-015-03 (XV-015), both code-note; I agree.

### X43-0020-05 | hvm.c:4848 | a long continuation index is stored in int rc

Defect: `rc` is an `int` (4601), and `p2m_set_mem_access_multi()` returns the next index as a `long`. Above 2^31 the value turns negative, so the caller gets an error instead of a continuation; the work already done stays done. Only the caller's own request is affected. Earlier report X44-0038-05 (XV-005 code-note); I agree.

### X43-0020-06 | hvm.c:4789-4792 | last_gfn is clamped with a byte address

Defect: `max_phys_addr` is a byte address but bounds a gfn; `gfn_valid()` (paging.h:334) shows the right shift. The preemptible loop in `p2m_set_suppress_ve_multi()` can then walk gfns beyond the guest's address width, writing entries of the target's own p2m from its own pool. Earlier report X44-0038-06 (XV-005 code-note); I agree.

### X43-0020-07 | hvm.c:4977, 5000 | the compat request is read twice

Refuted. `compat_altp2m_op()` reads the request (4977) and, for every command except `set_mem_access_multi`, hands the guest handle to `do_altp2m_op()`, which reads it again in the native layout (5000, 4607). The caller can change `cmd` in between, but that gets it nothing it couldn't get by making the native call from 64-bit mode. Both reads come from the caller's own memory, the structures have the same size (`CHECK_hvm_altp2m_op`), and native handles still resolve in the caller's own address space. PV32 is off, so only HVM callers take this path, and altp2m must be on as well. XV-005 refuted X44-0038-07 for the same reason.

## X43-0022-01 | i387.c:51-56, 80, 100 | the FXRSTOR retry after a fault skips the AMD pointer scrub

Defect: the scrub that clears the x87 last-instruction and last-data pointers runs once, and only when no unmasked x87 exception is pending (51-56). If FXRSTOR then faults on a reserved MXCSR bit, the fixup zeroes the image and jumps straight back to FXRSTOR (80, 100) without the scrub, so the previous vCPU's pointers stay in the registers. The asm also declares the image as an input only although the fixup writes it.

Reach: it needs an AMD CPU with `X86_BUG_FPU_PTRS` that restores with FXRSTOR (no XSAVE, or `xsave=0`) and a crafted FPU image. Only `VCPUOP_initialise` with `VGCF_I387_VALID` on a not-yet-initialised PV vCPU supplies one (or dom0). Qubes' PV domains are dom0 and the single-vCPU stub domains, whose vCPU 0 is already initialised (-EEXIST), and the AMD CPUs Qubes 4.3 runs on have XSAVE.

Effect: the previous vCPU's x87 pointers leak, but only on hardware and configurations outside Qubes defaults.

Newer code: unchanged in r44 and dev-qubes (i387.c:50, 78, 98).

Earlier reports: X44-0065-01 (XV-007 code-note); V-007-02 records the same pattern in `xrstor()`. I agree.

## X43-0022-02 | i387.c:206-244 | lazy FPU on AMD leaves the previous vCPU's XINUSE state readable

Defect and reach: r43 still has lazy FPU. `vcpu_init_fpu()` copies `opt_eager_fpu` (311), and `should_use_eager_fpu()` returns false for every CPU that isn't Intel family 6 (spec_ctrl.c:964-972), so lazy is the default on AMD hosts. `vcpu_restore_fpu_nonlazy()` restores nothing when no non-lazy state is in use (209), and otherwise only the non-lazy components, because `xstate_all()` is false with non-compacted XSAVE (xstate.h:40, 125-135). `XGETBV` with ECX=1 is offered to guests (cpufeatureset.h:181, 'A'), isn't intercepted and ignores CR0.TS. So ring-3 code in any qube that runs after another domain on the same physical CPU reads which state components that domain left in use.

Effect: a cross-domain leak of the previous vCPU's XINUSE bits on AMD hosts with default options, usable as a covert channel and as an activity signal.

Newer code: lazy FPU is gone upstream; r44 restores eagerly and dev-qubes has neither `fully_eager_fpu` nor `vcpu_restore_fpu_nonlazy()`.

Earlier reports: tracker work/EXP-11369-SIDECHAN measured exactly this on bare metal (perf3bm with `eager-fpu=0`, KSM off, and zero leaks with `eager-fpu=1`) and holds the comment for QubesOS/qubes-issues#11369; audit/tcb/novel-microarchitectural-flaws-qubes-xen.md lists it as finding 04. Duplicate.

## X43-0024-01 | vmx.h:547 | INVVPID with VPID 0 reaches BUG()

Defect: `vpid_sync_vcpu_gva()` passes `v->arch.hvm.n1asid.asid` to `__invvpid()` with the individual-address or single-context type. Both fail for VPID 0, and `__invvpid()` turns the failure into `BUG()` (vmx.h:504). `vmx_invlpg()` checks only `cpu_has_vmx_vpid` (vmx.c:3145-3149).

Reach: the ASID is 0 when ASIDs are disabled (`asid=0`, asid.c:57, 109-110) or before a vCPU's first `vmx_vmenter_helper()`. entry.S:100-105 runs the real-mode emulator ahead of `vmx_vmenter_helper()` (111) only on CPUs without unrestricted guest or with `unrestricted_guest=0`. On Qubes defaults with any CPU since Westmere, neither happens; a Nehalem-class host would let a guest crash Xen.

Effect: host crash, only in those configurations.

Newer code: unchanged in r44 and dev-qubes (vmx.h:478).

Earlier reports: X44-0060-02 (XV-007 code-note) and X44-0069-01 (XV-008, duplicate of X44-0060-02, agreeing with code-note). I agree.

## X43-0025-01 | msr.h:282-291 | the per-CPU tsc_aux copy is never resynchronised

Defect: `wrmsr_tsc_aux()` skips the WRMSR when `this_cpu(tsc_aux)` already holds the value. Nothing resets that copy at S3 resume, when per-CPU areas survive, or at AP start (acpi/power.c:280-330 resynchronises EFER, SPEC_CTRL, PKRS and XSS, but not this). After a CPU goes offline without parking, the area is freshly zeroed while the MSR may keep its last value.

Reach: it needs S3 or CPU hotplug, which dom0 starts; guests only pick the value they write.

Effect: after resume, a vCPU whose TSC_AUX equals the stale copy reads 0 through RDTSCP and RDPID, so a Linux guest's `getcpu()` reports the wrong CPU. After hotplug, a vCPU with TSC_AUX 0 can read the value the previous vCPU left, a CPU or node number. No effect on Xen.

Newer code: unchanged in r44 and dev-qubes (msr.h:149-158, now with `wrmsrns`).

Earlier reports: X44-0070-01, XV-008 code-note. I agree. V-029-01 lists two more caches with the same gap.

## X43-0102-01 | amd.c:735 | amd_init_ssbd() writes the core-shared LS_CFG bit without the per-core lock

Defect: on AMD family 17h and Hygon 18h CPUs without AMD_SSBD and VIRT_SSBD, the SSBD bit in `MSR_AMD64_LS_CFG` is shared by the two threads of a core. The runtime path counts users per core under `ssbd_ls_cfg[].lock` (`core_set_legacy_ssbd()`, 793-817). At CPU bring-up, `amd_init_ssbd()` writes the bit directly without the lock or the count (735), and `init_amd()` calls it before the topology fields are filled in. Both paths end in read-back checks that stop Xen on a mismatch (`BUG_ON` at 815, `panic()` at 738).

Reach: a guest drives the runtime side through `MSR_VIRT_SPEC_CTRL` (msr.c:563-584 into `amd_set_legacy_ssbd()`; the SVM switch paths at svm.c:921-925 and 955-959 keep it balanced). The bring-up side runs only when dom0 onlines a sibling thread at run time (`XENPF_cpu_online`, `xen-hptool smt-enable`). With Qubes' `smt=off`, `cpu_up_helper()` still brings the thread up before taking it down again (smp.c:419-440). S3 resume doesn't bring siblings up under `smt=off`, and domains stay paused while CPUs come back.

Effect: the guest's SSBD request is dropped silently on that core until its next context switch, and Xen crashes if the two read-modify-writes interleave.

Newer code: Qubes patch 500 (XSA-515) changes only amd.c:929-934. The SSBD code matches r44 (653-804) and dev-qubes (700), and XSA-431 didn't touch `amd_init_ssbd()`.

Earlier reports: X44-0322-01 (XV-009 needs-lab) and V-009-02 for Hygon. My reading: the defect is real, but both effects need dom0 to online a sibling while a guest uses SSBD, which a Qubes host doesn't do by itself, so I would weigh it code-note under Qubes defaults. If XV-009's lab item runs, it covers r43 too. None of the lab hosts has a suitable CPU: amd1bm is Zen 5, which has AMD_SSBD and never takes this path.
