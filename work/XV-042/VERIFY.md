# XV-042: second review of the leads in X43-0095 to X43-0098 and X44-0316 to X44-0321

VERDICT X43-0095-01: duplicate X44-0307-04 (the same unchecked `_PPC` store in r44 and dev-qubes; its r43 consumer is X43-0086-01, and the r44 consumers X44-0261-01 and X44-0262-02 are code-note in XV-036; my reading: code-note)
VERDICT X43-0095-02: code-note
VERDICT X43-0095-03: duplicate X44-0262-01 and X44-0307-05 (the r44 copies of the two index sources; X44-0300-03 is the r44 update function itself; my reading: code-note)
VERDICT X43-0095-04: duplicate X44-0307-02 (also X44-0308-03 and X44-0313-01, the same NULL governor in r44; my reading: code-note)
VERDICT X43-0095-05: duplicate X44-0307-03 (also X44-0300-01, X43-0091-01 and X44-0308-04, the same missing hotplug serialisation; my reading: code-note)
VERDICT X43-0095-06: duplicate X44-0300-02 (the same spin_lock_init() in r44 pmstat.c; my reading: code-note)
VERDICT X43-0098-01: duplicate X44-0284-01 (the same function in r44 after the file move; my reading: code-note)
VERDICT X44-0316-01: code-note
VERDICT X44-0318-01: code-note
VERDICT X44-0321-01: code-note
VERDICT X44-0321-02: duplicate xen-devel "[PATCH v2] x86/bzimage: Check that the payload lies within the image" (Stefano Stabellini, Oct 2026, reviewed by Roger Pau Monné and Jan Beulich, not in dev-qubes 119f9b8f47; my reading: code-note)
VERDICT X44-0321-03: code-note
VERDICT X44-0321-04: code-note

No lead reaches a value an HVM or PVH qube, a stub domain or a driver domain chooses. Every one is a real defect that only dom0, the firmware tables dom0 uploads, the bootloader or the dom0 kernel image can trigger, so none is needs-lab or confirmed-source. The r43 tree is Xen 4.19.6 with the release4.3 queue, r44 is Xen 4.22.0 with the main queue, and "dev-qubes" is QubesOS/xen `119f9b8f47` on the lab host. Line numbers are r43 for X43 leads and r44 for X44 leads unless a tree is named.

Reach under Qubes defaults, shared by the six cpufreq leads: `XENPF_set_processor_pminfo`, `XENPF_cpu_offline` and `XENPF_core_parking` pass `xsm_platform_op(XSM_PRIV)` (platform_hypercall.c:229), and `XEN_SYSCTL_get_pmstat` and `XEN_SYSCTL_pm_op` pass `xsm_sysctl(XSM_PRIV)` (sysctl.c:45). With XSM off, the dummy policy allows `XSM_PRIV` only for the control domain (xsm/dummy.h:97-100), which is dom0. No stub domain or driver domain has these calls. The P-state tables come from dom0's ACPI upload (xen-acpi-processor), so their sizes and indices are firmware data passed on by dom0.

## X43-0095-01 | xen/drivers/cpufreq/cpufreq.c:561

Defect: `set_px_pminfo()` stores `perf->platform_limit` (cpufreq.c:561) without comparing it with `state_count`. `cpufreq_limit_change()` refuses an out-of-range value (cpufreq.c:182-183) but leaves it stored. `acpi_cpufreq_verify()` (acpi/cpufreq/cpufreq.c:456-457) and `powernow_cpufreq_verify()` (powernow.c:195-196) index `perf->states[perf->platform_limit]` with no check. Both run from `__cpufreq_set_policy()` (utility.c:450). That happens when the CPU is first set up (cpufreq.c:575-577 to `cpufreq_add_cpu()`, cpufreq.c:313) and on every later policy change from `set_cpufreq_para()`, `set_cpufreq_gov()` or `cpufreq_limit_change()`. `hwp_cpufreq_verify()` doesn't read `platform_limit`, so the Intel HWP default is not affected. powernow is the AMD and Hygon default (acpi/cpufreq/cpufreq.c:658-660), and acpi-cpufreq is used on Intel with `cpufreq=xen`.

Effect: a read of `states[]` up to 48 x (2^32 - 1) bytes past a heap block. For a large value that is a fatal page fault in Xen; for a small one, a wrong frequency cap from adjacent heap data. `u.usable = state_count - platform_limit` (utility.c:133, pmstat.c:102) underflows too, but only a reported statistic changes.

Newer code: unchanged in r44 (cpufreq.c:659, acpi.c:340, powernow.c:196) and dev-qubes (cpufreq.c:661). No XSA touches these files (xsa-history.tsv).

Earlier reports: X44-0307-04 is this store in r44. X43-0086-01 is the r43 consumer, X44-0261-01 and X44-0262-02 the r44 consumers (XV-036: code-note), and V-036-01 the underflowed statistic. Unverified here: as I remember Linux's `acpi_processor_get_platform_limit()`, it ignores `_PPC >= state_count`, so a Qubes dom0 would not send such a value; I did not read the Linux source in this lane.

## X43-0095-02 | xen/drivers/cpufreq/utility.c:117

Defect: `count` is `uint32_t` (utility.c:91, set at :109), and `xzalloc_array(uint64_t, count * count)` (utility.c:117) multiplies in 32 bits before `_xzalloc_array()`'s overflow check (xmalloc.h:89-95) sees the product. `set_px_pminfo()` puts only a lower bound on `state_count` (cpufreq.c:516). The 65,536-entry `states[]` array, 3 MiB, passes the allocator's check (cpufreq.c:522). With `count == 65536` the product is 0, and `_xmalloc(0)` returns `ZERO_BLOCK_PTR` (xmalloc_tlsf.c:613-614), which is `0xBAD0BAD0BAD0BAD0` on x86 (asm/config.h:80). That pointer is non-NULL, so it is kept as `trans_pt`. With `count == 65537` the product is 131,073, a 1 MiB block for a table that is indexed up to `count * count` (utility.c:84; utility.c:191, where `i*count + j` is also 32-bit).

Effect: the first statistics write faults on the non-canonical pointer, or writes past the 1 MiB block: a Xen crash or heap corruption. Under HWP no PX statistics path runs (pmstat.c:69-70 returns `-EOPNOTSUPP`, and HWP has no `target` hook), so the bad table stays unused. powernow updates it on every transition.

Newer code: fixed upstream by 09c316130b ("xvmalloc: extend to cover 2-dimensional arrays", Jan Beulich, 2025-07-14, first tagged 4.21.0-rc1). It calls `xvzalloc_array(uint64_t, count, count)`, which saturates the product (xvmalloc.h:28) so the size check fails (r44 pmstat.c:133, and dev-qubes). Its commit message names `cpufreq_statistic_init()` as the one site that takes hwdom input. 4.19.6 (r43) lacks it, so this is a backport question for r43 only.

Earlier reports: none in the tracker or the lane records.

## X43-0095-03 | xen/drivers/cpufreq/utility.c:80

Defect: `cpufreq_statistic_update()` increments `u.pt[to]` (utility.c:80) and `trans_pt[from * state_count + to]` (utility.c:84), and `cpufreq_residency_update()` adds to `u.pt[state]` (utility.c:57). None of the three checks the index against the CPU's `state_count`, which sized both tables (utility.c:117, 124). Two callers pass indices that can exceed it:
- powernow builds `freq_table[].index` from `states[i].control & HW_PSTATE_MASK` (powernow.c:274, mask 7 at :35), a hardware P-state number, not the `_PSS` position `i` that acpi-cpufreq uses (acpi/cpufreq/cpufreq.c:557). `powernow_cpufreq_target()` passes that number (powernow.c:104, 115, 129-130) and stores it in `perf->state` (powernow.c:133). `PMSTAT_get_pxstat` feeds it back through `u.cur` (pmstat.c:104). A `_PSS` whose control values reach `state_count` (for example two entries with control 0 and 3) makes every transition write past both blocks.
- For SW_ALL and SW_ANY domains, both targets update every online CPU of the policy with the policy CPU's indices (acpi/cpufreq/cpufreq.c:436-437; powernow.c:129-130). `cpufreq_add_cpu()` compares only `coord_type` and `num_processors` with the domain's first CPU (cpufreq.c:248-262), so a sibling with a shorter `_PSS` gets out-of-range updates.

Effect: small out-of-bounds increments of neighbouring xmalloc blocks in the Xen heap. On AMD the ondemand timer drives them with no dom0 action, but only with unusual firmware tables.

Newer code: unchanged in r44 (pmstat.c:66, 90, 94; powernow.c:263) and dev-qubes.

Earlier reports: X44-0262-01 (the powernow index, XV-036: code-note), X44-0307-05 (no `state_count` consistency check) and X44-0300-03 (the r44 update function).

## X43-0095-04 | xen/drivers/cpufreq/cpufreq.c:309

Defect: when the CPU that completes a SW_ALL or SW_ANY domain is added, `cpufreq_add_cpu()` sets `policy->governor = NULL` (cpufreq.c:309) so that `__cpufreq_set_policy()` starts a governor (cpufreq.c:313). If that fails with the default governor (cpufreq.c:315-317, 323-325), the err2/err1 path removes only this CPU (cpufreq.c:332-342). Examples are a verify error, or ondemand's START refusing a transition latency over 10 ms (cpufreq_ondemand.c:234-238). The shared policy keeps its other CPUs, stays in their `per_cpu(cpufreq_cpu_policy)`, and keeps `governor == NULL`, because the failure path restores the old governor, which is NULL (utility.c:475). Later, `cpufreq_limit_change()` reaches `__cpufreq_set_policy()` with both governors NULL (cpufreq.c:170-191, from a dom0 `_PPC` update at cpufreq.c:568), and so does a retry of `cpufreq_add_cpu()` for the same CPU (cpufreq.c:308-313). The governor comparison at utility.c:460 is equal, so the call goes to `__cpufreq_governor(data, CPUFREQ_GOV_LIMITS)` (utility.c:486), which calls through `policy->governor->governor` (cpufreq.h:152-155). The sysctl paths check `!policy->governor` first (pmstat.c:211-213, 338-339, 419-420) and are safe.

Effect: a NULL-based read in Xen: page fault, host crash.

Newer code: r44 is the same. 7610180ff9 sets the governor to NULL only when `setpolicy` is NULL (r44 cpufreq.c:394-395), which holds for acpi-cpufreq and powernow. r44 utility.c:257-283 and cpufreq.h:286-289 match, and dev-qubes is the same.

Earlier reports: X44-0307-02, X44-0308-03 and X44-0313-01.

## X43-0095-05 | xen/drivers/cpufreq/cpufreq.c:398

Defect: `cpufreq_del_cpu()` runs in the `CPU_DOWN_PREPARE` notifier (cpufreq.c:682-683). At that point `cpu_online()` is still true (cpu.c:109-124). dom0 starts it with `XENPF_cpu_offline` or `XENPF_core_parking` as a continuation on CPU 0, after `do_platform_op()` has dropped `xenpf_lock` (platform_hypercall.c:690-715, 729-741), or through S3 suspend. It frees the policy and, through the driver's exit hook, the driver data (cpufreq.c:398-406; acpi/cpufreq/cpufreq.c:604-615; powernow.c:307-318). No lock or grace period is shared with the readers, which hold only `sysctl_lock` (sysctl.c:54) or `xenpf_lock` and check only `cpu_online()` (pmstat.c:54, 466-467). The readers are `get_cpufreq_para()`, `set_cpufreq_para()`, `set_cpufreq_gov()` (pmstat.c:196-413), `cpufreq_limit_change()` (cpufreq.c:170-191) and `cpufreq_get_turbo_status()` (utility.c:423-429). `cpufreq_add_cpu()` also publishes the policy before the driver init (cpufreq.c:279-281) and, if that fails, frees it before clearing the pointer (cpufreq.c:283-285).

Effect: a reader that loaded the per-CPU pointer before the free reads or writes freed heap memory. That gives wrong values, heap corruption or a crash, and needs two dom0 actions racing each other.

Newer code: unchanged in r44 (cpufreq.c:344-366, 440-510) and dev-qubes. 887cccf03e (2026-01) removed `cpufreq_drv_data[]` but added no serialisation.

Earlier reports: X44-0307-03, X44-0300-01, X43-0091-01 and X44-0308-04.

## X43-0095-06 | xen/drivers/cpufreq/utility.c:96

Defect: `cpufreq_statistic_init()` calls `spin_lock_init()` on the CPU's statistics lock on every call (utility.c:96) and takes it afterwards (utility.c:101). It runs from `cpufreq_add_cpu()` (cpufreq.c:302), that is from `set_px_pminfo()` under `xenpf_lock` or from the `CPU_ONLINE`/`CPU_DOWN_FAILED` notifier. In both cases the CPU is online and its PX data is marked initialised (cpufreq.c:575). The same lock is taken by `PMSTAT_get_pxstat` (pmstat.c:90-93) and `PMSTAT_reset_pxstat` (utility.c:176), which hold only `sysctl_lock`, and by `cpufreq_statistic_update()` for sibling CPUs (utility.c:70). If one of them holds the lock during the re-init, the lock reads as free. The holder's later unlock then moves the ticket head past the tail.

Effect: two CPUs inside the section that guards `per_cpu(cpufreq_statistic_data)`, which `cpufreq_statistic_exit()` frees. Afterwards the next locker spins forever, which hangs a physical CPU in Xen. This is a dom0-only race.

Newer code: unchanged in r44 (pmstat.c:106) and dev-qubes (pmstat.c:106).

Earlier reports: X44-0300-02.

## X43-0098-01 | xen/lib/x86/cpuid.c:306

Defect: `deep_features[]` holds `FEATURESET_NR_ENTRIES` words. gen-cpuid.py sets that count from the last featureset word (gen-cpuid.py:80; `FEATURESET_e21c` is 18, so 19 words, 76 bytes). The synthetic capabilities start at `19 * 32 = 608` (cpufeatures.h:8-12). `setup_clear_cpu_cap()` passes any capability number to `x86_cpu_policy_lookup_deep_deps()` (cpu/common.c:75). Boot code clears synthetic ones: `CPUID_FAULTING` (cpu/common.c:138), `CONSTANT_TSC` and `TSC_RELIABLE` (time.c:2355, 2399, 2700-2705) and `TSC_RELIABLE` again (mwait-idle.c:1841). For a variable bit number, `test_bit()` is `btl` with a memory operand (bitops.h:298-315), which reads the dword at `deep_features + 4 * (nr / 32)`. That is byte 76, just past the array.

Effect: a 4-byte read of adjacent `.rodata` at boot, inside Xen's mapped image. The result can't change: if the stray bit is set, the binary search over `deep_deps[]`, whose keys are all below 608, still returns NULL (cpuid.c:310-322). The other callers stay below 608 (cpu-policy.c:181; xg_cpuid_x86.c:696). No guest or dom0 value is involved.

Newer code: unchanged in r44 (arch/x86/lib/cpu-policy/cpuid.c:306) and dev-qubes. 7326c17254 moved the file, and `setup_clear_cpu_cap()` gained only a `calculate_host_cpu_policy()` call (r44 cpu/common.c:69-72).

Earlier reports: X44-0284-01.

## X44-0316-01 | xen/arch/x86/acpi/lib.c:94

Reach: `VCPUOP_get_physid` (domain.c:1733-1751) answers only for a hardware-domain vCPU with a one-CPU hard affinity (`is_hwdom_pinned_vcpu()`, sched.h:1234-1238). Only dom0 can use it.

Defect: it uses `v->vcpu_id` as the index into `x86_cpu_to_apicid[NR_CPUS]` (smpboot.c:79), directly at domain.c:1742 and through `acpi_get_processor_id()` (lib.c:90-102). Neither checks it against `NR_CPUS`, which is 256 in the Qubes config (.config:21). dom0 can have more vCPUs than that. `dom0_max_vcpus()` lets the `dom0_max_vcpus=` minimum exceed the physical CPU count, up to `MAX_VIRT_CPUS` = 8192 for a PV dom0 (dom0_build.c:245-252; asm/config.h:246-248). `dom0_vcpus_pin` then pins every vCPU to one CPU (sched/core.c:606-610, with `sched_select_initial_cpu()` cycling at :537-545), or dom0 pins a vCPU itself.

Effect: dom0 gets 4 bytes of hypervisor data from up to 31 KB past the array, in the read-mostly data section, so no crash. It needs a non-default boot option, `dom0_max_vcpus` above 256. The index is the vCPU number rather than the pinned CPU even for small ids, which matches the 1:1 pinning this call was written for.

Newer code: identical in r43 (domain.c:1682-1684, acpi/lib.c byte-identical) and dev-qubes (domain.c:1746-1748).

Earlier reports: none. EXP-U67 `covered-clean.md` and the ledgers of XF44-0003 and XF43-0002 checked only the hardware-domain restriction.

## X44-0318-01 | xen/arch/x86/boot/cmdline.c:305

Reach: `cmdline_parse_early()` (cmdline.c:338-350) runs only on the legacy BIOS Multiboot path, on the Xen command line from the bootloader, before any domain exists.

Defect: the `gfx-` branch steps over the separator with `++c` (cmdline.c:305, 311) without checking that `*c` is `'x'`. `strtoui()` stops at a NUL, returns the value it has and leaves `next` on the NUL (cmdline.c:135-168). So when the value ends the string (`vga=gfx-1024` or `vga=gfx-1024x768` as the last option), the next `strtoui()` starts one byte past the string, and `find_opt()` resumes from there (cmdline.c:333).

Effect: it reads the bytes after the string on the trampoline heap. `copy_mem()` rounds each copy up to 16 bytes without clearing the padding, and the heap grows downward, so earlier copies follow (reloc.c:73-76, 84-108). Those bytes can set the VESA width, height and depth or supply a stray `vga=`. It runs in flat 32-bit mode on RAM, so there's no fault; the worst case is a wrong boot video mode.

Newer code: the same in r43 (cmdline.c:311, 317) and dev-qubes.

Earlier reports: none.

## X44-0321-01 | xen/arch/x86/bzimage.c:13

Reach, for all four bzimage leads: `bzimage_headroom()` (setup.c:1520-1521) and `bzimage_parse()` (pv/dom0_build.c:429, hvm/dom0_build.c:667) run once at boot on the first boot module, the dom0 kernel the bootloader loaded. No guest exists yet. The code is identical in r43 (apart from one include), dev-qubes and QubesOS/xen `master` (`aaa1607b16`).

Defect: `output_length()` reads the 4 bytes at `image + len - 4` for any `len` (bzimage.c:11-14). Callers reach it with `len < 4`: a module of 0 to 3 bytes, where `bzimage_check()` returns 0 below 0x250 bytes and `elf_is_elfbinary()` returns 0 below the ELF header size, or a bzImage whose `payload_length` is below 4 (bzimage.c:84-88, 93-94, 127).

Effect: for a 0-byte module `bootstrap_map_addr()` returns NULL (setup.c:508-509), and the read at `(void *)-4` faults in early boot. For 1 to 3 bytes it reads just before the module. The dom0 build would fail anyway without a kernel, so the crash only comes earlier.

Earlier reports: none. XSA-55 (943de71cf07d) bounded only `elf_is_elfbinary()`.

## X44-0321-02 | xen/arch/x86/bzimage.c:86

Defect: once `bzimage_check()` accepts a header (`HdrS`, version 2.08 or later, at least 0x250 bytes), both functions move the start by `(setup_sects + 1) * 512 + payload_offset` and replace the length with `payload_length` (bzimage.c:86-87, 118-119). Neither is compared with the module size. The sum is evaluated as 32-bit unsigned (`int` plus `uint32_t`) and can wrap. `setup.c:1521` also doesn't check for the NULL that `bootstrap_map_bm()` returns when the module doesn't fit the bootstrap window (setup.c:514-515) before `bzimage_check()` reads the header.

Effect: `elf_is_elfbinary()`, `output_length()`, `gzip_check()`, the decompressors and `elf_init()` read up to about 4 GiB past the module. A wrap to offset 0 with `payload_length` 0 gives headroom 0, and then `BUG_ON(!(image_base < *image_start))` (bzimage.c:125) stops the boot. A malformed kernel image gives a boot crash or a garbage dom0.

Newer code and earlier reports: not changed in dev-qubes or QubesOS/xen master. xen-devel carries "[PATCH] x86/bzimage: Check that the payload lies within the image" and its v2 (Stefano Stabellini, Oct 2026, with replies from Roger Pau Monné and Jan Beulich), listed in the tracker's mail index `work/EXP-U67-ver/logs/xen-devel-idx/2026-10.html`. Only the index is there, so I couldn't see whether the patch also handles the 32-bit wrap and the NULL mapping, or which length it checks against (see X44-0321-03).

## X44-0321-03 | xen/arch/x86/bzimage.c:110

Defect: after relocation, setup.c grows the module by the headroom (setup.c:1616-1618). Both dom0 builders then pass `image_start = base + headroom` with `image_len = image->size`, which is headroom plus the original size (pv/dom0_build.c:423-429; hvm/dom0_build.c:652-667). `bzimage_parse()` hands that length to `bzimage_check()` (bzimage.c:110) and `elf_is_elfbinary()` (bzimage.c:122), but only `image_len - headroom` bytes follow `image_start`.

Effect: the two size guards (0x250 bytes for the setup header, 52 for the ELF header) let modules shorter than those headers through, and the header reads then go past the module's end into the page-rounding slack or beyond. For a real kernel nothing changes. The bzImage path replaces the length with `payload_length`, decompression uses `orig_image_len` (bzimage.c:127-130), and an image that is neither compressed nor ELF fails in `elf_init()` either way. This matters for the pending upstream payload check: if it compares against `*image_len` inside `bzimage_parse()`, it accepts a payload that ends up to `headroom` bytes past the module.

Earlier reports: none.

## X44-0321-04 | xen/arch/x86/bzimage.c:129

Defect: the headroom, and with it the size of the relocated area (setup.c:1602), comes from the last 4 bytes of the payload (bzimage.c:94-101). The image is then decompressed in place into `image_base` with no output limit. `perform_gunzip()` takes no output size and windows up to `WSIZE` = 2 GiB (gunzip.c:7, 109-125). `decompress()` passes no buffer size, and with `flush` NULL `unxz()` and `unzstd()` treat the output as unbounded (decompress.c:19-35; unxz.c:184-186; unzstd.c:166). That is correct only while the trailer matches the real size. Linux bzImages append it for every compressor. A corrupt trailer doesn't, and neither does a raw `.xz`, `.zst` or `.bz2` vmlinux, which the non-bzImage path also accepts (bzimage.c:95-100).

Effect: writes past the relocated module into neighbouring boot memory, such as the initrd or other free RAM, while dom0 is built: corruption or a crash at boot.

Newer code: unchanged in r43 and dev-qubes.

Earlier reports: none earlier. X44-0352-02 (XF44-0352, written at 07:56Z, after XF44-0321 at 07:29Z) reports the same missing output limit from the `perform_gunzip()` side. Enforcing the relocated area's size in the decompression call fixes both.
