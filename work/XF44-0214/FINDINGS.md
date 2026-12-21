# Findings — X44-0214 (`tools/libs/light/libxl_console.c:1-858`)

## LEAD X44-0214-01 | tools/libs/light/libxl_console.c:335 | Missing NULL fallback for console->output bypasses XSA-57 ro_front protection on secondary stubdom console 2

### Path from attacker to the line
- Domain/stubdomain creation in dom0:
  - `domcreate_launch_dm()` (`tools/libs/light/libxl_create.c:1876-1877`) -> `libxl__spawn_stub_dm()` -> `spawn_stub_launch_dm()` (`tools/libs/light/libxl_dm.c:2260-2378`).
  - When `guest_config->b_info.u.hvm.serial` or `serial_list` is non-NULL, `spawn_stub_launch_dm()` leaves `num_console >= STUBDOM_SPECIAL_CONSOLES + 1` (4+) (`libxl_dm.c:2266, 2304-2310`; bypassing the Qubes patch `1003` `else num_console = 1` branch at `libxl_dm.c:2311-2313`).
  - `console = libxl__calloc(gc, num_console, sizeof(libxl__device_console))` (`libxl_dm.c:2315`) zero-initializes `console[2].output = NULL`.
  - For `i == STUBDOM_CONSOLE_RESTORE` (2) on any non-restore boot (`d_state->saved_state == NULL`), `libxl_dm.c:2342-2346` leaves `console[2].output == NULL`.
  - `libxl_dm.c:2373` calls `libxl__device_console_add(gc, dm_domid, &console[2], NULL, &device)`.
  - `libxl__device_console_add()` (`tools/libs/light/libxl_console.c:335-336`) appends `("output", console->output)` (i.e. `("output", NULL)`) to `ro_front`, then calls `libxl__device_generic_add()` (`libxl_console.c:354-357`).
  - `libxl__device_generic_add()` (`tools/libs/light/libxl_device.c:232-241`) sets `frontend_perms` (`dm_domid` = owner, `backend_domid` = READ) on `/local/domain/<dm_domid>/device/console/2` because `device->devid != 0`, and calls `libxl__xs_writev_perms(..., ro_fents, ro_frontend_perms, ...)` (`libxl_device.c:250-254`).
  - `libxl__xs_writev_perms()` (`tools/libs/light/libxl_xshelp.c:60-73`) skips any entry where `kvs[i + 1] == NULL` (`if (path && kvs[i + 1])`), so `/local/domain/<dm_domid>/device/console/2/output` is **never created**.
- Attacker entry point:
  - A compromised stub domain (`dm_domid`) owns `/local/domain/<dm_domid>/device/console/2` (`frontend_perms[0] = { .id = dm_domid, .perms = XS_PERM_NONE }`).
  - Because `output` does not exist in that directory, the stub domain can create `/local/domain/<dm_domid>/device/console/2/output` via `XS_WRITE` with an arbitrary value.
  - When dom0 runs a PV QEMU console backend for that stub domain (`need_qemu == 1` in `libxl_dm.c:2367, 2504, 2517-2518`, spawning `libxl__spawn_local_dm(egc, &sdss->pvqemu)` in dom0), QEMU's `xen_console_device_create()` (`hw/char/xen_console.c`) reads `<fe>/output` (`xs_node_read(..., "%s/%s", fe, "output")`) and passes it directly to `qemu_chr_new_mux_mon(label, output, NULL)` in dom0. (In upstream Xen without Qubes patch `0616`, `need_qemu = 1 || ...` was unconditional for every stub domain.)

### What the attacker controls and what goes wrong
Quoted vulnerable code in `tools/libs/light/libxl_console.c:328-342`:
```c
    flexarray_append(ro_front, "limit");
    flexarray_append(ro_front, GCSPRINTF("%d", LIBXL_XENCONSOLE_LIMIT));
    flexarray_append(ro_front, "type");
    if (console->consback == LIBXL__CONSOLE_BACKEND_XENCONSOLED)
        flexarray_append(ro_front, "xenconsoled");
    else
        flexarray_append(ro_front, "ioemu");
    flexarray_append(ro_front, "output");
    flexarray_append(ro_front, console->output);
    flexarray_append(ro_front, "tty");
    if (state && state->console_tty)
        flexarray_append(ro_front, state->console_tty);
    else
        flexarray_append(ro_front, "");
```
And `tools/libs/light/libxl_xshelp.c:60-73`:
```c
    for (i = 0; kvs[i] != NULL; i += 2) {
        path = GCSPRINTF("%s/%s", dir, kvs[i]);
        if (path && kvs[i + 1]) {
            size_t length = strlen(kvs[i + 1]);
            if (length > UINT_MAX)
                return ERROR_FAIL;
            if (!xs_write(ctx->xsh, t, path, kvs[i + 1], length))
                return ERROR_FAIL;
            if (perms) {
                if (!xs_set_permissions(ctx->xsh, t, path, perms, num_perms))
                    return ERROR_FAIL;
            }
        }
    }
```
And `tools/libs/light/libxl_dm.c:2342-2346`:
```c
            case STUBDOM_CONSOLE_RESTORE:
                if (d_state->saved_state)
                    console[i].output =
                        GCSPRINTF("pipe:%s", d_state->saved_state);
                break;
```
Consequences:
- **shown**: For any secondary console (`devid > 0`) created with `console->output == NULL` (specifically stubdomain console 2 `STUBDOM_CONSOLE_RESTORE` on a normal non-restore boot), `libxl__device_console_add()` fails to create `/local/domain/<domid>/device/console/<devid>/output` at all, even though `tty` on the immediately following lines explicitly falls back to `""` to guarantee a dom0-owned `ro_front` node exists. Because `/local/domain/<domid>/device/console/<devid>` is owned by `domid`, the guest/stubdomain can create the `output` node itself with arbitrary contents (directly re-introducing the XSA-57 missing-node permission gap).
- **shown** (timing/consumer dependent): If a dom0 PV QEMU backend (`xen_console_device_create`) enumerates backend `console/<dm_domid>/2` after `dm_domid` writes `output` (note that `spawn_stub_launch_dm` creates `device/console/2` before starting `pvqemu` or the stubdomain, while `stubdom_pvqemu_unpaused` unpauses the stubdomain after `pvqemu` finishes startup — so during initial start, `pvqemu` reads `output` while `dm_domid` is still paused, whereas if `xen_console_device_create` is re-triggered or raced — e.g. if `dm_domid` writes `output` before `pvqemu` processes the backend watch, or if the backend is created/re-probed while `dm_domid` is running — QEMU passes the stubdomain-supplied `output` string straight to `qemu_chr_new_mux_mon()`).
- **inferred**: Even when `pvqemu` starts before `dm_domid` is unpaused, `xen_console_device_create()` reads `ENOENT` for `output`, falls back to `serial_hd(2)` which returns NULL unless 3+ `-serial` devices exist, and logs an error leaving console 2 unrealized while `backend/console/<dm_domid>/2` still has `online=1, state=1` (Initialising) and `!xen_backend_exists("console", "2")`! Because `xen_bus_backend_changed()` (`hw/xen/xen-bus.c`) re-runs `xen_bus_type_enumerate("console")` on *any* watch event under `backend/console` (for instance, when another console/domain backend changes or if `pvqemu` watches `backend/console/<dm_domid>`), `xen_console_device_create()` can be re-invoked *after* `dm_domid` has booted and written `/local/domain/<dm_domid>/device/console/2/output` (e.g. `file:/...`, `pipe:...`, `unix:...`, `tcp:...`), causing dom0 QEMU to open/overwrite an arbitrary host file or connect/listen on arbitrary sockets (the exact XSA-57 primitive).

### Preconditions under Qubes defaults (and what could not be established)
- **Domain type**: HVM qube with a stub domain (e.g. `sys-net`, `sys-usb`, Windows HVM, or any HVM qube).
- **Qubes default config (`qubes-core-admin/templates/libvirt/xen.xml`, `qubes-vmm-xen` patches `1003` and `0616`)**:
  - `xen.xml` configures `<console type="pty"><target type="xen" port="0"/></console>` (PV console 0), `<graphics type="qubes"/>` (not VNC/SDL/SPICE), and no `<serial>` device (`guest_config->b_info.u.hvm.serial == NULL` and `serial_list == NULL`).
  - Qubes patch `1003-libxl-do-not-start-qemu-in-dom0-if-possible.patch` (`libxl_dm.c:2311-2313`) forces `num_console = 1` when neither `hvm.serial` nor `hvm.serial_list` is set, so console 2 (`STUBDOM_CONSOLE_RESTORE`) is **not created** under default Qubes HVM XML.
  - Qubes patch `0616-libxl-do-not-start-qemu-in-dom0-just-for-extra-conso.patch` (`libxl_dm.c:2367, 2504`) changes `need_qemu = 1 || libxl__need_xenpv_qemu(...)` to `need_qemu = libxl__need_xenpv_qemu(...)`, so dom0 `pvqemu` is **not spawned** for a stub domain unless the stub domain also has a device requiring dom0 PV QEMU (such as VNC/SDL/SPICE VFB, qdisk, or a channel). Furthermore, Qubes dom0 does not install `qemu-system-x86` by default (`xen.spec.in:293` has `#Recommends: qemu-system-x86-core` commented out).
  - Under **upstream Xen defaults** (without Qubes patches `1003`/`0616`), *every* HVM domain using a stub domain creates console 2 with `output == NULL` AND unconditionally spawns dom0 `pvqemu` (`need_qemu = 1 || ...`).
- **Could not establish from source alone**: Whether any shipped Qubes feature or non-default libvirt XML customization (e.g. custom HVM serial device + VNC/qdisk) enables both `hvm.serial` and dom0 `pvqemu`, and whether QEMU's `xen_bus_backend_changed` watch is reliably triggerable by a running stub domain itself (since `backend/console/<dm_domid>/2` is dom0-owned, re-triggering `xen_bus_backend_changed` requires another watch event under `backend/console`, e.g., another HVM/stubdom starting or stopping, unless QEMU also watches a frontend-triggered path).

### Decisive observation for a lab test
1. Boot an HVM domain with a stub domain and at least one configured serial port (or without Qubes patch `1003`, matching upstream Xen) on a normal non-restore start.
2. Run `xenstore-ls -p /local/domain/<dm_domid>/device/console/2` in dom0: observe that the directory has permissions `(n<dm_domid>, r0)`, that `limit`, `type`, and `tty` exist with `(n0, r<dm_domid>)`, and that **`output` is missing**.
3. From inside `<dm_domid>`, run `xenstore-write /local/domain/<dm_domid>/device/console/2/output "file:/tmp/xsa57-test"` and observe that `XS_WRITE` succeeds and `xenstore-ls -p /local/domain/<dm_domid>/device/console/2/output` shows the stubdomain-written value owned by `dm_domid`.
4. With dom0 `pvqemu` active for `<dm_domid>` (upstream Xen default or Qubes with VFB/qdisk + serial), trigger a `backend/console` watch event (e.g. start/stop a second console device or domain) and observe dom0 QEMU invoking `xen_console_device_create` for dev 2 and opening the stubdomain-specified chardev path.

### Duplicate search
- **Newest upstream Xen** (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`): `tools/libs/light/libxl_console.c:335-336` and `tools/libs/light/libxl_dm.c:2339-2343` still have the exact same code. Last commit touching lines 330-345 was `841e86b8e1` (2017-03-22, *"libxl: preserve console tty across soft reset"*). Not fixed upstream.
- **`xsa-history.tsv`**: `tools/libs/light/libxl_console.c` has `-` (historically XSA-57 commit `28d386fc43` fixed `libxl__device_console_add` in `tools/libxl/libxl.c` before the 2017 split, but only added `""` for `tty`, not `output`).
- **Tracker grep** (`/srv/qubes-lab/tracker`): `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:49` and `work/EXP-U4/covered-clean.md:9` both noted that `libxl__device_console_add` puts `output` in `ro_front`, assuming it was always written, and did not notice that `console->output == NULL` causes `libxl__xs_writev_perms` to skip creating the node. Not previously reported.

### Comparison with r43
- **Same code in `r43`**: `diff -u trees/r43/tools/libs/light/libxl_console.c trees/r44/tools/libs/light/libxl_console.c` is completely empty for lines 1-782. `r43` also applies both Qubes patches (`1003-libxl-do-not-start-qemu-in-dom0-if-possible.patch` and `0618-libxl-do-not-start-qemu-in-dom0-just-for-extra-conso.patch`) to `libxl_dm.c`.

### Variants
- Ran `xenidx.py similar r44:tools/libs/light/libxl_console.c:libxl__device_console_add -k 10` and `xenidx.py query --tree r44 "ro_front xenstore flexarray_append NULL value skipped by libxl__xs_writev_perms leaving guest writable directory" -k 10`, plus grepped all `ro_front` / `ro_fents` sites across `tools/libs/light/`:
  - `libxl_console.c:385` (`libxl__device_vuart_add`): entire frontend directory `/vuart/<devid>` gets `ro_frontend_perms` (`libxl_device.c:233`), and all `ro_front` values (`GCSPRINTF` / `"xenconsoled"`) are non-NULL. Clean.
  - `libxl_nic.c:255` (`libxl__set_xenstore_nic`): only `ro_front` key is `"mtu"` with `GCSPRINTF("%u", nic->mtu)`, always non-NULL. Clean.
  - `libxl_vdispl.c:71-79` (`libxl__set_xenstore_vdispl`): appends `ro_front` pairs `be-alloc` (`GCSPRINTF`), `resolution` (`GCSPRINTF`), and `unique-id` (`vdispl->connectors[i].unique_id`). If a caller leaves `unique_id == NULL` on a `vdispl` device, `libxl__xs_writev_perms` would similarly skip creating `<i/>unique-id` in the guest-owned frontend directory (note: `vdispl` is not used in Qubes; `xl_parse.c` sets `unique_id`).
  - `libxl_console.c:310-315`: `if (console->name)` only appends `"name"` to `ro_front` when non-NULL; if `console->name == NULL`, the guest can create `device/console/<devid>/name`, though `libxl__append_channel_list` reads `/libxl/.../name`, not the frontend, so guest-created `frontend/name` is harmless.

### Optional features / modes and Qubes defaults
- **HVM `serial` / `serial_list` config**: Qubes default is unset (`NULL`), coming from `qubes-core-admin/templates/libvirt/xen.xml` (only `<console type="pty"><target type="xen" port="0"/></console>` is emitted). Guest cannot change this.
- **Qubes `libxl_dm.c` stubdom `num_console = 1` hack (patch `1003`)**: Qubes default is enabled (`r44` patch 1003, `r43` patch 1003), preventing creation of consoles 1 and 2 when `serial`/`serial_list` is unset. Guest cannot change this.
- **Dom0 PV QEMU for stubdomain (`need_qemu`, patch `0616` / `0618` and `qemu-system-x86` package)**: Qubes default is disabled (patch `0616` in `r44` / `0618` in `r43` drops `1 ||`, `xen.xml` uses `<graphics type="qubes"/>` which sets `vnc.enable=false, sdl.enable=false` via `qubes-core-libvirt` patch `0009`, and `xen.spec.in:293` omits `qemu-system-x86-core`). Guest cannot change this. Under **upstream Xen defaults**, both `num_console = 3` and `need_qemu = 1` are enabled by default for every stubdomain.

### Ratings
- `defect: high` — Clear XSA-57 regression/incompleteness in `libxl__device_console_add:335-336` (`console->output` passed without a `""` fallback while `libxl__xs_writev_perms` silently skips NULL values, leaving `output` creatable by the guest/stubdomain in a `frontend_perms` directory on a real caller path `spawn_stub_launch_dm:2342-2346`).
- `trigger under Qubes defaults: low` — Under shipped Qubes OS defaults, `xen.xml` configures no HVM `<serial>` device (so Qubes patch `1003` skips creating console 2) and Qubes patch `0616`/`0618` + Qubes graphics keep dom0 PV QEMU disabled; triggering requires non-default HVM serial + dom0 PV QEMU (or upstream Xen without Qubes patches).

---

## LEAD X44-0214-02 | tools/libs/light/libxl_console.c:512 | Unchecked NULL pointer from libxl__xs_read_checked() passed to strcmp() on ENOENT

### Path from attacker to the line
- Dom0 toolstack channel enumeration:
  - `libxl_device_channel_list()` (`tools/libs/light/libxl_console.c:578-602`, called by `xl channel-list` at `tools/xl/xl_console.c:108` and libvirt's `libxlDomainCreateChannelPTY()` in `src/libxl/libxl_domain.c`) -> `libxl__append_channel_list()` (`libxl_console.c:530-576`) -> `libxl__device_channel_from_xenstore()` (`libxl_console.c:496-528`).
  - `libxl__append_channel_list()` lists `/libxl/<domid>/device/console` without a XenStore transaction (`XBT_NULL`, line 545), checks `<libxl_path>/name` (`XBT_NULL`, line 554), and calls `libxl__device_channel_from_xenstore(gc, libxl_path, next)` (line 566).
  - `libxl__device_channel_from_xenstore()` reads `<libxl_path>/connection` via `libxl__xs_read_checked(gc, XBT_NULL, ..., &tmp)` (lines 509-511).
  - `libxl__xs_read_checked()` (`tools/libs/light/libxl_xshelp.c:213-223`) treats `ENOENT` as **success** (`return 0` with `*result_out = NULL`).
  - Line 512 immediately executes `if (!strcmp(tmp, "pty"))` with no `if (!tmp)` check.
- Attacker reachability:
  - `/libxl/<domid>/device/console/<devid>` is dom0-only (`noperm`), so a guest cannot directly delete `<libxl_path>/connection`.
  - However, a guest can trigger asynchronous domain teardown (e.g. guest-initiated poweroff or crash handled by libvirt's `libxlDomainShutdownThread` -> `libxl_domain_destroy` -> `libxl__devices_destroy` -> `libxl__device_destroy`) concurrently with a dom0 `libxl_device_channel_list()` call, removing `/libxl/<domid>/device/console/<devid>` between line 554 and line 509 (making `libxl__xs_read_checked` see `ENOENT`, set `tmp = NULL`, and return `0`).

### What the attacker controls and what goes wrong
Quoted vulnerable code in `tools/libs/light/libxl_console.c:505-523`:
```c
    rc = libxl__xs_read_checked(NOGC, XBT_NULL,
                                GCSPRINTF("%s/name", libxl_path),
                                (const char **)(&channel->name));
    if (rc) goto out;
    rc = libxl__xs_read_checked(gc, XBT_NULL,
                                GCSPRINTF("%s/connection", libxl_path), &tmp);
    if (rc) goto out;
    if (!strcmp(tmp, "pty")) {
        channel->connection = LIBXL_CHANNEL_CONNECTION_PTY;
    } else if (!strcmp(tmp, "socket")) {
        channel->connection = LIBXL_CHANNEL_CONNECTION_SOCKET;
        rc = libxl__xs_read_checked(NOGC, XBT_NULL,
                                    GCSPRINTF("%s/path", libxl_path),
                                    (const char **)(&channel->u.socket.path));
        if (rc) goto out;
    } else {
        rc = ERROR_INVAL;
        goto out;
    }
```
And `tools/libs/light/libxl_xshelp.c:213-223`:
```c
int libxl__xs_read_checked(libxl__gc *gc, xs_transaction_t t,
                           const char *path, const char **result_out)
{
    char *result = libxl__xs_read(gc, t, path);
    if (!result && errno != ENOENT) {
        LOGE(ERROR, "xenstore read failed: `%s'", path);
        return ERROR_FAIL;
    }
    *result_out = result;
    return 0;
}
```
Consequences:
- **shown**: Whenever `<libxl_path>/connection` does not exist (`ENOENT`) at line 509 (for example due to concurrent domain destruction between line 554 and line 509, or a console entry with `name` but without `connection`), `libxl__xs_read_checked()` returns `0` with `tmp == NULL`, and line 512 dereferences `NULL` in `strcmp(tmp, "pty")`, crashing the calling dom0 process (`xl` or `libvirtd`) with SIGSEGV. (By contrast, `libxl__nic_from_xenstore` and `libxl__disk_from_xenstore` check `if (!tmp)` after `libxl__xs_read_checked()`, or callers use `libxl__xs_read_mandatory()`.)
- **shown** (secondary dom0-only error-path bug in the same channel-list path): In `libxl_device_channel_list:594-601`, `out_err:` omits `GC_FREE`, and `libxl__append_channel_list:566-571` updates `*nchannels += devid` only after the loop, so an error on a subsequent entry leaks the GC and `NOGC` strings of prior entries.

### Preconditions under Qubes defaults (and what could not be established)
- **Domain config**: Requires a domain configured with at least one Xen `channel` device (`d_config->num_channels > 0` / `<channel>` in libvirt XML) AND a dom0 caller invoking `libxl_device_channel_list()` concurrently with domain teardown (or a console node having `name` without `connection`).
- **Qubes defaults**: `qubes-core-admin/templates/libvirt/xen.xml` configures zero `<channel>` devices (`def->nchannels == 0`), so libvirt's `if (vm->def->nchannels > 0) libxlDomainCreateChannelPTY(...)` is not called, and Qubes uses `qrexec`/vchan rather than Xen channels. In addition, libvirt calls `libxlDomainCreateChannelPTY()` inside `libxlDomainStartPerform()` while holding the `virDomainObj` lock before unpausing the guest, so a guest cannot trigger teardown during that startup call.
- **Could not establish**: Whether any out-of-tree Qubes administration tool invokes `xl channel-list` or `libxl_device_channel_list` against domains with custom `<channel>` entries.

### Decisive observation for a lab test
1. Create a domain with a Xen channel (or write `/libxl/<domid>/device/console/1/name = "test"` without a `connection` key, or race `libxl_domain_destroy` against `xl channel-list <domid>`).
2. Run `xl channel-list <domid>` (or invoke `libxl_device_channel_list(ctx, domid, &n)`).
3. Observe SIGSEGV in `strcmp()` called from `libxl__device_channel_from_xenstore()` at `libxl_console.c:512` (whereas with `if (!tmp)` or `libxl__xs_read_mandatory`, it returns an error cleanly without crashing).

### Duplicate search
- **Newest upstream Xen** (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`): `tools/libs/light/libxl_console.c:509-512` is identical; unchanged since `a99642bfee` (2017-02-08, carved out from `libxl.c`). Not fixed upstream.
- **`xsa-history.tsv`**: `-` for `tools/libs/light/libxl_console.c`.
- **Tracker grep** (`/srv/qubes-lab/tracker`): No mentions of `libxl__device_channel_from_xenstore` or this NULL dereference in any advisory, proof, or work log.

### Comparison with r43
- **Same code in `r43`**: `trees/r43/tools/libs/light/libxl_console.c:496-528` is byte-for-byte identical to `r44`.

### Variants
- Ran `xenidx.py similar r44:tools/libs/light/libxl_console.c:libxl__device_channel_from_xenstore -k 10`, `xenidx.py query --tree r44 "libxl__xs_read_checked returns 0 on ENOENT with NULL output passed directly to strcmp without NULL check" -k 10`, and scanned all `libxl__xs_read_checked` call sites in `tools/libs/light/*.c`:
  - `libxl_nic.c:286,306,321,411` (`libxl__nic_from_xenstore`): all check `if (tmp)` / `if (!tmp)`. Clean.
  - `libxl_disk.c:555` (`libxl__disk_from_xenstore`): checks `if (!backend_path)`. Clean.
  - `libxl_device.c:1184,1481,1788,1794,1899`, `libxl_domain.c:1699,2311`, `libxl_aoutils.c:636`, `libxl_virtio.c:105`, `libxl_vsnd.c:99,109,162`: all check `if (!p)` / `if (tmp && ...)`. Clean.
  - **Variant found outside this chunk**: `tools/libs/light/libxl_usb.c:167-169` (`libxl__usbctrl_get_be_path`) and `libxl_usb.c:719-737` (`libxl__usbctrl_from_xenstore`) pass the result of `libxl__xs_read_checked(..., "type", &tmp)` directly to `libxl_usbctrl_type_from_string(tmp, ...)` -> `libxl__enum_from_string(..., s, ...)` -> `strcasecmp(t->s, s)` (`libxl_utils.c:1021`) without checking `if (!tmp)` (despite `NN(2)` on `libxl__enum_from_string`). By contrast `libxl_device_usbctrl_getinfo` (`libxl_usb.c:771`) uses `libxl__xs_read_mandatory`. (Note: `libxl_usb.c` is outside chunk `X44-0214`, recorded here only as variant check output.)

### Optional features / modes and Qubes defaults
- **Xen channel devices (`<channel>` / `channels = [...]`)**: Qubes default is none (`qubes-core-admin/templates/libvirt/xen.xml` defines no `<channel>` elements). Guest cannot change this.

### Ratings
- `defect: medium` — Clear NULL pointer dereference bug in `libxl__device_channel_from_xenstore:512` (misuse of `libxl__xs_read_checked` instead of `libxl__xs_read_mandatory` or an explicit `!tmp` check), but crash-only and only on a missing dom0-owned `/libxl/.../connection` node during a teardown race.
- `trigger under Qubes defaults: low` — Qubes OS does not configure Xen channel devices in `xen.xml`, and libvirt only calls `libxl_device_channel_list` when `def->nchannels > 0` (and while holding the domain lock prior to unpausing the guest).
