# XEN-ROUTE-B7B12-NEON: Independent Security Routing and Duplicate Review (B7-B12)

Independent Gemini 4 Neon cross-family routing, source-parity, and duplicate review of all 26 rows across batches B7, B8, B9, B10, B11, and B12 in `<lanes>/xenwave/c6-remaining-matrix.tsv`, incorporating the verified GPT-6.3 Astra fact/line/duplicate checks (`XEN-TRIAGE-B7B8-FACT-ASTRA`, `XEN-TRIAGE-B9-12-FACT-ASTRA`) and direct read-only inspection of `<lanes>/xenwave/trees/{r44,r43}`, `SUPPORT.md`, upstream Xen `AGENTS.md` section 5.1/5.5, `<lanes>/tracker-push/docs/submissions.md`, `<lanes>/tracker-push/ops/completion-2026-12-12/ACTIONS.md`, `<lanes>/tracker-push/work/XEN-DEVEL-PLAN-FIX2-SOL/REPORTS.md`, and `<lanes>/xenwave/earlier-reviews.tsv`.

All 21 Astra source-line, provenance, alias, and memory-unit errata (13 in B7-B8, 8 in B9-B12) were re-verified directly against `r44` and `r43` and carried into `ROUTING.tsv`. No missed external duplicates were found across prior Xen mails, `QubesOS/qubes-issues`, `REPORTS.md`, or batches B1-B6.

## Route Counts

### Per-Channel Action Totals (matches `STATUS`)

| Channel / Outcome | Count | Notes |
|---|---:|---|
| `xen-security` | 13 | 11 `xen-security` only + 2 `xen-security + qubes-issue` (patchless, no-embargo, state public tracker; no Qubes tags in email subjects) |
| `qubes-issue` | 5 | 2 `xen-security + qubes-issue` + 2 `xen-devel + qubes-issue` + 1 `qubes-issue` only (all `[sec:low]`, Minor bug template; zero DoS-only issues) |
| `xen-devel` | 3 | 1 `xen-devel` only + 2 `xen-devel + qubes-issue` (patchless public bug reports citing Xen `AGENTS.md` 5.1 Step 1 / 5.5) |
| `tracker-note` | 5 | Non-security hardening, already-fixed upstream with refuted stall, or low-impact stubdom-local bugs |
| `hold-lab` | 1 | Requires asynchronous bare-metal AMD-Vi hardware test before routing |
| `dup/merged` | 3 | 2 `duplicate` (of B4 `X44-0343-01` and B6 `V-001C-03`) + 1 `merged` (into B9 `V-001C-01`) |

### Mutually Exclusive Row Breakdown (26 rows total)

| `final_route` | Rows | IDs |
|---|---:|---|
| `xen-security` | 11 | `X44-0147R-06`, `X44-0226-02`, `X44-0226-04`, `X44-0229-01`, `X44-0249-02`, `X44-0253-04`, `X44-0249R-06`, `V-001C-01`, `X44-0003-02`, `X44-0218-01`, `X44-0218-02` |
| `xen-security + qubes-issue` | 2 | `X44-0275-01`, `X44-0216-01` |
| `xen-devel + qubes-issue` | 2 | `X44-0147R-02`, `X44-0219-03` |
| `qubes-issue` | 1 | `X43-0013-01` |
| `xen-devel` | 1 | `X43-0020-01` |
| `tracker-note` | 5 | `X44-0147R-04`, `V-033-01`, `X44-0231-01`, `X44-0247-01`, `X44-0254-01` |
| `hold-lab` | 1 | `X44-0153-01` |
| `duplicate` | 2 | `X43-0112-01`, `V-001B-03` |
| `merged` | 1 | `X44-0004-01` |
| Total | 26 | B7 (8), B8 (8), B9 (1), B10 (4), B11 (1), B12 (4) |

## Actionable `xen-security` Items (13)

All 13 go to `security@xenproject.org` as patchless bug reports (no Cc, public from the start, no embargo, link public tracker proof, never put Qubes `[sec:*]` tags in the subject). Where paired, one combined mail is recommended.

1. `B7 X44-0147R-06` (`r44`, `r43`, `xen-security` only): `__pci_enable_msix()` leaves MSI on `pdev->msi_list`, breaking `pci_restore_msi_state()` (debug `ASSERT`, release `BUG()` when `!memory_decoded` or stale MSI control written to MSI-X). Symmetric twin of our 17 Dec `security@xenproject.org` report on `__pci_enable_msi()` (advisory 87); state mainline Linux PV dom0 `PHYSDEVOP_restore_msi` caveat honestly.
2. `B7 X44-0275-01` (`r44`, `r43`, `xen-security + qubes-issue` `[sec:low]`): Stale physical `%dr6` persists across context switches (`paravirt_ctxt_switch_from`, `vmx_save_dr`) and leaks/injects 2-6 sticky `%dr6` bits into incoming PV64 `#DB` handlers under default IDT delivery (`XL-040` 14/14 including bare-metal Qubes 4.3.2 Intel and AMD). Mail Xen first, then open Minor bug report on `QubesOS/qubes-issues`.
3. `B8 X44-0226-02` (`r44`, `r43`, `xen-security` only): Unprivileged guest looping `EVTCHNOP_send` on `device/suspend/event-channel` pins dom0 `libxl` inside `evtchn_fd_callback()` under `CTX_LOCK` past the 60 s suspend timeout (`60.877-75.000 s` live on bare-metal Qubes 4.3.2 `perf2bm` and nested `r44`). Covers `X44-0229-02` and `X43-0072-02`.
4. `B8 X44-0226-04` (`r44`, `r43`, `xen-security` only): `libxl__domain_suspend_dispose()` omits `xc_suspend_evtchn_release()`, leaking +1 `XEN_RUN_DIR/suspend-evtchn-<domid>.lock` FD (`F_WRLCK`) and +1 dom0 evtchn port per cycle; upstream HVM guest with default `on_soft_reset="soft-reset"` loops autonomously (`9.54-15.87 Hz`). Covers `X43-0064-05`, `X43-0072-05`, and downstream `V-024-02`.
5. `B8 X44-0229-01` (`r44`, `r43`, `xen-security` only): `watchfd_callback()` unbounded loop + `xswait_xswatch_callback()` `xs_read()` + O(N^2) `libxl__ptr_add()` lets an unprivileged guest (`control/shutdown`) or driver domain (`backend/vif/.../state`) lock `CTX_LOCK` past timeouts (up to `300.877 s`) and grow `VmRSS` unboundedly (`+81.72 MiB`). Merges `X44-0213-01`; fixing `libxl__ptr_add()` to O(1) also resolves `X44-0231-01`'s shared helper.
6. `B8 X44-0249-02` (`r44`, `r43`, `xen-security` only): Any single unprivileged guest triggers repeated unthrottled `corrupt()` + 3 syslog lines + full `check_store()` DB walks in C `xenstored` `rm_node()` (`WALK_TREE_ERROR_STOP`, zero WRL debit, violating `core.c:1739`). Covers redo `X44-0249R-04`; cross-reference B5 `V-026-01` (`delete_child()`).
7. `B8 X44-0253-04` (`r44`, `r43`, `xen-security` only): Two cooperating unprivileged domains trigger double `corrupt()` + 2x `check_store()` + 6 syslog lines per `XS_RM` with zero WRL debit and leak orphaned `<gen>/<path>` entries in `nodes` (`domain_acc_add` `Missing domain` + `delnode_sub`). Covers redo `X44-0249R-05`; pair or cross-reference with `X44-0249R-06`.
8. `B8 X44-0249R-06` (`r44`, `r43`, `xen-security` only): `clean_store_()` truncates `<gen>//local/domain/...` to `"<gen>"` and passes `"<gen>"` to `db_delete()`, making orphaned transaction entries from `X44-0253-04` permanent across domain teardown and `check_store()` (`VmRSS +1.91-2.67 MiB`, `RssAnon +1.91-2.46 MiB` for 500x1850 B entries). Pair or cross-reference with `X44-0253-04` and note `V-R03-01` re-entrancy caution.
9. `B9 V-001C-01` (`r44`, `r43`, `xen-security` only): Unprivileged `>=33`-vCPU x86 (or `>=2`-vCPU Arm64, source-verified) guest permanently mutates host-global `dummy_vcpu_info.evtchn_pending_sel` and `evtchn_upcall_pending` across domain lifetimes, suppressing `vcpu_mark_events_pending()` (`XL-059`) and driving live guest-visible `HVMIRQ_callback_vector` interrupt storms on other domains' unregistered high vCPUs (`XL-058`). Canonical unified mail merging B10 `X44-0004-01`; remove wrong alias `X43-0019-03`.
10. `B10 X44-0003-02` (`r44`, `r43`, `xen-security` only): Unprivileged `>=2`-vCPU `x86_64` PV guest failing `ctrlreg[1]` in `arch_set_info_guest()` leaves `v->arch.guest_table` pinned across retries, permanently leaking host RAM L4 pages and creating indestructible dying zombie domains until host reboot (`XL-001N` and `XL-058`). Covers `X43-0002-02`.
11. `B12 X44-0216-01` (`r44`, `r43`, `xen-security + qubes-issue` `[sec:low]`): `do_domain_soft_reset()` omits `libxl__domain_build_state_init()`, leaving `dm_monitor_fd == 0`, so any error in `domain_soft_reset_cb()` executes `close(0)` in dom0 `libvirtd`/`virtxend` (unconditional `rename()` `ENOENT` on default Qubes HVM+stubdom qubes due to Qubes patches `0610`/`0612`, `0616`/`0618`, `1003`, proving `EBADF` and cross-file writes on reused fd 0). Covers `X43-0064-01`. Mail Xen first, then open Minor bug report on `QubesOS/qubes-issues`.
12. `B12 X44-0218-01` (`r44`, `r43`, `xen-security` only): Unprivileged guest looping writes to its own `device/vif/0/state` while `online == 1` permanently leaks `nested_ao` and `gc` heap allocations in driver-domain `xl devd` (`+1,388 kB` in `5.55 s` / `~250 kB/s` on bare-metal Qubes 4.3.2 `debian-13-xfce` NetVM, zero reclamation). Covers `X43-0066-01`; may pair with `X44-0218-02`.
13. `B12 X44-0218-02` (`r44`, `r43`, `xen-security` only): Synchronous `goto out;` in `libxl__initiate_device_generic_remove()` frees 144-byte `nested_ao` before `remove_device()` and `check_and_maybe_remove_guest()` use `nested_ao->gc` (plus `skip:` frees before cleanup). Pair with `X44-0218-01` in one `xl devd` `nested_ao` lifecycle report (or cross-referenced companion), stating plainly per `AGENTS.md` 5.3 that Valgrind UAF was proven via Qubes patch `0605`/`0606` synchronous exit while the upstream `!state` TOCTOU race is source-verified only. Covers `X43-0066-02`; distinct from B5 `V-023-01`.

## Actionable `qubes-issue` Items (5)

All 5 carry `[sec:low]` and use the `QubesOS/qubes-issues` **"Minor bug report (Markdown template)"**. Zero DoS-only host crashes or availability-only bugs are routed to `qubes-issues`.

1. `B7 X44-0147R-02` `[sec:low]` (`xen-devel + qubes-issue`, `r44` & `r43`): Disjoint locking on `pdev->msi_list` (`d->pci_lock` + `d->event_lock` vs `pcidevs_lock()`) exposes Ring-0 Xen heap UAF/list corruption to a compromised default PV64 stub domain (`sys-net-dm`/`sys-usb-dm`, `allow_interrupt_control=1` via Qubes patch `0617`/`0619`).
2. `B7 X44-0275-01` `[sec:low]` (`xen-security + qubes-issue`, `r44` & `r43`): Stale physical `%dr6` leaks and injects sticky debug status bits across domains into PV64 dom0 / PV64 `#DB` handlers (live 14/14 including bare-metal Qubes 4.3.2 Intel and AMD). File after `security@xenproject.org` mail.
3. `B7 X43-0013-01` `[sec:low]` (`qubes-issue` only, `r43` / Qubes 4.3 only): Qubes 4.3 enables `CONFIG_XENOPROF=y` under `CONFIG_EXPERT=y` in `qubes-vmm-xen` `release4.3` `config:82,133`, exposing an unlocked `share_xenoprof_page_with_guest()` race to a compromised PV64 stub domain + peer (live `<=1.0 s` / `<=1.5 s` release-build Ring-0 NULL-owner crash + source-verified Ring-0 `d->xenpage_list` double-insertion corruption, XSA-26 class). Recommend `# CONFIG_XENOPROF is not set`.
4. `B12 X44-0216-01` `[sec:low]` (`xen-security + qubes-issue`, `r44` & `r43`): Unprivileged HVM qube requesting soft reset hits deterministic `rename()` `ENOENT` (under Qubes patches `0610`/`0612`, `0616`/`0618`, `1003`) and executes `close(0)` in dom0 `virtxend`, causing `EBADF` and cross-fd write corruption on reused fd 0. File after `security@xenproject.org` mail.
5. `B12 X44-0219-03` `[sec:low]` (`xen-devel + qubes-issue`, `r44` / Qubes 4.4 only): Runtime CD-ROM change (`qvm-block attach --option devtype=cdrom --option frontend-dev=xvdd`) on an HVM qube with a compromised Linux stubdomain frees `cis` while `cis->aodev` watches/timers remain linked in `CTX`, causing deterministic heap UAF and stock `SIGSEGV` in dom0 `libxl`/`virtxend`. Qubes 4.3 (`r43`) is unaffected (`ERROR_INVAL`).

## Actionable `xen-devel` Items (3)

All 3 are patchless public bug reports to `xen-devel@lists.xenproject.org` explaining why Xen `AGENTS.md` 5.1 Step 1 excludes `security@xenproject.org` (per section 5.5). Dispatch timing remains subject to the orchestrator's public non-security reporting policy (note `X44-0147R-02` and `X44-0219-03` are Qubes `[sec:low]` items).

1. `B7 X44-0147R-02` (`r44`, `r43`, `xen-devel + qubes-issue`): `pdev->msi_list` mutated/freed under `d->pci_lock` + `d->event_lock` while `pci_msi_conf_write_intercept()` and `pci_restore_msi_state()` walk it under `pcidevs_lock()`.
2. `B7 X43-0020-01` (`r44`, `r43`, `xen-devel` only): `hvmop_get_mem_type()` performs an unlocked foreign P2M walk across `p2m_teardown()` (`0x5a5a5a5a5a5a5a5a` poisoned EPT page walk under non-`libxl` `xc_domain_destroy()`). Mitigated in Qubes/libxl because `libxl__domain_destroy()` pauses the stubdomain first. Canonical for `X44-0038-01`, `X44-0108-01`, and `X43-0043-01`.
3. `B12 X44-0219-03` (`r44` only, `xen-devel + qubes-issue`): `libxl_cdrom_insert()` starts async stubdomain `cis->aodev` PV disk remove/add without stopping `cis->time` or `cis->qmp`, causing heap UAF and `SIGSEGV` in `beforepoll_internal()` on QMP disconnect or 40 s timeout. Merges `X44-0220-01`.

## `tracker-note` Items (5)

1. `B7 X44-0147R-04` (`r44`, `r43`): `msi_set_mask_bit()` / `__pci_disable_msix()` `host_maskall` fallback check blocked under default `permissive=0`; IOMMU IRTE blocks freed vector (`INTR-REMAP reason 22` log only).
2. `B7 V-033-01` (`r43` only): `reprogram_timer()` non-TDT LAPIC multiply overflow already fixed publicly in `4.20.4`/`4.21.2`/`4.22.0` (`4f14d97a62`, `76b359a878`, `d5c70a51bf`); `XL-039` live-refuted any CPU stall on `r43`.
3. `B8 X44-0231-01` (`r44`, `r43`): Stubdom QMP trigger of O(N^2) `libxl__ptr_add()`; excluded from `xen-security` by `AGENTS.md` 5.1 Step 1, QMP receive loop already routed to `xen-devel` under B5 `X44-0243-02`, and O(1) `libxl__ptr_add()` fix already covered under B8 `X44-0229-01` (`xen-security`).
4. `B8 X44-0247-01` (`r44`, `r43`): Compromised stubdomain pinning its own per-stubdom `vchan-socket-proxy` in `discard_buffers()`; excluded by Xen `AGENTS.md` 5.1 Step 1 and `r44/SUPPORT.md:265-266`. Cross-references `X43-0082-01` and parallel Qubes copy `Q44-G-0080-04`.
5. `B11 X44-0254-01` (`r44`, `r43`): Unkeyed 32-bit DJB2 in C `xenstored` `hashtable.c`; default configured quotas (`1000` nodes, `2.5 MiB`) cap single-guest overhead to `+3.08-6.67 us/read` cross-domain and `<=93.20 ms` wall (`<=89.33 ms` journal) on dom0-only `check_store()`, failing `AGENTS.md` 5.1 Step 3 DoS bar. Keep out of public `xen-devel` while B8 `X44-0249-02`/`X44-0253-04` are pending.

## `hold-lab` (1) and `duplicate` / `merged` (3)

- `B10 X44-0153-01` (`hold-lab`, `r44` & `r43`): AMD-Vi `flush_command_buffer()` shared per-CPU `poll_slot` (twin of held B4 Intel VT-d `V-016-01`). `XL-015N` ran under synchronous QEMU TCG (`pre_send_done=0`, `async_pend=0`, `spin_iters=0`); requires bare-metal asynchronous AMD-Vi hardware confirmation of early return before routing to `xen-security` (else `tracker-note`).
- `B7 X43-0112-01` (`duplicate` of B4 `X44-0343-01`, `xen-security + qubes-issue` `[sec:mid]`): `r43` copy of CPU 0 `BHI_DIS_S` omission; `XL-043` adds direct `4.19.6` release `rdmsrl(MSR_SPEC_CTRL)` confirmation for the canonical B4 report.
- `B10 X44-0004-01` (`merged` into B9 `V-001C-01`, `xen-security`): `vcpu_mark_events_pending()` half of the host-global `dummy_vcpu_info` defect; folds `XL-058`'s live `r44` `HVMIRQ_callback_vector` interrupt storm into `V-001C-01`'s single mail.
- `B10 V-001B-03` (`duplicate` of B6 `V-001C-03`, `xen-security + qubes-issue` `[sec:low]`): exact `XV-001B` copy of `XEN_DOMCTL_iomem_permission(allow=0)` stale `p2m_mmio_direct` mapping (already merged with PIO sibling `X44-0005-01` in B6).
