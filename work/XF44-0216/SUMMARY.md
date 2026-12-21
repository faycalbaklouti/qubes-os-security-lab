# Summary — Lane XF44-0216 (Chunk X44-0216)

- **Chunk:** `X44-0216` | tree `r44` | class `G` | `tools/libs/light/libxl_create.c:1467-2492` (1026 lines)
- **Ledger gate:** `OK X44-0216 rows=23` (`python3 /srv/lanes/xenwave/ledger_check.py X44-0216 LEDGER.tsv`)
- **Comparison with `r43`:** `r43:1489-2514` is byte-for-byte identical to `r44:1467-2492`; all five leads apply equally to `r43`.

## Function Verdict Counts (`LEDGER.tsv`)

| Metric | Count |
|---|---:|
| Total functions | 23 |
| `clean` | 14 |
| `lead` | 4 |
| `unreachable` | 5 |
| `not-built` | 0 |
| Distinct leads in `FINDINGS.md` | 5 |

(`do_domain_soft_reset` contains two distinct defects `X44-0216-03` and `X44-0216-04` and also causes the uninitialized `dm_monitor_fd` exercised at `domain_soft_reset_cb:2264` in `X44-0216-01`.)

## Leads by Confidence

### High defect / High trigger under Qubes defaults
- **`X44-0216-01`** (`tools/libs/light/libxl_create.c:2264`, `domain_soft_reset_cb` / `do_domain_soft_reset`): `do_domain_soft_reset` zero-allocates `srs` without calling `libxl__domain_build_state_init`, leaving `dcs->build_state.dm_monitor_fd == 0`. Under Qubes OS defaults, any HVM qube (including `sys-net` and `sys-usb`) can invoke `SCHEDOP_shutdown(SHUTDOWN_soft_reset)` (reason 5), which `libvirtd` handles unconditionally by calling `libxl_domain_soft_reset`. Because Qubes patch `0610` (`r43`: `0612`) suspends Linux stubdomains without writing `/var/lib/xen/qemu-save.<domid>`, `domain_soft_reset_cb:2253` `rename()` always fails (`ENOENT`) and jumps to `domcreate_complete` (`2264`) before `initiate_domain_create` (`2260`) initializes `dm_monitor_fd` to `-1`, causing `libxl__domain_build_state_dispose` (`1021-1023`) to execute `close(0)` inside dom0 `libvirtd`.

### Medium defect / High trigger under Qubes defaults
- **`X44-0216-02`** (`tools/libs/light/libxl_create.c:2369`, `soft_reset_dm_suspended`): ignores `rc` from `libxl__domain_suspend_device_model`, proceeding to `xs_release_domain` and `libxl__domain_destroy(soft_reset=true)` even after device-model/stubdomain suspend failure, then entering `domain_soft_reset_cb` (which writes stubdom `physmap/*` under dom0's `/local/domain/0/device-model/<domid>` because `libxl_get_stubdom_id` returns `0` after stubdom teardown, then hits `rename()` failure -> `X44-0216-01`).
- **`X44-0216-03`** (`tools/libs/light/libxl_create.c:2365`, `do_domain_soft_reset`): error exits returning `AO_CREATE_FAIL(rc)` never call `libxl_domain_config_dispose(&srs->cdcs.dcs.guest_config_saved)` after `libxl_domain_config_copy(ctx, ...)` (`2297`). A compromised HVM stubdomain can force `libxl__save_emulator_xenstore_data` (`2347`) to fail via an incomplete `device-model/<domid>/physmap/<entry>` directory, deterministically leaking a heap copy of `libxl_domain_config` inside `libvirtd` (same missing dispose exists on the unused restore path at `do_domain_create:2197,2223`).

### High defect / Low trigger under Qubes defaults
- **`X44-0216-04`** (`tools/libs/light/libxl_create.c:2306`, `do_domain_soft_reset`): stores stack-local `&domid_out` in `cdcs->domid_out`, causing a 4-byte stack use-after-return write at `domain_create_cb:2403` whenever `libxl_domain_soft_reset` is called asynchronously (`ao_how != NULL`). Not triggered by Qubes's `libvirtd` (`libvirt_driver_libxl.so:0x146f5` passes `ao_how = NULL`).
- **`X44-0216-05`** (`tools/libs/light/libxl_create.c:1885`, `domcreate_launch_dm`): calls `libxl__grant_vga_iomem_permission` *after* starting asynchronous `libxl__spawn_stub_dm` / `libxl__spawn_local_dm` (`1877/1879`), and jumps to `error_out` -> `domcreate_complete` (`1938`) on failure while `dcs->sdss` is still active (or already completed on sync failure), causing double-completion / use-after-free / `assert(!ao->complete)` abort. Dom0-only configuration/error path (requires `gfx_passthru` / IGD passthrough); not guest-triggerable.

## Scope Note Check (`scope.tsv`)

Class `G` is accurate, but for lines `1467-2492`:
1. `scope.tsv` omits the primary guest entry point into this chunk: unprivileged HVM guests trigger `libxl_domain_soft_reset` via `SCHEDOP_shutdown(SHUTDOWN_soft_reset)` (reason 5) because Qubes's `libvirtd` (`libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64`) invokes it unconditionally regardless of `<on_reboot>preserve</on_reboot>`.
2. The xenstore nodes read directly inside this chunk (`store/ring-ref`, `console/ring-ref`, `console/tty`) are `roperm`/`ro_front` (dom0-writable only); the attacker-writable xenstore subtree reaching this chunk is the stubdomain's `/local/domain/<dm_domid>/device-model/<domid>/physmap` via `libxl__save_emulator_xenstore_data`.

## Model Record (from session transcript)

- **Model used for all steps** (metadata inspection, source-order review of all 23 functions, incremental `LEDGER.tsv` / `LEDGER.times` recording, bug-class pass in `CHECKLIST.md`, upstream/tracker/r43 duplicate and `xenidx.py` variant checks, `FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`).
- **Refusal fallbacks triggered:** none (100% of assistant turns ran on `ai-gateway/gemini/gemini-4-neon`).
- **Submitted code or public prose written:** none (internal source-review lane only).
