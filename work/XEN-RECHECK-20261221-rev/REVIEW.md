VERDICT: changes

REVIEW ITEM 1: agree
REVIEW ITEM 2: agree
REVIEW ITEM 3: agree
REVIEW ITEM 4: agree
REVIEW ITEM 5: disagree grade should be sec:mid for EXP-U39-01, 03, and 05 (not sec:low), evidence tier missed live nested Qubes 4.3.2 reproduction of 01/03/05 and non-reproduction (-EBUSY) of 04 in EXP-U39-XEN-FABLE, Qubes patch 0619 does not grant the hypercalls used, and the 8 disparate findings should not be merged under one sec:low entry
REVIEW ITEM 8: agree
REVIEW ITEM 9: agree
REVIEW ITEM 11: agree
REVIEW ITEM 17: agree
REVIEW ITEM 18: agree
REVIEW ITEM 19: agree
REVIEW ITEM 26: disagree R4.3 status is n/a (not fixed -> n/a): Xen 4.19 domain_alloc_permrefs() does not take conn or handle DOMID_ANY/conn->domain->features; only R4.4 (4.22.0-1) and upstream 4.22/staging are affected
REVIEW ITEM 33: agree
REVIEW ITEM 34: agree
REVIEW ITEM 38: agree
REVIEW ITEM 39: agree
REVIEW ITEM 40: agree
REVIEW ITEM 43: agree
REVIEW ITEM 45: agree
REVIEW ITEM 46: agree
REVIEW ITEM 47: disagree R4.3 and R4.4 status should be not fixed (not n/a): CONFIG_XEN_PRIVCMD=m ships unfixed in R4.3 (6.18.68-1, 7.3.9-1, 6.12.122-1) and R4.4 (7.3.9) PVH/HVM qube kernels, though PV dom0 and PV stub domains return early in privcmd_close(); grade bug:low agreed
REVIEW ITEM 48: disagree R4.3 and R4.4 status should be not fixed (not n/a): CONFIG_XEN_PRIVCMD=m ships unfixed in R4.3 and R4.4 kernels and privcmd_ioctl_mmap_resource() omits VMA bounds checks in both PVH/HVM qube and PV dom0 paths; grade bug:low agreed
REVIEW ITEM 52: agree
REVIEW ITEM 54: disagree upstream, R4.3, and R4.4 status should be fixed partly (not none / not fixed): Advisory 39 xen-pciback negative offsets are fixed by XSA-545 (CVE-2026-145924) and Advisory 48 patch 0006 (gntdev map deadlock) is fixed by 7620a997e485, both present in mainline 7.4 and shipped R4.3/R4.4 kernels (6.18.68-1, 7.3.9-1, 6.12.122-1); scsiback belongs to Advisory 31, not 28/39/48; msg00938 follows up 7620a997e485 rather than Advisory 28
REVIEW ITEM 55: agree
REVIEW ITEM 56: agree
REVIEW ITEM 60: disagree R4.4 status should be fixed partly (not fixed -> fixed partly): qubes-vmm-xen-stubdom-linux main (4.4.0, commit 33cfacf) ships QEMU 11.1.3 (which includes the upstream 9.1-11.1 fixes from Advisories 38 and 46) and qubes-gui-agent-xen-hvm-stubdom main (4.4.0, commits e859d11/766724f) fixes the GUI grant-page leak; only Qubes-specific and still-unfixed QEMU bugs remain on R4.4

# Independent Review of XEN-RECHECK-20261221

Reviewed 27 items against primary upstream and Qubes sources on 21 December 2026: all 17 Step 1 items (every `sec:high` and `sec:mid` item plus stub-domain items 3 and 5) and 10 remaining items sampled with `shuf -n 10 --random-source=<(yes RECHECK)` from the 44 other item numbers (`26, 43, 45, 46, 47, 48, 52, 54, 56, 60`). Also audited the inventory against `inputs.txt`, `docs/submissions.md`, and tracker advisories and proof folders.

## Sources Checked Independently

- Upstream `xen.git` (`https://xenbits.xen.org/git-http/xen.git`): `staging`/`master` `4d908c5e` (18 Dec), `stable-4.19` `f671f965`, `stable-4.20` `fd2ecf4e`, `stable-4.21` `5304bfb1`, `stable-4.22` `59e7e391`, and tags `RELEASE-4.19.6`, `RELEASE-4.22.0`, `RELEASE-4.22.1`.
- `QubesOS/xen` `dev-qubes` (`/srv/qubes-lab/repos/xen` on `aws`, `119f9b8f47`).
- Upstream Linux: mainline `87b69755cf` (v7.4), `gregkh/linux` `linux-6.18.y` `a3c82e3f` (6.18.68), `linux-6.12.y` `d55bde46` (6.12.122), `linux-7.3.y` `d88db0af` (7.3.9), and `xen/tip.git` `linux-next` `ba922dced`.
- Qubes packaging repositories (fresh clones from GitHub): `qubes-vmm-xen` `release4.3` `60777e8` (`4.19.6-9`, 84 `Patch[0-9]+` entries) and `main` `9b0525d` (`4.22.0-1`, 64 `Patch[0-9]+` entries); `qubes-linux-kernel` `main` `869282a` (`7.3.9-1`), `stable-6.18` `bca48be` (`6.18.68-1`), `stable-6.12` `5c1ab40` (`6.12.122-1`); `qubes-vmm-xen-stubdom-linux` `release4.3` `45b6b86` (`4.3.4`, QEMU `9.0.2`, Linux `6.6.44`) and `main` `33cfacf` (`4.4.0`, QEMU `11.1.3`, Linux `6.18.62`); `qubes-vmm-xen-windows-pvdrivers` (`4.2.1`, `b3a10ee`); `qubes-gui-agent-xen-hvm-stubdom` (`9c7c030`, `4.4.0`); `qubes-secpack` (`QSB-123, 125, 126, 129, 130, 131, 132`).
- Qubes R4.3 yum repositories (`yum.qubes-os.org/r4.3/{current,current-testing,security-testing}/dom0/fc41/rpm/`): `current` has `xen-hypervisor-4.19.6-9`, `kernel-6.18.68-1`, `kernel-latest-7.3.9-1`, `kernel-612-6.12.122-1`, `xen-hvm-stubdom-linux-4.3.4-1`, `qubes-windows-tools-4.2.2-1`; `current-testing` adds `qubes-windows-tools-4.3.0-1`; `security-testing` has nothing newer for Xen or kernels.
- Upstream Windows PV drivers (`xenvbd` `df4cd2c`, `xenvif` `c042e3b`, `xenbus` `2c88bee`) and upstream QEMU tag `v11.1.3` (`34105b228c52`).
- `xenbits.xen.org/xsa/xsa.json` (newest: XSA-552, 15 Dec), `xenbits.xen.org/xsa/advisory-545.txt`, `qubes-os.org/security/xsa/`, `lists.xenproject.org/archives/html/{xen-devel,win-pv-devel}/2026-12/`, and `lore.kernel.org` (returned HTTP 403/bot challenge to automated fetches).
- Tracker `/srv/qubes-lab/tracker`, GitHub snapshot (`GITHUB-SNAPSHOT`), and lane records (`EXP-U39`, `EXP-U39-ver`, `EXP-U39-XEN-FABLE`) on `aws`.

## Step 1: Detailed Verification

### Item 1 (`agree`)
- **Upstream:** Confirmed unfixed in `staging` `4d908c5e`, `stable-4.19` `f671f965`, `stable-4.20` `fd2ecf4e`, and `stable-4.22` `59e7e391`. `hvm_add_ioreq_gfn()` (`xen/arch/x86/hvm/ioreq.c:187-203` on staging/4.22, `184-200` on 4.19, `186-202` on 4.20) calls `p2m_add_page()` without checking whether the page is still allocated, and `ioreq_server_get_info()` (`xen/common/ioreq.c:745-790`) still maps legacy pages on an enabled server. Confirmed `1c07278d90` only rejects `is_special_page(page)` in `guest_remove_page()` (`xen/common/memory.c:506`) and `fefe9682f9` only adds checks in `ioreq_send()`/`emulate.c`. No XSA up to XSA-552; no replies to `xen-devel` `msg00877`.
- **R4.3 / R4.4:** Confirmed `not fixed` in both `qubes-vmm-xen` `release4.3` (`4.19.6-9`) and `main` (`4.22.0-1`); neither carries an ioreq patch. `qubes-issues#11325` is open with 0 comments.
- **Grade:** `sec:high` agreed. Under the Qubes threat model, a compromised device-model stub domain (`sys-net-dm`, `sys-usb-dm` in default installs) is untrusted relative to Xen and other domains; cross-qube memory read/write (`sys-usb` -> `sys-net`) was demonstrated live in nested Qubes OS 4.3.2.

### Item 2 (`agree`)
- **Upstream:** Confirmed unfixed in `staging`, `stable-4.19`, `stable-4.20`, and `stable-4.22`. In `xen/common/ioreq.c:467-480`, `ioreq_server_alloc_pages()` unconditionally calls `ioreq_server_free_mfn(s, false)` when `ioreq_server_alloc_mfn(s, false)` returns `-EPERM` (`266-277`) on an already-mapped legacy guest GFN, dropping the allocation and type references (`309-324`) while the GFN remains mapped in the target P2M. No XSA.
- **R4.3 / R4.4:** Confirmed `not fixed` in `4.19.6-9` and `4.22.0-1`.
- **Grade:** `sec:high` agreed. Proof `xenproject__xen__ioreq-alloc-pages-free-gfn` confirms target page count drops `32752 -> 32751` while `GFN 0xfeff0` stays `HVMMEM_ram_rw` on nested upstream Xen release and debug builds; same cross-domain page-reuse primitive as Item 1 via an independent error path.

### Item 3 (`agree` — Qubes libxl mitigation confirmed from patch code)
- **Upstream:** Confirmed unfixed in `staging` `4d908c5e`, `stable-4.22` `59e7e391`, and `stable-4.19` `f671f965`. `do_release()` (`tools/xenstored/domain.c:1263-1280` on staging/4.22; `1104-1121` on 4.19) still calls `talloc_free(domain->conn)` rather than `talloc_unlink()`, and `domain_conn_reset()` (`1065-1078` / `923-936`) still calls `talloc_free(conn->in)` without clearing `conn->in`. No XSA; `xen-devel` thread `msg00908` has only our `msg00919` follow-up.
- **R4.3 / R4.4:** Confirmed `not fixed` in xenstored (`xen-runtime-4.19.6-9` and `main` `4.22.0-1` carry no xenstored patches, and `xen.spec.in` ships C `xenstored`).
- **Verification of Qubes libxl patch mitigation from patch code (R4.3 and R4.4):** Confirmed that Qubes's libxl patches stop the `XS_RELEASE -> XS_INTRODUCE` chain before `XS_INTRODUCE` on default R4.3 and R4.4:
  1. On default Qubes HVM qubes (`sys-net`, `sys-usb`, HVM qubes), Linux stub domains are used. Patch `0612-libxl-Properly-suspend-stubdomains.patch` on `release4.3` (`0610-libxl-Properly-suspend-stubdomains.patch` on `main`, identical logic in `QubesOS/xen` `dev-qubes`) changes `libxl__domain_suspend_init()` to allocate `dsps->dm_dsps` whenever `type == LIBXL_DOMAIN_TYPE_HVM && libxl__stubdomain_is_linux_running(gc, domid)` and changes `libxl__domain_suspend_device_model()` (`case LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN`) to suspend the stubdomain via `domain_suspend_callback_common(egc, dm_dsps)` instead of calling `libxl__qmp_suspend_save(egc, dsps)`. Therefore `LIBXL_DEVICE_MODEL_SAVE_FILE.<domid>` (`/var/lib/xen/qemu-save.<domid>`) is never created.
  2. For non-default Mini-OS stub domains on R4.3 (`linux-stubdom=0`; `QEMU_XEN_TRADITIONAL` is removed altogether in Xen 4.22 / R4.4), patches `1003-libxl-do-not-start-qemu-in-dom0-if-possible.patch` (`else num_console = 1`, dropping `STUBDOM_CONSOLE_SAVE`) and `0618-libxl-do-not-start-qemu-in-dom0-just-for-extra-conso.patch` (`0616` on `main`, removing `1 ||` from `need_qemu`) likewise prevent the save console and dom0 QEMU backend from being set up.
  3. During `do_domain_soft_reset()` (`tools/libs/light/libxl_create.c`), `soft_reset_dm_suspended()` (`2310-2334` on 4.19) still calls `xs_release_domain(CTX->xsh, cdcs->dcs.domid)` (corrupting the `talloc` reference count while the stub domain still exists), then invokes `libxl__domain_destroy(egc, &srs->dds)` (`libxl_domain.c:1078-1098`), which destroys the stub domain (`dds->stubdom.soft_reset = false`) while only soft-resetting the target domain (`dds->domain.soft_reset = true` -> `xc_domain_soft_reset`, leaving `G->conn` alive). Because the stub domain dies while `G->conn` is still valid, `destroy_conn()` -> `talloc_unlink(S->conn, G->conn)` (`tools/xenstored/talloc.c:322-353`) sees `talloc_unreference` fail and `talloc_parent_chunk(G->conn) != S->conn`, returning `-1` without UAF.
  4. When both destroy callbacks complete, `domain_soft_reset_cb()` (`libxl_create.c:2190-2199` on 4.19; `2168-2177` on 4.22) unconditionally runs `rename(savefile, restorefile)` for `LIBXL_DOMAIN_TYPE_HVM`, fails with `ENOENT`, and exits through `domcreate_complete()` before `initiate_domain_create()` -> `xs_introduce_domain()` -> `domain_conn_reset()`. No other `qubes-vmm-xen` patch alters `domain_soft_reset_cb()`. Reaching the UAF on default Qubes therefore requires a concurrent external destroy of the target guest before the stub domain dies or a failed stub-domain teardown.
- **Grade:** `sec:low` agreed for Qubes OS (while remaining a genuine high-impact upstream bug). Note the exact patch numbering difference (`0612`/`0618`/`1003` on `release4.3`, `0610`/`0616`/`1003` on `main`).

### Item 4 (`agree`)
- **Upstream:** Confirmed unfixed in `staging` `4d908c5e`, `stable-4.19`, `stable-4.20`, and `stable-4.22`. `pt_irq_create_bind()` (`xen/drivers/passthrough/x86/hvm.c:422-462`) stores `pt_irq_bind->u.pci.device` and `u.pci.intx` unchecked; `__hvm_pci_intx_deassert()` (`xen/arch/x86/hvm/irq.c:126-150`) guards them only with `ASSERT((device <= 31) && (intx <= 3))` before `__test_and_clear_bit(device*4 + intx, &hvm_irq->pci_intx.i)`. Confirmed `57ae365314` (3 Dec) only folds XSM hooks. No replies to `xen-devel` `msg00879`.
- **R4.3 / R4.4:** Confirmed `not fixed` in `4.19.6-9` and `4.22.0-1`.
- **Grade:** `sec:mid` agreed (compromised stub domain of default PCI-passthrough HVM qube corrupts Xen memory and crashes release Xen; no escalation shown).

### Item 5 (`disagree`)
- **Upstream:** Confirmed all 8 findings (`EXP-U39` `01, 03, 04, 05, 06, 07, 10, 11`) remain unfixed in Xen `staging` `4d908c5e`, `stable-4.19`, `stable-4.20`, and `stable-4.22` (the recheck left `04`–`07`, `10`, and `11` unread; all 8 were verified in `staging` source here):
  - `01`: `alloc_remap_entry()` (`xen/drivers/passthrough/vtd/intremap.c:233-268`) still returns `i` (the last index of the free run) instead of `i - nr + 1`, so `msi_msg_to_remap_entry()` (`539-541`) assigns `index + 0 .. index + nr - 1` and overwrites up to `nr - 1` live IRTEs beyond the free run.
  - `03`: `allocate_pirq()` (`xen/arch/x86/irq.c:2924-2969`) still validates `MAP_PIRQ_TYPE_MULTI_MSI` `*nr` only inside `if ( pirq < 0 )`. Commit `3b5ad9ef` (10 Dec) only changes `map_domain_pirq()` to return `-EEXIST` on already-mapped pirqs.
  - `04`: `pt_irq_create_bind()` (`xen/drivers/passthrough/x86/hvm.c:355-419`) and `pt_irq_destroy_bind()` (`615-623`) still pass a GSI pirq's `desc` to `guest_mask_msi_irq()` / `hvm_migrate_pirq()` without checking `desc->msi_desc`.
  - `05`: `msixtbl_pt_register()` (`xen/arch/x86/hvm/vmsi.c:616-660`) still dereferences `pdev->msix` without a NULL check, and `msixtbl_pt_unregister()` (`687-715`) still decrements `entry->refcnt` on unbind regardless of `gtable`.
  - `06`: `intel_iommu_quarantine_init()` (`xen/drivers/passthrough/vtd/iommu.c:3154-3175`) and `amd_iommu_quarantine_init()` (`xen/drivers/passthrough/amd/iommu_map.c:829-850`) still call `clear_domain_page(pdev->arch.leaf_mfn)` on re-entry when `pgd_maddr`/`root_table` is non-NULL even if `scratch_page == false` (where `leaf_mfn` is 0 for RMRR/IVMD devices under `CONFIG_IOMMU_QUARANTINE_BASIC=y`). Commit `6002a246` (15 Dec) touches AMD alias flags, not quarantine.
  - `07` & `11`: `msix_capability_init()` (`xen/arch/x86/msi.c:751-987`) still leaks `msix->host_maskall = 1` on early error returns (`853-883`) and still computes `msix->pba.last = PFN_DOWN(pba_paddr + BITS_TO_LONGS(msix->nr_entries) - 1)` without `* sizeof(unsigned long)` (`846-847`).
  - `10`: `pci_clean_dpci_irq()` (`xen/drivers/passthrough/x86/hvm.c:1025-1045`) still zeroes `pirq_dpci->flags` before returning `-ERESTART` when `pt_pirq_softirq_active()`, and `free_hvm_irq_dpci()` (`159-162`) only calls `xfree(dpci)` without freeing `girq` entries.
- **R4.3 / R4.4:** Confirmed `not fixed` in `4.19.6-9` and `4.22.0-1`.
- **Reasons for disagreement:**
  1. **Grade (`sec:low` -> `sec:mid` for `01, 03, 05`; `sec:low` for `04, 07, 11`; `bug:mid` or `bug:low` for `06`; `bug:low` for `10`) and improper merge:** Under the recheck's own rubric (`sec:mid`: whole host crashes/hangs from a default-config stub domain, or Xen memory corruption without demonstrated escalation — the exact basis on which Item 4 `bind_pt_irq` is graded `sec:mid`), **EXP-U39-01** (compromised stub domain of default `sys-net`/`sys-usb` on Intel VT-d overwrites live Dom0 / cross-qube hardware IRTEs), **EXP-U39-03** (compromised stub domain crashes release Xen with `#GP`), and **EXP-U39-05** (compromised stub domain crashes release Xen with `FATAL PAGE FAULT` when an MSI-only PCI device is assigned and `msixtbl_init()` ran) are **`sec:mid`**, not `sec:low`. Conversely, **EXP-U39-04** returned `-EBUSY` on shipped Qubes OS 4.3.2 when `xen-pciback` still held the GSI bound (`sec:low` on Qubes, `sec:mid` upstream), and **EXP-U39-06** has no untrusted attacker (normal dom0 qube stop/restart zeroes physical MFN 0 on RMRR/IVMD systems -> `bug:mid`/`bug:low`). Merging all 8 under one `sec:low` line hides three live-proven `sec:mid` bugs.
  2. **Evidence tier error:** The recheck states only the finder's non-Qubes nested Xen lab ran and *"The verifier re-read the source and logs only."* In fact, `EXP-U39-XEN-FABLE` (`CLASSIFY.md`) ran a three-arm live test on **shipped Qubes OS 4.3.2 (`xen-hypervisor-4.19.6-7.fc41`, `rpm -V` clean)** in nested KVM with emulated VT-d and reproduced `01` (Dom0 AHCI IRTE overwritten), `03` (`GENERAL PROTECTION FAULT`), and `05` (`FATAL PAGE FAULT`), while recording that `04` did not reproduce there (`-EBUSY` twice).
  3. **Factual error on Qubes patch `0619`:** The recheck claims Qubes patch `0619` grants the stub domain's interrupt-control access used here. Reading `0619-libxl-Allow-stubdomain-to-control-interupts-of-PCI-d.patch` (`0617` on `main`) shows it only writes the BDF to `xen-pciback` sysfs (`allow_interrupt_control` / `allow_msi_enable`) for PCI config-space writes. The hypercalls triggering `01`, `03`, `04`, and `05` (`PHYSDEVOP_map_pirq` and `XEN_DOMCTL_bind_pt_irq`) are permitted to `XSM_DM_PRIV` by upstream Xen itself.

### Item 8 (`agree`)
- **Upstream:** Confirmed unfixed in `staging`, `stable-4.19`, `stable-4.20`, and `stable-4.22`. `vpic_ioport_read()` (`xen/arch/x86/hvm/vpic.c:334-346`) clears `vpic->poll = 0` outside the lock before calling `vpic_intack()` (`159-184`), which has `BUG_ON(irq < 0)` at lines 169 and 176. No XSA.
- **R4.3 / R4.4:** Confirmed `not fixed` in `4.19.6-9` and `4.22.0-1`.
- **Grade:** `sec:mid` agreed (any default 2-vCPU HVM qube such as `sys-net`/`sys-usb` crashes release Xen; availability only).

### Item 9 (`agree`)
- **Upstream:** Confirmed unfixed in `staging`, `stable-4.19`, `stable-4.20`, and `stable-4.22`. `stime2tsc()` (`xen/arch/x86/time.c:1179-1199` on staging/4.22; `1153-1167` on 4.19; `1177-1191` on 4.20) calls `scale_delta(stime_delta, &sys_to_tsc)` unclamped, and `VCPUOP_set_singleshot_timer` (`xen/common/domain.c:2263-2288`) imposes no upper bound on `set.timeout_abs_ns`. No XSA.
- **R4.3 / R4.4:** Confirmed `not fixed` in `4.19.6-9` and `4.22.0-1`.
- **Grade:** `sec:mid` agreed (any PV/PVH/HVM qube hangs a host CPU permanently on default TSC-deadline hosts; availability only).

### Item 11 (`agree`)
- **Upstream:** Confirmed unfixed in `staging`, `stable-4.19`, `stable-4.20`, and `stable-4.22`. `msixtbl_addr_to_desc()` (`xen/arch/x86/hvm/vmsi.c:201-222`) walks `entry->pdev->msi_list` with non-RCU `list_for_each_entry()` under `rcu_read_lock(&msixtbl_rcu_lock)` only, while `msi_free_irq()` (`xen/arch/x86/msi.c:545-567`) calls `list_del(&entry->list); xfree(entry);`. No XSA.
- **R4.3 / R4.4:** Confirmed `not fixed` in `4.19.6-9` and `4.22.0-1`.
- **Grade:** `sec:mid` agreed. Confirmed 3 of 3 live nested Qubes OS 4.3.2 crashes on shipped `xen-hypervisor-4.19.6-7` from default `sys-net`/`sys-usb` (`advisory 85` and `EXP-U39-XEN-FABLE/CLASSIFY.md`), with RCU test build clean for 1,200 s; only a host crash was shown.

### Item 17 (`agree`)
- **Upstream:** Confirmed fixed by XSA-549 (CVE-2026-142566): `0822fd6794` (`staging`), `37d0932fff` (`stable-4.19`), `88a0232594` (`stable-4.20`), `7d42037581` (`stable-4.22`). Read the diff in `xen/arch/x86/hvm/intercept.c`: `hvm_mmio_accept()` now returns `false` on a failed last-byte check instead of calling `domain_crash()` and returning `1`.
- **R4.3 / R4.4:** Confirmed `not fixed` in `4.19.6-9` and `4.22.0-1`; confirmed `qubes-os.org/security/xsa/` lists `XSA-549: No`.
- **Grade:** `sec:mid` agreed (default HVM qubes can crash release Xen; availability only).

### Item 18 (`agree`)
- **Upstream:** Confirmed fixed by XSA-552 (CVE-2026-142569): `0f55dac2b9` and `63ff34b475` on `staging`; `b9ac2a99` and `f671f965a5` on `stable-4.19`; `630bc639` and `fd2ecf4e2b` on `stable-4.20`; `a00279bc19` and `59e7e39179` on `stable-4.22`. Verified both commits restrict physical area registration to `v == current`, pause remote vCPUs in `update_vcpu_time_handle()`, and restrict `force_update_vcpu_system_time()` to `v == current`.
- **R4.3 / R4.4:** Confirmed R4.3 `fixed` via `0513-xsa552-4.19-1.patch` and `0514-xsa552-4.19-2.patch` in `xen-hypervisor-4.19.6-9` (shipped in R4.3 `current`, QSB-131); confirmed R4.4 `main` (`4.22.0-1`) `not fixed`.
- **Grade:** `sec:high` agreed (QSB-131, any 2-vCPU qube, stale-mapping write in Xen).

### Item 19 (`agree`)
- **Upstream:** Confirmed fixed by XSA-543 (CVE-2026-142564): `a1bb3efd` on `staging`, `e1ceabe1` on `stable-4.19`, `0dba024b` on `stable-4.22`. Read `xen/arch/x86/hvm/grant_table.c`: `replace_grant_p2m_mapping()` now requires `type == exp_type`.
- **R4.3 / R4.4:** Confirmed R4.3 `fixed` via `0510-xsa543.patch` in `4.19.6-7` (QSB-126, and `4.19.6-9` in `current`); confirmed R4.4 `main` (`4.22.0-1`) `not fixed`.
- **Grade:** `sec:high` agreed (QSB-126, HVM/PVH cross-domain/dom0 compromise).

### Item 33 (`agree`)
- **Upstream:** Confirmed fixed by XSA-537 (`1de334a3ef` staging, `1d21dcd6` stable-4.19, `c8c65e20` stable-4.22: unconditional `iommu_iotlb_flush_all()` in `xenmem_add_to_physmap()`) and XSA-538 (`366ad1900b` staging, `4e9fe5af` stable-4.19, `55c8f43c` stable-4.22: GFN upper-bits check in `p2m_pt_set_entry()`).
- **R4.3 / R4.4:** Confirmed R4.3 `fixed` via `0511-xsa537.patch` and `0512-xsa538.patch` in `4.19.6-8` (QSB-130) and `4.19.6-9` (`current`); confirmed `qubes-os.org/security/xsa/` rates XSA-534 and XSA-540 `No`; confirmed R4.4 `main` (`4.22.0-1`) lacks both. Note: XSA-538 also has a bare-metal AMD Zen 5 check (`QubesOS__qubes-vmm-xen__4.19.6-9-amd-zen5-svm-npt`).
- **Grade:** `sec:high` agreed for XSA-537/538 (QSB-130). Note in Step 3 that XSA-534/540 should be separated from this `sec:high | R4.3 fixed` row.

### Item 34 (`agree`)
- **Upstream:** Confirmed `RELEASE-4.22.0` lacks XSA-524 (`dt_alloc_size` spare DTE), XSA-525 (`tsa_fill_calculations`), and XSA-535 (`guest_remove_page` / `p2m` flush ordering), all present in `RELEASE-4.22.1`, and lacks XSA-543, 537, 538, and 552, all present in `stable-4.22`. Confirmed against `qubes-os.org/security/xsa/` that these 7 are the exact Xen hypervisor XSAs published after `RELEASE-4.22.0` rated `Yes` for Qubes (XSA-523 is already carried on `main` as `0501`/`0502`).
- **R4.3 / R4.4:** Confirmed R4.3 carries `0503`–`0514` (`n/a` for this R4.4 gap) and `qubes-vmm-xen` `main` `9b0525d` (`4.22.0-1`) carries only `0500-xsa515.patch` and `0501`/`0502` (XSA-523).
- **Grade:** `sec:mid` agreed (high-impact XSAs, unreleased development builds only).

### Item 38 (`agree`)
- **Upstream / Qubes:** Confirmed `qubes-vmm-xen#231` (adds `0631-libxl-add-and-remove-the-stubdomain-s-vif-on-NIC-hot.patch` targeting `main`) and `qubes-vmm-xen-stubdom-linux#78` are open with 0 comments/reviews; `qubes-core-admin#1029` (tests) and `#1044` (draft) match the recorded maintainer replies on 16–17 Dec; neither `release4.3` nor `main` carries the fix.
- **Grade:** `sec:mid` agreed (live bare-metal Qubes OS 4.3.2 proof showing emulated-NIC traffic keeps routing through a detached net qube; `#6829` is labelled `security`).

### Item 39 (`agree`)
- **Upstream:** Confirmed fixed by XSA-544 (`9a4a429a96` mainline, `2f5d0c6f88` 6.18.y, `fe8d74082f` 6.12.y). Verified directly in source that both XSA-544 patches (`drivers/xen/events/events_base.c` `put_device(&dev->dev)` and `drivers/block/xen-blkback/xenbus.c` `device_ref`) are present in mainline `7.4`, `linux-6.18.y` (`6.18.68`), `linux-6.12.y` (`6.12.122`), and `linux-7.3.y` (`7.3.9`, which the recheck could not fetch).
- **R4.3 / R4.4:** Confirmed `qubes-linux-kernel` reverted its out-of-tree XSA-544 patches on `main` (`18a5b15`), `stable-6.18` (`3c5360d`), and `stable-6.12` (`7a05b74`) when updating to `7.3.9`, `6.18.68`, and `6.12.122` ("Already included upstream"), and R4.3 `current` ships `6.18.68-1`, `7.3.9-1`, and `6.12.122-1` (QSB-129 shipped `6.18.66-2`, `7.3.7-2`, `6.12.120-2`).
- **Grade:** `sec:high` agreed (qube -> dom0 kernel UAF, QSB-129).

### Item 40 (`agree`)
- **Upstream:** Confirmed fixed by XSA-546 (`eefd1a5218` mainline, `9d9c2bcfca` 6.18.y, `74f80df37c` 6.12.y). Verified `fe_mcast_lock` is present in `drivers/net/xen-netback/{common.h,interface.c}` across mainline `7.4`, `6.18.68`, `6.12.122`, and `7.3.9`.
- **R4.3 / R4.4:** Confirmed `qubes-linux-kernel` reverted `xsa546-linux.patch` upon moving to `6.18.68`/`6.12.122`/`7.3.9`, and R4.3 `current` ships all three (QSB-129).
- **Grade:** `sec:mid` agreed (AppVM -> `sys-firewall` kernel UAF/list corruption with only panics shown and no dom0/Xen impact, matching Advisory 06 `MEDIUM`). Correction to the recheck's rationale text: `sys-firewall` is *not* an untrusted qube relative to its client AppVMs (compromising `sys-firewall` crosses a real Qubes security boundary, which is why Qubes issued QSB-129); it sits at `sec:mid` rather than `sec:high` because it stops at a net qube and only panics were demonstrated.

### Item 55 (`agree`)
- **Upstream:** Confirmed `xenvbd` master `df4cd2c` (11 Nov) has no newer commit; `FrontendReadDiskInfo()` (`src/xenvbd/frontend.c:866-897`) still re-reads `"sector-size"` live and updates `DiskInfo->SectorSize`/`SectorShift` used in `ring.c:736-753`. No reply to `win-pv-devel` `msg00083`.
- **R4.3 / R4.4:** Confirmed `not fixed`: `qubes-vmm-xen-windows-pvdrivers` (`release4.3`/`main`) pins `xenvbd` at `db1af4de` (affected), and `qubes-issues#11420` is open with 0 comments. Minor repo note: `qubes-windows-tools-4.3.0-1` is in R4.3 `current-testing`, while R4.3 `current` ships `4.2.2-1` (both affected).
- **Grade:** `sec:mid` agreed (live bare-metal cross-qube memory leak from Windows qube to attached non-dom0 block backend, lowered for opt-in Windows + attached-disk precondition).

## Step 2: Detailed Verification of 10 Sampled Items

Sampling command run on the 44 remaining item numbers in ascending order: `shuf -n 10 --random-source=<(yes RECHECK)` yielded `[60, 48, 43, 56, 54, 52, 45, 47, 46, 26]` (sorted: `26, 43, 45, 46, 47, 48, 52, 54, 56, 60`).

### Item 26 (`disagree`)
- **Upstream:** Confirmed unfixed on `staging` `4d908c5e` and `stable-4.22` `59e7e391`: `domain_alloc_permrefs()` (`tools/xenstored/domain.c:1774-1799`) still dereferences `conn->domain->features` on `domid == DOMID_ANY` without checking `conn->domain`. No replies to `xen-devel` `msg00883`.
- **R4.3 / R4.4 (disagreement):** The recheck marks `R4.3 not fixed` (`4.19.6-9`), which is **wrong**. Checking `origin/stable-4.19:tools/xenstored/domain.c:1334-1352` (as well as `stable-4.20:1334` and `stable-4.21:1515`) shows `domain_alloc_permrefs(struct node_perms *perms)` does not even take `conn` and contains no `DOMID_ANY` or `conn->domain->features` handling. Qubes R4.3 (`4.19.6-9`) is **`n/a`** (not affected); only R4.4 (`4.22.0-1`, `not fixed`) and upstream 4.22/staging are affected.
- **Grade:** `bug:low` agreed (dom0 root socket client only).

### Item 43 (`agree`)
- **Upstream:** Confirmed unfixed across mainline `7.4`, `xen-tip` `linux-next`, `6.18.68`, `6.12.122`, and `7.3.9`: `xenvif_skb_zerocopy_complete()` (`drivers/net/xen-netback/interface.c:59-68`) still calls `atomic_dec(&queue->inflight_packets)` followed by `wake_up(&queue->dealloc_wq)` without RCU.
- **R4.3 / R4.4:** Confirmed `not fixed` in `6.18.68-1` and `7.3.9`.
- **Grade:** `sec:low` agreed. Both proof READMEs (`torvalds__linux__xen-netback-zerocopy-teardown` and `-6.12`) confirm unmodified code never crashed; triggering the panic required an injected 300 ms delay plus a non-default inter-qube forwarding rule (or bridged vifs on 6.12).

### Item 45 (`agree`)
- **Upstream:** Confirmed unfixed across mainline `7.4`, `xen-tip`, `6.18.68`, `6.12.122`, and `7.3.9`: `talk_to_blkback()` (`drivers/block/xen-blkfront.c:1772-1804`) lacks a closed-device guard and `blkfront_connect()` (`2322-2355`) lacks a `BLKIF_STATE_ERROR` case. No replies to `xen-devel` `msg00904`–`msg00906`.
- **R4.3 / R4.4:** Confirmed `not fixed` in `6.18.68-1` and `7.3.9`.
- **Grade:** `sec:low` agreed (availability crash of a qube attaching a block device from a non-dom0 backend qube).

### Item 46 (`agree`)
- **Upstream:** Confirmed unfixed across mainline `7.4`, `xen-tip`, `6.18.68`, `6.12.122`, and `7.3.9`: `xen_blkif_alloc_rings()` (`drivers/block/xen-blkback/xenbus.c:131-167`) still sets `ring->active = true` at line 163 before ring setup. No replies to `xen-devel` `msg00907`.
- **R4.3 / R4.4:** Confirmed `not fixed` in `6.18.68-1` and `7.3.9`; verified `qubes-linux-kernel` sets `CONFIG_PANIC_ON_OOPS=y`, not `panic_on_warn`.
- **Grade:** `bug:low` agreed (only a kernel `WARNING` splat and taint in dom0).

### Item 47 (`disagree`)
- **Upstream:** Confirmed unfixed across mainline `7.4`, `xen-tip`, `6.18.68`, `6.12.122`, and `7.3.9`: `privcmd_vm_ops` (`drivers/xen/privcmd.c:1642-1646`) still lacks `.mremap` and `.open`. No list replies to `xen-devel` `msg00921`.
- **R4.3 / R4.4 (disagreement):** The recheck marks `R4.3 n/a | R4.4 n/a`, citing "Qubes OS not affected". While `privcmd_close()` (`privcmd.c:1615`) returns early on PV domains (so PV dom0 and PV stub domains are unaffected), `qubes-linux-kernel` builds `CONFIG_XEN_PRIVCMD=m` in both `stable-6.18` (`6.18.68-1`) and `main` (`7.3.9`), and Qubes's default AppVMs are PVH (`!xen_pv_domain()`). Indeed, RFC `msg00921` itself reproduced the crash in a PVH domU on bare-metal Qubes OS 4.3.2. Consistent with Items 49 and 51 (also same-domain local `qubes`-group `/dev/xen/*` bugs in shipped kernels marked `not fixed`), R4.3 and R4.4 status should be **`not fixed`** (present in PVH/HVM qube kernels; PV dom0/stubdom unaffected).
- **Grade:** `bug:low` agreed (same-domain local `qubes`-group access only; Qubes does not rely on PVH guest kernel lockdown).

### Item 48 (`disagree`)
- **Upstream:** Confirmed unfixed across mainline `7.4`, `xen-tip`, `6.18.68`, `6.12.122`, and `7.3.9`: `privcmd_ioctl_mmap_resource()` (`drivers/xen/privcmd.c:785-855`) still checks only `!vma || vma->vm_ops != &privcmd_vm_ops`. No list replies to `xen-devel` `msg00922`.
- **R4.3 / R4.4 (disagreement):** The recheck marks `R4.3 n/a | R4.4 n/a`, which contradicts both the kernel code and Advisory 28 itself. `CONFIG_XEN_PRIVCMD=m` ships in both R4.3 and R4.4 kernels; not only are PVH/HVM qube kernels exposed to the `alloc_empty_pages()` / `privcmd_close()` OOB read and `BUG_ON`, even the PV dom0 branch (`privcmd.c:830-841`) calls `xen_remap_domain_mfn_array()` without verifying `kdata.addr == vma->vm_start` or `kdata.num << PAGE_SHIFT == vma_size`, which Advisory 28 (Bug 7) explicitly notes is present in the Qubes kernel. R4.3 and R4.4 status should be **`not fixed`**.
- **Grade:** `bug:low` agreed (same-domain local `qubes`-group access only).

### Item 52 (`agree`)
- **Upstream:** Confirmed unfixed across mainline `7.4`, `xen-tip`, `6.18.68`, and `7.3.9`: `gnttab_add_deferred()` (`drivers/xen/grant-table.c:555-592`; `554-591` on 6.18) still calls `atomic64_inc_return(&deferred_count)` after releasing `gnttab_list_lock` and arming `deferred_timer`. No replies to `xen-devel` `msg01346`.
- **R4.3 / R4.4:** Confirmed `not fixed`; `qubes-linux-kernel#1438` and `qubes-core-admin#1048` are open with the recorded marmarek comments (17–18 Dec).
- **Grade:** `bug:mid` agreed (user-reported reliability bug panicking Whonix qubes under `kernel.warn_limit=1`, no cross-domain attack shown).

### Item 54 (`disagree`)
- **Upstream and R4.3 / R4.4 (disagreement):** The recheck did not re-read Advisories 28, 39, and 48 and marked `upstream none | R4.3 not fixed | R4.4 not fixed`. Checking the actual source shows **two major bundled bugs are already fixed upstream and shipped in Qubes R4.3 and R4.4**:
  1. **Advisory 39 `xen-pciback` negative config-space offsets:** Fixed upstream by **XSA-545 (CVE-2026-145924, 9 Dec 2026)**. Verified in `drivers/xen/xen-pciback/conf_space.c:107-114` across mainline `7.4`, `6.18.68`, `6.12.122`, and `7.3.9` that `valid_request(const struct pci_dev *dev, unsigned int offset, unsigned int size)` now takes `unsigned int offset` and rejects `offset >= dev->cfg_size`. Thus fixed in Qubes R4.3 (`6.18.68-1`, `7.3.9-1`, `6.12.122-1`) and R4.4 (`7.3.9`).
  2. **Advisory 48 patch `0006` (`gntdev` map lock deadlock):** Fixed upstream by commit **`7620a997e485`** (*"xen/gntdev: fix deadlock between map ioctl and mmap"*). Verified `mutex_unlock(&priv->lock)` before `copy_to_user()` in `drivers/xen/gntdev.c` across mainline `7.4`, `6.18.68`, `6.12.122`, and `7.3.9` — already shipped in Qubes R4.3 and R4.4. (Advisory 48 also notes two `net/9p/trans_xen.c` commits already in mainline.)
  3. **Andrey Misiurov's `xen-devel` `msg00938` (left unchecked by recheck):** Read `msg00938` directly. It is a follow-up fix to `7620a997e485` (Advisory 48 `0006`, holding a map reference across `copy_to_user()` so `-EFAULT` cleanup cannot unlink another thread's map at the reused index); it does **not** overlap Advisory 28's `gntdev` bugs (bugs 2–4: `mremap`, `unmap_data`/notify race, `dmabuf` import/export).
  4. **Other unfixed bugs verified:** `gntalloc_vma_close()` (`drivers/xen/gntalloc.c:469-493`, Advisory 28 Bug 1) remains unfixed in mainline `7.4`.
  5. **Citation and scope errors:** `xen-scsiback` is listed in Item 54 under "advisories 28, 39 and 48", but `scsiback` is actually in **Advisory 31** (omitted from the recheck). Furthermore, XSA-545 (`xen-pciback` negative offsets on multi-segment PCI) and Advisory 48 `0008` (`xen-pciback` AER disconnect UAF) cross a stubdomain-to-dom0 boundary under non-default preconditions (`sec:low`), rather than being pure same-domain `bug:low`.
- **Corrected status:** `upstream fixed partly (XSA-545, 7620a997e485) | R4.3 fixed partly | R4.4 fixed partly`, and split out the fixed and cross-domain items.

### Item 56 (`agree`)
- **Upstream:** Confirmed `xenvif` master `c042e3b` (29 Oct) has no newer commits; confirmed Tu Dinh's `win-pv-devel` series (`msg00000` v1, `msg00046` v2 26 patches including `02/26`, `03/26`, and `msg00056` `08/26 receiver: Validate GSO packets before segmenting them`) and his 16 Dec reply (`msg00082`).
- **R4.3 / R4.4:** Confirmed `not fixed` (`qubes-vmm-xen-windows-pvdrivers` pins `xenvif` at `94853a03`).
- **Grade:** `sec:low` agreed (malicious net qube -> opt-in Windows qube OOB read, source harness only, maintainer fix already posted).

### Item 60 (`disagree`)
- **Upstream:** Confirmed most backported bugs in Advisories 38 and 46 are fixed in upstream QEMU 9.1–11.1 (verified commits `b1e73b2ddb`, `f91b0544fe`, `95687639e647`, `418396be8013`, `64807c84e83f` and confirmed CVE-2026-17516 `panning_buf` realloc in `hw/display/vga.c:1659` and CVE-2026-17588 `mem_reentrancy_guard` in `hw/usb/hcd-xhci.c:459,1096` directly in QEMU tag `v11.1.3`).
- **R4.3 / R4.4 (disagreement):** R4.3 (`qubes-vmm-xen-stubdom-linux` `release4.3` `4.3.4-1`, QEMU `9.0.2`) is indeed `not fixed`. However, marking **`R4.4 not fixed` is wrong**:
  1. `qubes-vmm-xen-stubdom-linux` `origin/main` `Makefile.vars` (`version 4.4.0`, commit `33cfacf`) already ships **`QEMU_VERSION := 11.1.3`** (and `LINUX_VERSION := 6.18.62`), which includes the upstream QEMU 9.1–11.1 fixes from Advisories 38 and 46. (Advisories 38 and 46 themselves explicitly note this.)
  2. `qubes-gui-agent-xen-hvm-stubdom` `main` (`4.4.0`, `9c7c030`) already fixes the HVM GUI grant-page surface release leak from Advisory 38 in commits `e859d11` and `766724f` (November 2026).
  3. Only the Qubes-specific stubdomain bugs (`xen_pt` realize/IGD patch `0017`, `double_buffer_init` reconnect leak, stubdom helpers) and the remaining upstream-unfixed QEMU bugs (`usb-uas` `usb_uas_task()`, `ide_cancel_dma_sync()`) remain on R4.4. Thus R4.4 status is **`fixed partly`** (most bugs fixed).
  4. Minor title error: `"lsi unplug UAF in xen_pt"` omits a comma and conflates `lsi53c895a` with `xen_pt` (separate findings in Advisory 30).
- **Grade:** `bug:low` agreed under the Qubes threat model (guest -> own stub domain is not itself a cross-domain security boundary, though it is stage 1 for Items 1–5).

## Step 3: Inventory Audit

### 1. Comparison with `inputs.txt`
All 34 lines of `/srv/lanes/XEN-RECHECK-20261221/inputs.txt` are mapped to items in `RECHECK.md` (lines 1 -> Item 51; 2, 6 -> Item 3; 3 -> Item 23; 4 -> Item 27; 5 -> Item 17; 7 -> Item 49; 8 -> Item 50; 9 -> Item 45; 10 -> Item 46; 11 -> Item 47; 12 -> Item 48; 13 -> Item 10; 14 -> Item 41; 15 -> Item 44; 16, 19, 20 -> Item 22; 17 -> Item 21; 18 -> Item 7; 21 -> Item 8; 22 -> Item 9; 23 -> Item 2; 24 -> Item 29; 25 -> Item 55; 26 -> Item 12; 27 -> Item 11; 28 -> Item 13; 29 -> Item 15; 30 -> Item 52; 31 -> Item 16; 32, 33 -> Item 43; 34 -> Item 14). None of the 34 `inputs.txt` entries is missing.

### 2. Missing Reported Problems and Tracker Xen Advisories / Proof Folders
Note: `RECHECK.md`'s `## Not covered` section explicitly excludes the in-progress 19 Dec per-file wave (`XF44-*`/`XF43-*`/`XV-*`), `qubes-gui-daemon`/`qubes-virtgpu-host` grant handling, `qubes-core-vchan-xen` `#48`/`#49`, `mirage/mirage-net-xen#128`, `rust-vmm/rust-vmm#221` (`QubesOS/rust-vmm#1`), and GRUB's Xen loader. Beyond those explicitly excluded items, the following in-scope Xen / Qubes-Xen / Linux-Xen problems from submissions, advisories, and proof folders are **missing** from the 61 items:

1. **Reported public issue partially missing — `QubesOS/qubes-issues#11369`** (*"Evaluate default Xen microarchitectural mitigations on modern x86_64 CPUs"*, `C: Xen`, `security`; proofs `QubesOS__qubes-issues__11369-xen-mitigations` and `QubesOS__qubes-vmm-xen__4.19.6-9-spec-ctrl`): Item 32 covers only the lazy-FPU sub-item (Advisory 77); the rest of `#11369` (default `spec-ctrl` settings on AMD/Intel such as `ibpb=1` and `bhb-seq=long`, the HWP frequency clock side channel, and Xen reading CPUID leaf `0xB` rather than `0x1F`) has no item.
2. **Closed PR missing from provenance — `QubesOS/qubes-linux-kernel#1427`** (*"Apply XSA-546 and XSA-547 patches"*): not listed under Reported for Items 40 or 42.
3. **Tracker Advisory 31 (`31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md`) — 5 Xen/Linux-Xen bugs missing:** Only Bug 2 (`libxenvchan`) appears (Item 30). Omitted are:
   - `libxl_qmp` (`tools/libs/light/libxl_qmp.c:1459-1782`, deterministic QMP message ID allowing a compromised stub domain to trigger `assert(!ev->tx_buf)` in root `virtxend`),
   - `vchan-socket-proxy` (`tools/vchan/vchan-socket-proxy.c` + Qubes patch `0609`, `EAGAIN` `insiz` underflow and reconnect-marker FD double close),
   - Xen `get_paged_frame()` (`xen/common/grant_table.c:498-533`, `11327-09`, missing RO/ioreq write guard),
   - Linux `xen-pciback` disconnect deadlock (`drivers/xen/xen-pciback/xenbus.c:67-86`),
   - Linux `xen-scsiback` (`drivers/xen/xen-scsiback.c:521-613`, misattributed to Advisories 28/39/48 in Item 54).
4. **Tracker Advisory 10 (`10-LOW-dom0-libvirt-kernel-stubdom-stability.md`) — 3 dom0/Xen bugs missing:** Only stubdom patch `0005` appears (Item 37). Omitted are the Qubes-only `xen-pciback-pm-suspend.patch` NULL deref on suspend, the `libvirtd` `<emulator>` double free, and the stubdomain proxy read miscount.
5. **Proof `xenproject__xen__hvm-s3-vioapic-dmop-hardening`:** Three source-verified upstream Xen hypervisor bugs (`HVM S3 resume` missing domain lock, `vIO-APIC EOI` debug assert race, and missing validation in `XEN_DMOP_inject_event`) are completely absent.
6. **Proof `xenproject__xen__4.22-guest-reachable-source-review`:** Two non-security Xen 4.22 bugs found alongside Item 15 (EPT access setting letting page walks write RO pages; 32-bit truncation in multicall continuation for counts > 2^32) are absent.
7. **Proof `QubesOS__qubes-vmm-xen__rdevel-4.22.0-releasedomain-watch`:** R4.4 Xen 4.22 allows any unprivileged qube to watch `@releaseDomain` and learn stop times and domids of all other qubes (whereas R4.3 restricts it to dom0).
8. **Proof `QubesOS__qubes-vmm-xen__xenoprof-build-option`:** Qubes R4.3 enables `CONFIG_XENOPROF=y`, exposing `XENOPROF_get_buffer` to any unprivileged PV domain.
9. **Proof `QubesOS__qubes-vmm-xen__libxl-detach-desync-and-parsers`:** libxl/libvirt netvm detach desync plus two upstream Xen libxl disk-parser bugs (OOB read in virtual disk name parser and missing check in disk path lookup).
10. **Proof `QubesOS__qubes-vmm-xen__xen-efi-custom-dir`:** `xen-hypervisor` `%post` fails to update `xen.efi` in non-default ESP directories under `efibootmgr` 18.
11. **Proofs `QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-xsa-audit` and `r43-kernel-6.6.44-net-path-audit`:** R4.3 stubdomain kernel `6.6.44` misses stable/DoS fixes and `CONFIG_STACKPROTECTOR`/`CONFIG_CPU_MITIGATIONS`, plus 9+ priority VLAN tag handling (fixed in 6.6.164).
12. **Proofs `QubesOS__qubes-vmm-xen-unified__generate-boot-img` and `grub-chainload-cmdline`:** Empty `bootx64.efi` in `generate-boot-img.sh` and broken GRUB entry in `qubes-vmm-xen-unified`.
13. **Proof `linux__xen-pv-dom0__e820-acpi-nvs-s3`:** PV dom0 kernel halts at boot under OVMF with S3 enabled (`Xen hypervisor allocated kernel memory conflicts with E820 map`).
14. **Proof `QubesOS__qubes-vmm-xen__r43-subpage-mmio-amd-svm` (Advisory 08 Bug 1):** Buried unread inside Item 36 (`R4.3 not fixed | R4.4 not fixed`), missing that upstream fixed it in Xen 4.21 (`8f36bde2b2a1`) so R4.4 (`4.22.0`) is already fixed.

### 3. Merged Items That Should Be Separate
- **Item 5 (must split):** Combines 8 distinct `EXP-U39` findings with different attackers, Qubes reachability, and grades — live-proven `sec:mid` bugs (`01` VT-d IRTE overwrite, `03` `MULTI_MSI` `#GP` crash, `05` NULL `pdev->msix` crash), Qubes-blocked `04` (`-EBUSY` on Qubes, `sec:low` Qubes / `sec:mid` upstream), no-attacker dom0 MFN-0 wipe `06` (`bug:mid`/`bug:low`), and minor `07`/`10`/`11` (`bug:low`/`sec:low`).
- **Item 54 (must split):** Combines upstream/R4.3/R4.4-fixed bugs (XSA-545 `xen-pciback` negative offsets; `7620a997e485` `gntdev` deadlock) with unfixed cross-domain `xen-pciback` AER disconnect UAF (`sec:low`), unfixed `xen-blkback` `ring->xenblkd` UAF, unfixed local `/dev/xen/*` bugs (Advisory 28), and misattributed `xen-scsiback` (Advisory 31).
- **Item 60 (must split):** Combines upstream QEMU 9.1–11.1 backports and the HVM GUI grant-page leak (both already fixed on R4.4 `main` in QEMU `11.1.3` / `qubes-gui-agent-xen-hvm-stubdom` `4.4.0`) with Qubes-specific and still-unfixed QEMU bugs (`xen_pt`, `double_buffer_init`, `usb-uas`, `ide_cancel_dma_sync`).
- **Item 36 (should split):** Combines upstream-fixed 4.21+ R4.3-only sub-page RO MMIO (`8f36bde2b2a1`, fixed in R4.4), upstream-fixed 4.20/4.22 FEMMS (`867580e850`), unverified AMD-Vi alias (`6002a24607`), Qubes-only packaging bugs (`xl console -e`, Qubes hypercall lock leak), and unfixed upstream libelf/lz4/INVEPT items under one `R4.3 not fixed | R4.4 not fixed` line.
- **Item 33 (should split):** Combines `sec:high` QSB-130 items fixed in R4.3 `4.19.6-8` (XSA-537, XSA-538) with non-default `sec:low` items rated `No` by Qubes and unpatched in `4.19.6-8` (XSA-534, XSA-540, Advisory 82).
- **Item 20 (should split):** Combines 4 separate XSAs (XSA-542, 548, 550, 551) with 2 non-XSA commits (`fefe9682f9` and unverified `ca76983599`) that have different branch coverage and Qubes reachability (e.g., XSA-548 soft-reset shared_info underflow is reachable by default Qubes HVM qubes per Advisory 26, unlike 32-bit compat XSA-550).
- **Item 42 (should split):** Combines the XSA-547-fixed hash-state reset (`d369d8cad4`, fixed in R4.3/R4.4) with the still-unfixed `xdp-headroom` bound and `xenvif_hash_cache_size` race.
- **Minor grouped items (reasonable to keep together, noted for tracking):** Item 3 (two chained xenstored bugs from one 0/2 RFC), Item 22 (two VT-d bugs where patch 2/2 was never delivered to the list), Item 45 (two `xen-blkfront` BUG paths from one 0/2 RFC), and Item 57 (two `xencrsh` bugs where only Fix 2 has a maintainer patch posted).
