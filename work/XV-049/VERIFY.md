VERDICT X43-0110-01: code-note
VERDICT X43-0112-01: needs-lab
VERDICT X43-0112-02: needs-lab
VERDICT X43-0112-03: needs-lab
VERDICT X43-0114-01: code-note
VERDICT X43-0115-01: code-note
VERDICT X43-0115-02: code-note
VERDICT X43-0115-03: code-note
VERDICT X43-0115-04: duplicate df75f77092 (upstream "EFI: avoid OOB config file reads", 2026-04-07, in 4.22.0-rc1 and later, so fixed in r44 and dev-qubes but not in r43; my reading: code-note)
VERDICT X43-0115-05: code-note
VERDICT X43-0116-01: code-note
VERDICT X43-0116-02: duplicate X43-0115-03 (the same write at boot.c:1398, seen from the other end; my reading: code-note)
VERDICT X43-0117-01: code-note

# XV-049: second review of the leads in X43-0107 to X43-0117

Thirteen leads from ten Gemini 4 Neon reviewer lanes. XF43-0107, XF43-0108, XF43-0109 and XF43-0111 noted none. Every lead is a real defect in the code. Three of them, all in `xen/arch/x86/spec_ctrl.c`, change which CPU-bug mitigations Xen applies while any qube runs, so they reach Xen's isolation from guests. They are needs-lab. The other ten are in boot-only code (EFI loader, PE parser, early cpio scan) or need dom0 to start ACPI S3, so they are code-notes.

Trees: r43 is Xen 4.19.6 with the qubes-vmm-xen `release4.3` patches at rel 9 (`/srv/lanes/xenwave/trees/r43`); line numbers below are r43 unless stated. Newer code: r44 (Xen 4.22.0), QubesOS/xen `dev-qubes` at `119f9b8f47` on the lab host, and for `spec_ctrl.c` also Xen `staging` fetched from the xen-project GitHub mirror on 21 Dec 2026, which is byte-identical to dev-qubes. Qubes defaults used: `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` (xen/.config:105), `smt=off` from the installer and the package (qubes-anaconda `qubesos.conf:56`, qubes-vmm-xen `xen.spec.in:769-779`), XSM off, so `xsm_platform_op(XSM_PRIV)` limits platform ops to dom0 (platform_hypercall.c:229), and GRUB2 multiboot2 as the UEFI boot path (`efi_multiboot2()`, efi-boot.h:820), which never calls `efi_start()`.

## X43-0112-01 | xen/arch/x86/spec_ctrl.c:2280

Code. Each CPU keeps the value Xen wants in MSR_SPEC_CTRL in `cpu_info->xen_spec_ctrl`. Xen writes it into the MSR on PV and interrupt entry (spec_ctrl_asm.h:208, 211), on IST entry (spec_ctrl_asm.h:427), after every VM exit (vmx/entry.S:53-59) and on idle exit when SC_MSR_IDLE is set (spec_ctrl.h:180-191). The field has one writer, `init_shadow_spec_ctrl_state()` (spec_ctrl.h:102-116), which copies `default_xen_spec_ctrl`. The BSP calls it at setup.c:992, before any mitigation is chosen, and at spec_ctrl.c:2280 inside `init_speculation_mitigations()`. `bhi_calculations()` runs later, at 2546, and only then adds `SPEC_CTRL_BHI_DIS_S` to `default_xen_spec_ctrl` (1843-1844). Nothing refreshes the BSP's field afterwards. The end of `init_speculation_mitigations()` (2618-2641), the delayed write at setup.c:2056-2062 and the S3 resume path at acpi/power.c:294-300 set only the MSR and `last_spec_ctrl`, and setup.c:2065-2066 copies the stale block to the BSP's final stack. APs run `init_shadow_spec_ctrl_state()` in `start_secondary()` (smpboot.c:332), after the BHI decision, so only CPU 0 is affected.

Reach. Every VM exit of an HVM or PVH qube and every PV entry (dom0 and the PV stub domains) that happens on CPU 0, on a CPU where `bhi_calculations()` picks BHI_DIS_S: Intel family 6 with eIBRS and BHI_CTRL and without BHI_NO (`cpu_has_bug_bhi()`, 1809-1823; 1838-1844), that is Alder Lake and later client parts and Sapphire Rapids and later servers, with default options. No guest-chosen value is involved. What matters is guest code running on CPU 0 while Xen handles its exits, which the scheduler allows for every domain by default.

Effect. Once BHI_DIS_S is chosen, `opt_bhb_seq` becomes BHB_NONE (1846-1853) and `opt_bhb_entry_pv`/`_hvm` false (1871, 1873), so no domain gets SCF_entry_bhb (`spec_ctrl_init_domain()`, 1978-1996) and no branch-history clearing runs on entry. After the first guest exit on CPU 0, Xen runs there with the value from line 2280 (IBRS and STIBP on eIBRS parts) and BHI_DIS_S clear. Meanwhile `xl dmesg` prints `BHI_DIS_S+`, because it reads `default_xen_spec_ctrl` (624-625). So on CPU 0 Xen's own indirect branches have neither form of the XSA-456 Branch History Injection mitigation. This is a speculative-execution gap and doesn't change any architectural result.

What a test should observe. A host, or a nested Xen under KVM that exposes eIBRS and BHI_CTRL without BHI_NO, booted with the stock Qubes command line: `xl dmesg` shows `BHI_DIS_S+` and no `BHB-Seq:`. After guest activity on CPU 0 and CPU 1, read each CPU's `struct cpu_info` at the top of its stack (from a crash dump, or from a debugger attached to the nested Xen). If the defect is real, `xen_spec_ctrl` lacks bit 10 (0x400) on CPU 0 and has it on CPU 1, and MSR_SPEC_CTRL read in Xen context on CPU 0 after a VM exit also lacks it. The tracker's bare-metal Xeon E-2386G hosts can't show it: Rocket Lake has no BHI_CTRL and boots with `BHB-Seq: SHORT`. The family 6 model 0xAD KVM host used for the tracker's boot tests is a candidate. XV-019's X44-0180-02 (MSR_SPEC_CTRL left at 0 after some idle periods) is a separate gap in the same mechanism, so one lab session could look at both.

Why not confirmed-source. The code leaves no doubt that CPU 0's cached value lacks the bit. A run on BHI_CTRL hardware is still needed to show the MSR state, which a security report needs.

Newer code. The order is the same in r44 (2149, then 2413), dev-qubes (2181, then 2449) and staging. It dates from the XSA-456 commit 62a1106415 (2024-03-26). 7f69bf4898 (Aug 2025) gave `init_shadow_spec_ctrl_state()` an info argument and kept the order. No later XSA touches it (xsa-history.tsv).

Earlier reports. X44-0343-01 (r44 finder lane XF44-0343, not yet verified) is the same code. No tracker item, judge-queue item or earlier XV lane covers it. Two tracker pages assume the opposite. `advisories/WORKAROUNDS.md` 15.2 (line 1519) tells users that `BHI_DIS_S+` in `xl dmesg` means the control is active. `docs/audits/xen-cpu-mitigations-review-2026-12-16.md` (line 16) says Xen uses BHI_DIS_S where the microcode offers it.

## X43-0112-02 | xen/arch/x86/spec_ctrl.c:2511

Code. The TSX Asynchronous Abort default (2511-2517, from XSA-305 commit 8c4330818f) disables TSX on an affected part unless both no SMT and VERW scrubbing are in use. It tests `(hw_smt_enabled && opt_smt) || !boot_cpu_has(X86_FEATURE_SC_VERW_IDLE)`, using SC_VERW_IDLE as its sign that VERW runs on return to guests. The XSA-404 commit 8c24b70fed (2022) also forces SC_VERW_IDLE when only `spec-ctrl=unpriv-mmio` asks for VERW, and since 1eb91a8a06 (2024) whenever that option is on and SMT exists in hardware (2446-2449). That option puts VERW only on domains with an IOMMU (`opt_verw_mmio && is_iommu_enabled(d)`, 1982-1983). Qubes sets it in the built-in command line, so `opt_verw_mmio = cpu_has_fb_clear` (2409-2410), and Qubes boots with `smt=off`, so `opt_smt = 0` (setup.c:71-72).

Reach. A TSX_CTRL part that enumerates MDS_NO and FB_CLEAR but not TAA_NO or RTM_ALWAYS_ABORT, with Hyper-Threading present in hardware (`hw_smt_enabled` comes from `check_smt_enabled()`, which reads the hardware, not `smt=`). Cascade Lake class server and workstation parts are the expected examples. Client parts with the February 2022 TSX de-feature microcode take the RTM_ALWAYS_ABORT path in `tsx_init()` (tsx.c:57-114) and get TSX off anyway. On such a part:
- `mds_calculations()` returns at once on MDS_NO (1383-1384), so `cpu_has_useful_md_clear` is false. With no RFDS_CLEAR or VERW_CLEAR, `opt_verw_pv` and `opt_verw_hvm` default to 0 (2427, 2431).
- SC_VERW_IDLE is forced through `opt_verw_mmio && hw_smt_enabled`.
- `cpu_has_bug_taa` is true (2491).
- The TAA test evaluates to `(true && 0) || false`, so `opt_tsx` stays -1 and `tsx_init()` leaves RTM enabled (`rtm_disabled = !(opt_tsx & 1)`, tsx.c:256).

Every qube without an assigned device, which means every ordinary AppVM whether PVH or HVM, ends with `SCF_verw` clear. The guest only runs its own TSX instructions; no hypercall is involved.

Effect. These qubes get TSX and no VERW on return to guest, the combination XSA-305 was written to prevent. TAA lets them sample stale load-port, store-buffer and fill-buffer data left by Xen or by the domain that ran before on the same CPU. `smt=off` removes the sibling-thread case but not the same-thread case across VM entry. Without `spec-ctrl=unpriv-mmio`, SC_VERW_IDLE stays clear on the same CPU and TSX is disabled by default, so Qubes' own built-in option switches the TAA default off.

What a test should observe. Such hardware, or a nested Xen given that CPU identity (MDS_NO, TSX_CTRL, FB_CLEAR and RTM; no TAA_NO or RTM_ALWAYS_ABORT; two threads per core), with the stock Qubes command line. If the defect is real, `xl dmesg` shows ` TSX+` in the `SPEC_CTRL:` group of the `Xen settings` line, and no ` VERW` in the `Support for HVM VMs` and `Support for PV VMs` lines. The ` VERW` under `Other:` comes from `opt_verw_mmio` alone (632-633), so ignore it. An AppVM sees `rtm` in /proc/cpuinfo. The same boot with `spec-ctrl=no-unpriv-mmio` added, which overrides the built-in option (parsed at 364), or with `smt=on` shows ` TSX-`.

Newer code. The same in r44 (2313-2314, 2378-2379), dev-qubes and staging (2349-2350, 2414-2415).

Earlier reports. X44-0343-02 (r44 finder record) is the same code. Nothing in the tracker or the judge queue. The tracker's TCB page (`audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:146`) and `docs/audits/xen-cpu-mitigations-review-2026-12-16.md:105` state that TSX is disabled on TAA hardware, which this case contradicts.

## X43-0112-03 | xen/arch/x86/spec_ctrl.c:1688

Code. `cpu_has_gds()` (1654-1710) checks GDS_NO, GDS_CTRL and AVX, then a model list (1688-1709) whose default returns `cpu_has_hypervisor`. The list has 0x55, 0x6a, 0x6c, 0x7e, 0x8c, 0x8d, 0x8e, 0x9e, 0xa5, 0xa6 and 0xa7 but not the client Skylakes 0x4e and 0x5e, although the comment above it says GDS affects the Core line from Skylake on. Linux added both in c9f4c45c8ec3 ("x86/speculation: Mark all Skylake CPUs as vulnerable to GDS", 2023-08-29). Its message says they were left out at first only because Intel had moved them to end of servicing and stopped listing them for new bugs. linux-next 3d13cb0c61f3 lists `INTEL_SKYLAKE_L` and `INTEL_SKYLAKE` with GDS (arch/x86/kernel/cpu/common.c:1299-1300), and its other GDS models are the same as Xen's list (Linux splits COMETLAKE_L by stepping, where Xen takes all of 0xa6).

Reach. A bare-metal 06-4e or 06-5e host without GDS_CTRL microcode, which Linux's commit implies these end-of-servicing parts never got. With default options `cpu_has_gds()` returns false, `opt_gds_mit` becomes 0 (1775), and `gds_calculations()` synthesises GDS_NO (1782-1783) and never reaches the AVX fallback (1796-1803). Any qube can then run AVX2 gather instructions, with no hypercall involved.

Effect. On those hosts Xen neither mitigates GDS nor tells guests they are exposed. It advertises GDS_NO, so guest kernels report `Not affected` and apply nothing either. GDS exposes stale vector-register data of earlier work on the same core, here Xen and other domains across context switches; `smt=off` removes only the sibling case. 6th-generation Core laptops (0x4e) are still common among Qubes users.

What a test should observe. A 06-4e or 06-5e host, or a nested Xen with that model, AVX and AVX2, no GDS_CTRL, no GDS_NO and the CPUID hypervisor bit hidden (otherwise the default branch returns true). If the defect is real, `xl dmesg` has no `Mitigating GDS by disabling AVX` line. A qube sees `avx2` and reports `gather_data_sampling: Not affected` from the synthesised GDS_NO, while Xen's `Hardware hints` line shows no GDS_NO. The same setup with model 0x8e prints the AVX line and hides AVX.

Newer code. The same list in r44 (1558) and in dev-qubes and staging (1590). `cpu_has_gds()` came with XSA-435.

Earlier reports. X44-0343-03 (r44 finder record) is the same code. Nothing in the tracker. Its pages list GDS as mitigated (`audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:144`, `docs/audits/xen-cpu-mitigations-review-2026-12-16.md:60`), which is not so for these models.

## X43-0110-01 | xen/arch/x86/percpu.c:77

Code.
1. During S3 suspend, `disable_nonboot_cpus()` (common/cpu.c:194-221) takes every AP down while `system_state == SYS_STATE_suspend`, so `cpu_percpu_callback()` keeps its per-CPU area (percpu.c:77-81).
2. On resume, `enable_nonboot_cpus()` (cpu.c:223-248) calls `cpu_up()` for each CPU in `frozen_cpus`. A CPU whose `cpu_up()` fails stays in the set (234-238).
3. Inside that failing `cpu_up()`, CPU_UP_CANCELED walks the chain backwards from the failing notifier (cpu.c:180-181; notifier.c:68-91; cpu.h:52). It reaches `cpu_percpu_callback()` with `system_state == SYS_STATE_resume`, which queues `free_percpu_area()` (percpu.c:58-64). Its `rcu_head` lives inside the area being freed.
4. After the loop, CPU_RESUME_FAILED runs for that CPU (cpu.c:244-245), lowest priority first. The cpupool handler calls `cpupool_cpu_remove_forced()` (sched/cpupool.c:1072-1073). The timer handler takes `&per_cpu(timers, cpu)` (timer.c:651, 665-672). `cpu_percpu_callback()`, priority 100 and therefore last, calls `free_percpu_area()` again.

The scheduler and cpupool handlers skip CPU_UP_CANCELED outside SYS_STATE_active on purpose (cpupool.c:1026-1071) and clean up on CPU_RESUME_FAILED. percpu.c frees on both.

Effect. If another CPU is brought up after the failed one, its `cpu_hotplug_begin()` runs `rcu_barrier()` (cpu.c:60-64; rcupdate.c:206-236). `_free_percpu_area()` then frees the pages and sets the offset to INVALID_PERCPU_AREA (percpu.c:15, 48-56). The CPU_RESUME_FAILED handlers then use a non-canonical address: a #GP in Xen and a host crash during resume. If the failed CPU was the last one, the second `call_rcu()` re-links an `rcu_head` that is still queued (rcupdate.c:281-286: `head->next = NULL; *rdp->nxttail = head`). That cuts off the callbacks queued after it, which the cpupool removal just added, or makes the entry point to itself. The batch then runs `_free_percpu_area()` again on the freed, scrubbed area. Either way a failed AP resume, which should leave the host running with one CPU fewer, crashes or corrupts Xen.

Reach. Only dom0 starts S3 (XENPF_enter_acpi_sleep, platform_hypercall.c:459, behind `xsm_platform_op(XSM_PRIV)` at 229). The failure needs an AP that doesn't come back: an AP start timeout, a `recheck_cpu_features()` failure, or an allocation failure in a CPU_UP_PREPARE notifier. It also needs `park_offline_cpus` false, which holds on AMD and Hygon always (cpu/common.c:413-414) and on Intel only with `mce=0`. No guest value reaches it. Suspend is routine on Qubes laptops, so it is a real reliability bug on AMD hosts whose firmware sometimes fails to restart an AP.

Newer code. The file moved to xen/common/percpu.c in r44 and dev-qubes with the same switch (dev-qubes percpu.c:84-89). No XSA touches it.

Earlier reports. None. Searching the tracker for `CPU_RESUME_FAILED`, `free_percpu_area` and `enable_nonboot_cpus` finds only index run lists and notes about other code.

## X43-0114-01 | xen/common/earlycpio.c:138

Code. `find_cpio_data()` checks that a matching entry's name and data fit in the buffer (123-127) and that the name starts with the wanted path (129-131), but not that the name field ends in NUL. It then passes `p + mypathsize` to `strlcpy()` (138), which runs `strlen()` on its source first (xen/lib/strlcpy.c), and for long names it prints `p` with `%s` (133-136). With an unterminated name both reads run through padding and file data, and past the end of the module if no NUL follows.

Reach. Only boot modules. `microcode_scan_module()` runs it with `ucode=scan`, which the Qubes installer sets, over the dom0 kernel, initramfs and microcode files from /boot. dom0 writes those files and GRUB loads them; no guest controls them. The function is `__init`.

Effect. An out-of-bounds read at boot that can fault on an unmapped page or print adjacent memory to the console. It happens only with a malformed archive, since cpio writers count the NUL in the name size.

Newer code. Moved to xen/lib/earlycpio.c in r44 and dev-qubes with the same `strlcpy()` (132) and `printk()` (129). Linux's copy uses the bounded `strscpy()`.

Earlier reports. None.

## X43-0115-01 | xen/common/efi/boot.c:329

Code. `get_argv()` runs twice. For an EFI_LOAD_OPTION, pass 1 sets `*offset` to the start of OptionalData and subtracts it from `size` (362). Pass 2 (329-335) starts at `data + *offset` but keeps `size` at LoadOptionsSize. So when OptionalData has no NUL CHAR16, the token loop (375-405) can read up to `*offset` bytes past the end of LoadOptions. Text found there can also produce more tokens than pass 1 counted, and `argv[argc++]` (403) then writes past the slots `efi_start()` allocated (1303-1310), over the copied strings and, with enough extra text, past the AllocatePool block. A `--` found there makes `*options` (398) point beyond the buffer, and `efi_arch_handle_cmdline()` narrows it in place with `w2s()` (efi-boot.h:315-324).

Reach. Only the xen.efi entry `efi_start()`. LoadOptions come from the firmware boot entry, which dom0's root writes with efibootmgr, or from the loader that started xen.efi. The Qubes default multiboot2 path doesn't call `get_argv()`. No guest reaches it.

Effect. An out-of-bounds read, and possibly a heap overflow in the EFI pool, at boot.

Newer code. The same in r44 and dev-qubes (boot.c:361-367).

Earlier reports. X44-0349-01 (r44 finder record, tracker `work/XF44-0349`), not verified by an XV lane.

## X43-0115-02 | xen/common/efi/boot.c:465

Code. `DevicePathNodeLength(dp)` is an `int` (efidevp.h:49), and the check `BUFFERSIZE < DevicePathNodeLength(dp) - sizeof(*dp) + sizeof(*buffer)` (465-467) is computed in `size_t`. For a MEDIA_FILEPATH_DP node of Length 2 or 3 the sum wraps to 0 or 1 and the check passes. `memcpy()` (468) then gets a length near 2^64 and overruns the static buffer at once. Lengths 0 and 1 give a huge sum and end in `blexit()`.

Reach. The loaded image's FilePath, from firmware or the loader that started xen.efi, used by `efi_start()` only. A conforming device path never has a node shorter than its 4-byte header.

Effect. A crash at boot on a malformed device path.

Newer code. The same in r44 and dev-qubes (boot.c:517-521).

Earlier reports. X44-0349-02 (r44 finder record).

## X43-0115-03 | xen/common/efi/boot.c:476

Code. `get_parent_handle()` keeps the last FILEPATH node in `static CHAR16 buffer[512]` (419). It accepts up to 511 characters plus the NUL (465-469) and returns `*leaf` inside the buffer (477, 493). `efi_start()` then looks for a config file named after the image. `point_tail()` finds the last '.', '-' or '_' (500-515), and `wstrcpy(tail, L".cfg")` writes five CHAR16s there (1396-1398) without checking the buffer's end. A delimiter at index 508, 509 or 510 writes 1 to 3 CHAR16s (2 to 6 bytes) past `buffer[511]` into the next `.init.data` object.

Reach. `efi_start()` with no builtin `config` section and no `-cfg=` (1390-1395), and an image path of 509 to 511 characters in one FILEPATH node, chosen by whoever set up the boot entry. Not on the Qubes default path.

Effect. A small out-of-bounds write at boot.

Newer code. The same in r44 (451, 517, 1559) and dev-qubes (451, 517, 1564).

Earlier reports. X44-0350-02 (r44 finder record, tracker `work/XF44-0350`). X43-0116-02 is this defect seen from the write.

## X43-0115-04 | xen/common/efi/boot.c:565

Code. In r43, `read_file()` allocates PFN_UP(size) pages and reads exactly `size` bytes (777-790), and `read_section()` points into the PE image (810-825), so nothing guarantees a NUL after the config's last byte. `pre_parse()` only turns control characters into NULs and warns when the last byte isn't one (827-853). For an unterminated last line, `get_value()` (534-568) then runs `strncmp()`, `ptr[slen]`, `ptr[ilen]` (552, 555), the `isspace()` loop (559) and `strlen(ptr)` (565) across the end of the file. It can also return a pointer into that line, which `split_string()`, `s2w()` and `simple_strtoul()` read further.

Reach. `efi_start()` reading xen.cfg, or a builtin `.config` section, whose last byte is not a newline. It is a trusted ESP file and not on the Qubes default path.

Effect. An out-of-bounds read at boot.

Newer code. Fixed upstream by df75f77092 ("EFI: avoid OOB config file reads", 2026-04-07), with 4ff927133e and cf76c4b8c7 after it. All three are in 4.22.0-rc1 and later, so r44 has the fix: `read_file()` allocates `PFN_UP(size + (file == &cfg))` and stores a NUL (boot.c:883, 903), and `read_section()` copies an unterminated section into a terminated buffer (931-944). dev-qubes has it too (908, 949). r43 (4.19.6) doesn't.

## X43-0115-05 | xen/common/efi/boot.c:1249

Code. With CONFIG_EFI_SET_VIRTUAL_ADDRESS_MAP=y (Qubes config, xen/.config:81), `efi_exit_boot()` calls SetVirtualAddressMap() and, if it fails, `printk()` (1245-1252). At that point Xen still runs on the firmware's stack and page tables. `printk()` reaches `vprintk_common()`, which takes `console_lock` and uses `this_cpu(state)` (console.c:912-925). `this_cpu()` takes its offset from the `cpu_info` at the top of the current stack (current.h:85, 105), which here is firmware memory, so the state pointer is arbitrary. On the multiboot2 path the image isn't relocated before this point, so `conring` still holds its link-time address (console.c:110-111). This is the only `printk()` on either EFI path before `__start_xen()`; the rest of the loader uses `PrintStr()` and `PrintErr()`.

Reach. Only when SetVirtualAddressMap() fails. On the default multiboot2 path, which always exits boot services (efi-boot.h:914), that needs a firmware error. On the xen.efi path it happens whenever `-noexitboot` or `noexitboot=1` (Qubes patches 0200 and 0202) is used: SetVirtualAddressMap() is then called before ExitBootServices(), and the UEFI spec has it fail there. Firmware and boot configuration are trusted.

Effect. A hang or crash at boot instead of the intended "disable runtime services and continue".

Newer code. The same `printk()` in r44 (1414-1420) and dev-qubes (1419-1425).

## X43-0116-01 | xen/common/efi/boot.c:1428

Code. `get_value()` returns pointers into the cfg buffer. In the chain loop (1418-1437), `name.s` comes from `[global] chain=` (1423), and the loop frees cfg (1426-1429) before `s2w(&name)` reads that string (1431). `s2w()` runs `strlen()` and its copy loop (248-264) with an AllocatePool() in between that may reuse the freed pages. When the section name came from `[global] default=` (1416), `section.s` also points into the freed first file. It is used again by `get_value()` at 1420 and by every later lookup through `efi_arch_cfg_file_late()` (1505).

Reach. `efi_start()` with an ESP config that uses `chain=` and has no `kernel=` in the selected section. It is a trusted config and not on the Qubes default path.

Effect. Use of freed boot-services memory at boot: wrong config lookups or a boot failure.

Newer code. The same in r44 (`free_cfg()` at 1588 before `s2w()` at 1590) and dev-qubes (1593-1595). 4ff927133e reworked the freeing and kept the order.

Earlier reports. X44-0350-01 (r44 finder record).

## X43-0116-02 | xen/common/efi/boot.c:1398

This is the `wstrcpy(tail, L".cfg")` at 1398 into `get_parent_handle()`'s static buffer, which X43-0115-03 describes from the buffer's side: same code, reach and effect. X44-0350-02 is its r44 copy.

## X43-0117-01 | xen/common/efi/pe.c:146

Code. `pe_find_section()` checks `image_size < sect->VirtualSize + sect->VirtualAddress` (146). Both fields are UINT32 (pe.c:73-74), so the sum is computed in 32 bits and wraps before it is compared with the 64-bit `image_size`. A section with VirtualAddress near 2^32 passes, and the function returns `image + VirtualAddress` with size VirtualSize (150-152). `read_section()` hands that range to `pre_parse()` or `handle_file_info()`.

Reach. The PE headers of the running xen.efi (ImageBase and ImageSize from LOADED_IMAGE_PROTOCOL), read by `efi_start()` for the config, kernel, ramdisk, xsm and ucode sections. Whoever can change those headers already controls the hypervisor image, and with Secure Boot they are part of the signed image.

Effect. An out-of-bounds read or write at boot for a malformed image.

Newer code. The same check in r44 and dev-qubes (pe.c:92; `virtual_size` and `rva` are `uint32_t`, xen/include/efi/pe.h:278-279).

Earlier reports. X44-0351-02 (r44 finder record, tracker `work/XF44-0351`).
