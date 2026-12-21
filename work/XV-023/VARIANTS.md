# XV-023: similar code found from the leads of XF44-0215 to XF44-0224

New locations first, then the searches. Paths are under tools/libs/light/ in r44 unless another file is named.

## LEAD V-023-01 | tools/libs/light/libxl_device.c:1039 | In a driver domain the patch-605 backend path lookup returns NULL, so every xl devd removal exits at once
VERDICT V-023-01: needs-lab

Code. Qubes patch 605 ("libxl: do not require filling backend_domid to remove device", 0606 in release4.3) makes libxl__initiate_device_generic_remove take `be_path` from libxl__live_device_backend_path (libxl_device.c:78-95, used at 1039). That helper reads `/libxl/<guest>/device/<kind>/<devid>/backend` (libxl_xshelp.c:195). It falls back to the built path only when the read finds nothing (ENOENT), and returns NULL on any other error (libxl_xshelp.c:217). /libxl/<domid> is created dom0-only (libxl_create.c, libxl__domain_make, `noperm`). Inside a driver domain, where `xl devd` calls this function from remove_device (1739), C xenstored answers EACCES for an existing node the caller may not read, and for a missing node below a node it may not read (tools/xenstored/core.c get_node_chk_perm, errno_from_parents). So `be_path` is NULL. `state_path` becomes "(null)/state", which xenstored refuses as an invalid name (core.c:1253, `valid_chars`, EINVAL), and the function leaves through `out` at once with ERROR_FAIL (1101-1104, 1148-1152).

What follows from that, in the driver domain, on every removal of a vif or vbd that xl devd handles (client shutdown, netvm change of a running qube, block detach from sys-usb):
1. device_hotplug_done runs synchronously and device_complete frees the nested ao. That is the trigger that makes X44-0218-02's use-after-free of the freed gc run on every removal, not only in a race.
2. The backend is never set to Closing by xl devd and device_hotplug never runs, so the hotplug script is not called with "offline". For vifs that is vif-route-qubes (qubes-core-agent-linux network/vif-route-qubes, `offline` branch), which deletes the client's `ip qubes allowed { "vifN.M" . addr }` and `downstream { addr }` nft elements. Qubes' udev rules handle only eth* frontends (network/udev-qubes-network.rules), so nothing else runs that step.
3. With rc set and force AUTO, device_hotplug_done skips libxl__device_destroy (libxl_device.c:1445), so xl devd leaves the backend directory. In dom0, device_hotplug waits LIBXL_DESTROY_TIMEOUT for the driver domain to remove it (1276), then logs "timed out while waiting for ... to be removed". A forced teardown then removes it from dom0. A non-forced detach (libvirt uses libxl_device_nic_remove and libxl_device_disk_remove, FORCE_AUTO, libvirt 12.8.0 libxl_driver.c:3894 and 3329) returns the time-out error. QubesOS/qubes-issues#8881 (Qubes 4.2) quotes dom0's libxl-driver.log with "timed out while waiting for /local/domain/7/backend/vbd/10/51760 to be removed" for a block backend in a qube. That fits, but it isn't proof, because that run had an earlier stubdomain failure.

Earlier report of the root cause: tracker verification/adversarial-review/second-pass/patch-evidence/qubes-vmm-xen-r4.3/summary.md, row "0606: in a driver domain (xl devd, /libxl not readable, EACCES) the given backend_domid is used (k7-gemini finding, fixed)". Its fix, commit bdfab84 "libxl: use the given backend_domid when /libxl cannot be read", was checked with a harness only ("Checked with the harness only, not in a live driver domain"), and its before-log shows `read /libxl/7/device/vif/0/backend: permission denied`, `read (null)/state`, `backend (null) already removed`. The harness answered the "(null)/state" read with "missing", while real C xenstored answers EINVAL, so the live outcome differs (point 3). No qubes-vmm-xen PR for it is in docs/submissions.md. The three effects above aren't in that record, which is why this is needs-lab and not a duplicate. Present unchanged in r44, r43 (libxl_device.c:78 and 1039) and dev-qubes 119f9b8f47.

What a test should observe, in sys-firewall (or a test driver domain) on Qubes 4.3 or 4.4:
- xl devd's log (/var/log/xen/xldevd.log) on a client shutdown: "xenstore read failed: `/libxl/<domid>/device/.../backend'" and "unable to read device state from path (null)/state".
- Whether vif-route-qubes runs with "offline", and whether `nft list map ip qubes allowed` and `nft list set ip qubes downstream` still hold the stopped client's vif and address afterwards.
- dom0's /var/log/libvirt/libxl/libxl-driver.log: "timed out while waiting for /local/domain/<netvm>/backend/vif/<domid>/0 to be removed". Also check whether `qvm-prefs <running qube> netvm <other>` takes about 10 s more and fails.
- With valgrind or ASan on xl devd: the X44-0218-02 invalid write.

If the nft elements do stay, a later qube that gets the same domid, and so the same vif name, would be allowed to send with the old address. That is a spoofing question for the lab to check and not shown here: it needs domid reuse within the netvm's uptime.

## LEAD V-023-02 | tools/libs/light/libxl_create.c:2197 | do_domain_create leaks the guest_config_saved copy when saving the restore fd flags fails
VERDICT V-023-02: code-note

Same pattern as X44-0216-03. The copy at 2188-2189 isn't disposed when libxl__fd_flags_modify_save fails (2194-2197) and the initiator returns AO_CREATE_FAIL (2223). It needs a restore fd from the dom0 caller, so it is dom0-only. The XF44-0216 finder named it in its ledger reason and lead text but gave it no LEAD line.

## LEAD V-023-03 | tools/libs/light/libxl_device.c:1055 | Patch 605 exits before libxl_dominfo_init, so the error path disposes an uninitialised libxl_dominfo
VERDICT V-023-03: duplicate tracker verification/adversarial-review/second-pass/patch-evidence/qubes-vmm-xen-r4.3 (fix "libxl: initialise dominfo before the first exit of device removal", dbebc8f)

Same family as X44-0216-01 and X44-0219-04 (cleanup of state whose init never ran). When `backend_domid` is 0 and the backend path doesn't parse, `goto out` at 1055 runs before libxl_dominfo_init (1058), and `out` calls libxl_dominfo_dispose on stack garbage (1150). That is only in dom0 (backend_domid 0), and in practice only after a failed /libxl read there. A NULL `be_path` would also reach sscanf(NULL) in libxl__backendpath_parse_domid first (440-453). XF44-0217 noted it in its ledger reason.

## LEAD V-023-04 | tools/libs/light/libxl_disk.c:512 | device_disk_add ignores libxl__device_generic_add before committing the transaction
VERDICT V-023-04: code-note

Same as X44-0218-06: the result of the call at 512-515 is dropped and the transaction is committed (517). dom0's own xenstore requests only. The XF44-0218 finder named it among its variants without a LEAD line.

## LEAD V-023-05 | tools/libs/light/libxl_usb.c:282 | USB controller add ignores libxl__device_generic_add before committing the transaction
VERDICT V-023-05: code-note

Same as X44-0218-06 (282-285, commit at 287). dom0-only.

## Searches

Each lead had one `similar` run on its function and two `query` runs that describe the pattern, all with k=10. One process ran them through xenidx.py's own Index.find, Index.rank and print_hits, so the model loaded once (scratch/variant_runs.py; output scratch/variant-runs.tsv, both copied to this lane dir). The hits checked beyond the lead's own functions:

| Lead | Hits checked, and result |
|---|---|
| X44-0216-01 | libxl__spawn_stub_dm (inits its build state first, libxl_dm.c:2060) and stubdom_xswait_cb (disposes after that init); libxl__domid_history_dispose (FILE* checked); libxl__ev_qmp_dispose, dmss_dispose, libxl__domain_suspend_dispose, dm_resume_dispose (all on state that has its own init). The soft reset state's other fds, send_back_fd and libxc_fd, stay 0 but are used only with restore_fd >= 0 (libxl_create.c:1543-1550). No new location. Same family elsewhere: V-023-03, X44-0219-04. |
| X44-0216-02 | domain_suspend_device_model_domain_callback, domain_suspend_callback_common_done, domain_suspend_cb: all pass rc on. No new location. |
| X44-0216-03 | do_domain_create: V-023-02. libxl_cdrom_insert's disk copy is disposed in cdrom_insert_done on every exit (libxl_disk.c:1622). |
| X44-0216-04 | Hits were libxl__ao_inprogress and hypervisor stack helpers; the libxl case with the same shape is X44-0218-05. No new location. |
| X44-0216-05 | libxl__spawn_spawn, async_exec_*, qemu_xenpv_spawn_outcome; the PV/PVH branch of domcreate_launch_dm checks libxl__need_xenpv_qemu before it spawns. No new location. |
| X44-0218-01 | backend_watch_callback is the only caller of libxl__nested_ao_create in r44 (grep). Other watch callbacks (devstate_callback, xswait_xswatch_callback, domain_death_xswatch_callback) allocate nothing per event outside their gc. No new location. |
| X44-0218-02 | The other callers of libxl__initiate_device_generic_remove (libxl__devices_destroy 951, device_backend_callback 1219, cdrom_insert_stubdom_ejected libxl_disk.c:1202) don't use their state after the call. The synchronous trigger in driver domains is V-023-01. |
| X44-0218-03, -04 | add_device and remove_device are the only users of pvqemu_refcnt. No new location. |
| X44-0218-05 | Hits were watch helpers; same shape as X44-0216-04. No new location. |
| X44-0218-06 | libxl__device_add (checks, 2100-2104), libxl__device_console_add, libxl__device_pci_add_xenstore; libxl_disk.c:512 and libxl_usb.c:282 ignore the result: V-023-04, V-023-05. |
| X44-0219-01, -02 | Every other user of libxl__domain_device_frontend_path reads `backend` from the libxl path (libxl_nic.c, libxl_usb.c, libxl_console.c, libxl_vtpm.c, libxl_vkb.c, libxl_vsnd.c, libxl_vdispl.c, libxl_device_disk_getinfo). No new location. |
| X44-0219-03, X44-0220-01 | pci_remove_detached stops its QMP connection and timers (libxl_pci.c:2075-2077) before it starts stubdom_aodev (2186-2191), which is the right order; device_qemu_timeout and the usbctrl timeout don't run beside an aodev. No new location. |
| X44-0219-04 | libxl_evenable_domain_death also uses malloc and memset, but its evgen has no watch member (libxl_internal.h:581-587); every other xswatch owner calls libxl__ev_xswatch_init. No new location. |
| X44-0220-02 | All other backend_domname users resolve it to backend_domid. No new location. |
| X44-0223-01 | kill_device_model and libxl__destroy_device_model kill by pid the same way when no kill uid is set (libxl_dm.c:3500-3594), the accepted pattern. No new location. |
| X44-0223-02 | devices_destroy_cb, dm_destroy_cb, libxl__destroy_qemu_xenpv_backend: no other dom0 device-model node is left for a stubdomain. No new location. |
| V-023-01 | libxl__live_device_backend_path has one caller (libxl_device.c:1039). |
