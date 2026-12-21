# Summary — Chunk X43-0064 (`r43`, `tools/libs/light/libxl_create.c:1489-2514`)

## Counts

- **Functions:** 23 (all `built=yes`)
- **Clean:** 14
- **Lead:** 4 (`domain_soft_reset_cb`, `do_domain_soft_reset`, `soft_reset_dm_suspended`, `domain_create_cb`)
- **Unreachable:** 5 (`libxl__colo_restore_setup_done`, `libxl__srm_callout_callback_static_data_done`, `libxl__srm_callout_callback_restore_results`, `set_disk_colo_restore`, `libxl_domain_create_restore`)
- **Not-built:** 0
- **Distinct leads reported in `FINDINGS.md`:** 5 (`X43-0064-01` through `X43-0064-05`; `do_domain_soft_reset` and `soft_reset_dm_suspended` each contain two defects, and `X43-0064-04` spans `do_domain_soft_reset:2307,2328` and `domain_create_cb:2425`)

## Leads by Confidence

### High defect / High trigger under Qubes defaults
- **`X43-0064-01`** (`tools/libs/light/libxl_create.c:2286`, `domain_soft_reset_cb` / `do_domain_soft_reset`): `do_domain_soft_reset` allocates `srs` via `GCNEW(srs)` without calling `libxl__domain_build_state_init`, leaving `dcs->build_state.dm_monitor_fd == 0`. Under Qubes OS 4.3 defaults, any HVM qube (`sys-net`, `sys-usb`, standalone HVMs) triggers `virtxend` -> `libxl_domain_soft_reset` via `SCHEDOP_shutdown(SHUTDOWN_soft_reset)`, `rename()` at `:2275` deterministically fails (`ENOENT`, because Qubes patches `0612`/`1003`/`0618` do not write `qemu-save.<domid>`), and `domcreate_complete` (`:2124`) executes `close(0)` in root `virtxend`. Duplicate of `r44` lead `X44-0216-01` (verified in `XV-023`).
- **`X43-0064-05`** (`tools/libs/light/libxl_create.c:2400`, `soft_reset_dm_suspended` / `do_domain_soft_reset`): `do_domain_soft_reset` calls `libxl__domain_suspend_init` (`:2379`), which opens a suspend-evtchn lockfile FD and Xen event-channel port for the guest and Linux stubdomain, but `soft_reset_dm_suspended` (`:2400`) calls only `libxl__domain_suspend_dispose` without `xc_suspend_evtchn_release`, leaking up to two FDs and event-channel bindings in `virtxend` on every HVM soft reset. Duplicate of `r44` lead in `XF44-0226`.

### Medium defect / High or Medium trigger under Qubes defaults
- **`X43-0064-02`** (`tools/libs/light/libxl_create.c:2391`, `soft_reset_dm_suspended`): ignores `int rc` from `libxl__domain_suspend_device_model`, proceeding to `xs_release_domain` (`:2408`) and `libxl__domain_destroy(soft_reset=true)` (`:2414`) even if a compromised stubdom refuses or fails suspend (`trigger: high`). Noted in `XF44-0216` and earlier soft-reset verdicts (`v-w1-m1m2-verdict.json`, `v-w2-xen-verdict.json`).
- **`X43-0064-03`** (`tools/libs/light/libxl_create.c:2388`, `do_domain_soft_reset`): all six early `goto out` error exits return `AO_CREATE_FAIL(rc)` without calling `libxl_domain_config_dispose(&srs->cdcs.dcs.guest_config_saved)`, permanently leaking a `NOGC` heap copy of `libxl_domain_config` in `virtxend`; deterministically triggerable by a compromised HVM stubdomain via an incomplete `device-model/<domid>/physmap/<x>` directory (`trigger: medium`). Duplicate of `r44` lead `X44-0216-03` (`XV-023`).

### High defect / Low trigger under Qubes defaults
- **`X43-0064-04`** (`tools/libs/light/libxl_create.c:2328`, `do_domain_soft_reset` / `domain_create_cb:2425`): stores stack-local `&domid_out` in `cdcs->domid_out`, causing a 4-byte stack use-after-return write in `domain_create_cb:2425` whenever `libxl_domain_soft_reset` is called asynchronously (`ao_how != NULL`). Trigger rated `low` under Qubes defaults because both Qubes `libvirt` (`12.8.0`) and `xl` pass `ao_how = NULL` (synchronous mode). Duplicate of `r44` lead `X44-0216-04` (`XV-023`).

## Tree Comparison and Dom0-Only Notes

- `r43` lines `1489-2514` are byte-identical to `r44` lines `1467-2492` (`0` diff lines). Qubes patch `1202` (`domcreate_vgt_instance` at `:1911-1913`) is identical in both trees and uses only dom0-configured parameters.
- Dom0-only defects noted (outside attacker threat model): `domcreate_launch_dm:1898-1909` calls `goto error_out` -> `domcreate_complete` after starting async `libxl__spawn_*_dm` if `libxl__grant_vga_iomem_permission` fails (only with dom0 `gfx_passthru` + VGA/IGD passthrough); `do_domain_create:2211,2219,2245` leaks `guest_config_saved` if `restore_fd` `fcntl` fails (dom0 restore only, unused under Qubes).

## Gate Check and Model Record

- `python3 /srv/lanes/xenwave/ledger_check.py X43-0064 LEDGER.tsv`: `OK X43-0064 rows=23` (exit 0).
- Model used (from session transcript `PI_SESSION_FILE`): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`) for all steps (source review, function ledger, bug-class checklist, upstream/tracker/r44/xenidx verification, findings, and summary; no refusal fallbacks occurred).
