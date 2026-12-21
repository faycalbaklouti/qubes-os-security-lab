# Findings: X43-0070 (`tools/libs/light/libxl_dm.c:1168-2634`, tree `r43`)

## LEAD X43-0070-01 | tools/libs/light/libxl_dm.c:1912 | Unvalidated driver-domain physical-device-path passed to dom0 QEMU -drive args

- **Path from attacker to line:**
  1. During HVM domain creation, `domcreate_rebuild_done` (`tools/libs/light/libxl_create.c:1762`) attaches all configured disks via `libxl__add_disks`, creating `/local/domain/<backend_domid>/backend/vbd/<guest_domid>/<devid>` writable by the backend driver domain (`backend_domid`).
  2. `domcreate_launch_dm` (`tools/libs/light/libxl_create.c:1901`) calls `libxl__spawn_local_dm` when `device_model_stubdomain` is false.
  3. `libxl__spawn_local_dm` (`tools/libs/light/libxl_dm.c:2955`) -> `libxl__build_device_model_args` (`libxl_dm.c:2075`) -> `libxl__build_device_model_args_new` (`libxl_dm.c:1912`).
  4. `libxl_dm.c:1912` calls `libxl__device_disk_find_local_path(gc, guest_domid, &disks[i], true)` without checking `disks[i].backend_domid == LIBXL_TOOLSTACK_DOMID`.
  5. `libxl__device_disk_find_local_path` (`tools/libs/light/libxl_disk.c:1335`) checks only `if (disk->backend_domname != NULL)` rather than `disk->backend_domid != LIBXL_TOOLSTACK_DOMID`, and at `libxl_disk.c:1384` reads `<be_path>/physical-device-path` from the backend driver domain's writable xenstore tree when `disk->script != NULL` or `disk->backend == LIBXL_DISK_BACKEND_TAP`.
  6. `libxl_dm.c:1937, 1970, 1976, 1994, 2013` formats the returned `target_path` directly into QEMU `-drive` strings without path validation or QEMU comma escaping (`,,`).

- **Attacker control and failure mode:**
  ```c
  /* tools/libs/light/libxl_dm.c:1912-1938 */
  target_path = libxl__device_disk_find_local_path(gc,
                      guest_domid, &disks[i], true);
  ...
  if (target_path)
      drive = libxl__sprintf(gc, "%s,file=%s,format=%s",
                             drive, target_path, format);
  ```
  ```c
  /* tools/libs/light/libxl_disk.c:1334-1384 */
  if (disk->backend_domname != NULL) {
      LOG(DEBUG, "Non-local backend, can't access locally.\n");
      goto out;
  }
  ...
  if ((disk->script && guest_domid != INVALID_DOMID) ||
      disk->backend == LIBXL_DISK_BACKEND_TAP) {
      ...
      pdpath = libxl__sprintf(gc, "%s/physical-device-path", be_path);
      path = libxl__xs_read(gc, XBT_NULL, pdpath);
  ```
  A compromised storage driver domain (`backend_domid != 0`) controls the value of `/local/domain/<backend_domid>/backend/vbd/<guest_domid>/<devid>/physical-device-path`.
  - `shown`: When `backend_domid != 0` and `backend_domname == NULL` (with `script` or `TAP` backend and `!is_stubdom`), `libxl__build_device_model_args_new` reads the driver-domain-writable node and interpolates it raw into dom0 QEMU's `-drive ...file=%s...` argument (`1937, 1970, 1976, 1994, 2013`; and `1022, 1029, 1072, 1088` via helpers).
  - `shown`: For `format == RAW && script == NULL` with `backend_domid != 0 && backend_domname == NULL`, `libxl_disk.c:1344-1348` returns `disk->pdev_path` (intended for the driver domain) as a dom0 local path for dom0 QEMU.
  - `inferred`: Dom0 QEMU parses the driver-domain string as a dom0 host path and splits unescaped `,` characters as additional `-drive` key=value options (such as overriding `format`/`driver`/`readonly` or opening an arbitrary dom0 file or block device as the guest's emulated drive).

- **Preconditions under Qubes defaults and unknowns:**
  - Requires: (1) an HVM guest with `device_model_stubdomain = false` (dom0 QEMU), (2) a disk backed by a non-dom0 driver domain (`backend_domid != 0`), (3) the toolstack setting numeric `backend_domid` while leaving `backend_domname == NULL`, and (4) `disk->script != NULL` or `backend == LIBXL_DISK_BACKEND_TAP` (for xenstore read) or `format == RAW && script == NULL` (for local `pdev_path` confusion).
  - None of these hold under Qubes OS 4.3 defaults: HVM qubes run Linux stubdomains (taking the `libxl_dm.c:1893` branch instead of `1912`), and libvirt sets `backend_domname` when `<backenddomain>` is used.
  - Unknowns: whether any third-party or custom direct `libxl` caller on a Qubes host creates non-stubdom HVMs with numeric `backend_domid` only.

- **Decisive observation for a lab test:**
  Configure a non-stubdom HVM domain through the `libxl` API with a disk specifying `backend_domid = <driver_domid>`, `backend_domname = NULL`, and a non-NULL `script` (or `TAP` backend), have the driver domain write a distinctive marker path (including a comma-separated option) into its own `backend/vbd/<guest_domid>/<devid>/physical-device-path` node before DM launch, and inspect the resulting dom0 QEMU command line (`args`) to confirm the driver-domain string appears verbatim inside `-drive file=...`.

- **Duplicate search:**
  - Upstream `git log -L` (`/srv/qubes-lab/repos/xen`, `dev-qubes` 4.23-unstable): unchanged at `tools/libs/light/libxl_dm.c:1662-1670` (last cosmetic edit `0cdb4a5802`, 2021) and `tools/libs/light/libxl_disk.c:1668-1673` (carved out in `da73cb9996`, 2017). Still present upstream.
  - `xsa-history.tsv`: not covered by `XSA-119`, `XSA-142`, `XSA-180`, `XSA-258`, `XSA-266`, or `XSA-443` (though comma injection can override `XSA-258`'s explicit `format=%s`).
  - Tracker grep (`/srv/qubes-lab/tracker`): **duplicate of `EXP-U29-04` (`work/EXP-U29-ver/SUMMARY.md`, `proofs/QubesOS__qubes-vmm-xen__libxl-detach-desync-and-parsers/README.md`, tracker-only `bug:low`) and `X44-0220-02` (`work/XV-023/VERIFY.md`).**

- **Other tree (`r44`):**
  Same code at `/srv/lanes/xenwave/trees/r44/tools/libs/light/libxl_dm.c:1665-1666` and `/srv/lanes/xenwave/trees/r44/tools/libs/light/libxl_disk.c:1669`.

- **Variants checked (`xenidx.py`):**
  - `similar r43:tools/libs/light/libxl_dm.c:libxl__build_device_model_args_new -k 10`: checked top hits `libxl__build_device_model_args_old` (`687-953`: does not pass disk paths on QEMU cmdline), `libxl__build_device_model_args`, `libxl__spawn_local_dm`, `domcreate_launch_dm`, `libxl__write_stub_dmargs`, `libxl__spawn_stub_dm`; none call `libxl__device_disk_find_local_path`.
  - `query --tree r43 "read backend xenstore path from driver domain and pass unescaped to qemu device model arguments" -k 10` and direct callers of `libxl__device_disk_find_local_path`: the only other caller is `libxl__device_disk_local_initiate_attach` (`tools/libs/light/libxl_disk.c:1427`), which passes `INVALID_DOMID` (disabling the `disk->script` xenstore read, though still susceptible to the `backend_domname == NULL` gap for `RAW && !script` and `backend == TAP`). `libxl__device_disk_get_path` (`libxl_disk.c:724`) reads only dom0-private `/libxl/<domid>`.

- **Optional features / modes and Qubes defaults:**
  - `device_model_stubdomain`: Qubes default is `true` for HVM (`qubes-core-admin/templates/libvirt/xen.xml:196` defaults `linux-stubdom` to `True` -> `type="stubdom-linux"`; `qubes-core-libvirt/0008-libxl-add-linux-stubdom-support.patch:86` sets `device_model_stubdomain = 1`). Guest cannot change it.
  - `disk->backend_domname` vs `backend_domid`: Qubes/libvirt sets `backend_domname` via `<backenddomain name="..."/>` (`qubes-core-admin/templates/libvirt/xen.xml:157`, `devices/block.xml:19`; `qubes-core-libvirt/0014-libxl-set-net-disk-trusted-parameter-based-on-backen.patch:40` assigns `x_disk->backend_domname = g_strdup(l_disk->domain_name)`). Guest cannot change it.
  - `disk->script`: Qubes sets `/etc/xen/scripts/qubes-block` (`qubes-core-admin/templates/libvirt/xen.xml:159`, `devices/block.xml:21,24`). Guest cannot change it.

- **Ratings:**
  - `defect: medium` — clear trust-boundary check mismatch (`backend_domname != NULL` instead of `backend_domid != LIBXL_TOOLSTACK_DOMID`) combined with unescaped `-drive` formatting of `target_path` in `libxl_dm.c`.
  - `trigger under Qubes defaults: low` — unreachable under default Qubes OS 4.3 (HVM uses Linux stubdom and libvirt populates `backend_domname`); requires a custom direct `libxl` caller running non-stubdom HVM with numeric `backend_domid` only.
