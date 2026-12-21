# Findings — X44-0245 (`tools/libs/light/libxl_xshelp.c:1-334`)

## LEAD X44-0245-01 | tools/libs/light/libxl_xshelp.c:68 | libxl__xs_writev_perms sets permissions only on the leaf node, leaving intermediate directories guest-owned for nested ro_front keys

### Path from attacker to the line
- Device creation in dom0:
  - `libxl_device_vdispl_add()` -> `libxl__device_vdispl_add()` (`tools/libs/light/libxl_vdispl.c:57-62`) -> `libxl__device_add_async()` (`tools/libs/light/libxl_device.c:1947-2060`), or `libxl__device_add()` (`libxl_device.c:2062-2110`).
  - `dt->set_xenstore_config()` calls `libxl__set_xenstore_vdispl()` (`tools/libs/light/libxl_vdispl.c:64-83`), which appends multi-component keys `"%d/resolution"` and `"%d/unique-id"` into `ro_front` (`libxl_vdispl.c:74-80`).
  - `libxl__device_add_async()` (`libxl_device.c:2036-2039`) calls `libxl__device_generic_add()` (`libxl_device.c:167-317`).
  - `libxl__device_generic_add()` sets `frontend_perms` (`owner = device->domid`, `device->backend_domid = XS_PERM_READ`) on `frontend_path` = `/local/domain/<domid>/device/vdispl/<devid>` (`libxl_device.c:188-191, 238-240`), then calls `libxl__xs_writev_perms(gc, t, frontend_path, ro_fents, ro_frontend_perms, ARRAY_SIZE(ro_frontend_perms))` (`libxl_device.c:250-254`), where `ro_frontend_perms` has `owner = device->backend_domid` and `device->domid = XS_PERM_READ` (`libxl_device.c:193-196`).
  - `libxl__xs_writev_perms()` (`tools/libs/light/libxl_xshelp.c:48-75`) builds `path = GCSPRINTF("%s/%s", dir, kvs[i])` (`line 61`), calls `xs_write(ctx->xsh, t, path, kvs[i + 1], length)` (`line 66`), and calls `xs_set_permissions(ctx->xsh, t, path, perms, num_perms)` (`line 69`) **only** on the leaf `path`.
- Attacker entry point:
  - The untrusted guest (`domid`) issues XenStore requests over its XenStore ring to `xenstored` / `oxenstored`:
    1. `XS_RM /local/domain/<domid>/device/vdispl/<devid>/<N>` (`tools/xenstored/core.c:1758-1797` or `tools/ocaml/xenstored/process.ml:318-323`, `store.ml:291-303`).
    2. `XS_WRITE /local/domain/<domid>/device/vdispl/<devid>/<N>/resolution` and `.../unique-id`.

### What the attacker controls and what goes wrong
Quoted code in `tools/libs/light/libxl_xshelp.c:60-73`:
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
And the caller populating nested `ro_front` keys in `tools/libs/light/libxl_vdispl.c:71-80`:
```c
    flexarray_append_pair(ro_front, XENDISPL_FIELD_BE_ALLOC,
                          GCSPRINTF("%d", vdispl->be_alloc));

    for (i = 0; i < vdispl->num_connectors; i++) {
        flexarray_append_pair(ro_front, GCSPRINTF("%d/"XENDISPL_FIELD_RESOLUTION, i),
                              GCSPRINTF("%d"XENDISPL_RESOLUTION_SEPARATOR"%d", vdispl->connectors[i].width,
                                                 vdispl->connectors[i].height));
        flexarray_append_pair(ro_front, GCSPRINTF("%d/"XENDISPL_FIELD_UNIQUE_ID, i),
                              vdispl->connectors[i].unique_id);
    }
```
When `xs_write()` creates `/local/domain/<domid>/device/vdispl/<devid>/0/resolution` as dom0, missing intermediate directory `.../0` is created implicitly inheriting its existing parent's permissions (`frontend_perms`, owned by guest `domid`):
- In C `xenstored` (`tools/xenstored/core.c:1476-1485`): `construct_node()` copies `parent->perms` onto each created intermediate node, and because `conn` is dom0 (`!domain_is_unprivileged(conn)`), `.../0` retains `perms[0].id = domid`.
- In OCaml `oxenstored` (`tools/ocaml/xenstored/process.ml:307`, `store.ml:266`): `create_implicit_path` creates `.../0` with `node.Node.perms` (`frontend_perms`, owned by `domid`).

Line 69 of `libxl_xshelp.c` only updates permissions on the leaf node (`.../0/resolution`, `.../0/unique-id`), leaving `.../0` owned by `domid`. Under both XenStore daemons, `XS_RM` checks `XS_PERM_WRITE` only on the target directory being removed and deletes its entire subtree without checking child permissions:
- C `xenstored`: `do_rm()` calls `get_node(..., XS_PERM_WRITE, false)` (`core.c:1766`) on `.../0` alone, then `rm_node()` -> `walk_node_tree(..., delnode_sub)` (`core.c:1691-1755`) deletes every descendant (`.../0/resolution`, `.../0/unique-id`) without checking child ACLs.
- OCaml `oxenstored`: `path_rm()` checks `Node.check_perm ent perm Perms.WRITE` on `.../0` alone (`store.ml:294-296`) and drops the entire subtree via `Node.del_childname`.

Consequences:
- **shown**: For any multi-component key in `ro_fents` (containing `'/'`), the intermediate directory `<frontend_path>/<subdir>` remains owned by the untrusted guest `domid`. Because the guest owns both `<frontend_path>` and `<frontend_path>/<subdir>`, the guest can delete `<frontend_path>/<subdir>` (removing the `ro_frontend_perms` leaves beneath it) and recreate the same paths under `<frontend_path>` with arbitrary guest-controlled values owned by `domid`, completely bypassing the XSA-57 `ro_front` read-only invariant.
- **shown**: For `vdispl`, the guest can overwrite toolstack-configured `<N>/unique-id` and `<N>/resolution` nodes that `libxl_vdispl.c:74-80` explicitly placed in `ro_front` and that dom0's `libxl_device_vdispl_getinfo()` -> `libxl__device_vdispl_getconnectors()` (`libxl_vdispl.c:111-125`) reads from `frontend_path`.
- **inferred**: Any PV display backend relying on `ro_front` immutability of `<N>/unique-id` (documented in `xen/include/public/io/displif.h:176-181` as the toolstack-assigned connector identifier used by the backend) or `<N>/resolution` (`displif.h:183-191`) receives guest-forged values instead of toolstack-configured ones, potentially confusing connector assignment or display geometry in the backend domain. (Note: making `<frontend_path>/<N>` itself `ro_frontend_perms` in `libxl__xs_writev_perms` would also require `libxl_vdispl.c` to pre-create the writable frontend transport keys `<N>/req-ring-ref`, `<N>/req-event-channel`, `<N>/evt-ring-ref`, `<N>/evt-event-channel` in `front`, because the frontend writes those under `<N>/`.)

### Preconditions under Qubes defaults (and what could not be established)
- **Domain type & device**: Requires an untrusted domain attached to a Xen PV display (`vdispl`) device (or another device placing `'/'`-containing keys in `ro_front`).
- **XSM**: `CONFIG_XSM` is off under Qubes defaults (`xen/.config`); XenStore ACLs enforce node permissions independently of XSM.
- **Qubes defaults**: Qubes OS uses `qubes-gui-daemon` over vchan rather than Xen `vdispl`. `qubes-core-admin/templates/libvirt/xen.xml` emits no `vdispl` devices, and libvirt does not invoke `libxl_device_vdispl_*` (also documented in `/srv/qubes-lab/tracker/work/EXP-U29/step4/qubes-xl-and-devd.md:12,27`). None of the `ro_front` devices Qubes actually creates (`vif` with `"mtu"`, `console` with `"limit"`, `"type"`, `"output"`, `"tty"`, `"name"`, `"port"`, `"ring-ref"`) use `'/'`-containing keys in `ro_front`.
- **Could not establish**: Whether any third-party or custom Qubes configuration attaches Xen `vdispl` devices to guests, or how each out-of-tree `vdispl` backend reacts to forged `unique-id`/`resolution` strings.

### Decisive observation for a lab test
1. Attach a Xen `vdispl` device with connector 0 (`resolution=1920x1080`, `unique-id=test-0`) to an unprivileged guest `<domid>` via `xl` / `libxl`.
2. In dom0, run `xenstore-ls -p /local/domain/<domid>/device/vdispl/0`: observe that `.../0/resolution` and `.../0/unique-id` have permissions `(n<backend_domid>, r<domid>)`, whereas the intermediate node `.../vdispl/0/0` has permissions `(n<domid>, r<backend_domid>)` (owned by `<domid>`).
3. From inside `<domid>`, verify that direct `XS_WRITE` to `.../vdispl/0/0/unique-id` fails with `EACCES`, then issue `XS_RM` on `.../vdispl/0/0` followed by `XS_WRITE` to `.../vdispl/0/0/unique-id` and `.../vdispl/0/0/resolution`: observe that both succeed, `xenstore-ls -p` shows the guest-supplied values owned by `<domid>`, and `xl vdispl-list` / `libxl_device_vdispl_getinfo()` in dom0 returns the guest-forged `unique-id` and `resolution`.

### Duplicate search
- **Newest upstream Xen** (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`): `git log -L 48,75:tools/libs/light/libxl_xshelp.c` shows the last touch was commit `531d3bea5e` (2024-04-26, *"libxl: Fix handling XenStore errors in device creation"*); lines 60-73 are identical upstream and still call `xs_set_permissions()` only on the leaf `path`. Not fixed upstream.
- **`xsa-history.tsv`**: Lists `XSA-57:28d386fc4341(+2)` on `tools/libs/light/libxl_xshelp.c` (which introduced `libxl__xs_writev_perms` without handling multi-component keys).
- **Tracker grep** (`/srv/qubes-lab/tracker`): No lead, advisory, or finding exists for this defect. `/srv/qubes-lab/tracker/work/XF44-0217/CHECKLIST.md:89` (which audited `libxl_device.c`, not `libxl_xshelp.c`) noted in passing that `libxl__xs_writev_perms` leaves `<frontend_path>/<N>` guest-owned for `libxl_vdispl.c:75-78`, but produced no lead because `vdispl` is unused in Qubes and it assumed those nodes were only consumed by the frontend guest itself (missing `displif.h:179` and dom0's `libxl_device_vdispl_getinfo` at `libxl_vdispl.c:111-125`).

### Comparison with r43
- **Identical in `r43`**: `diff -u trees/r43/tools/libs/light/libxl_xshelp.c trees/r44/tools/libs/light/libxl_xshelp.c` produces zero differences (`r43-delta.tsv` confirms 0.0% diff).

### Variants
- Ran `xenidx.py similar r44:tools/libs/light/libxl_xshelp.c:libxl__xs_writev_perms -k 10` and `xenidx.py query --tree r44 "set xenstore permissions on leaf node without setting permissions on intermediate parent directories" -k 10`, and checked all hits plus all callers of `ro_front` and `libxl__xs_mknod`:
  - `libxl__xs_mknod` (`tools/libs/light/libxl_xshelp.c:171-191`, rank 5 in `similar`, rank 5 in `query`): also calls `xs_write` followed by `xs_set_permissions` on the leaf path only. Checked every caller (`libxl_create.c:871-969`, `libxl_dm.c:1941,1953,1959`): every multi-level path (`device/suspend/event-channel`, `image/dm-argv`, `image/dmargs`, `rtc/timeoffset`) is created beneath a parent (`device`, `vm_path`) that already has dom0-owned `roperm`, so no guest-owned intermediate node is created. Clean.
  - `libxl_nic.c:255` (`ro_front` key `"mtu"`), `libxl_console.c:311-347` (`ro_front` keys `"name"`, `"limit"`, `"type"`, `"output"`, `"tty"`, `"port"`, `"ring-ref"`), `libxl_console.c:413-420` (`vuart` `ro_front`, plus `frontend_path` itself has `ro_frontend_perms`): no `'/'` in any key. Clean for this defect.
  - `tools/xenstored/core.c` (`do_set_perms`, `manual_node_perms`, `manual_node`, `get_node_chk_perm`, `ask_parents`, `domain_adjust_node_perms`): daemon-side permission implementation; `do_rm` (`core.c:1758-1797`) and `oxenstored` `path_rm` (`store.ml:291-303`) are the XenStore removal semantics that make a guest-owned parent override read-only children.

### Optional features / modes and Qubes defaults
- **Xen `vdispl` PV display device**: **Off / unused** under Qubes OS defaults (`qubes-core-admin/templates/libvirt/xen.xml` uses `<graphics type="qubes"/>` and emits no `vdispl` devices; `qubes-core-libvirt` never calls `libxl_device_vdispl_*`; verified in `EXP-U29/step4/qubes-xl-and-devd.md:12,27`). Guest cannot attach a `vdispl` device.
- **XenStore daemon (`xenstored` vs `oxenstored`)**: Qubes ships C `xenstored` enabled by default (`qubes-vmm-xen/xen.spec.in:706-710` enables `xenstored.service`, line 622 removes `oxenstored.service` from the main unit dir). Both C `xenstored` and OCaml `oxenstored` exhibit identical intermediate-permission inheritance and subtree `XS_RM` behavior. Guest cannot change daemon choice.

### Ratings
- `defect: high` — `libxl__xs_writev_perms()` was introduced by XSA-57 specifically to enforce `ro_frontend_perms` on keys inside a guest-owned directory, yet fails to protect intermediate directories for `'/'`-containing keys, completely defeating read-only protection for `libxl_vdispl.c`'s `ro_front` connector keys under both C `xenstored` and OCaml `oxenstored`.
- `trigger under Qubes defaults: low` — Only `libxl_vdispl.c` currently passes multi-component keys in `ro_front`, and Qubes OS does not instantiate `vdispl` devices under default configurations.

---

## LEAD X44-0245-02 | tools/libs/light/libxl_xshelp.c:62 | libxl__xs_writev_perms silently skips NULL values even when perms is non-NULL, leaving ro_front keys uncreated in a guest-owned directory

### Path from attacker to the line
- Stubdomain console creation in dom0:
  - `domcreate_launch_dm()` (`tools/libs/light/libxl_create.c:1876-1877`) -> `libxl__spawn_stub_dm()` -> `spawn_stub_launch_dm()` (`tools/libs/light/libxl_dm.c:2260-2378`).
  - When `guest_config->b_info.u.hvm.serial` or `serial_list` is set (or in upstream Xen without Qubes patch `1003`), `num_console >= STUBDOM_SPECIAL_CONSOLES` (3+), and `console` is zero-allocated via `libxl__calloc` (`libxl_dm.c:2315`).
  - For `i == STUBDOM_CONSOLE_RESTORE` (2) on any non-restore boot (`d_state->saved_state == NULL`), `libxl_dm.c:2342-2346` leaves `console[2].output == NULL`.
  - `libxl_dm.c:2373` calls `libxl__device_console_add(gc, dm_domid, &console[2], NULL, &device)` (`tools/libs/light/libxl_console.c:271-360`), which appends `("output", console->output)` (i.e. `("output", NULL)`) to `ro_front` (`libxl_console.c:335-336`) and calls `libxl__device_generic_add()` (`libxl_console.c:354-357`).
  - Because `device->devid == 2 != 0`, `libxl__device_generic_add()` (`tools/libs/light/libxl_device.c:232-241`) sets `frontend_perms` (`owner = dm_domid`) on `/local/domain/<dm_domid>/device/console/2`, then calls `libxl__xs_writev_perms(gc, t, frontend_path, ro_fents, ro_frontend_perms, ARRAY_SIZE(ro_frontend_perms))` (`libxl_device.c:250-254`).
  - At `tools/libs/light/libxl_xshelp.c:62`, `if (path && kvs[i + 1])` evaluates false for `kvs[i + 1] == NULL` and silently skips both `xs_write()` and `xs_set_permissions()`.
- Attacker entry point:
  - A compromised stub domain (`dm_domid`) owns `/local/domain/<dm_domid>/device/console/2` and calls `XS_WRITE /local/domain/<dm_domid>/device/console/2/output` with an arbitrary QEMU chardev string (such as `"file:..."` or `"pipe:..."`).

### What the attacker controls and what goes wrong
Quoted code in `tools/libs/light/libxl_xshelp.c:60-73`:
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
Skipping `kvs[i + 1] == NULL` was inherited from the pre-XSA-57 `libxl__xs_writev()` (where omitting optional NULL attributes in `back`/`front`, such as `vfb->vnc.listen` at `libxl_console.c:727`, is benign). When XSA-57 (`28d386fc4341`) generalized `libxl__xs_writev()` into `libxl__xs_writev_perms()` to enforce `ro_frontend_perms` on `ro_fents`, keeping the silent skip at line 62 meant that any `(key, NULL)` pair passed in `ro_fents` is neither created as an empty read-only node (`""`) nor rejected as an error.

Consequences:
- **shown**: Any `ro_fents` key paired with a `NULL` value (concretely `libxl_console.c:335-336` `"output"` for `STUBDOM_CONSOLE_RESTORE` on non-restore boot, and `libxl_vdispl.c:78-79` `"%d/unique-id"` if a caller leaves `unique_id == NULL`) is silently omitted from XenStore, leaving no dom0-owned node at `<frontend_path>/<key>`. Because `<frontend_path>` is owned by the guest/stubdomain (`frontend_perms`), the untrusted domain can create `<frontend_path>/<key>` itself with arbitrary contents (re-opening the XSA-57 missing-node permission gap).
- **inferred**: When dom0 runs PV QEMU (`sdss->pvqemu`) to serve stubdomain consoles (`need_qemu == 1` at `libxl_dm.c:2367,2504,2517-2518`, unconditional in upstream Xen without Qubes patch `0616`), a compromised stubdom that creates `/local/domain/<dm_domid>/device/console/2/output` before QEMU enumerates/re-enumerates console 2 causes dom0 PV QEMU's console backend to open the stubdomain-chosen host file or chardev specification in dom0.

### Preconditions under Qubes defaults (and what could not be established)
- **Domain type**: HVM qube using a stub domain (`sys-net`, `sys-usb`, HVM VMs).
- **Qubes defaults**:
  - `qubes-core-admin/templates/libvirt/xen.xml` configures `<console type="pty"><target type="xen" port="0"/></console>` and `<graphics type="qubes"/>`, with no HVM `<serial>` device (`u.hvm.serial == NULL` and `serial_list == NULL`).
  - Qubes patch `1003-libxl-do-not-start-qemu-in-dom0-if-possible.patch` (`libxl_dm.c:2311-2313`) overrides `num_console = 1` when `serial` and `serial_list` are both unset, so console 2 (`STUBDOM_CONSOLE_RESTORE`) is not created under default Qubes HVM XML.
  - Qubes patch `0616-libxl-do-not-start-qemu-in-dom0-just-for-extra-conso.patch` (`libxl_dm.c:2367,2504`) removes `1 ||` from `need_qemu`, so dom0 PV QEMU is not started for a stub domain unless another device (such as VFB/VNC/SDL, qdisk, or channel) requires it; Qubes dom0 also omits `qemu-system-x86` by default (`qubes-vmm-xen/xen.spec.in:293`).
  - Under upstream Xen defaults (without Qubes patches `1003`/`0616`), every stubdomain HVM boot creates console 2 with `output == NULL` and spawns dom0 PV QEMU.
- **Could not establish**: Whether any non-default Qubes configuration combines an HVM `<serial>` device with dom0 PV QEMU, and how reliably a running stubdomain can trigger QEMU re-enumeration of console 2 after `stubdom_pvqemu_unpaused`.

### Decisive observation for a lab test
1. Start an HVM domain with a stub domain on a normal non-restore boot with a configured HVM serial port (or without Qubes patch `1003`).
2. In dom0, run `xenstore-ls -p /local/domain/<dm_domid>/device/console/2`: observe permissions `(n<dm_domid>, r0)` on the directory, `(n0, r<dm_domid>)` on `limit`, `type`, and `tty`, and confirm that `output` is absent.
3. Inside `<dm_domid>`, run `XS_WRITE` on `/local/domain/<dm_domid>/device/console/2/output` and confirm the write succeeds and creates a stubdom-owned `output` node.

### Duplicate search
- **Newest upstream Xen** (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`): `git log -L 48,75:tools/libs/light/libxl_xshelp.c` confirms `if (path && kvs[i + 1])` at line 62 is unchanged since initial `libxl_xshelp.c` commit `c5c301ac77` and was left intact by XSA-57 (`28d386fc4341`) and commit `531d3bea5e` (2024-04-26). Not fixed upstream.
- **`xsa-history.tsv`**: `XSA-57:28d386fc4341(+2)` on `tools/libs/light/libxl_xshelp.c`.
- **Tracker grep** (`/srv/qubes-lab/tracker`): **Cross-chunk overlap with `LEAD X44-0214-01`** (`/srv/qubes-lab/tracker/work/XF44-0214/FINDINGS.md:3`), which already reported the concrete `libxl_console.c:335` (`console->output == NULL` on `STUBDOM_CONSOLE_RESTORE`) side of this same failure chain. Recorded here because `libxl__xs_writev_perms` (`libxl_xshelp.c:62`) is the callee-side XSA-57 enforcement helper whose silent `NULL` skip enables any `ro_fents` caller passing `NULL` (including `libxl_console.c:335` and `libxl_vdispl.c:78`) to silently drop ACL protection.

### Comparison with r43
- **Identical in `r43`**: `tools/libs/light/libxl_xshelp.c` is byte-for-byte identical between `r43` and `r44`, and `r43` also applies the equivalent Qubes patches (`1003` and `0618`) to `libxl_dm.c`.

### Variants
- Ran `xenidx.py similar r44:tools/libs/light/libxl_xshelp.c:libxl__xs_writev_perms -k 10` and `xenidx.py query --tree r44 "skip null value when writing xenstore key value pairs with read only permissions" -k 10`, and checked all `libxl__xs_writev_perms` / `ro_front` paths:
  - `libxl__xs_writev` (`libxl_xshelp.c:77-81`): calls `libxl__xs_writev_perms` with `perms = NULL` for `back`/`front` entries (`libxl_console.c:727` VNC fields rely on skipping `NULL`).
  - `libxl__xs_mknod` (`libxl_xshelp.c:171-191`): always writes `""` (length 0) and unconditionally calls `xs_set_permissions`, so never skips node creation. Clean.
  - `libxl__xs_write_checked` (`libxl_xshelp.c:225-234`): unconditionally calls `strlen(string)` and `xs_write` (no NULL skip). Clean.
  - `libxl_console.c:335-336` (`output`): can pass `NULL` via `libxl_dm.c:2342-2346` (`STUBDOM_CONSOLE_RESTORE`) — already tracked as `LEAD X44-0214-01`.
  - `libxl_vdispl.c:78-79` (`"%d/unique-id"`): passes `vdispl->connectors[i].unique_id` without a `""` fallback; if `NULL`, skipped by line 62.
  - `libxl_nic.c:255` (`"mtu"`) and `libxl_console.c:413-420` (`vuart`): all `ro_front` values come from `GCSPRINTF` or string literals, never `NULL`. Clean.

### Optional features / modes and Qubes defaults
- **HVM `serial` / `serial_list`**: Default `NULL` in `qubes-core-admin/templates/libvirt/xen.xml` (only PV `<console type="pty"><target type="xen" port="0"/></console>` is emitted). Guest cannot change this.
- **Qubes `num_console = 1` stubdom patch (`1003`)**: Enabled in `qubes-vmm-xen` (`1003-libxl-do-not-start-qemu-in-dom0-if-possible.patch`, `libxl_dm.c:2311-2313`), skipping consoles 1 and 2 when `serial`/`serial_list` is unset. Guest cannot change this.
- **Dom0 PV QEMU for stubdomain (`0616` / `0618` + `qemu-system-x86`)**: Disabled by default in Qubes (`0616-libxl-do-not-start-qemu-in-dom0-just-for-extra-conso.patch`, `<graphics type="qubes"/>` via `qubes-core-libvirt` patch `0009`, and `xen.spec.in:293`). Guest cannot change this. Under upstream Xen defaults, both console 2 creation and dom0 PV QEMU are enabled for every stubdomain.

### Ratings
- `defect: high` — Silently skipping `NULL` values when `perms != NULL` in the XSA-57 permission helper (`libxl_xshelp.c:62`) leaves `ro_fents` keys uncreated in guest/stubdom-owned directories, directly enabling the `STUBDOM_CONSOLE_RESTORE` `output` bypass (`LEAD X44-0214-01`) and exposing any other `ro_fents` caller passing a nullable string.
- `trigger under Qubes defaults: low` — Mitigated under shipped Qubes OS defaults by empty HVM `serial` config in `xen.xml`, Qubes patch `1003` (`num_console = 1`), and Qubes patch `0616` (no dom0 PV QEMU); reaches live impact under non-default HVM serial + dom0 PV QEMU or upstream Xen defaults.
