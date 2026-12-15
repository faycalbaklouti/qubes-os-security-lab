# EXP-U39-ver progress (persisted so a refused/retried turn can resume)

Model for this attempt: anthropic/claude-opus-5-5 (refusal fallback after Fable 5.2 declined).

## Facts established (2026-12-14 ~17:50 UTC)
- Running on aws2 (build host). Deliverable dir on aws: /srv/qubes-lab/runs/completion-20261212/EXP-U39-ver/ (did not exist at 17:50).
- Input copy: /srv/lanes/EXP-U39-ver/u39/ (= aws:/srv/qubes-lab/runs/completion-20261212/EXP-U39/).
- 11 findings. Tagged sec by finder: 01 (VT-d alloc_remap_entry), 02 (MSI->MSI-X mode switch drops mmio_ro_ranges),
  03 (MULTI_MSI pirq>=0 entry_nr=0 #GP), 04 (PT_IRQ_TYPE_MSI on GSI pirq NULL msi_desc), 05 (msixtbl_pt_register NULL msix),
  08 (H3 msi_desc non-RCU free). bug: 06, 07, 09, 10, 11.
- Finder's harness: nested Xen 4.19.6-7 in QEMU q35 + intel-iommu on aws3, XTF PV probe made "stubdomain" via
  xc_domain_set_target(probe -> HVM target). Harness dir /srv/qubes-lab/runs/exp-u39 on aws3 was DELETED by the finder.
- EXP-RULES: DoS-only findings are non-security under the Qubes threat model (03/04/05 -> tracker unless integrity/confidentiality).
- Non-security findings: tracker note only, no queue item (user decision 14 Dec).

## Lab state (aws4, my run dir /srv/qubes-lab/runs/exp-u39-ver)
- 18:05 build.sh launched (nohup, log logs/build-main.log): Qubes 4.19.6-7 debug hv (stock-dbg), src-rel, and 4.19.6 tools+qemu-xen -> builds/dist-419.tar.gz.
- builds/stock-rel-shipped/xen.gz = perf3bm /boot/xen-4.19.6.gz (xen-hypervisor-4.19.6-7.fc41, sha256 03dbf51f24df1985...).
- vm/vmkey copied from XK-e2e; dom0 image to copy: aws4 XK-e2e/vm/base-dom0.qcow2 (staging tools inside; must bake dist-419 like finder's bake419.sh).
- Upstream: local clone /srv/lanes/EXP-U39-ver/work/xen at staging 8deb1ca947a0 (14 Dec 2026).

## Per-finding verification state
- 01 source (staging 8deb1ca947a0): CONFIRMED. vtd/intremap.c:233-268 alloc_remap_entry returns i where ++found==nr (last slot of free run); caller msi_msg_to_remap_entry sets remap_index=index+i for nvec>1 -> writes past run. Only nr>1 (MULTI_MSI). QEMU never uses MULTI_MSI -> needs compromised stubdomain (or dom0). SID verification (set_msi_source_id) always on for PCI devs -> impact = victim device interrupts blocked/cleared (DoS, IRTE integrity), no injection into victim shown.
- 03 source: CONFIRMED. irq.c:2924-2975 allocate_pirq only validates *nr (MULTI_MSI) when pirq<0; pirq>=0 skips it; msi.c:607 only bounds nvec>msi_maxvec; nvec=0 -> alloc_msi_entry(0) -> xmalloc_array(..,0)=ZERO_BLOCK_PTR(-1L) -> INIT_LIST_HEAD writes -> host fault. Stubdomain-only (QEMU never uses MULTI_MSI). Staging map_domain_pirq returns -EEXIST for already-mapped (no guest-chosen-pirq route).
- 04 source: CONFIRMED. x86/hvm.c:290-419 PT_IRQ_TYPE_MSI path never checks irq is MSI; UNMASKED -> guest_mask_msi_irq(desc) derefs NULL msi_desc. Needs GSI pirq not dpci-bound: QEMU binds INTx -> first MSI bind -EBUSY; probe mode 5 unbinds INTx (DM_PRIV domctl) then binds -> stubdomain-only.
- 05 source: CONFIRMED. vmsi.c:616-685 msixtbl_pt_register checks msi_desc only; add_msixtbl_entry vmsi.c:594 derefs pdev->msix->nr_entries (NULL for MSI-only dev). QEMU passes gtable only for MSI-X -> stubdomain-only.
- 08 source: mechanism PRESENT. msi.c:545-567 msi_free_irq list_del+xfree (no RCU); vmsi.c:201-220 msixtbl_addr_to_desc walks pdev->msi_list under msixtbl_rcu_lock only (callers 341,414,519,767). Possibly guest-reachable via QEMU MSI-X disable (unmap) racing guest table reads; finder saw NO stock crash (no pre-fix effect).
- Lab: build DONE 18:08 (stock-dbg 9eecb1caa72c77ef, src-rel 3d8ac217c40c21c1, dist-419.tar.gz has qemu-system-i386/hvmloader/xl/libxenctrl.so.4.19).
- 02 source: CONFIRMED. msi.c:1001-1022 __pci_enable_msi calls __pci_disable_msix(old_desc) without unlinking; _pci_cleanup_msix --used_entries, at 0 removes table+PBA from mmio_ro_ranges while MSI-X descs live. Impact w/ interrupt remapping: writable MSI-X table gives no cross-domain interrupt reach (IRTE SID check), device DMA can already emit MSI writes; impact not demonstrated beyond loss of Xen's write protection.


## Resume 2026-12-14 19:01 UTC (long-lived session, model: see family.note / final report)
- State check 19:05: aws4 run dir /srv/qubes-lab/runs/exp-u39-ver intact (builds stock-dbg, src-rel, stock-rel-shipped, dist-419.tar.gz; vm/base-dom0-419.qcow2 baked; xtf probes built). runs/ EMPTY: no instance was ever started, no qemu named expu39v-* running on aws4, nothing of ours on aws3.
- prep-dom0.log: HVM Linux smoke in the bake VM ended "hvm-linux rc=124" (90 s timeout after "tsc: Fast TSC calibration failed"); needs a longer timeout before it counts as a baseline.
- Deliverable dir on aws still missing at 19:05 (aws boot_id 4dbd51d9-...).
- All 11 finder reports re-read. sec-tagged: 01 02 03 04 05 08. bug-tagged: 06 07 09 10 11.
- Attacker for 01-05 is ONLY the device-model domain (XSM_DM_PRIV: src->target == target) or dom0; HVM/PV guest itself gets -EPERM on PHYSDEVOP_map_pirq for another domid and has no MSI type in physdev_hvm_map_pirq.

## Resume 2026-12-14 19:44 UTC (Opus 5.5 after a Fable 5.2 refusal)
- State check 19:48: aws4 (boot_id f5499e3c-...) run dir intact, runs/ empty, no qemu of ours; aws3 nothing of ours; aws (boot_id 4dbd51d9-...) deliverable dir still missing. No monitor of this lane alive.
- EXP-RULES (qubes-devel steer section): "DoS-only findings are not security under the Qubes threat model unless they cross into another qube's confidentiality or integrity; treat them as non-security."

## Verdicts reached 2026-12-14 ~20:05 UTC (Opus 5.5)
- Dup check: submissions.md, JUDGE-QUEUE, tracker advisories/proofs/docs: 0 hits (work/read-wave-2.txt).
- Staging recheck at 8deb1ca947a0: all decisive lines present (work/staging-recheck.txt).
- Finder logs reviewed (work/finder-log-lines.txt, read-wave-3/4): 01 stock IRTE 0027 SID 0030->0028 (patched intact); 02 rw 0->1 stock, -16 patched;
  03/04/05 stock Panic, patched -33/-22; 08 stock survived 15000 + 2900 cycles (no pre-fix effect); 09 guest B never created, MSI dumps unchanged (not shown live);
  06 MFN0 zeroed stock / kept patched (iommu= option string rejected, build default used); 07 0x4004 + assign -16 stock, clean patched.
- libxc/QEMU never issue MAP_PIRQ_TYPE_MULTI_MSI (only Xen-internal vPCI vmsi.c:958) -> 01/03 need a compromised stubdomain or dom0.
- Models: verifier lane Anthropic (Fable 5.2 + Opus 5.5) + 20 GPT 6.3 Astra turns in attempt 1; finder mostly Gemini (neon 498, carbon 112, Opus 66, Fable 15).
- VERDICTS: 01 02 03 04 05 08 downgraded to bug (DoS-only or impact not shown; EXP-RULES DoS line) -> tracker only. 06 07 09 10 11 bug confirmed in source (+finder live for 06/07) -> tracker only. 0 judge-queue items.
- Live re-run by verifier: not done (no outcome changes routing; lab on aws4 to be removed).
