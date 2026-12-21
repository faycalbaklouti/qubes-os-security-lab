# Summary — XF44-0214 (`X44-0214`, `tools/libs/light/libxl_console.c:1-858`)

## Counts
- Total functions reviewed: 25 (`ledger_check.py`: `OK X44-0214 rows=25`)
- `clean`: 22
- `lead`: 2
- `unreachable`: 1 (`libxl__device_vuart_add`, ARM SBSA vUART only)
- `not-built`: 0

## Leads by confidence
1. **High defect / Low trigger under Qubes defaults** — `X44-0214-01` (`tools/libs/light/libxl_console.c:335`, `libxl__device_console_add`):
   Passes `console->output` to `ro_front` without a `""` fallback when `console->output == NULL` (unlike `tty` on lines 338-341). Because `libxl__xs_writev_perms()` skips NULL values (`libxl_xshelp.c:62`), secondary consoles (`devid > 0`, whose frontend directory is owned by `domid`) are created without an `output` node when `console->output == NULL` — specifically `STUBDOM_CONSOLE_RESTORE` (console 2) during a normal non-restore boot in `spawn_stub_launch_dm()` (`libxl_dm.c:2342-2346`). This re-opens the XSA-57 missing-node permission gap, letting a stubdomain create `/local/domain/<dm_domid>/device/console/2/output` with an arbitrary QEMU chardev spec when dom0 PV QEMU serves stubdom consoles. Mitigated under Qubes defaults by `xen.xml` (no HVM `<serial>`, `<graphics type="qubes"/>`) and Qubes patches `1003` (`num_console = 1`) and `0616`/`0618` (no unconditional dom0 `pvqemu`), but present verbatim in upstream Xen (`r44`, `r43`, and newest `dev-qubes` HEAD `119f9b8f47`).
2. **Medium defect / Low trigger under Qubes defaults** — `X44-0214-02` (`tools/libs/light/libxl_console.c:512`, `libxl__device_channel_from_xenstore`):
   Calls `libxl__xs_read_checked(gc, XBT_NULL, ".../connection", &tmp)` and passes `tmp` directly to `strcmp(tmp, "pty")` without checking `if (!tmp)`. Because `libxl__xs_read_checked()` returns `0` with `tmp == NULL` on `ENOENT`, concurrent domain teardown between `libxl__append_channel_list:554` and `libxl__device_channel_from_xenstore:509` (or any console with `name` and no `connection`) causes a NULL pointer dereference crash in the dom0 caller. Qubes `xen.xml` configures no Xen channels by default. (Also noted dom0-only error-path leaks in `libxl_device_channel_list:594-601` / `libxl__append_channel_list:566-571` and `libxl_vncviewer_exec:240-268`, plus an out-of-chunk `libxl__xs_read_checked` NULL-deref variant in `libxl_usb.c:167-169, 719-737`.)

## Scope note check (`scope.tsv`)
`scope.tsv` notes that `libxl_console.c` *"reads xenstore nodes a guest (its own `/local/domain/<id>/` tree), a stub domain (`device-model/<id>/`) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies"*. Specifically for `libxl_console.c`, it does **not** read `device-model/<id>/` or QMP replies directly; its guest-facing XenStore boundary consists of reading `/local/domain/<id>/console/*`, `/serial/<n>/tty`, and `/device/console/<n>/*` and **creating** the console XenStore frontend directories and XSA-57 `ro_front` permissions (`libxl__device_console_add`).

## Model record
- Source review, caller/variant analysis, checklist, and findings: `ai-gateway/gemini/gemini-4-neon` (verified from session transcript; no refusal fallbacks occurred).
- No patches or public prose were authored (defensive source review lane only).
