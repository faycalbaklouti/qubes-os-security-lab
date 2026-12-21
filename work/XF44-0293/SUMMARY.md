# Summary for XF44-0293 (chunk X44-0293, r44, class D0)

## Scope and counts

- **Chunk:** `X44-0293` (`r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue, class `D0`)
- **Files:** `xen/common/hypfs.c:1-740` (36 functions), `xen/common/keyhandler.c:1-586` (18 functions), `xen/common/monitor.c:1-151` (3 functions)
- **Functions reviewed:** `57`
- **Verdicts in `LEDGER.tsv`:**
  - `unreachable`: `55` (48 dom0/serial/crash only, 7 boot only)
  - `lead`: `2` (both dom0-only memory-safety `code-note` entries; `0` guest-reachable security leads)
  - `clean`: `0`
  - `not-built`: `0`
- **Class changes:** `0` functions moved to `G` (see `CLASS.md`)
- **Gate check:** `ledger_check.py X44-0293 LEDGER.tsv` -> `OK X44-0293 rows=57`

## Leads

1. `LEAD X44-0293-01` (`xen/common/hypfs.c:685`, `do_hypfs_op`, `code-note`, not security): `static char path[XEN_HYPFS_MAX_PATHLEN]` is shared across CPUs under shared `hypfs_read_lock()`, allowing concurrent dom0 `XEN_HYPFS_OP_read` calls to overwrite the validated NUL terminator and cause out-of-bounds `strchr()` reads in `hypfs_get_entry_rel()`. Ratings: `defect: medium`, `trigger under Qubes defaults: low`. Unfixed in `r44`, `r43`, and upstream `dev-qubes` (`119f9b8f47`); already tracked and held as non-security in `work/XK-e2e2/kits/xen-hypfs-path-buffer/` and `work/XEN-KITS-PUBLIC/held-addenda/XKe2e2-xen-xen-hypfs-path-buffer.md`.
2. `LEAD X44-0293-02` (`xen/common/keyhandler.c:338`, `dump_domains`, `code-note`, not security): dereferences `v->vcpu_info_area.map` via `vcpu_info()` under only `rcu_read_lock(&domlist_read_lock)` without holding `domain_lock(d)` or `domctl_lock`, racing `unmap_guest_area(v, &v->vcpu_info_area)` in `domain_kill()` and `domain_soft_reset()` which calls `unmap_domain_page_global()` and `put_page_and_type()` without RCU synchronization (`#PF` use-after-unmap in debug builds or >5 TiB RAM; 1-byte directmap UAF read in Qubes release builds within directmap). Ratings: `defect: medium`, `trigger under Qubes defaults: low`. Unfixed in `r44`, `r43`, and upstream `dev-qubes` (`119f9b8f47`); not found in `/srv/qubes-lab/tracker` or `xsa-history.tsv`.

## Class check summary

- `xen/common/hypfs.c` stays `D0`: `do_hypfs_op()` checks `xsm_hypfs_op(XSM_PRIV)` before reading any arguments (`hypfs.c:687`), dom0 tools (`xenhypfs`, `libxl_set_parameters`) pass admin data only, and 4 tree-registration helpers (`add_entry`, `hypfs_add_dir`, `hypfs_add_dyndir`, `hypfs_add_leaf`) are boot-only `__initcall` paths.
- `xen/common/keyhandler.c` stays `D0`: all runtime keyhandlers require dom0 `XEN_SYSCTL_debug_keys` (`xsm_sysctl(XSM_PRIV)` at `sysctl.c:45`), physical serial console RX (`__serial_rx`), or `kexec_crash()`; 3 registration/setup functions (`register_keyhandler`, `register_irq_keyhandler`, `initialize_keytable`) are boot-only `__init`.
- `xen/common/monitor.c` stays `D0`: `monitor_domctl()` is gated by `xsm_domctl(XSM_PRIV)` (`domctl.c:550`, verified post-XSA-492); `monitor_guest_request()` returns immediately on `d->monitor.guest_request_enabled == false` without reading guest data; and every caller of `monitor_traps()` requires dom0-configured `vm_event`/monitor state (`mem_access_memop()` rejects stub domains at `mem_access.c:55` with `-ENODEV` when `d->vm_event_monitor` is unset).

## Model record (from session transcript)

- **Class check, source review, duplicate search, ledger and notes:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; all assistant turns in session transcript `2026-12-21T06-42-09-766Z_01a29756-10e6-734f-90fc-8240bbb4f9c6.jsonl`; no refusal fallbacks occurred).
- **No fix code or public submission prose was written** (defensive source review lane only).
