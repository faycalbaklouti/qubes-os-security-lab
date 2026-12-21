VERDICT X44-0044R-01: code-note
VERDICT X44-0044R-02: duplicate X44-0048-02 (R/XV-005/VERIFY.md; first-wave X44-0044-01 is the same lead)
VERDICT X44-0044R-03: duplicate X44-0044-11 (R/XV-005/VERIFY.md, code-note)
VERDICT X44-0044R-04: duplicate X44-0044-02 (R/XV-005/VERIFY.md, code-note)
VERDICT X44-0044R-05: duplicate X44-0048-01 (R/XV-005/VERIFY.md; first-wave X44-0044-06 is the same lead)
VERDICT X44-0044R-06: duplicate X44-0044-02 (R/XV-005/VERIFY.md, its EFER.SVME-clear half; dev-qubes bf28617ffa removes the path)
VERDICT X44-0045R-01: code-note
VERDICT X44-0045R-02: refuted
VERDICT X44-0045R-03: code-note
VERDICT X44-0045R-04: refuted
VERDICT X44-0053R-01: duplicate X44-0050-02 (R/XV-006/VERIFY.md, needs-lab; its HPET side is also X44-0034-01 in R/XV-004/VERIFY.md)
VERDICT X44-0147R-01: duplicate EXP-U39-02 (tracker advisories/02-outside-threat-model-worth-fixing/87-LOW-xen-msi-enable-leaves-next-qube-without-msix.md; the fixmap part is X44-0142-02, R/XV-015/VERIFY.md, needs-lab)
VERDICT X44-0147R-02: needs-lab
VERDICT X44-0147R-03: duplicate EXP-U39-04 (tracker work/EXP-U39/finding-04; first-wave X44-0147-01 in R/XV-016/VERIFY.md)
VERDICT X44-0147R-04: needs-lab
VERDICT X44-0147R-05: duplicate X44-0147-04 (R/XV-016/VERIFY.md, needs-lab)
VERDICT X44-0147R-06: needs-lab
VERDICT X44-0147R-07: duplicate EXP-U39-07 (tracker proofs/xenproject__xen__msix-host-maskall-leak; first-wave X44-0147-05 in R/XV-016/VERIFY.md)
VERDICT X44-0147R-08: duplicate EXP-U39-11 (tracker work/EXP-U39/finding-11)

# XV-R01: second review of the redo leads in X44-0044, X44-0045, X44-0053 and X44-0147

I ran on anthropic/claude-opus-5-5. The four reviewer lanes ran only on ai-gateway gemini/gemini-4-neon, by their own transcripts, so this review comes from another model family. Line numbers are for r44 (`/srv/lanes/xenwave/trees/r44`) unless marked. dev-qubes means QubesOS/xen `dev-qubes` at 119f9b8f47 (4.23-unstable) in `/srv/qubes-lab/repos/xen` on aws. I compared dev-qubes copies of every file below with r44.

These four lanes are the redos that XV-005, XV-006 and XV-016 asked for in their REDO.tsv, so most of their leads repeat a lead those lanes already verified. A duplicate verdict names the earlier record. I still read the code myself and say below whether I agree with it.

## XSA history

`xsa-history.tsv` lists no XSA for nestedsvm.c, vioapic.c, arch/x86/pci.c or drivers/passthrough/msi.c. The XSAs it lists for the other files behind these leads are all in r44: svm.c (XSA-27 to XSA-454), vlapic.c (XSA-45, 108, 462), vpt.c (XSA-261, 336, 453), rtc.c (XSA-121, 503), hpet.c (XSA-261), vmsi.c (XSA-112), msi.c (XSA-129, 237, 337), physdev.c (XSA-13 to XSA-237) and drivers/passthrough/x86/hvm.c (XSA-360, 395, 509). r44 still has every defect below, so none of those XSAs fixes one. Where newer code fixes a lead, the fix is an ordinary dev-qubes commit, named in that lead.

## Reach of the nested SVM code (all X44-0044R and X44-0045R leads)

Nested SVM code runs only in a domain created with `XEN_DOMCTL_CDF_nested_virt` (`nestedhvm_enabled()`, asm/hvm/nestedhvm.h:26-28). Only the toolstack sets that flag, at creation (arch/x86/domain.c:597, 643, 649), and `hvm_efer_valid()` refuses EFER.SVME without it (hvm/hvm.c:969-970). Qubes OS turns off svm and vmx for every HVM and PVH qube (qubes-core-admin templates/libvirt/xen.xml:24-27), so libxl never enables nested HVM. Xen's SUPPORT.md:860-867 lists nested HVM as experimental, without security support. So a real defect in this code is a code-note at most, because dom0 has to turn nested virtualization on for the domain first.

## X44-0044R-01 | nestedsvm.c:113 | the virtual VMCB mapping is dropped only at vCPU destroy, so the domain is never freed

`nestedsvm_vmcb_map()` maps L1's VMCB page permanently (nestedsvm.c:22-52), which holds a reference on the page. The only unmap at teardown is in `nsvm_vcpu_destroy()` (nestedsvm.c:113-114), and vCPU destroy runs from `complete_domain_destroy()` after the domain's reference count reached zero. That never happens here: while the page is referenced the domain keeps at least one page, so the domain reference taken when its pages were assigned (common/page_alloc.c:2648-2649) is never dropped. `hvm_domain_relinquish_resources()` gives nested virtualization a hook for this (hvm/hvm.c:749-750), and VMX uses it (`nvmx_domain_relinquish_resources`, vmx/vmx.c:2892), but svm.c sets none in r44.

Effect: an L1 that executed VMRUN leaves a zombie domain and its memory behind when it is destroyed. The guest can trigger it, but only in a domain that dom0 created with nested virtualization, so this is a code-note. dev-qubes fixes it with 4d069a84ee ("nestedsvm: Allow destroying the domain fully", adds `nsvm_domain_relinquish_resources`). r43 has the same code (nestedsvm.c:130) and no hook. XV-005 flagged the clean ledger row of first-wave XF44-0044 for this in its REDO.tsv; there was no verdict line for it before.

## X44-0044R-02 | nestedsvm.c:904 | exit codes missing from the switch reach BUG()

`nsvm_vmcb_guest_intercepts_exitcode()` ends its switch with `default: BUG()` (nestedsvm.c:902-904). Xen sets the RDPRU intercept in its own VMCB (svm/vmcb.c:67), `nsvm_vmcb_prepare4vmrun()` merges Xen's and L1's intercepts into the VMCB that runs L2 (nestedsvm.c:396-397), and `svm_vmexit_handler()` asks `nestedsvm_check_intercepts()` first (svm.c:2550-2565). VMEXIT_RDPRU is 0x8e (svm/vmcb.h:290), outside the handled cases, so an RDPRU in L2 stops Xen. Intercept bits L1 sets in general2 bits 15-31 and exception bits 20-31 do the same. I agree with XV-005 (X44-0048-02): a host crash, but only in a nested-virt domain. In dev-qubes d1a5335baa turns the BUG() into `domain_crash()`, and RDPRU is still missing from the switch there. r43 is the same (nestedsvm.c:979-981, vmcb.c:63).

## X44-0044R-03 | nestedsvm.c:938 | an event vector is added to VMEXIT_EXCEPTION_DE without a range check

`nsvm_vmcb_guest_intercepts_event()` builds the exit code as `VMEXIT_EXCEPTION_DE + vector` for any vector from 0 to 255 (nestedsvm.c:935-940), and `hvm_inject_event()` passes every event type through (hvm/hvm.c:1767-1788). Vectors 20-31 and 78 or higher reach the same `default: BUG()`. Vectors 32-77 become exit codes 0x60-0x8d and are checked against L1's general1 and general2 intercept bits, so L1 is told about the wrong exit. The vectors come from the device model (`XEN_DMOP_inject_event`) or from an emulated INT n. I agree with XV-005 (X44-0044-11, code-note). dev-qubes d1a5335baa covers the BUG() part; the wrong exit code remains. r43 is the same.

## X44-0044R-04 | nestedsvm.c:464 | L2's EFER is read twice from the guest-writable VMCB

`nsvm_vmcb_prepare4vmrun()` reads `ns_vmcb->_efer` from L1's mapped VMCB twice (nestedsvm.c:464-465). Another vCPU of L1 can clear SVME between the two reads. `hvm_set_efer()` then calls `nestedhvm_vcpu_reset()` (hvm/hvm.c:2161-2167), which unmaps `nv_vvmcx` (hvm/nestedhvm.c:36-38), while prepare4vmrun keeps using `ns_vmcb` from line 472 on and `nsvm_vcpu_vmrun()` enters guest mode with `nv_vvmcx` NULL (nestedsvm.c:682). The next L2 exit dereferences it (svm.c:2554-2564). Effect: Xen uses an unmapped page and then a NULL pointer, so the host can crash, in a nested-virt domain only. I agree with XV-005 (X44-0044-02, code-note). dev-qubes still reads it twice (nestedsvm.c:477-478); bf28617ffa doesn't help because the vCPU isn't in guest mode yet at that point. r43 is the same (539-540).

## X44-0044R-05 | nestedsvm.c:26 | nestedsvm_vmcb_map() unmaps the current VMCB before mapping the new one

`nestedsvm_vmcb_map()` unmaps `nv_vvmcx` and clears it whenever the address differs, before it maps the new one (nestedsvm.c:26-32). `svm_vmexit_do_vmload()` and `svm_vmexit_do_vmsave()` call it through `nsvm_get_nvmcb_page()` (svm.c:2144, 2179, 2214) also when Xen handles an L2 VMLOAD or VMSAVE itself because L1 doesn't intercept them. If the new mapping fails, `nv_vvmcx` stays NULL in guest mode and the next L2 exit dereferences it (svm.c:2563). If it succeeds, the running L2's VMCB pointer silently changes to the page L2 named. Nested-virt domains only. I agree with XV-005 (X44-0048-01). Unchanged in dev-qubes; r43 is the same (43-46).

## X44-0044R-06 | nestedsvm.c:125 | a nested reset from EFER.SVME clear leaves the vCPU on the L2 VMCB

An L2 WRMSR to EFER without SVME that L1 doesn't intercept reaches `hvm_set_efer()`, which resets the nested state (hvm/hvm.c:2161-2167). `nsvm_vcpu_reset()` (nestedsvm.c:125-150) doesn't switch `v->arch.hvm.svm.vmcb` and `vmcb_pa` back to the L1 VMCB, so the vCPU goes on in host mode with L2's VMCB. The effect stays in the domain. This is the second half of X44-0044-02 (XV-005, code-note), and I agree. dev-qubes bf28617ffa ("nestedsvm: Ignore attempts to clear EFER.SVME from L2") removes the path.

## X44-0045R-01 | nestedsvm.c:1510 | CLGI handled for L2 clears L1's virtual interrupt request

`svm_vmexit_do_clgi()` (nestedsvm.c:1494-1520) also runs for an L2 CLGI that Xen handles itself (no vGIF in hardware, L1 not intercepting CLGI). It then clears V_IRQ and the VINTR intercept in the VMCB that runs L2, which hold L1's own virtual interrupt and intercept for its guest. When that VMCB has `vgif_enable` copied from L1's VMCB (nestedsvm.c:422), the `ns_gif` write it relies on has no effect. So L1 loses an interrupt or intercept it set for its own guest. The effect stays in the domain, in nested-virt domains only: code-note. Unchanged in dev-qubes. No earlier record: first-wave XF44-0045 had no leads, and XV-005's REDO.tsv row for this function is about the CPL check (next lead).

## X44-0045R-02 | nestedsvm.c:1501 | no CPL or protected-mode check in svm_vmexit_do_clgi()

Refuted. The processor checks the simple exceptions of an intercepted instruction, such as #GP for a CPL other than 0 and #UD, before the intercept (AMD APM vol. 2, "Instruction Intercepts"), so a CLGI at CPL 3 faults in the guest without a VMEXIT. Xen's VMRUN, VMLOAD, VMSAVE and STGI handlers rely on the same ordering and don't check CPL. XSETBV is one of the exceptions the APM lists, which is why Xen checks CPL for it explicitly (svm.c:2965). Only guest-visible EFER.SVME needs emulation, and `svm_vmexit_do_clgi()` checks it. x86_emulate has no CLGI, so no emulator path reaches the handler. Even with another ordering the effect would stay inside a nested-virt domain. This disagrees with XV-005 V-005-02, which recorded the same gap as code-note and said it hadn't checked the ordering.

## X44-0045R-03 | nestedsvm.c:1550 | the EFER update hook drops L1's STGI and CLGI intercepts during VMRUN

During VMRUN emulation the active VMCB is already the one for L2 (nestedsvm.c:644). `hvm_set_efer()` with L2's EFER, SVME set, calls `svm_update_guest_efer()` (svm.c:213) and so `svm_nested_features_on_efer_update()`. When L1 didn't enable vGIF for L2, that function turns vGIF on in L2's VMCB and clears its STGI and CLGI intercepts (nestedsvm.c:1550-1560) after Xen merged L1's intercepts into it. So L1's intercepts of STGI and CLGI in its guest are lost. The VMLOAD/VMSAVE half of the claim doesn't happen: L2's VMCB inherits `vloadsave_enable` from L1's (nestedsvm.c:438), so the branch at line 1539 is skipped. The effect stays in the domain, nested-virt only: code-note. Unchanged in dev-qubes. No earlier record.

## X44-0045R-04 | nestedsvm.c:1577 | ns_gif takes the hardware vGIF value when vGIF is turned off

Refuted. When vGIF is turned off, `svm_nested_features_on_efer_update()` copies the hardware V_GIF into `ns_gif` (nestedsvm.c:1574-1584), which keeps GIF as the guest left it. That matches the architecture: clearing EFER.SVME doesn't reset GIF. Xen accepts STGI without SVME (`svm_vmexit_do_stgi()` needs only nested virtualization, nestedsvm.c:1472-1492), so the guest can always set GIF again. The invalid-L2-EFER path ends in VMEXIT_INVALID, whose injection clears GIF anyway (nestedsvm.c:719-722). The AP INIT case needs the guest to have left GIF at 0 itself. Nothing here is a value the guest didn't choose.

## X44-0053R-01 | vlapic.c:1330 | irq_lock and the vRTC and vHPET locks are taken in both orders

Duplicate, and I agree with the needs-lab verdicts of the earlier lanes. `vioapic_write_redirent()` takes `irq_lock` (vioapic.c:233) and, for pin 0, calls `vlapic_adjust_i8259_target()` before it unlocks (256-259, unlock at 272). When the chosen vCPU changes, that calls `pt_adjust_global_vcpu_target()` (vlapic.c:1327-1330), which takes the vPIT lock, `vrtc.lock` and the `vhpet` write lock (vpt.c:622-635). The other order: `rtc_update_irq()` runs under `vrtc.lock` (rtc.c:62-79, called from `rtc_ioport_write()` at 478/553, `rtc_update_timer2()` at 237/242 and `rtc_alarm_cb()` at 462/466; a REG_C read lowers the line at 657/692), and `hvm_isa_irq_assert()` and `hvm_isa_irq_deassert()` take `irq_lock` (irq.c:214, 236). `hpet_write()` holds the `vhpet` write lock (hpet.c:369) and calls `hvm_ioapic_deassert()` (hpet.c:431), which takes `irq_lock` (irq.c:69). Any HVM guest with 2 vCPUs drives both orders with plain MMIO and port I/O, which reaches sys-net and sys-usb under Qubes defaults. XV-006 verified this as X44-0050-02 (needs-lab, RTC and HPET variants), and XV-004 verified the HPET side as X44-0034-01 (needs-lab). Same code in r43 and dev-qubes. The lead's second claim, the unlocked call from an LVT0 write (vlapic.c:883), is in R/XV-007/VARIANTS.md (hit for X44-0064-04): a race on `i8259_target` and the timers' vCPU whose effect stays in the domain.

## X44-0147R-01 | msi.c:1093 | an MSI enable drops the MSI-X use count for an entry that stays in use

Duplicate. `__pci_enable_msi()` calls `__pci_disable_msix()` for an MSI-X entry that stays on `pdev->msi_list` and stays mapped (msi.c:1020-1025), and `__pci_disable_msix()` drops `msix->used_entries` through `_pci_cleanup_msix()` (msi.c:1153, 1093). Each further MSI enable does it again. When the count reaches 0, the MSI-X table and PBA pages leave `mmio_ro_ranges` and the adjacent-page fixmaps are released (msi.c:1095-1116) while the guest's MSI-X entries still exist. The normal teardown of those entries then wraps the unsigned count, and `pci_prepare_msix()` refuses the device with -EBUSY (msi.c:1168). The tracker advisory 87-LOW covers this root cause and the `mmio_ro_ranges` effect, and lists the second enable under "What was not tested" (EXP-U39-02, per R/XV-016/REDO.tsv). The fixmap release racing `adjacent_read()` and `adjacent_write()` is X44-0142-02 (R/XV-015, needs-lab). Two details could go into 87-LOW's notes: the wrap of the count, and that a compromised device model can do this on a device without an MSI capability, because the MSI-X cleanup runs before `msi_capability_init()` checks `dev->msi_pos` (msi.c:603-605). Unchanged in dev-qubes (its msi.c diff only drops redundant asserts and NULL checks) and in r43.

## X44-0147R-02 | msi.c:1278 | MSI descriptors are added and freed under d->pci_lock while config writes walk them under pcidevs_lock

The defect: `physdev_map_pirq()` takes only `read_lock(&d->pci_lock)` around `allocate_and_map_msi_pirq()` (physdev.c:123-127). That path takes the event lock and, through `map_domain_pirq()` and `pci_enable_msi()`, adds `msi_desc` entries to `pdev->msi_list` (msi.c:646, 901). On its error paths it frees them again with `msi_free_irq()` after setting the irq to -1 (irq.c:2282-2284, 2349-2372). The code that walks the same list and writes into its entries holds only `pcidevs_lock()`: `pci_conf_write_intercept()` (arch/x86/pci.c:94-100) calls `pci_msi_conf_write_intercept()`, which looks entries up with `find_msi_entry()` (msi.c:574, 1278, 1295) and writes `guest_masked` into them (msi.c:1313-1315), and `pci_restore_msi_state()` walks the list and indexes `irq_desc[entry->irq]` (msi.c:1339, 1350-1414). `pcidevs_lock()` and `d->pci_lock` don't exclude each other, and include/xen/pci.h:205-215 says the `d->pci_lock` check doesn't protect the contents of the entries. The unmap path still takes `pcidevs_lock()` (physdev.c:159-163), so only the map path is out of step.

Reach: the map side is PHYSDEVOP_map_pirq on the stub domain's own target (`XSM_DM_PRIV`, physdev.c:112). The stock device model issues it whenever the guest sets up MSI or MSI-X, and a compromised stub domain can issue it at will, including calls that fail after the entry was added. The walking side runs for every dom0 config write to registers 64-255 of the device (arch/x86/pci.c:91-100). pciback in dom0 makes such writes for the stub domain's pcifront requests, for example to the MSI-X control register, and dom0 calls restore_msi on resume. So a compromised stub domain can run both sides at the same time on different CPUs, and under the Qubes OS threat model the stub domain is less trusted than Xen.

Effect, if the two meet: Xen walks a freed `msi_desc` or writes `guest_masked` into freed memory (MSI with per-vector masking), or `pci_restore_msi_state()` locks `irq_desc[-1]`. That is memory corruption or a crash in the hypervisor. Only a test can show how often the window opens.

What a test should observe: on a debug build, which poisons freed memory, a stub domain repeats PHYSDEVOP_map_pirq calls that add an MSI entry and then fail, while its pcifront sends writes to the device's MSI mask register or MSI-X control register in a second loop. An affected build should show a page fault, a list corruption message or a poisoned pointer in `find_msi_entry()` or `pci_msi_conf_write_intercept()` in `xl dmesg`. An assertion in `find_msi_entry()` that its caller holds the lock the map path holds would fire on the first walk, without depending on timing.

Newer code: unchanged in dev-qubes (its physdev.c and arch/x86/pci.c differ from r44 only in the `pci_prepare_msix()` arguments) and in r43. Earlier records: none for this lock pair. Advisory 85-MEDIUM and X44-0142-03 cover a different walker (`msixtbl_addr_to_desc()` under RCU).

## X44-0147R-03 | msi.c:425 | guest_mask_msi_irq() dereferences the MSI descriptor of a GSI interrupt

Duplicate. `guest_mask_msi_irq()` dereferences `desc->msi_desc` (msi.c:423-426), and `pt_irq_destroy_bind()` calls it for `PT_IRQ_TYPE_MSI` on whatever interrupt the pirq maps to, without checking that it is an MSI (drivers/passthrough/x86/hvm.c:599-614; the bind path is hvm.c:406). The stub domain reaches XEN_DOMCTL_unbind_pt_irq through `XSM_DM_PRIV` and `irq_access_permitted()` (arch/x86/domctl.c:656-673). EXP-U39-04 covers both paths by its title, and XV-016 matched first-wave X44-0147-01 to it. A point for that item: its runs on the shipped hypervisor used only the bind path, which returned -EBUSY. The unbind path doesn't go through `pirq_guest_bind()`, so the open question for a live run is only whether the stub domain passes `irq_access_permitted()` for the device's GSI. Unchanged in dev-qubes and r43.

## X44-0147R-04 | msi.c:363 | the mask-all fallback trusts a MASKALL bit the guest can clear

The defect: when memory decoding of the device is off, `msi_set_mask_bit()` can't write the per-vector mask bit. It falls back to MASKALL, kept on by `host_maskall`, but sets `host_maskall` only if MASKALL is clear in hardware (msi.c:363-372), and `__pci_disable_msix()` does the same (msi.c:1140-1148). MASKALL can be set only because the guest asked for it (`guest_maskall`, msi.c:374-375, 1149-1150), and the guest can withdraw that request: `pci_msi_conf_write_intercept()` takes `guest_maskall` from the written value and forces MASKALL only while `host_maskall` is set (msi.c:1287-1289). So after this sequence the vector Xen reported as masked, or disabled, is live with its old address and data: guest sets MASKALL, decoding goes off, Xen masks or unmaps the vector, decoding comes back on, guest clears MASKALL. That is the case the XSA-237 `host_maskall` logic exists for. EXP-U39's covered-clean.md (line 23) counts `msi_set_mask_bit()` as respecting `host_maskall | guest_maskall`, without this sequence.

Reach: the guest controls MASKALL through the device model, which writes the MSI-X control register through pciback (`allow_interrupt_control` for stub domains). Turning memory decoding off is the open question: pciback in its default mode doesn't pass a guest's memory-enable bit to the device, and the earlier proof msix-host-maskall-leak reached its decoding-off path from dom0 and lists "whether a device model can reach the error path" as not tested. Ways to check are permissive mode, a function reset requested through the device model, or a device's own reset register.

Effect, if reached: interrupts from a vector Xen considers masked or freed. With interrupt remapping on, that gives remapping faults or spurious interrupts in Xen. Without it, the message can land on a vector that now belongs to another device.

What a test should observe: first, whether a stub domain or guest can get memory decoding off at all. Then, with an MSI-X device in a test HVM guest: set MASKALL through the device model, turn decoding off, unmap one pirq, turn decoding on and clear MASKALL. An affected build shows no "cannot disable IRQ ... masking MSI-X" warning, the control register reads MASKALL clear, the freed entry's vector control bit reads 0, and the device's next interrupt on that entry appears as an interrupt-remapping fault in `xl dmesg`. Unchanged in dev-qubes and r43. Earlier records: none for this check. X44-0147-04 and V-016-02 (XV-016) are races on the same fields, a different defect.

## X44-0147R-05 | msi.c:339 | per-device mask state updated under a per-vector lock

Duplicate, and I agree with XV-016's needs-lab. `msi_set_mask_bit()` reads and writes `pdev->msix->host_maskall` and the MSI-X control register while holding only that vector's `desc->lock` (msi.c:322, 338-377), so two vectors of one device race. The `__pci_disable_msix()` side is V-016-02 in R/XV-016/VARIANTS.md. The lead's second case, `setup_msi_irq()` writing back a stale control value (msi.c:507-521), is the same race on the same register.

## X44-0147R-06 | msi.c:1085 | MSI-X enable leaves the MSI descriptor on the list, and restore mixes the two

The defect: `__pci_enable_msix()` disables MSI for an MSI entry that stays on `pdev->msi_list` and stays bound (msi.c:1081-1086; `__pci_disable_msi()` at 1030-1040), then adds an MSI-X entry (msi.c:901). This is the reverse of 87-LOW's case. `pci_restore_msi_state()` assumes one capability type per list. Its only check is an ASSERT (msi.c:1373, compiled out in release builds), and it reads the MSI-X control register and checks memory decoding only when the first entry is MSI-X (msi.c:1380-1393). With the MSI entry first, the MSI-X entry skips that branch. If decoding is off, an unmasked MSI-X vector makes `msi_set_mask_bit()` return false and Xen reaches BUG() (msi.c:1401-1404). If decoding is on, the last write puts the MSI control value, plus MSI-X enable, into the MSI-X control register (msi.c:1422, 1430-1432). That clears MASKALL regardless of `host_maskall`, and MSI stays enabled as well (msi.c:1426).

Reach: a compromised stub domain builds the list with two PHYSDEVOP_map_pirq calls. A guest kernel probably can too, through the stock device model, by enabling MSI-X while MSI is on, as 87-LOW's guest did in the other direction; I didn't check QEMU's code for that. The restore runs when dom0 calls PHYSDEVOP_restore_msi or restore_msi_ext (`XSM_PRIV`, msi.c:1344), for example after S3 resume while the qube holds the device.

Effect: a host crash at resume when decoding is off (the same open question as X44-0147R-04). Otherwise, after resume, the device has MSI and MSI-X both enabled and MASKALL cleared despite `host_maskall`. Debug builds stop at the ASSERT.

What a test should observe: a test HVM guest with a device that has both capabilities enables MSI, then MSI-X without disabling MSI, and `xl debug-keys M` lists an MSI and an MSI-X entry for the device. After dom0 restores the device's MSI state (an S3 cycle of the test host, or the restore call), the MSI-X control register reads enable set and MASKALL clear, and the MSI control register reads enable set. A debug build stops at the ASSERT at msi.c:1373. With decoding off at restore time, a release build stops at the BUG() in `pci_restore_msi_state()`. Unchanged in dev-qubes and r43. Earlier records: none for this direction. 87-LOW's tested fix refuses MSI while MSI-X entries are mapped, which doesn't cover it.

## X44-0147R-07 | msi.c:780 | msix_capability_init() keeps host_maskall set on its early error returns

Duplicate. `msix_capability_init()` sets `host_maskall` (msi.c:775) and returns early on several errors without restoring it (msi.c:780-785 and later). I agree with the earlier verdict: XV-016 matched first-wave X44-0147-05 to EXP-U39-07, proof `proofs/xenproject__xen__msix-host-maskall-leak`. That proof triggered the error from dom0 and lists device-model reach as not tested.

## X44-0147R-08 | msi.c:848 | the PBA end is computed from a count of longs, not bytes

Duplicate. `msix->pba.last` adds `BITS_TO_LONGS(nr_entries) - 1`, a count of longs, to a byte address (msi.c:846-848). A PBA that crosses a page boundary beyond that count leaves its last page out of `mmio_ro_ranges`. EXP-U39-11 (`work/EXP-U39/finding-11`) has it with a patch and rates it low: it needs hardware with such a PBA layout, and the PBA is read-only for software by the specification.
