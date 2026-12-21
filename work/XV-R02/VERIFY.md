VERDICT X44-0117R-01: needs-lab
VERDICT X44-0117R-02: code-note
VERDICT X44-0117R-03: duplicate XV-013:X44-0117-02 (code-note there; XV-015 matched X44-0138-02 to the same entry)
VERDICT X44-0117R-04: duplicate XV-013:X44-0117-03 (XSA-27, CVE-2012-5511: commit 24ff9723e0 chose the 1 GiB bound)
VERDICT X44-0117R-05: code-note

# XV-R02: second review of XF44-0117-R (chunk X44-0117, r44)

The reviewer lane XF44-0117-R ran entirely on Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, 635 of 635 assistant messages in its transcript). This review ran on Claude Opus 5.5 (`anthropic/claude-opus-5-5`, every assistant message of this lane's transcript), so the two come from different model families. XV-013 verified the first pass of this chunk (XF44-0117), and its verdicts are referenced where the leads overlap.

Code read:
- `/srv/lanes/xenwave/trees/r44`: Xen 4.22.0 with the qubes-vmm-xen `main` queue, release build. `xen/.config` lines 25, 28, 40 and 140: `CONFIG_HVM=y`, `# CONFIG_SHADOW_PAGING is not set`, `# CONFIG_MEM_SHARING is not set`, `# CONFIG_DEBUG is not set`.
- Compared with `trees/r43` and with QubesOS/xen `dev-qubes` `119f9b8f47` (lab-host clone, fetched 2026-12-21 09:31Z).
- Qubes defaults from qubes-core-admin `fb2b66d8a1`.
- XSAs from `xsa-history.tsv` and the public list at https://xenbits.xen.org/xsa/, read on 2026-12-21 (newest entry XSA-552 of 2026-12-15).

No test was run. Everything below comes from the source.

## X44-0117R-01 | xen/arch/x86/mm/hap/hap.c:783 | needs-lab

**What the code does.** `hap_update_paging_modes()` computes the CR3 frame from all 64 bits of `guest_cr[3]` (hap.c:783). It looks that frame up with `get_gfn()` and discards the result (hap.c:790), takes `paging_lock` (hap.c:791), and reloads CR3 through `hap_update_cr3()` (hap.c:807). On VMX the reload is `vmx_update_guest_cr(v, 3)` (vmx.c:1695, 1868), which calls `vmx_load_pdptrs()`. In 32-bit PAE mode, `vmx_load_pdptrs()` looks up the frame of the low 32 bits of CR3 with `P2M_ALLOC` (vmx.c:1641, 1647-1650).

The `get_gfn()` call is there so that any allocation happens before `paging_lock` (comment at hap.c:786-789). It keeps the p2m write lock held (`gfn_lock` is `p2m_lock`, mm-locks.h:331), so the lookup under `paging_lock` takes the recursive slow path (p2m.c:394, 413-414). A recursive write lock skips the order check (mm-locks.h:131-142).

If that lookup still finds a populate-on-demand entry, `ept_get_entry()` calls `p2m_pod_demand_populate()` (p2m-ept.c:1050-1066 for a PoD superpage, 1075-1086 for a 4 KiB entry), whose first action is `pod_lock()` (p2m-pod.c:1174). The lock-order check is a `printk()` and `BUG()`, not an `ASSERT()` (mm-locks.h:61-70, called from `_mm_lock()` at 80-81), so it is active in release builds. `paging` is level 64 and `pod` is level 48 (mm-locks.h:352, 389), so Xen prints `mm locking order violation: 64 > 48` and stops.

The frame can still be PoD at vmx.c:1650 in two ways:

1. **CR3 bits 63:32 are set while the vCPU is in PAE mode.** With unrestricted guest, every VM exit copies the full 64-bit `GUEST_CR3` into `guest_cr[3]` (vmx.c:4204-4206). Commit 1969576661 notes that the high bits can remain after the guest leaves long mode. Then hap.c:783 and vmx.c:1641 name different frames, and `get_gfn()` pre-populates the wrong one. This mechanism is X44-0059-01, which XV-007 rated needs-lab.
2. **The pre-population fails. This mechanism is new.** When the PoD cache is empty, `pod_eager_reclaim()` and `p2m_pod_emergency_sweep()` may find no zero page to take back (p2m-pod.c:1209-1222). `p2m_pod_demand_populate()` then takes its `out_of_memory` exit (p2m-pod.c:1274-1281): it prints an out-of-memory message, calls `domain_crash()` and returns false, and the entry stays PoD. `domain_crash()` returns to its caller, and `hap_update_paging_modes()` ignores the failure. It takes `paging_lock`, and `vmx_load_pdptrs()` tries to populate the same frame again under that lock, which reaches the `BUG()`.

Mechanism 2 needs no high CR3 bits. So a fix for X44-0059-01 that only makes the two frame computations agree would leave it open. The fix has to keep `vmx_load_pdptrs()` from allocating while `paging_lock` is held, or act on a failed pre-population before it takes the lock.

The reviewer names a second way for the pre-population to fail, `d->is_dying`. The guest can't use it here:
- `domain_kill()` pauses the domain before it sets `is_dying` (common/domain.c:1319-1320).
- The SIPI path, which runs from a tasklet, resets CR0 to real mode before it updates the paging mode (hvm.c:3983-3984, 4030). `vmx_load_pdptrs()` therefore returns early there (vmx.c:1647-1648).

**Reach.** The guest kernel of an HVM or PVH qube on an Intel host with EPT reaches this code in two ways:
- On its own vCPU, with `MOV` to CR0 or CR4 (hvm.c:2396-2400, 2525-2532).
- On one of its own offline vCPUs, with `VCPUOP_initialise` (domain.c:1629-1639, hvm/domain.c:285-317).

Neither path checks that the CR3 frame is RAM before the paging update. Under HAP, enabling paging does no CR3 lookup: hvm.c:2329-2347 does one only for shadow paging. `arch_set_info_hvm_guest()` checks the CR4 and EFER bits (hvm/domain.c:265-283) and looks up CR3 only for shadow (hvm/domain.c:290-304). So the guest can load CR3 with paging off, point it at a frame it never touched, and then enable PAE paging with EFER.LME clear.

On the `VCPUOP_initialise` path, `vmx_load_pdptrs()` first runs outside `paging_lock` (hvm/domain.c:286). With an empty cache, that first attempt fails and crashes the domain. The attempt under `paging_lock` then comes through hvm/domain.c:317.

PoD must be on for the domain:
- libxl turns it on for any non-PV domain whose target is below its maximum (tools/libs/light/libxl_create.c:1257).
- Qubes builds such a domain (`<memory>` = maxmem, `<currentMemory>` = memory, templates/libvirt/xen.xml:11-19) for HVM qubes without PCI devices that announce Qubes services (qubes/vm/qubesvm.py:2397-2419, 291-308), and for PVH qubes without memory hotplug (qubesvm.py:2472-2494).
- PVH AppVMs on a dom0-provided kernel that carries the `memory-hotplug-supported` marker use memory hotplug instead (qubesvm.py:2490-2494).
- sys-net and sys-usb have PCI devices, so they don't use PoD.
- A user-created HVM qube with Qubes tools (for example a Windows qube with Qubes Windows Tools) uses PoD, and so does a PVH qube with a VM kernel that lacks hotplug.
- The guest can't turn PoD on itself.

AMD hosts are not affected, because `vmx_load_pdptrs()` is VMX-only. No XSM decision is involved, since the guest acts on itself.

**Effect.** An unprivileged guest kernel crashes Xen, and with it the whole host. For mechanism 2, the guest has to make the CR3 frame the first populate after its PoD cache runs out. A test has to show that this can be arranged and that the `BUG()` fires as described.

**Newer code.** These functions are identical in dev-qubes `119f9b8f47` and in r43: `hap_update_paging_modes()`, `vmx_load_pdptrs()`, `p2m_pod_demand_populate()`, `ept_get_entry()`, `p2m_get_page_from_gfn()` and `p2m_get_gfn_type_access()`. In `vmx_update_guest_cr()`, dev-qubes only replaces `paging_mode_hap()` with `!paging_mode_shadow()`, which means the same for HAP domains. No XSA touches this path:
- `xsa-history.tsv` lists XSA-77, 97, 173, 248, 397, 409, 410 and 438 for hap.c, and the PoD XSAs up to XSA-507 for p2m-pod.c.
- XSA-507 ("PoD: Don't try to reclaim special pages") is about the sweep.
- The public list up to XSA-552 has nothing on this path.

**Earlier reports.** Mechanism 1 is X44-0059-01. XV-007 verified it as needs-lab, and it is the reason XV-013 sent this chunk back for a redo. No lab lane under `XL-*` names it yet. Mechanism 2 is not in the tracker, in `docs/submissions.md`, in the JUDGE-QUEUE or in any earlier verifier lane.

**What a lab test should observe** (description only). The test runs on a throwaway nested lab on an Intel host, because a successful trigger crashes that host. It needs a PoD test qube (memory below maxmem, no memory hotplug, no PCI devices) whose PoD cache is empty. Every page that qube has populated must be non-zero, so that the sweep finds nothing. The qube then switches a vCPU into 32-bit PAE paging with CR3 pointing at a frame it never touched, either by setting CR0.PG or through `VCPUOP_initialise` on a second vCPU.

With the current code, the Xen console should show, in order:
1. `p2m_pod_demand_populate: Dom<N> out of PoD memory!` from the first attempt;
2. `mm locking order violation: 64 > 48`;
3. a Xen `BUG` in mm-locks.h and a hypervisor panic. The call trace should run through `p2m_pod_demand_populate`, `ept_get_entry`, `p2m_get_gfn_type_access`, `p2m_get_page_from_gfn`, `vmx_load_pdptrs`, `vmx_update_guest_cr` and `hap_update_paging_modes`.

After a fix, only the test qube should crash (the out-of-PoD message, then the domain crash), and Xen should keep running. The X44-0059-01 test (CR3 bits 63:32 set, cache not empty) can share the same setup.

## X44-0117R-02 | xen/arch/x86/mm/hap/hap.c:96 | code-note

**What the code does.** When the requested range differs from the tracked one, `hap_track_dirty_vram()` saves the old bounds and writes the new ones into `dirty_vram` under `paging_lock` (hap.c:87-94). It then drops the lock (hap.c:96). Only after that does it change the old range back to `ram_rw` and the new range to `logdirty` (hap.c:102-111).

Each `p2m_change_type_range()` takes the p2m lock on its own (p2m.c:943-971) and updates `p2m->logdirty_ranges` (p2m.c:913-925), a rangeset created without a limit (p2m.c:52-53). The stop request (`nr_frames == 0`) also clears the record under the lock and changes the types after dropping it (hap.c:138-157).

So when two calls for the same domain overlap, their type changes can land in a different order from their record updates. An example:
1. Call 1 records A to B, and call 2 records B to C.
2. Call 2 removes B, which isn't there yet, and adds C.
3. Call 1 removes A and adds B.

Now B stays `logdirty` in the p2m and in `logdirty_ranges`, while `dirty_vram` says C.

**Reach.** For a target d, only two domains may call `XEN_DMOP_track_dirty_vram`: the device-model domain whose target is d, and dom0. dm.c:355 refuses the caller's own domain, and dm.c:363 with xsm/dummy.h:93-99 allows only `src->target == d` or the control domain.

Under Qubes defaults that caller is the target's stub domain, which libxl creates with one vCPU (tools/libs/light/libxl_dm.c:2085). `hap_track_dirty_vram()` has no continuation, so one vCPU finishes each call before it can start the next, and two calls can't overlap. dom0 doesn't issue this DMOP for Qubes qubes, because their device model runs in the stub domain. A second concurrent caller would have to be dom0, or a device model with more than one vCPU, which Qubes doesn't configure.

**Effect if dom0 made the second call.** The stale range stays `logdirty`. The guest's writes there fault into Xen and are switched back one page at a time. Each orphaned range keeps a small rangeset node in the Xen heap until the domain is destroyed (p2m-basic.c:74, common/domain.c:759). Nothing is corrupted.

**Newer code.** The same in dev-qubes `119f9b8f47`. r43 differs only in names (`sh_dirty_vram`, `paging_log_dirty_range()`). XSA-397 fixed races between dirty-VRAM tracking and dom0's log-dirty domctls, not between two `track_dirty_vram` calls.

**Earlier reports.** None for this ordering. X44-0057-01 (XV-006, code-note) is a different lock-order problem in the same function, and there too the second caller has to be dom0.

**Why code-note.** This is a real gap between check and action, but under Qubes defaults only dom0 can make the second concurrent call.

## X44-0117R-03 | xen/arch/x86/mm/hap/hap.c:78 | duplicate XV-013:X44-0117-02

**What the code does.** `track_dirty_vram()` tests `d->is_dying` once, without a lock (dm.c:54-55). `hap_track_dirty_vram()` then allocates the bitmap (hap.c:68), takes `paging_lock` (hap.c:72), and allocates `d->arch.hvm.dirty_vram.hap` if it is NULL (hap.c:74-85). It does not test `is_dying` again.

The pointer is then never freed a second time:
- `hap_teardown()` frees it under `paging_lock` (hap.c:624, 638).
- `hap_final_teardown()` doesn't free it (hap.c:543-557).
- `paging_final_teardown()` calls `hap_teardown()` again only while paging pages remain (paging.c:826-829), and none do once the pool is drained (hap.c:626-634).

So a call can pass dm.c:54 before `domain_kill()` sets `is_dying`, and reach hap.c:72 after `hap_teardown()` has run. That call leaks one `struct hap_dirty_vram`. The type changes that follow run on a torn-down p2m but don't touch freed memory: `hap_alloc()` refuses pages for a dying domain (hap.c:240-241), and the host p2m root stays until `paging_final_teardown()` (paging.c:835).

**Reach.** Only the target's stub domain or dom0 can be in this DMOP (see R-02), and the call must be in progress while dom0 tears the target down. A toolstack-driven destroy closes that window in practice, as XV-013 found:
- libxl starts the stub domain's destroy before the target's (tools/libs/light/libxl_domain.c:1144-1158).
- It pauses each domain at the start of its destroy (libxl_domain.c:1274), and a paused stub domain has finished any hypercall it was in.
- The target's `domain_kill()` only comes after its devices are torn down (libxl_domain.c:1639).

**Effect.** At most one 16-byte leak per target destruction. No security impact.

**Newer code.** The same in dev-qubes `119f9b8f47` and r43 (where the field is `dirty_vram`).

**Earlier reports.** This is the defect of X44-0117-02, at the same lines and with the same fix point. XV-013 verified it as code-note. XV-015 matched X44-0138-02 (dm.c:54) to the same entry.

## X44-0117R-04 | xen/arch/x86/mm/hap/hap.c:127 | duplicate XV-013:X44-0117-03

**What the code does.** For a repeated call with the same range, `hap_track_dirty_vram()` pauses the target, flushes the PML buffers and calls `p2m_log_dirty_range()` (hap.c:117-130). That function changes up to `nr` frames back to `logdirty` one at a time, under the p2m lock, with no preemption point (p2m.c:2209-2215). `nr` is capped at `GB(1) >> PAGE_SHIFT` = 262,144 (dm.c:51-52), and the bitmap is sized to match (hap.c:65-68, dm.c:60-61).

**Reach.** The target's stub domain, on any HAP HVM qube.

**Effect.** One call can keep a pCPU in Xen for up to 262,144 single-entry updates while the target is paused. XSA-27 (CVE-2012-5511) chose that bound: commit 24ff9723e0 limits the size instead of adding preemption. This is a latency trade-off upstream made on purpose, not a further defect.

**Newer code.** The same in dev-qubes `119f9b8f47`. In r43 the same loop is `paging_log_dirty_range()`.

**Earlier reports.** X44-0117-03, which XV-013 marked as a duplicate of XSA-27. XV-014's spot check of `p2m_log_dirty_range()` and XV-015, on the `track_dirty_vram` lead of X44-0138, reached the same conclusion.

## X44-0117R-05 | xen/arch/x86/mm/hap/hap.c:807 | code-note

**What the code does.** `hap_update_paging_modes()` holds the p2m write lock (`get_gfn()`, hap.c:790) and `paging_lock` (hap.c:791) when it calls `hap_update_cr3()` (hap.c:807). On VMX that is `vmx_update_guest_cr(v, 3)`, which enters v's VMCS first (vmx.c:1695). For `v != current`, `vmx_vmcs_try_enter()` pauses v and takes v's `vmcs_lock` (vmcs.c:852, 866-867). So the order here is p2m lock, then `paging_lock`, then `vmcs_lock(v)`.

I scanned every `vmx_vmcs_enter()` and `vmx_vmcs_try_enter()` caller in r44. Three places take a p2m lock after entering another vCPU's VMCS:
- `vcpu_show_execution_state()` enters the VMCS, then reads the guest stack through the p2m (traps.c:936, 948, 964, with `hvm_copy_from_vcpu_linear()` at traps.c:635).
- `vmx_update_guest_cr(v, 3)` for another vCPU reaches the PDPT lookup in `vmx_load_pdptrs()` (vmx.c:1695, 1868, 1650).
- `ept_vcpu_flush_pml_buffer()` enters the VMCS, then takes `p2m_lock` (p2m-ept.c:1389, 1414).

**Reach.** The guest takes the order above on another vCPU only through two paths. Both run under `domain_lock` and act only on a vCPU that is not initialised:
- `VCPUOP_initialise`, through `arch_initialise_vcpu()` (domain.c:1637-1639, hvm/domain.c:317);
- INIT/SIPI, through `hvm_vcpu_reset_state()` (hvm.c:3966-3969, 4030), which the vLAPIC tasklet runs (vlapic.c:300, 517).

None of the three reverse orders can overlap these paths without dom0:
- **Debug keys.** `vcpu_show_execution_state()` runs only for the debug keys, which dom0 sends through `XEN_SYSCTL_debug_keys` or someone types on the serial console. It also skips offline vCPUs (traps.c:921), so it can only collide with an INIT/SIPI sequence that starts after that check.
- **`vmx_update_guest_cr(v, 3)` on another vCPU.** It runs from the same two `domain_lock` paths, which serialise against each other. It also runs from `HVM_PARAM_IDENT_PT`, which the stub domain may set (hvm.c:4172-4181 refuses only the guest itself). That path takes `domctl_lock` and pauses the domain before it touches any VMCS (hvm.c:4254-4261), and `domain_pause()` waits for a vCPU inside `VCPUOP_initialise` to finish. The INIT/SIPI path resets CR0 before it takes the p2m lock (hvm.c:3983-3984, then 4030), so `vmx_load_pdptrs()` on that vCPU sees paging off and takes no p2m lock (vmx.c:1647-1648).
- **PML flushing.** The stub domain reaches `ept_vcpu_flush_pml_buffer()` only through `p2m_flush_hardware_cached_dirty()`, which takes `p2m_lock` first (p2m.c:259-263), so that order matches the one above. Without `p2m_lock` held, the flush runs only when dom0 disables log-dirty mode and when a vCPU is destroyed. That inversion is X44-0057-01 (XV-006, code-note).

**Effect if dom0 supplied the other half,** for example debug key `d` while the guest brings up a vCPU: two pCPUs spin forever. One sits in `vmx_vmcs_try_enter()` holding the p2m write lock and `paging_lock`. The other holds `vmcs_lock(v)` and waits for the p2m read lock. The host hangs.

**Newer code.** The same in dev-qubes `119f9b8f47` and in r43. In dev-qubes, `vcpu_show_execution_state()` uses `is_vcpu_online()` instead of the `_VPF_down` test, which has the same meaning.

**Earlier reports.** X44-0057-01 covers the PML side of the same pair of locks. No earlier report covers this caller.

**Why code-note.** The two lock orders are inconsistent, but every reverse-order path that can overlap the guest's update of another vCPU needs dom0.

## Lane notes

- `skills loaded: qubes-code-quality (SKILL.md, references/repos/xen.md) 2026-12-21T09:27:05Z`. `guide read: xen 2026-12-21T09:27:05Z`. An earlier attempt in this session had read the Xen guide at 09:06:59Z, and a model refusal stopped that attempt.
- This is source review only. No test or demonstration code was written.
