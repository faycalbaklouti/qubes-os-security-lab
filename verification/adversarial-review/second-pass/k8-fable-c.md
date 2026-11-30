# k8-fable-c: code-correctness review of LXV-03 to LXV-10

Reviewed on the lab host from source only (no dom0 console). Revisions: Linux 6.18.63 (installed dom0 and VM kernel 6.18.63-1.qubes) and 7.3.5; qubes-vmm-xen-stubdom-linux origin/main 33cfacf (v4.4.0; installed v4.3.4 is 45b6b86) with gui-agent submodule 766724f (installed 397b35c); qemu-xen 9cda597; qubes-core-vchan-xen 6a629c8 (v4.2.8, installed); xen-4.19 b359f28; qubes-vmm-xen release4.3 9d37765; libvirt lab tree (no git).

The proposed fixes were read from the diff hunks of the four tracker patch files and dry-run applied with patch(1). None was compiled into its real project or run on Qubes; only the gntalloc hunk was exercised, in a small harness. Harness sources are kept in /srv/qubes-lab/runs/2026-11-30-hostile2/scratch/k8-fable-c/ (lxv03.c, ap/my-gnt-*.c, ap/my-vch.c).
| Claim | Defect at HEAD (Y/N/PARTIAL, file:line@sha) | Installed tag affected | Who can supply the input (default Qubes 4.3) | Common install? | Published evidence level | Patch verdict | Verdict | Severity | One-line reason |
|---|---|---|---|---|---|---|---|---|---|
| LXV-03 stubdom QEMU patch 0005: 4-byte mask and write-back value | Y. qemu/patches/0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch:51,61,70@33cfacf; hw/xen/xen_pt_config_init.c:524,540@9cda597. No out-of-bounds write exists. | Yes. xen-hvm-stubdom-linux 4.3.4 ships the same patch file (blob 09b8838 in v4.3.4 and v4.4.0). | An untrusted HVM guest that owns a passed-through PCI device, by writing that device's config space. The code runs in the guest's own stubdomain. | Yes (sys-net and sys-usb are HVMs with PCI devices). | HARNESS (stub harness around the patched function; the shift is shown by UBSan). | OK by inspection; dry-run applies to hw/xen/xen_pt.c. Not built or booted with a real device, and it changes long-standing behaviour (BAR writes reach pci_default_write_config again). | DOWNGRADE | Info (no security impact shown) | The shift by 32 is undefined and yields 0 on x86-64 gcc, so 4-byte registers are skipped; aligned 1- and 2-byte registers get the pass-through value written back; every write stays inside one config dword and only the guest's own device model is affected. |
| LXV-04 xen-blkback: ring->active set before pending_free exists; WARN_ON when connect_ring fails | Y. drivers/block/xen-blkback/xenbus.c:162,337,841-847@6.18.63 (same line numbers in 7.3.5). | Yes. kernel 6.18.63-1.qubes; the file differs from 7.3.5 only in allocation macros. | An untrusted guest with root in any qube: it controls its own frontend xenstore keys (leave out event-channel or give a bad ring-ref, then set state Initialised). | Yes (every qube's disks are served by blkback in dom0). | SOURCE (text asserts on the patched file). | OK by inspection; dry-run applies to 6.18.63 and 7.3.5; not compiled or run. | MOVE-OUT-OF-QSB | Low | A failed connect leaves active rings with an empty request list, so cleanup prints one WARN stack trace in dom0 per attempt; no memory is corrupted and nothing panics unless panic_on_warn is set. |
| LXV-05 stubdom gui-agent refs lifetime and reconnect domid; xen_pt_msi BIR index | PARTIAL (three separate facts, all present). gui-agent-qemu/qubes-gui.c:482,704,725-736@766724f with qemu/patches/0004-QubesGUI-display-options.patch:172-174@33cfacf; hw/xen/xen_pt_msi.c:575-577,608@9cda597. | Yes. Stubdom 4.3.4 uses gui-agent 397b35c (same code at :460 and :656; it also never releases the pixel pages). BIR code is unchanged. | Refs leak: an untrusted HVM guest, by changing its display mode, against its own stubdomain. Reconnect: happens after the GUI daemon disconnects; domain 0 is the GUI domain by default. BIR: the physical device's read-only MSI-X register, not the guest. | Leak path yes (HVMs with emulated VGA such as sys-net). Wrong reconnect target only with a separate GUI qube. BIR 6 or 7 does not occur on spec-conformant hardware. | SOURCE (text asserts only). | PARTIAL. gui-agent changes are correct by inspection and apply with --fuzz=0 to 766724f; the BIR bound is not fixed (no hunk touches xen_pt_msi.c); not built. | MOVE-OUT-OF-QSB | Low | All three exist, but the leak only lets a guest exhaust its own stubdomain, the reconnect bug is functional, and the BIR value comes from hardware. |
| LXV-06 privcmd alloc_ioreq(): no VMA checks before pages[0] | Y in upstream Linux: drivers/xen/privcmd.c:1247-1256@6.18.63 (1248-1257@7.3.5). The code is not compiled into Qubes kernels. | No. config-qubes (main and stable-6.18) disables XEN_VIRTIO, so XEN_PRIVCMD_EVENTFD cannot be enabled and alloc_ioreq() is not built; the stubdom kernel has no VIRTIO either. | Only a process that already has /dev/xen/privcmd open: root or group qubes in dom0 and in qubes (qubes-utils rule, mode 0660), root in a stubdomain. No guest or frontend input reaches it. | No. | SOURCE (text asserts on the patched file). | PARTIAL. The added VMA checks are right; get_page() does not keep the page usable after munmap (privcmd_close unmaps it and returns it to the pool), so the stale pointer remains. Applies to both trees; cannot be exercised on a Qubes kernel. | MOVE-OUT-OF-QSB | None on Qubes (Low upstream) | The missing checks are real, but the code is absent from Qubes kernels and its only callers already hold hypercall access for their domain. |
| LXV-07 evtchn IOCTL_EVTCHN_BIND_STATIC lacks the restrict_domid check | Y. drivers/xen/evtchn.c:545-560@6.18.63 has no test; compare :450-452, :479-482, :501-503. Same in 7.3.5. | Code present in 6.18.63-1.qubes, but nothing in Qubes ever restricts an evtchn fd. | Only a process holding a /dev/xen/evtchn fd that was restricted with IOCTL_EVTCHN_RESTRICT_DOMID. Qubes never does that (QEMU runs as root in a stubdomain without -xen-domid-restrict), so every holder (root, group qubes) is unrestricted anyway. | No. | SOURCE (text asserts on the patched file). | OK by inspection (same test as BIND_VIRQ); dry-run applies to both trees; not compiled. | MOVE-OUT-OF-QSB | None on default Qubes (hardening upstream) | BIND_STATIC skips the domain restriction the other bind ioctls enforce, but the restriction feature is unused in Qubes, so no caller gains anything. |
| LXV-08 gntalloc add_grefs() error path | Y (error path only). drivers/xen/gntalloc.c:136-137,150-151,165,190-197@6.18.63; same lines in 7.3.5. The limit check at 303-309 is correct. | Yes. kernel 6.18.63-1.qubes (dom0 and the default VM kernel). | A local process with /dev/xen/gntalloc open (root or group qubes) in the same domain, and only when alloc_page() fails or the grant table is full. Not a remote frontend. | Not in normal operation. | SOURCE (text asserts on the patched file). | OK. A harness running the patched add_grefs() shows counter 0, no leak, next allocation succeeds; dry-run applies to both trees. | MOVE-OUT-OF-QSB | Low | On a failed page or grant the failing entry is subtracted twice and, for a grant failure, its page is never freed; the counter becomes -1 and every later allocation in that domain returns ENOSPC until reboot. |
| LXV-09 vchan: handle type on close; negative return in write | PARTIAL. qubes-vmm-xen 0602-libvchan-use-xengntshr_unshare-instead-of-munmap-dir.patch@9d37765 (release4.3); xen tools/libs/vchan/io.c:266@b359f28; qubes-core-vchan-xen vchan/init.c:244-245,276-279@6a629c8. | Code present: xen 4.19.6-6 carries patch 0602 and qubes-libvchan-xen 4.2.8 equals HEAD. | Close: nobody (a process closing its own client handle). Write: only a failing local notify ioctl, which the peer cannot cause. init.c: a peer domain can make the connect fail, which leaks one small set of handles in a process that then exits. | The code is in every vchan user, but there is no trigger with a security effect. | SOURCE (text asserts; the C test runs a model loop, not libxenvchan_write). | OK. Both hunks apply with --fuzz=0 to Xen 4.19 io.c; the write fix returns -1; the close fix changes nothing observable on Linux; the init.c leak is not addressed. | DOWNGRADE | Info (no security impact shown) | Both handle types are the same struct and Linux's unshare is a plain munmap, so close is harmless; the write bug is real but needs a notify ioctl failure that the peer cannot produce. |
| LXV-10 libvirt libxl: block-stats sector size, console callback, channel PTY | Y (robustness only). src/libxl/libxl_driver.c:5506-5519,5574-5577 and src/libxl/libxl_domain.c:1138-1140,1243-1262 in the lab tree (no git; sha256 8180b2ee and 767f64b7). | Code present: the four functions are byte-identical in libvirt v10.5.0 (installed 10.5.0-3) and no Qubes patch on release4.3 (10.5.0-3) or main touches them. | Sector size: the guest, through its own frontend xenstore directory, but it is read only when a dom0 admin asks for block statistics (Qubes never does). Console and channel paths: the domain XML, which dom0 (qubesd) writes. | No (Qubes XML has a xen-type console and no channels). | SOURCE (no test or hunk covers these lines). | None. qubes-core-libvirt.patch edits only Qubes patches 0003, 0009 and 0011; these lines stay as they are. | MOVE-OUT-OF-QSB | Info | A guest can only skew its own byte counters; the NULL dereference and the out-of-range index and leak need an XML written in dom0 that Qubes does not produce. |

## Notes

### LXV-03
```
patch 0005:51   emul_mask |= ( (1 << (reg->size * 8) ) - 1 ) << ((find_addr & 3) * 8);
patch 0005:61   write_val = val;
patch 0005:70   pci_default_write_config(d, addr + index, write_val & mask, emul_len);
xen_pt_config_init.c:524  *data = XEN_PT_MERGE_VALUE(*val, *data, writable_mask);
xen_pt_config_init.c:540  *val = XEN_PT_MERGE_VALUE(*val, dev_value, 0);
```
- For a 4-byte register the shift count is 32 on an int, which is undefined. Compiled test (gcc 13, -O0 and -O2, x86-64): size 1 gives 0xff, size 2 gives 0xffff, size 4 gives 0x00000000; UBSan prints "shift exponent 32 is too large for 32-bit type 'int'". So BARs and other 4-byte registers never reach pci_default_write_config.
- The handlers change val in place before line 61 (for a BAR it becomes the host value, line 540), so a 1- or 2-byte register at a dword-aligned address gets the pass-through value written over what its handler just stored.
- Bounds: xen_pt_pci_config_access_check (xen_pt.c:99-123) allows addr up to 0xFF and len 1, 2 or 4, aligned. Running both hunks over 26 register layouts and 7 access shapes gave a maximum of (addr&3)+index+emul_len = 4, so no write leaves the dword; 5 calls were wider than the guest's own length. There is no out-of-bounds write.
- The effect stays inside the QEMU of the guest's own stubdomain.

### LXV-04
```
xenbus.c:162   ring->active = true;                       (xen_blkif_alloc_rings, before any request is allocated)
xenbus.c:841   err = connect_ring(be);
xenbus.c:847   xen_blkif_disconnect(be->blkif);           (error path)
xenbus.c:287   if (!ring->active) continue;
xenbus.c:337   WARN_ON(i != (XEN_BLKIF_REQS_PER_PAGE * blkif->nr_ring_pages));
```
- connect_ring() sets nr_ring_pages to at least 1 (lines 1136, 1139) and then calls read_per_ring_refs(). If that fails (no event-channel, bad ring-ref, map error) the ring's pending_free list is empty (lines 993-999 return early, 1057-1072 free everything) while active is still true. Disconnect then counts i = 0 and the WARN_ON fires because 0 != 32 * nr_ring_pages.
- All of those inputs are frontend xenstore keys, so root in any qube can repeat it; each attempt costs dom0 one stack trace in the kernel log.
- Nothing is freed twice and no pointer is reused; the BUG_ON checks on lines 332-336 all hold for an unused ring. config-qubes sets PANIC_ON_OOPS, but a WARN is not an oops; panic_on_warn is off by default in the kernel (not checked on the live dom0).
- Fix (false at allocation, true at the end of read_per_ring_refs): rings that never came up are skipped by disconnect, the others are cleaned as before.

### LXV-05
```
qubes-gui.c:482     qs->vchan = peer_server_init(0, 6000);       (line 481: "FIXME: 0 here is hardcoded remote domain")
qubes-gui.c:704     *refs = calloc(pages, sizeof(uint32_t));
qubes-gui.c:735     xengntshr_unshare(xgs, data, pages);         (the only cleanup; opaque is not used)
patch 0004:172-174  pixman_image_set_destroy_function(surface->image, qubesgui_free_image_data, NULL);
xen_pt_msi.c:575    bar_index = msix->bar_index = table_off & PCI_MSIX_FLAGS_BIRMASK;      (mask is 7)
xen_pt_msi.c:577    msix->table_base = s->real_device.io_regions[bar_index].base_addr;     (6 elements)
xen_pt_msi.c:608    memory_region_add_subregion_overlap(&s->bar[bar_index], table_off,     (6 elements)
```
- Refs leak: nothing frees surface->xen_refs, so each new display surface (the guest picks the video mode, and patch 0004 forces a fresh surface) leaks pages*4 bytes in the stubdomain QEMU. Installed 4.3.4 has no destroy callback at all, so it also keeps the pixel pages. Worst case the guest runs its own stubdomain out of memory.
- Reconnect: after the GUI daemon drops, the server waits for domain 0 instead of qubesgui_domid. That is the same domain in a default install; with a GUI qube the window just never comes back.
- BIR: values 6 and 7 index past both arrays. The value is read from the physical device's MSI-X capability, a read-only register in which the PCI spec reserves 6 and 7, so a guest cannot set it. The tracker patch does not touch this.

### LXV-06
```
privcmd.c:63     #define PRIV_VMA_LOCKED ((void *)1)
privcmd.c:558    vma->vm_private_data = PRIV_VMA_LOCKED;       (PV domains such as dom0)
privcmd.c:1247   vma = find_vma(mm, (unsigned long)ioeventfd->ioreq);
privcmd.c:1248   if (!vma) {
privcmd.c:1255   pages = vma->vm_private_data;
privcmd.c:1256   kioreq->ioreq = (struct ioreq *)(page_to_virt(pages[0]));
privcmd.c:1461   if (data->domid != DOMID_INVALID && data->domid != ioeventfd.dom)   (then return -EPERM)
```
- find_vma() returns the first VMA that ends above the address. Nothing checks that it starts at or below the address, that it is a privcmd VMA (compare line 531), or that vm_private_data is a page array; NULL or the marker 1 is dereferenced, and no page reference is taken, so munmap leaves a stale pointer.
- The function sits inside #ifdef CONFIG_XEN_PRIVCMD_EVENTFD (line 886). That option depends on XEN_VIRTIO (drivers/xen/Kconfig:275) and config-qubes says "# CONFIG_XEN_VIRTIO is not set" on main and on stable-6.18, so Qubes dom0 and VM kernels do not contain it. The stubdom kernel is built from allnoconfig fragments without VIRTIO.
- /dev/xen/privcmd is 0660 root:qubes in dom0 and in qubes (qubes-linux-utils udev/udev-qubes-misc.rules:5 and xen-devices-qubes.conf:5); such a process can already issue hypercalls for its domain.
- Fix: the VMA checks are right. get_page() does not help, because privcmd_close() (lines 1602-1604) unmaps the frame and hands the page back to the pool whatever its reference count.

### LXV-07
```
evtchn.c:450-452  rc = -EACCES; if (u->restrict_domid != UNRESTRICTED_DOMID) break;                        (BIND_VIRQ)
evtchn.c:480-481  if (u->restrict_domid != UNRESTRICTED_DOMID && u->restrict_domid != bind.remote_domain)  (BIND_INTERDOMAIN)
evtchn.c:501-503  same test as BIND_VIRQ                                                                  (BIND_UNBOUND_PORT)
evtchn.c:545-558  case IOCTL_EVTCHN_BIND_STATIC: ... rc = evtchn_bind_to_user(u, bind.port, true);        (no test)
```
- A restricted fd can therefore still bind any local port number it names.
- A fd only becomes restricted through IOCTL_EVTCHN_RESTRICT_DOMID (line 592). No Qubes repository calls it or the libxenevtchn restrict function, libvirt never sets dm_restrict, and the stubdom starts QEMU as root without -xen-domid-restrict (rootfs/init:189). So in Qubes every fd holder is unrestricted and may use all bind ioctls anyway.
- Identical in 6.18.63 and 7.3.5. The fix adds the BIND_VIRQ test, which is correct.

### LXV-08
```
gntalloc.c:136-137  list_add_tail(&gref->next_gref, &queue_gref); list_add_tail(&gref->next_file, &queue_file);   (queued before it can fail)
gntalloc.c:150-151  if (rc < 0) goto undo;
gntalloc.c:165      gref_size -= (op->count - i);         (counts the failing entry as not created)
gntalloc.c:190      if (gref->gref_id) {                  (only then is gref->page released)
gntalloc.c:197      gref_size--;                          (counts the failing entry again)
gntalloc.c:303-304  if (gref_size > limit_snapshot || op.count > limit_snapshot - gref_size)
```
- The failing entry is already on the queue, so the undo loop also runs __del_gref() for it: one decrement too many, and its page is not freed because gref_id is still 0.
- Harness built from these verbatim lines, both kernels: grant failure gives rc=-28, gref_size=-1, leaked_pages=1, and the next 1-page allocation returns ENOSPC; alloc_page failure gives gref_size=-1 and the same ENOSPC. With the tracker hunk: gref_size=0, no leak, next allocation succeeds.
- The check at 303-304 is wrap-safe; the wrapped counter makes it refuse everything (int in 6.18.63, unsigned in 7.3.5, same result). The outcome is that gntalloc stops working in that domain until reboot, not a way past the limit.
- The trigger needs a failing alloc_page() or a full grant table, caused from inside the same domain by a /dev/xen/gntalloc user (Qubes raises the gntalloc limit to 2^30 in qubes and stubdomains).

### LXV-09
```
0602 (release4.3)    xengntshr_unshare(ctrl->gntshr, ctrl->read.buffer, 1 << (ctrl->read.order - PAGE_SHIFT));   (run for clients too)
libxenvchan.h:72-75  union { xengntshr_handle *gntshr; xengnttab_handle *gnttab; };
xengnttab.h:110,363  typedef struct xengntdev_handle xengnttab_handle;  and the same struct for xengntshr_handle
gnttab/linux.c:511   return munmap(start_address, count * XC_PAGE_SIZE);      (osdep_gntshr_unshare ignores the handle)
io.c:228-229         if (send_notify(ctrl, VCHAN_NOTIFY_WRITE)) return -1;
io.c:266             pos += do_send(ctrl, data + pos, avail);                (pos is a size_t)
init.c:276-278       if (connect_ret < 0) { /* error, ctrl already cleaned up */ return NULL; }
```
- Close: both handle types are one struct and the Linux unshare is a plain munmap of the same byte count that upstream Xen uses, so the client path is harmless.
- Write: a -1 moves pos back one byte (harness with the verbatim loop: the second do_send gets buffer-1 and size 9). do_send only fails if the notify ioctl fails, and the kernel returns 0 for any port bound to that fd (evtchn.c:570-575), so the peer cannot cause it.
- init.c: the error path of libvchan_client_init_async_finish (lines 244-245) frees nothing, so ctrl and its handles leak; callers exit on NULL (qrexec-daemon.c:406-408).

### LXV-10
```
libxl_driver.c:5506       path = g_strdup_printf("/local/domain/%d/device/vbd/%d/backend", domid, devno);
libxl_driver.c:5512       path = g_strdup_printf("%s/physical-sector-size", val);
libxl_driver.c:5518       if (sscanf(val, "%d", &ret) != 1)
libxl_driver.c:5574       LIBXL_SET_VBDSTAT("wr_sect", stats->wr_bytes, size)
libxl_domain.c:1138-1140  if (i == 0 && chr->targetType == VIR_DOMAIN_CHR_CONSOLE_TARGET_TYPE_SERIAL) chr = vm->def->serials[0];
libxl_domain.c:1243,1251  for (i = 0; i < def->nchannels; i++) ... &x_channels[i]      (the array has nchannels entries)
libxl_domain.c:1261-1262  each entry is disposed; the x_channels array and channelinfo are never freed
```
- The frontend directory is owned by the guest (libxl_device.c:169-172, 223), so the guest chooses where the sector size is read from and what it is. It is only a multiplier for that VM's read and write byte counters, used when someone calls virDomainBlockStats; no Qubes code does.
- serials[0] is NULL when a non-HVM definition has a serial-target first console and no serial device (libvirt adds one only for HVM, domain_conf.c:5002-5022 in v10.5.0). That crashes the daemon, but only from an XML written in dom0; Qubes writes a xen-target console (templates/libvirt/xen.xml:249-250).
- Channel loop: out-of-range read if the XML has more channels than libxl lists, plus a small leak per start. Qubes XML has no channels.
- qubes-core-libvirt.patch has no hunk for these lines.

VERDICT_FILE_COMPLETE
