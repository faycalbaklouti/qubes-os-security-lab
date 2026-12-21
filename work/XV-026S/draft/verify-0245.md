## X44-0245-01 | tools/libs/light/libxl_xshelp.c:68 | code-note

**Code.** `libxl__xs_writev_perms()` writes each key with `xs_write()` and then sets the given permissions on that key's own path only (libxl_xshelp.c:60-73, the permission call at 68-69). When a key contains a `/`, dom0's write creates the missing middle node, and xenstored's `construct_node()` gives every node it creates a copy of its parent's permissions; only an unprivileged writer becomes the owner (core.c:1478-1484). For device frontends other than console 0 and vuart, the parent is the frontend directory, which `libxl__device_generic_add()` gives to the frontend domain (frontend_perms, libxl_device.c:188-191, 236-240). So the middle node is owned by the frontend, while only the leaf gets the read-only permissions.

The only caller that passes such keys is vdispl: `<i>/resolution` and `<i>/unique-id` (libxl_vdispl.c:75-79). The frontend can remove `<i>`, because XS_RM checks write permission only on the node it removes (core.c:1766) and `rm_node()` deletes the subtree without per-child checks (core.c:1691-1747). It can then create `<i>/...` again with its own values, since the frontend directory above it is its own. This is what the read-only keys exist to stop. For keys without a `/` the protection holds: the frontend can delete its whole frontend directory, but it cannot create it again, because `/local/domain/<domid>/device` is dom0-owned by default (`xend_suspend_evtchn_compat` false, libxl_create.c:89, 893-896).

**Reach under Qubes.** None. Qubes never creates vdispl devices: its libvirt template (`qubes-core-admin/templates/libvirt/xen.xml`) has none, and libvirt's libxl driver (`libxl_conf.c`, `libxl_domain.c`, `libxl_driver.c` on libvirt master) has no vdispl code at all. Every `ro_front` key that Qubes devices use (vif `mtu`, console `name`, `limit`, `type`, `output`, `tty`, `port`, `ring-ref`) has no `/`.

**Effect.** Where vdispl is used, the frontend can replace the connector id and resolution that the display backend and dom0's `libxl_device_vdispl_getinfo()` read (libxl_vdispl.c:111-118).

**Verdict.** A real gap in the helper that only a dom0 configuration Qubes never uses exposes, so code-note.

**Newer code and earlier reports.** libxl_xshelp.c is identical in r43 and dev-qubes (`119f9b8f47`). It was introduced by XSA-57 (`28d386fc4341`, xsa-history.tsv). XF44-0217's checklist (tracker work/XF44-0217/CHECKLIST.md:89) noted the nested vdispl keys in passing without a lead, and XV-022 refuted the NULL `unique-id` twin (V-022-03) for the same reason, no vdispl in Qubes. No tracker item covers it.

## X44-0245-02 | tools/libs/light/libxl_xshelp.c:62 | duplicate X44-0214-01

**Code.** `libxl__xs_writev_perms()` skips every entry whose value is NULL (libxl_xshelp.c:62), also when it was asked to set read-only permissions. A NULL read-only frontend entry therefore leaves no node, and for a frontend directory owned by the frontend (every device except console 0 and vuart, libxl_device.c:232-240) the frontend can create that node itself. The NULL values that reach this call with permissions set are the stub domain's console 2 `output` on a normal start (libxl_console.c:335 with libxl_dm.c:2342-2346) and a vdispl connector without `unique_id` (libxl_vdispl.c:78; xl always fills it, xl_parse.c:839).

**Reach under Qubes.** None. With no serial port in the HVM config, Qubes' patch makes `spawn_stub_launch_dm()` create console 0 only (`num_console = 1`, libxl_dm.c:2312), and the Qubes libvirt template has no serial device. Console 0 always has an `output` value. Qubes never creates vdispl devices (see X44-0245-01). And Qubes no longer forces a dom0 QEMU to serve stub-domain consoles (`need_qemu`, libxl_dm.c:2367), so nothing in dom0 would read a console 2 `output`.

**Verdict.** This is the callee side of the same gap that X44-0214-01 reported from the caller (XF44-0214/FINDINGS.md:3, second review XV-022: code-note). My reading of the code agrees: code-note.

**Newer code.** Identical in r43 and dev-qubes. The NULL skip predates XSA-57, which added the permission argument without changing it.
