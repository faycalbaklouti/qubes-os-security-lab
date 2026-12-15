# EXP-U55 Lane Notes

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-15T02:34:16Z
guide read: qubes-vmm-xen 2026-12-15T02:34:40Z
guide read: qubes-vmm-xen-stubdom-linux 2026-12-15T02:35:30Z
model: ai-gateway/gemini/gemini-4-neon (PI_MODEL=gemini/gemini-4-neon)
host: qubes-lab-aws2

## Duplicate & Shipped Version Checks (2026-12-15)
- `submissions.md`, `JUDGE-QUEUE/{items,claimed,done,held}`, `GITHUB-SNAPSHOT/INDEX.json`: no existing submission for EXP-U39-08 or EXP-U39-09.
- Existing tracker material: `patches/verified/post-saturation/p1-xen-419/0013-x86-msi-RCU-protect-pdev-msi_list-walks-and-verify-d.patch` and `H3-xen-boundary/kits/04*` (held pending nested VT-d e2e proof per `XK-review-carbon/verdicts.json`).
- Shipped Qubes OS R4.3.2 on standing nested lab (`aws3-lab-dom0`, boot_id `ad2c0b25-3d68-41b2-aed9-295fd7370e9e`):
  - `xen-hypervisor-4.19.6-7.fc41.x86_64` (`QubesOS/qubes-vmm-xen` `release4.3` `9a0e6ec`)
  - `xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64` (`QubesOS/qubes-vmm-xen-stubdom-linux` `release4.3` `45b6b86`, QEMU 9.0.2)
  - `qubes-core-dom0-4.3.53-1.fc41.noarch`
- Bare-metal hosts (`perf2bm` boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`, `perf3bm` boot_id `3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d`, KSM off):
  - X550 dual-port NIC `03:00.0`/`03:00.1`: both UP LOWER_UP (`enp3s0f0` is dom0 SSH NIC; no ACS between f0 and f1).
  - Second NVMe SSD (`01:00.0`/`02:00.0`, `nvme0n1` on perf2bm / `nvme1n1` on perf3bm) exists, but bare-metal hosts are shared with other lanes (`e2e-u33f-blk`, `e2e-f2f-*`) and must not be panicked.

## Version Comparison Table (Source Verified 2026-12-15)
All three Xen trees carry both bugs identically:
- **Xen 4.19.6-7 (R4.3.2, `9a0e6ec`, 80 Qubes patches)**:
  - 08: `xen/arch/x86/msi.c:564-565` (`list_del(&entry->list); xfree(entry);`), `:646` & `:920` (non-RCU `list_add_tail`); `xen/arch/x86/hvm/vmsi.c:216` (non-RCU `list_for_each_entry` under `msixtbl_rcu_lock` only), `:509-521` (double-read `msi_desc->irq`, unbounded `irq_to_desc`, `ASSERT(msi_desc == desc->msi_desc)`); `xen/arch/x86/irq.c:2490` (`unmap_domain_pirq` -> `msi_free_irq`).
  - 09: `xen/drivers/passthrough/pci.c:904-969` (`deassign_device` never cleans `d->arch.hvm.msixtbl_list`), `:885-895` (`pci_remove_device` also frees `pdev` via `free_pdev` -> `xfree(pdev)` without cleaning `msixtbl_list`); `xen/arch/x86/hvm/vmsi.c:187-199` (`msixtbl_find_entry` uses non-RCU `list_for_each_entry` and never checks `entry->pdev->domain == d`).
- **Xen 4.22.0 (R4.4 `main`, `d45d5687f144`)**:
  - 08: `msi.c:564-565`, `:646`, `:901`; `vmsi.c:216`, `:467-479`; `irq.c:2510`.
  - 09: `pci.c:894-959`; `vmsi.c:187-199`.
- **Upstream Xen `staging` (`e1b61f9f54f747f54d9e22de7eb3b0dad59ed1c0`, fetched 2026-12-15)**:
  - 08: `msi.c:564-565`, `:645`, `:900`; `vmsi.c:216`, `:467-479`; `irq.c:2508`.
  - 09: `pci.c:894-959`; `vmsi.c:187-199`.
- **Qubes R4.3.2 stubdom QEMU 9.0.2 (`45b6b86`)**:
  - `0007-Conditionally-disable-MSI-X-cap.patch` keeps MSI-X enabled because Xen 4.19.6-7 sets `XENFEAT_dm_msix_all_writes` (`xen/common/kernel.c:640`).
  - `0006-Do-not-access-dev-mem-in-MSI-X-PCI-passthrough-on-Xe.patch` does not alter `xen_pt_msixctrl_reg_write` (`xen_pt_config_init.c:1507-1511`) or `xen_pt_msix_disable` (`xen_pt_msi.c:386-401`) -> `msi_msix_disable` (`xen_pt_msi.c:195-230`): per-vector `xc_domain_unbind_msi_irq` then `xc_physdev_unmap_pirq` while `msixtbl_entry->refcnt > 0`.

## Exact Memory Layout & Poison Behavior (`struct msi_desc`, x86_64)
- `sizeof(struct msi_desc) = 72` bytes: `msi_attrib@0..5`, `irte_initialized@6`, `gvec@7`, `pi_desc@8..15`, `list.next@16..23`, `list.prev@24..31`, `mask_base@32..39`, `dev@40..47`, `irq@48..51`, `remap_index@52..55`, `msg@56..71`.
- `list_del()` (`xen/include/xen/list.h:186-187`) unconditionally (debug AND release!) sets `list.next = LIST_POISON1 (0x00100100)` and `list.prev = LIST_POISON2 (0x00200200)`.
- `xmem_pool_free()` (`xen/common/xmalloc_tlsf.c:267-272, 474`) unconditionally overwrites offsets `0..15` (`msi_attrib`..`pi_desc`) with TLSF `free_ptr`; with `CONFIG_XMEM_POOL_POISON` (`CONFIG_DEBUG=y`), `INSERT_BLOCK` fills offsets `16..71` (`list`..`msg`) with `0xAA`.
- `irq_to_desc(irq)` (`xen/include/xen/irq.h:110`) is `#define irq_to_desc(irq) (&irq_desc[irq])` with no bounds check.

## Step 1 & Step 2 Nested Lab Results (`aws3`, `boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, `KSM on at L0`, `ksm_run=1`)
- **Step 1 (`stock-dbg`, `ebdb40a7f4b0db99`, `dom0_boot_id=ab8e7921-2b54-4d92-9f08-7550fc9457e7`)**:
  - Confirmed `memory_map:add: d1 gfn=f10c1 mfn=febd1 nr=3` (BAR3 page 0 `gfn=f10c0` excluded from EPT so all MSI-X table MMIO traps into Xen `msixtbl_mmio_ops`).
  - Guest-only `u55-msix-race` (`00:04.0` e1000e, 5 vectors, 4 vCPUs) ran 3 toggles + 451 `msixtbl_read` ops cleanly.
- **Step 2A (assisted, writer-only delay `u55_delay_us=200` between `list_del()` and `xfree()`, `assist-stock-dbg`, `3d247c8dbf0de748`, `dom0_boot_id=0988a0f5-af3f-476c-9c01-1330d219376d`)**:
  - Survived `500/500` toggles (`62,804` reads), `NO_CRASH`. Reason: `list_del()` runs `prev->next = next` before `udelay(200)`, so new readers do not visit the unlinked node during the post-`list_del` delay.
- **Step 2B (assisted, three arms, `u55_delay_us=50 u55_reader_us=200`, `mode=r`, `iters=200`)**:
  - Arm 1 (`assist-stock-dbg`, `3d247c8dbf0de748`, `dom0_boot_id=670c5790-0171-4b63-b617-a6c1b566ab90`): **CRASH_OBSERVED** — `Panic on CPU 4: GENERAL PROTECTION FAULT [error_code=0000]` in `d1v3` at `RIP=0xffff82d0402c9e2c` (`vmsi.c#msixtbl_addr_to_desc+0x88/0xc3`, `xen/arch/x86/hvm/vmsi.c:227`, `<80> 3b 11` = `cmpb $0x11, (%rbx)`), `rbx=0x01001001001000f0` (`LIST_POISON1 - 0x10`), called via `msixtbl_read+0x1f1` -> `hvm_hap_nested_page_fault`.
  - Arm 2 (`assist-h3fixed-dbg`, `c7cfa5f45e473af4`, `dom0_boot_id=4cf5cc47-3124-4696-a676-41377821ed39`): **NO_CRASH** — survived `200/200` toggles (`12,524` reads, `Test result: SUCCESS`).
  - Arm 3 (`assist-reverted-dbg`, `6f04ffb3f34715e9`, `dom0_boot_id=d5e257e2-b605-4f16-9dff-6f0a61617a0a`): **CRASH_OBSERVED** — simultaneous `GENERAL PROTECTION FAULT` on CPU 2 (`d1v1`, `r13=4` reading `0xf10c004c`) and CPU 3 (`d1v2`) at identical `RIP=0xffff82d0402c9e2c` (`vmsi.c:227`), `rbx=0x01001001001000f0`.
- **Step 2C (assisted, `u55_post_lookup_us=500`, `mode=m`, `assist-stock-dbg`, `dom0_boot_id=fa0e25e8-b41c-4377-82a9-66d0199babcc`)**:
  - `NO_CRASH` (`200/200` toggles, `12,612` reads, `1,749` writes); delay preceded `if (msi_desc->irq < 0)` where negative poison exits silently via `goto out`.
- **Step 2D (assisted, zero writer delay `u55_delay_us=0 u55_reader_us=200`, `assist-stock-dbg`)**:
  - **CRASH_OBSERVED** — `Panic on CPU 4: GENERAL PROTECTION FAULT` in `d1v3` at `RIP=0xffff82d0402c9e2c` (`vmsi.c:227`), `rbx=0x01001001001000f0`, entered via second path `msixtbl_range+0x107/0x1b1` -> `hvm_find_io_handler` -> `hvm_hap_nested_page_fault`.

## Step 3 Unassisted Stock Xen 4.19.6-7 Results (`aws3`, `boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, `KSM on at L0`, `ksm_run=1`, dedicated pCPUs: dom0 `0-1`, guest `2-5`)
- **Run 3.1 (`stock-rel`, `debug=n`, `03dfe4ae06c55412`, `dom0_boot_id=030e56d8-1261-4d9d-a619-976fc4c38b82`, `0000:00:04.0` e1000e 5 vecs, `mode=m`)**:
  - **CRASH_OBSERVED at `wall_sec=110`** — `Panic on CPU 2: GENERAL PROTECTION FAULT [error_code=0000]` in `d1v1` at `RIP=0xffff82d0402c68dd` (`vmsi.c#msixtbl_addr_to_desc+0x4d/0x70`, `vmsi.c:217`), `rdx=0100100100100100` (`LIST_POISON1`), `rax=01001001001000f0`, `rsi=4`, `rbx=0xf10c004c`.
- **Run 3.2 (`stock-rel`, `debug=n`, `03dfe4ae06c55412`, `dom0_boot_id=00d3e9a6-4f2c-4b0b-aca4-11e3a448a64a`, `0000:00:05.0` xHCI 16 vecs, `mode=r`)**:
  - **CRASH_OBSERVED at `wall_sec=30`** — `Panic on CPU 2: GENERAL PROTECTION FAULT [error_code=0000]` in `d1v1` at `RIP=0xffff82d0402c68dd` (`vmsi.c#msixtbl_addr_to_desc+0x4d/0x70`, `vmsi.c:217`), `rdx=0100100100100100` (`LIST_POISON1`), `rax=01001001001000f0`, `rsi=0xf`, `rbx=0xf10830fc`.
- **Run 3.3 (`stock-dbg`, `debug=y`, `ebdb40a7f4b0db99`, `dom0_boot_id=36153813-a0d2-4209-ae19-a2cdcbd8e570`, `0000:00:04.0` e1000e 5 vecs, `mode=m`)**:
  - **CRASH_OBSERVED at `wall_sec=180`** — `Panic on CPU 3: GENERAL PROTECTION FAULT [error_code=0000]` in `d1v2` at `RIP=0xffff82d0402c9bd4` (`vmsi.c#msixtbl_addr_to_desc+0x54/0x94`, `vmsi.c:217`), `rdx=0100100100100100` (`LIST_POISON1`), `rax=01001001001000f0`, `rsi=4`, `r12=0xf10c004c`.
- **Run 3.4 (`stock-dbg`, `debug=y`, `ebdb40a7f4b0db99`, `dom0_boot_id=70973460-2c72-454d-8740-2089237fd1b6`, `0000:00:05.0` xHCI 16 vecs, `mode=r`)**:
  - **CRASH_OBSERVED at `wall_sec=75`** — `Panic on CPU 2: GENERAL PROTECTION FAULT [error_code=0000]` in `d1v1` at `RIP=0xffff82d0402c9bd4` (`vmsi.c#msixtbl_addr_to_desc+0x54/0x94`, `vmsi.c:217`), `rdx=0100100100100100` (`LIST_POISON1`), `rax=01001001001000f0`, `rsi=0xf`, `r12=0xf10830fc`.
- **Run 3.5 (`h3fixed-rel`, `debug=n`, `a00060e308bac113`, `dom0_boot_id=b46b59d7-b375-4b6f-b51b-cf76bf01f50d`, `0000:00:05.0` xHCI 16 vecs, `mode=r`)**:
  - **NO_CRASH_IN_BUDGET (`wall_sec=194`, `ssh_rc=0`)** — survived 1,750+ toggles (`504,150+` concurrent `msixtbl_read` ops, >28,000 vector unmaps), 6.5x longer than `stock-rel` crash (30s).
- **Run 3.6 (`h3fixed-rel`, `debug=n`, `a00060e308bac113`, `dom0_boot_id=1e3292fd-7826-4c02-8059-1a68ab75f570`, `0000:00:04.0` e1000e 5 vecs, `mode=m`)**:
  - **NO_CRASH_IN_BUDGET (`wall_sec=194`, `ssh_rc=0`)** — survived 5,000+ toggles (`462,561+` reads, `43,565+` writes, >25,000 vector unmaps), vs 110s crash on `stock-rel`.

## Step 4 Five-Arm Two-Guest Stale `msixtbl_entry` Results (`EXP-U39-09`, `aws3`, `KSM on at L0`)
- Arm 4.1 (`stock-dbg`, `ebdb40a7f4b0db99`, `dom0_boot_id=644cf57f-016b-46e0-a286-694419c3dd4c`): `CROSS_DOMAIN_MASK_CONFIRMED` (A read `before=[0x0,0x0,0x0]`; `xl debug-key M` flipped B's IRQs to `mask=1/ G/1`; B read `[0x1,0x1,0x1,0x0,0x0]` -> `[0x0,0x0,0x0,0x0,0x0]`).
- Arm 4.2 (`c10fixed-dbg`, `9757bd38ead58ea1`, `dom0_boot_id=bf9ff1d3-06ff-4e93-b3eb-b099a0862d4e`): `ISOLATED_NO_CROSS_DOMAIN_EFFECT` (A read `before=[0x1,0x1,0x1]`; B `mask=1/  /0` and `[0x0,0x0,0x0,0x0,0x0]` unchanged).
- Arm 4.3 (`c10reverted-dbg`, `a2497d80fc4f1f53`, `dom0_boot_id=45df7797-4c02-4483-84fc-e90731b2bb9a`): `CROSS_DOMAIN_MASK_CONFIRMED` (A read `before=[0x0,0x0,0x0]`; `xl debug-key M` flipped B's IRQs `40,41,42` to `mask=1/ G/1`; B read `[0x1,0x1,0x1,0x0,0x0]` -> `[0x0,0x0,0x0,0x0,0x0]`).
- Arm 4.4 (`stock-rel`, `03dfe4ae06c55412`, `dom0_boot_id=08b868b7-03b6-4820-9890-6ab2d93aade0`): `CROSS_DOMAIN_MASK_CONFIRMED` (A read `before=[0x0,0x0,0x0]`; `xl debug-key M` flipped B's IRQs `39,40,42` to `mask=1/ G/1`; B read `[0x1,0x1,0x1,0x0,0x0]` -> `[0x0,0x0,0x0,0x0,0x0]`).
- Arm 4.5 (`c10fixed-rel`, `c58e83aee703fe7e`, `dom0_boot_id=5ee10036-f7f4-427e-b32f-bb0be50dbb43`): `ISOLATED_NO_CROSS_DOMAIN_EFFECT` (A read `before=[0x1,0x1,0x1]`; B `mask=1/  /0` and `[0x0,0x0,0x0,0x0,0x0]` unchanged).




