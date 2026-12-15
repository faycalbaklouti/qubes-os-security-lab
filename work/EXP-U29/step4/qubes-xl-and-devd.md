# Qubes OS 4.3 libxl and xl Call Inventory

Sources audited:
- `qubes-core-libvirt` `6075db6be6e742790b767891ac7233937d904a87` (libvirt `10.5.0-3`, 19 Qubes patches)
- `qubes-core-admin` `d092db8bd99f77b08eefa6e63e39b3313c26db34` (4.3.55)
- `qubes-core-agent-linux` `e1cf5585c03149ec9e331983515b0431779f2da0` (4.3.48)

## 1. libvirt libxl driver (`src/libxl/*.c`)
Full per-symbol call count is in `step4/libvirt-10.5.0-libxl-calls.txt`. Key boundary-relevant calls:
- Lifecycle and events: `libxl_domain_create_new`, `libxl_domain_create_restore`, `libxl_domain_shutdown`, `libxl_domain_reboot`, `libxl_domain_pause`, `libxl_domain_unpause`, `libxl_domain_suspend`, `libxl_domain_suspend_only`, `libxl_domain_resume`, `libxl_domain_soft_reset`, `libxl_domain_destroy`, `libxl_domain_info`, `libxl_evenable_domain_death`, `libxl_evdisable_domain_death`, `libxl_event_register_callbacks`.
- Device operations libvirt exposes: `libxl_device_disk_{add,remove}`, `libxl_cdrom_insert`, `libxl_device_nic_{add,remove}`, `libxl_mac_to_device_nic`, `libxl_device_pci_{add,remove}`, `libxl_device_usbctrl_{add,remove}`, `libxl_device_usbdev_{add,remove,list}`, `libxl_console_get_tty`.
- Never called by libvirt: `libxl_evenable_disk_eject` (only `LIBXL_EVENT_TYPE_DOMAIN_SHUTDOWN` and `LIBXL_EVENT_TYPE_DOMAIN_DEATH` are handled in `libxlDomainEventHandler`), and `libxl_device_{vsnd,vdispl,p9,vtpm,pvcallsif,virtio}_*`.

## 2. Devices emitted by `qubes-core-admin`
`templates/libvirt/xen.xml` and `templates/libvirt/devices/{block,net,pci}.xml` emit only:
- `<disk type="block">` (`phy`, `/etc/xen/scripts/qubes-block`)
- `<interface type="ethernet">` (`backenddomain`, `vif-route-qubes`)
- `<hostdev type="pci">`
- `<console type="pty"><target type="xen" port="0"/></console>`
- HVM only: `<emulator type="stubdom-linux|stubdom"/>`, `<input type="tablet" bus="usb"/>`, optional `<sound>`, `<video>`, `<graphics type="qubes"/>` (Qubes patch `0018` skips `vkb` for `qubes` graphics).

`qubes-core-admin` calls `libvirt_domain.attachDevice` / `detachDevice` only in:
- `qubes/vm/mix/net.py:455,491` (VIF)
- `qubes/ext/block.py:526,710` (VBD)
- `qubes/ext/pci.py:458,511` (PCI)

No Qubes code emits PVUSB (`usbctrl`/`usbdev`), `vsnd`, `vdispl`, `9pfs`, `vtpm`, `pvcalls`, or `virtio` Xen devices. USB passthrough in Qubes uses `qubes-usb-proxy` (USB/IP over qrexec).

## 3. Direct `xl` invocations in `qubes-core-admin`
- `qubes/ext/pci.py:493`: `["xl", "pci-list", str(vm.xid)]` (the only `xl` call inside `qubesd`; PCI detach/list audited separately by EXP-U18).
- `linux/aux-tools/startup-misc.sh:6,9,10`: `xl list 0`, `xl info xen_scheduler`, `xl sched-$credit -d 0 -w 2000` (dom0 boot only).
- `qvm-tools/qubes-hcl-report:112,113`: `xl info`, `xl dmesg` (manual diagnostic tool).
- `qvm-tools/qubes-bug-report:31`: `virsh -c xen:/// domstate <qube>`.

## 4. `xl devd` in driver domains (`qubes-core-agent-linux`)
- `vm-systemd/xendriverdomain.service`: runs `/usr/sbin/xl devd` (`Type=forking`, `SELinuxContext=system_u:system_r:xend_t:s0-s0:c0.c1023`).
- `vm-systemd/75-qubes-vm.preset:111`: `enable xendriverdomain.service`.
- `selinux/qubes-xendriverdomain.te`: grants `xend_t` exec of `virsh_exec_t`, `iptables_domtrans`, `dbus_system_bus_client`, `init_domtrans_script`, `NetworkManager_t:dbus send_msg`, and `device_node:blk_file getattr`.
