# XV-025 variants

For each of the 25 leads I did not refute, I ran one `similar` search on the lead's function and two `query` searches that describe the code pattern, all with k=10 (75 searches). `variant_runs.py` runs them in one process through `xenidx.py`'s own `Index` and `Encoder`, which gives the same ranking and TSV as the command line; `variant-runs.tsv` holds the raw output. I read the code of every top hit that could carry the same pattern. One hit is a new location.

## LEAD V-025-01 | tools/libs/light/libxl_pci.c:260 | libxl__device_pci_remove_xenstore passes unchecked xenstore reads to sscanf and strlen
VERDICT V-025-01: code-note

The function reads `dev-%d` at line 259 and passes the result to `sscanf` at 260 without a NULL check. In the loop that shifts the later devices down, the `state-%d`, `dev-%d` and `key-%d` reads (299-311) go to `strlen` unchecked, while the `vdev`, `opts`, `vdevfn` and `name` reads are checked. All of these nodes sit in the dom0-owned backend directory, which the guest may only read (`be_perms`, 111-114). A NULL therefore comes only from a dom0-side race, such as two removals at once, or from a damaged backend entry; the toolstack process then crashes. Two of the searches found it: `similar` from X44-0241-08 (rank 10) and the query "xenstore read result passed to sscanf without a NULL check". It is the same in r43 and dev-qubes.

## Checked and not new

- X44-0242-01 and X44-0240-01 (callback from the Connected state): I listed every `libxl__ev_qmp` user that keeps the connection open while it waits for something else.
  - PCI hot-attach retry: lead X44-0240-01.
  - CD-ROM stub-domain disk swap: lead X44-0220-01, in XV-023's batch.
  - The 200 ms fdset retry in `cdrom_insert_stubdom_parse_fdset` (`libxl_disk.c:1278-1315`) is safe: a second call goes to `cdrom_insert_done`, which deregisters that timer.
  - The PCI remove polls are safe: they dispose of the connection before arming the retry timer (`libxl_pci.c:1994`), and under Qubes they are unreachable.
  - Device-model postconfig, `system_wakeup`, vCPU hotplug, USB controllers and the save-time dirty log are not used with stub domains under Qubes. libvirt's PMWakeup uses `libxl_domain_resume`, which sends no QMP for stub domains.
- X44-0236-01 and X44-0243-03 (peer data kept on a long-lived gc):
  - The only other parser of QMP data is the old `qmp_next`, used by COLO only.
  - Watch and devstate callbacks use the per-event egc gc, which is freed after each event.
  - The datacopier serves bootloader and migration streams, which Qubes does not use.
- X44-0236-02 and X44-0237-01 (unbounded `JSON()` output):
  - `libxl__object_to_json` serializes dom0 config only.
  - `qmp_ev_parse_error_messages` logs the reply's `desc` string unchanged, bounded at 1 MiB with no amplification.
- X44-0236-03 (stale `errno`): the only `errno == ERANGE` checks in `tools/libs/light` and `tools/xl` are `libxl_json.c:1117`, `1126` and `1729`. `libxl__uint64_parse_json` clears `errno` first (`1722-1732`).
- X44-0239-01 (stub domain NIC copy):
  - `libxl_pci.c` does mirror devices to the stub domain.
  - `libxl__nic_from_xenstore` reads only the dom0-only `/libxl` path, with checked reads.
  - Disk add and remove use the same generic macros, but Qubes hot-plugs only PV disks that are not mirrored into the stub domain. I did not check that further.
- X44-0240-02 (no rollback of grants):
  - `pci_add_dm_done` for the HVM itself grants and then calls `xc_assign_device` without rollback too, but the failures there are dom0-side.
  - `libxl__grant_legacy_vga_permissions` and `libxl__grant_igd_opregion_permission` grant without rollback only during domain creation, where a failure destroys both domains.
- X44-0240-03 and X44-0241-02 (ignored removal result): the generic `libxl__initiate_device_generic_remove` forces removal on `force`, so it is not the same pattern.
- X44-0241-05 (dispose before init): `do_pci_add` initializes its events before any `goto out`.
- X44-0241-06 (`fopen` before a cached return): no other instance.
- X44-0241-07 (unchecked stub domain id):
  - `libxl__grant_igd_opregion_permission` has the same gap, already covered by X44-0241-04.
  - The other `libxl_get_stubdom_id` users in `libxl_pci.c` check for 0.
- X44-0241-09 (marker removed on error): no other `pci_info_xs_remove` on an error path.
- X44-0242-02 and X44-0243-04 (uncancellable immediate): `libxl__ev_immediate_register` has a single caller (`libxl_qmp.c:1411`).
- X44-0242-03, X44-0242-04 and X44-0242-05 (old synchronous client): `qmp_next` is the only `strncat` user in `tools/libs/light`. The greeting handling exists only in the old client.
- X44-0243-01 (early reply): the old `qmp_handle_response` has no `tx_buf` state machine.
- X44-0243-02 (read loop with no bound): the other drain-until-EAGAIN loops in the hits are `datacopier_readable`, vchan-socket-proxy's `data_loop` and xenstored's input handling. They have trusted peers, run in a process of their own, or use bounded buffers.
