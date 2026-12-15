# EXP-U55: Xen MSI-X descriptor lifetime (`EXP-U39-08`) and stale table entry (`EXP-U39-09`)

Both open items from `EXP-U39` are now reproduced live without diagnostic delays on unmodified, shipped-config release Xen 4.19.6-7 (`xen-hypervisor-4.19.6-7.fc41`, `QubesOS/qubes-vmm-xen` `release4.3` `9a0e6ec`, `debug=n Not tainted`), and both bugs remain present identically in Xen 4.22.0 (`d45d5687f144`) and upstream Xen `staging` (`e1b61f9f54f7`, fetched 2026-12-15). Neither requires a compromised stubdomain or raw hypercalls.

## Ranked Findings

| ID | Prior ID | Kind:Priority (Qubes / Xen) | Component | Boundary Crossed | Config | Evidence Tier | Live Result | Routing |
|---|---|---|---|---|---|---|---|---|
| `EXP-U55-02` | `EXP-U39-09` | `sec:low` / `sec:low` | Xen `deassign_device()` (`pci.c:904`) + `msixtbl_find_entry()` (`vmsi.c:187`) | Detached HVM Guest A -> new PCI owner HVM Guest B (cross-domain integrity & 1-bit state leak) | Opt-in live force-detach (`xl pci-detach -f`) from running HVM + reassign (Qubes R4.3.2 normal shutdown destroys domain and calls `msixtbl_pt_cleanup()`; live HVM `qvm-pci detach` is currently a no-op per EXP-U18) | Live nested VT-d Xen 4.19.6-7 (5 arms: stock/fixed/reverted debug + stock/fixed release, KSM on at L0) | Reproduced 3/3 on stock/reverted (detached A reads B's `[0,0,0]` and flips B's live hardware IRQs to `mask=1/ G/1` / `[1,1,1,0,0]` and back); isolated 2/2 on fixed | Candidate plain bug report (no patch) to `xen-devel` + `security@xenproject.org` after Opus 5.5 verifier + Fable/Opus writer |
| `EXP-U55-01` | `EXP-U39-08` | `bug:mid` (DoS-only) / `sec:mid` (Xen host DoS) | Xen `msi_free_irq()` (`msi.c:564-565`) + `msixtbl_addr_to_desc()` (`vmsi.c:216`) | Unprivileged HVM guest (`sys-net`/`sys-usb`) -> Xen hypervisor Ring 0 crash | Default Qubes OS R4.3.2 (HVM qube with >=2 vCPUs and passed-through MSI-X device with >=2 vectors) | Live unassisted nested VT-d Xen 4.19.6-7 (`stock-rel` & `stock-dbg` + `h3fixed-rel`) plus assisted 3-arm debug proof (KSM on at L0) | Reproduced 4/4 unassisted on stock Xen (`stock-rel` GPF in 30s on xHCI, 110s on e1000e; `stock-dbg` in 75s/180s; all on `LIST_POISON1`); `h3fixed-rel` survived 180s on both | Candidate plain bug report (no patch) to `xen-devel` + `security@xenproject.org` after Opus 5.5 verifier + Fable/Opus writer; tracker-only for QubesOS per DoS-only rule |

## Version Comparison Table (Source-Verified 2026-12-15)

| Tree | Commit / Version | 08: `msi_free_irq()` non-RCU `list_del`+`xfree` | 08: `msixtbl_addr_to_desc()` non-RCU walk | 08: `msixtbl_write()` double-read + `ASSERT` | 09: `deassign_device()` missing cleanup | 09: `msixtbl_find_entry()` missing owner check |
|---|---|---|---|---|---|---|
| Xen 4.19.6-7 (R4.3.2) | `qubes-vmm-xen` `9a0e6ec` (80 patches) | `msi.c:564-565` | `vmsi.c:216` | `vmsi.c:509-521` | `pci.c:904-969` | `vmsi.c:187-199` |
| Xen 4.22.0 (R4.4) | `RELEASE-4.22.0` (`d45d5687f144`) | `msi.c:564-565` | `vmsi.c:216` | `vmsi.c:467-479` | `pci.c:894-959` | `vmsi.c:187-199` |
| Upstream `staging` | `e1b61f9f54f747f5` (2026-12-14) | `msi.c:564-565` | `vmsi.c:216` | `vmsi.c:467-479` | `pci.c:894-959` | `vmsi.c:187-199` |

Qubes R4.3.2 stubdomain QEMU 9.0.2 (`xen-hvm-stubdom-linux-4.3.4-1.fc41`, `qubes-vmm-xen-stubdom-linux` `45b6b86`) keeps MSI-X enabled (`0007-Conditionally-disable-MSI-X-cap.patch` checks `XENFEAT_dm_msix_all_writes`, set in `xen/common/kernel.c:640`) and preserves `xen_pt_msixctrl_reg_write()` (`xen_pt_config_init.c:1510-1511`) -> `xen_pt_msix_disable()` (`xen_pt_msi.c:386-401`) -> per-vector `xc_domain_unbind_msi_irq()` + `xc_physdev_unmap_pirq()` (`xen_pt_msi.c:195-230`) while `msixtbl_entry->refcnt > 0`.

## Key Verification Results (`aws3`, `boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, `KSM on at L0`)

### 1. EXP-U39-08 Assisted Three-Arm Proof (labelled assisted — test-only `udelay` patch)
- `2A` writer-only delay (`u55_delay_us=200` between `list_del()` and `xfree()`): `NO_CRASH` across 500 toggles (62,804 reads) because `prev->next = next` in `list_del()` already ran before the delay.
- `2B` list-walk + writer delay (`u55_delay_us=50 u55_reader_us=200`):
  - Arm 1 (`assist-stock-dbg`, `3d247c8dbf0de748`): **CRASH_OBSERVED** — `GENERAL PROTECTION FAULT` on CPU 4 (`d1v3`) at `msixtbl_addr_to_desc+0x88` (`vmsi.c:227`), `rbx=0x01001001001000f0` (`LIST_POISON1 - 0x10`) via `msixtbl_read`.
  - Arm 2 (`assist-h3fixed-dbg`, `c7cfa5f45e473af4`): **NO_CRASH** — survived 200/200 toggles (12,524 reads).
  - Arm 3 (`assist-reverted-dbg`, `6f04ffb3f34715e9`): **CRASH_OBSERVED** — simultaneous `GENERAL PROTECTION FAULT` on CPU 2 (`d1v1`) and CPU 3 (`d1v2`) at identical `RIP=0xffff82d0402c9e2c` (`vmsi.c:227`), `rbx=0x01001001001000f0`.
- `2D` zero writer delay (`u55_delay_us=0 u55_reader_us=200`, `assist-stock-dbg`): **CRASH_OBSERVED** via second entry path `msixtbl_range+0x107` -> `msixtbl_addr_to_desc+0x88` (`rbx=0x01001001001000f0`).

### 2. EXP-U39-08 Unassisted Stock Xen 4.19.6-7 vs H3-Fixed Release (zero diagnostic delays, dedicated pCPUs: dom0 `0-1`, guest `2-5`, tail-entry targeting)
- `stock-rel` (`debug=n`, `03dfe4ae06c55412`) + `00:05.0` xHCI (16 vecs, `mode=r`): **CRASH_OBSERVED at 30s** (`GENERAL PROTECTION FAULT` CPU 2 `d1v1`, `RIP=0xffff82d0402c68dd` `msixtbl_addr_to_desc+0x4d` `vmsi.c:217`, `rdx=0100100100100100` `LIST_POISON1`, `rax=01001001001000f0`, `rsi=0xf`).
- `stock-rel` (`debug=n`, `03dfe4ae06c55412`) + `00:04.0` e1000e (5 vecs, `mode=m`): **CRASH_OBSERVED at 110s** (identical `RIP=0xffff82d0402c68dd` `vmsi.c:217`, `rdx=0100100100100100`, `rax=01001001001000f0`, `rsi=4`).
- `stock-dbg` (`debug=y`, `ebdb40a7f4b0db99`) + `00:05.0` xHCI (16 vecs, `mode=r`): **CRASH_OBSERVED at 75s** (`RIP=0xffff82d0402c9bd4` `msixtbl_addr_to_desc+0x54` `vmsi.c:217`, `rdx=0100100100100100`).
- `stock-dbg` (`debug=y`, `ebdb40a7f4b0db99`) + `00:04.0` e1000e (5 vecs, `mode=m`): **CRASH_OBSERVED at 180s** (identical `RIP=0xffff82d0402c9bd4` `vmsi.c:217`, `rdx=0100100100100100`).
- `h3fixed-rel` (`debug=n`, `a00060e308bac113`): **NO_CRASH_IN_BUDGET** across full 180s budgets on both `00:05.0` xHCI (1,750+ toggles, 504,150+ reads) and `00:04.0` e1000e (5,000+ toggles, 462,561+ reads, 43,565+ writes).
- No memory reuse / cross-qube data disclosure was demonstrated beyond the `LIST_POISON1` host panic; on x86_64 `list_del()` unconditionally writes non-canonical `LIST_POISON1 = 0x0100100100100100UL` (`xen/arch/x86/include/asm/config.h:83`) in both debug and release builds.

### 3. EXP-U39-09 Five-Arm Two-Guest Verification (standard `xl pci-detach -f` + `00:04.0` e1000e)
- `stock-dbg` (`ebdb40a7f4b0db99`), `c10reverted-dbg` (`a2497d80fc4f1f53`), and `stock-rel` (`03dfe4ae06c55412`, `debug=n`): **CROSS_DOMAIN_MASK_CONFIRMED** — after `xl pci-detach -f` moved `00:04.0` from running `d1` to `d2`, detached `d1` read `d2`'s unmasked state (`before=[0x0,0x0,0x0]`), flipped `d2`'s live hardware MSI-X vectors to `mask=1/ G/1` (`xl debug-key M`) and `[0x1,0x1,0x1,0x0,0x0]` (`d2` MMIO readback), and flipped them back to `mask=1/  /0` / `[0x0,0x0,0x0,0x0,0x0]`.
- `c10fixed-dbg` (`9757bd38ead58ea1`) and `c10fixed-rel` (`c58e83aee703fe7e`): **ISOLATED_NO_CROSS_DOMAIN_EFFECT** — detached `d1` read only its own stale QEMU latch (`[0x1,0x1,0x1]`); `d2`'s `xl debug-key M` (`mask=1/  /0`) and MMIO readback (`[0x0,0x0,0x0,0x0,0x0]`) remained unchanged.

### 4. Normal-Use Regression (Linux HVM + `e1000e` `00:04.0`, 3 MSI-X vectors, `ping` + shutdown + assign/deassign)
- `bothfixed-rel` (`700264a664f11d97`): **3/3** Linux `e1000e` MSI-X networking cycles (0% loss, 3 MSI-X vecs), **6/6** assign/deassign cycles, 0 `xl dmesg` errors.
- `h3fixed-dbg` (`a87f4c017aebcb29`): **3/3** net cycles (0% loss), **6/6** assign/deassign, 0 errors.
- `c10fixed-dbg` (`9757bd38ead58ea1`): **3/3** net cycles (0% loss), 0 errors (assign/deassign loop cut by 25m monitor deadline).
- `h3fixed-rel` (`a00060e308bac113`): 2/3 net cycles (Cycles 1 & 3 0% loss; Cycle 2 cut by initial 60s boot timeout after `Link is Up`), **6/6** assign/deassign, 0 errors.
- `c10fixed-rel` (`c58e83aee703fe7e`): 1/3 net cycles (Cycle 3 0% loss; Cycles 1–2 cut by initial 60s boot timeout under load), **6/6** assign/deassign, 0 errors.

## Bare-Metal Check (`perf2bm` and `perf3bm`, Read-Only)
- `perf2bm` (`boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da`, KSM off) and `perf3bm` (`boot_id=3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d`, KSM off) each have a dual-port X550 NIC (`03:00.0`/`03:00.1`, no ACS, `03:00.0` is dom0 SSH) and an empty secondary Samsung PM9A1 NVMe SSD (`02:00.0`, `MSI-X Count=130`, `FLReset+`). `perf3bm` also has `e2e-exp-u57-*` volumes present, and both hosts run other lanes' qubes.
- Because the unassisted race already reproduced 4/4 times (30s–180s) on unmodified shipped-config release and debug Xen 4.19.6-7 in our isolated nested lab, running a host-panicking toggle loop on shared bare-metal hosts was unnecessary and avoided. Neither host was modified and no locks were taken.

## Duplicate Check, Skills & Style-Check
- Duplicates: checked `/srv/qubes-lab/tracker/docs/submissions.md`, `JUDGE-QUEUE/{items,claimed,done,held}`, and `GITHUB-SNAPSHOT/INDEX.json` on 2026-12-15; zero upstream submissions exist for either item.
- Skills & guides loaded: `qubes-code-quality`, `qubes-description-quality`, `clear-human-communication` (2026-12-15T02:34:16Z); `qubes-vmm-xen` (02:34:40Z); `qubes-vmm-xen-stubdom-linux` (02:35:30Z).
- `style-check` note: `--kind issue` checks public/user-facing text; when run on internal lane notes (`SUMMARY.md`, `finding-08/report.md`, `finding-09/report.md`), the only flagged items are expected internal fields required by `EXP-RULES.md` (lane IDs, `aws3`/`perf*` hostnames, KSM state, model provenance, and structured labels). Per standing Gemini rules (14 Dec), no user-facing `proof-for-publish/xenproject__xen__msix-desc-lifetime/README.md`, submitted patch, or upstream mail prose was authored in this lane; those await the independent Claude Opus 5.5 verifier (`EXP-U55-ver`) and a Claude Fable 5.2 / Opus 5.5 writer lane using `UPSTREAM-REPORT-SPEC.md` and `finding-{08,09}/PATCH-SPEC.md`.

## Models Used (from `/srv/lanes/EXP-U55/out.jsonl`)
- Source audit, lab harness/scripts, nested VT-d builds and runs (Steps 1–5), and internal lane reports/specs: `ai-gateway/gemini/gemini-4-neon` (518+ assistant turns, 0 refusal fallbacks).
- Submitted code / user-facing prose / proof README / upstream mail: none authored in this lane (handed off via `UPSTREAM-REPORT-SPEC.md` and `PATCH-SPEC.md` to independent Claude Opus 5.5 verifier and Claude Fable 5.2 / Opus 5.5 writer).
- Prototype patches tested in lab (`0001-...`, `0010-...`): reused from `EXP-U39` (mixed-model exploration prototypes; Xen takes bug reports without patches per 2026-12-15 steer).

## Cleanup
- `aws3` (`<lab-host>`, `boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, `2026-12-15T04:36:05Z`): verified `0` running `expu55` QEMU processes (`AWS3_QEMU_CLEAN`), deleted `/dev/shm/exp-u55` and `/srv/qubes-lab/runs/exp-u55` completely (`AWS3_DIRS_REMOVED`, `/dev/shm` usage `168K / 62G`).
- `aws2` (`qubes-lab-aws2`): deleted unpacked source trees, `xen-syms`, and copied `prior/` scratch (558 MB freed; `/srv/lanes/EXP-U55` now 32 MB including `out.jsonl`).
- `perf2bm` and `perf3bm`: read-only inspection only; zero locks taken, zero throwaway qubes created, zero state changed.
- No GitHub issues/PRs/comments posted, no mails sent, no tracker commits made, no judge-queue items added.
