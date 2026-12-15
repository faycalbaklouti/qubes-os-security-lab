# Traces

Verbatim output from the runs described in README.md. Every file is also in `live/` with the dom0 `boot_id` and package versions at the top.

<details><summary>Before, HVM sys-net, stock 4.3.53: qvm-pci detach exits 0, NIC stays (live/01)</summary>

```
boot_id=2c9cd599-70c1-4fa5-b6a1-1b61b3f50be6 host=dom0 date=2026-12-12T22:05:34Z
nested Qubes OS 4.3.2 lab under KVM (intel-iommu, 4x emulated e1000e), KSM on at L0
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
xen-libs-4.19.6-7.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
python3-libvirt-10.5.0-3.fc41.x86_64
virt_caps              : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1
xen_version            : 4.19.6

### 22:05:34 libxl view: xl pci-list for the qube and for its stubdomain
$ xl pci-list sys-net
(rc=0)
$ xl pci-list sys-net-dm
Vdev Device
00.0 0000:00:06.0
00.0 0000:00:05.0
00.0 0000:00:03.0
00.0 0000:00:04.0
domid sys-net=1 sys-net-dm=2
$ xenstore-ls /local/domain/0/backend/pci/1
xenstore-ls: xs_directory (/local/domain/0/backend/pci/1): No such file or directory
$ xenstore-ls /local/domain/0/backend/pci/2 | grep -E 'dev-|vdevfn|num_devs'
 dev-0 = "0000:00:06.0"
 num_devs = "4"
 dev-1 = "0000:00:05.0"
 dev-2 = "0000:00:03.0"
 dev-3 = "0000:00:04.0"

### 22:05:34 guest view: PCI devices inside sys-net
00:06.0 Ethernet controller [0200]: Intel Corporation 82574L Gigabit Network Connection [8086:10d3]
00:07.0 Ethernet controller [0200]: Intel Corporation 82574L Gigabit Network Connection [8086:10d3]
00:08.0 Ethernet controller [0200]: Intel Corporation 82574L Gigabit Network Connection [8086:10d3]
00:09.0 Ethernet controller [0200]: Intel Corporation 82574L Gigabit Network Connection [8086:10d3]
eth0 -> ../../devices/pci0000:00/0000:00:06.0/net/eth0
eth1 -> ../../devices/pci0000:00/0000:00:07.0/net/eth1
eth2 -> ../../devices/pci0000:00/0000:00:08.0/net/eth2
eth3 -> ../../devices/pci0000:00/0000:00:09.0/net/eth3

### 22:05:35 libxl directly: xl pci-detach sys-net 0000:00:06.0
libxl: error: libxl_device.c:1530:device_addrm_aocomplete: unable to remove device
xl pci-detach rc=1

### 22:05:35 qvm-device pci unassign + detach (the documented way to hot-unplug)
Unassigned. To detach you can now restart domain or run: 
 	qvm-pci detach sys-net dom0:00_06.0
unassign rc=0
detach rc=0
-- qubesd journal since the detach:
ERROR: vm.sys-net: Device 00_06.0 already detached
-- libxl driver log lines since the detach:
hostdevs in live libvirt XML: 4
e1000e functions visible in the qube: 4
dom0:00_03.0  Network: Intel Corporation 82574L Gigabit Network Connection  sys-net (attached)
dom0:00_04.0  Network: Intel Corporation 82574L Gigabit Network Connection  sys-net (attached)
dom0:00_05.0  Network: Intel Corporation 82574L Gigabit Network Connection  sys-net (attached)
dom0:00_06.0  Network: Intel Corporation 82574L Gigabit Network Connection  sys-net (attached)

### 22:05:39 restore the assignment
assign rc=0
dom0:00_06.0  Network: Intel Corporation 82574L Gigabit Network Connection  sys-net (attached)
```

</details>
<details><summary>Before, libxl: xl -vvv pci-detach on the HVM qube fails before any QMP (live/02)</summary>

```
boot_id=2c9cd599-70c1-4fa5-b6a1-1b61b3f50be6 host=dom0 date=2026-12-12T23:22:41Z
nested Qubes OS 4.3.2 lab under KVM (intel-iommu, 4x emulated e1000e), KSM on at L0
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
xen-libs-4.19.6-7.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
python3-libvirt-10.5.0-3.fc41.x86_64
virt_caps              : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1
xen_version            : 4.19.6
domid sys-net=7 sys-net-dm=8

### 23:22:41 xenstore PCI backends that exist (dom0 backend/pci/<domid>)
8 = ""
backend/pci/8 -> domain=sys-net-dm frontend-id=8 num_devs=4

### 23:22:41 xl pci-list sys-net (libxl_device_pci_list on the HVM domid)
(rc=0, 0 lines)

### 23:22:41 xl pci-list sys-net-dm
Vdev Device
00.0 0000:00:03.0
00.0 0000:00:04.0
00.0 0000:00:06.0
00.0 0000:00:05.0

### 23:22:41 xl -vvv pci-detach sys-net 0000:00:06.0  (libxl debug log)
libxl: debug: libxl_pci.c:2476:libxl_device_pci_remove: Domain 7:ao 0x289955d0: create: how=(nil) callback=(nil) poller=0x28995670
libxl: debug: libxl_qmp.c:1920:libxl__ev_qmp_dispose: Domain 7: ev 0x28996210
libxl: debug: libxl_qmp.c:1920:libxl__ev_qmp_dispose: Domain 7: ev 0x28996210
libxl: debug: libxl_event.c:863:libxl__ev_xswatch_deregister: watch w=0x289961f8: deregister unregistered
libxl: error: libxl_device.c:1530:device_addrm_aocomplete: unable to remove device
libxl: debug: libxl_event.c:2067:libxl__ao_complete: ao 0x289955d0: complete, rc=-3
libxl: debug: libxl_pci.c:2485:libxl_device_pci_remove: Domain 7:ao 0x289955d0: inprogress: poller=0x28995670, flags=ic
libxl: debug: libxl_event.c:2036:libxl__ao__destroy: ao 0x289955d0: destroy
xencall:buffer: debug: total allocations:20 total releases:20
xencall:buffer: debug: current allocations:0 maximum allocations:2
xencall:buffer: debug: cache current size:1
xencall:buffer: debug: cache hits:10 misses:1 toobig:9
xencall:buffer: debug: total allocations:0 total releases:0
xencall:buffer: debug: current allocations:0 maximum allocations:0
xencall:buffer: debug: cache current size:0
xencall:buffer: debug: cache hits:0 misses:0 toobig:0
xl pci-detach rc=1

### 23:22:41 QMP traffic? libxl writes qmp debug lines when it talks to the device model; count them in the output above
qmp lines: 2

### 23:22:41 state afterwards: still in stubdom backend, still assigned in Xen, still in libvirt
rows for the NIC in xl pci-list sys-net-dm: 1
rows for the NIC in xl pci-assignable-list (0 = still assigned to a domain): 0
hostdevs in live libvirt XML: 4
```

</details>
<details><summary>Isolation check and PV setup: the stuck NIC cannot be given to another qube; xl pci-list shows 00.0 for both PV devices (live/07)</summary>

```
boot_id=2c9cd599-70c1-4fa5-b6a1-1b61b3f50be6 host=dom0 date=2026-12-12T23:34:00Z
nested Qubes OS 4.3.2 lab under KVM (intel-iommu, 4x emulated e1000e), KSM on at L0
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
xen-libs-4.19.6-7.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
python3-libvirt-10.5.0-3.fc41.x86_64
virt_caps              : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1
xen_version            : 4.19.6

### 23:34:00 00_06.0 is unassigned from e2e-u18-pv (HVM) but still attached to it after the no-op detach
dom0:00_05.0  Network: Intel Corporation 82574L Gigabit Network Connection  e2e-u18-pv (attached)
dom0:00_06.0  Network: Intel Corporation 82574L Gigabit Network Connection  e2e-u18-pv (attached)

### 23:34:01 assign 00_06.0 to another qube (e2e-u18-hvm) and start it
assign rc=0
Error: Start failed: Requested operation is not valid: PCI device 0000:00:06.0 is in use by driver xenlight, domain e2e-u18-pv, see /var/log/libvirt/libxl/libxl-driver.log for details
start e2e-u18-hvm rc=1
qvm-check: None of qubes: running
e2e-u18-hvm running? rc=1 (1 = not running)
INFO: vm.e2e-u18-hvm: Starting qube e2e-u18-hvm
ERROR: vm.e2e-u18-hvm: Start failed: Requested operation is not valid: PCI device 0000:00:06.0 is in use by driver xenlight, domain e2e-u18-pv
2026-12-11 09:25:33.298+0000: libxl: libxl_device.c:1224:device_backend_callback: Domain 97:unable to remove device with path /local/domain/5/backend/vif/97/0 - rc -9
2026-12-11 09:25:33.301+0000: libxl: libxl_domain.c:1585:devices_destroy_cb: Domain 97:libxl__devices_destroy failed
2026-12-12 07:34:30.488+0000: libxl: libxl_device.c:1224:device_backend_callback: Domain 22:unable to add device with path /local/domain/0/backend/vbd/22/51760 - rc -9
2026-12-12 07:34:31.011+0000: libxl: libxl_create.c:1785:domcreate_launch_dm: Domain 22:unable to add disk devices
2026-12-12 07:34:31.316+0000: libxl: libxl_exec.c:117:libxl_report_child_exitstatus: /etc/xen/scripts/qubes-block remove [30113] exited with error status 1
cleanup unassign rc=0

### 23:34:01 S9b: disable the lab's openQA stub (forces HVM for qubes with PCI devices), run a real PV qube with two NICs
shutdown e2e-u18-pv rc=0
[qubes.ext]
active
stub loaded: False
virt_mode=pv
assign 06 rc=0
dom0:00_03.0  any device  *sys-net (required: no-strict-reset=True)
dom0:00_04.0  any device  *sys-net (required: no-strict-reset=True)
dom0:00_05.0  any device  *e2e-u18-pv (required: no-strict-reset=True)
dom0:00_06.0  any device  *e2e-u18-pv (required: no-strict-reset=True)
start e2e-u18-pv rc=0
domid=13 virt_mode=pv xl-type=                "type": "pv",

### 23:34:38 xl pci-list e2e-u18-pv (what qubesd parses)
Vdev Device
00.0 0000:00:05.0
00.0 0000:00:06.0

### 23:34:38 pciback's own record: backend/pci/13/0
dev-0 = "0000:00:05.0"
num_devs = "2"
vdev-0 = "0000:00:00.00"
dev-1 = "0000:00:06.0"
vdev-1 = "0000:00:01.00"

### 23:34:38 guest view (PV, pcifront)
0000:00:00.0 0x8086:0x10d3 driver=e1000e
0000:00:01.0 0x8086:0x10d3 driver=e1000e
eth0             DOWN           52:54:00:12:34:58 <BROADCAST,MULTICAST> 
eth1             DOWN           52:54:00:12:34:59 <BROADCAST,MULTICAST> 
eth0 -> 0000:00:00.0
eth1 -> 0000:00:01.0
```

</details>
<details><summary>Before, PV qube with two NICs, stock 4.3.53: wrong NIC unbound, then 'options' is undefined (live/08)</summary>

```
boot_id=2c9cd599-70c1-4fa5-b6a1-1b61b3f50be6 host=dom0 date=2026-12-12T23:35:37Z
nested Qubes OS 4.3.2 lab under KVM (intel-iommu, 4x emulated e1000e), KSM on at L0
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
xen-libs-4.19.6-7.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
python3-libvirt-10.5.0-3.fc41.x86_64
virt_caps              : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1
xen_version            : 4.19.6

### 23:35:37 virt_mode=pv domid=13; xl pci-list and pciback record
Vdev Device
00.0 0000:00:05.0
00.0 0000:00:06.0
dev-0 = "0000:00:05.0"
vdev-0 = "0000:00:00.00"
dev-1 = "0000:00:06.0"
vdev-1 = "0000:00:01.00"

### 23:35:37 guest before
0000:00:00.0 0x8086:0x10d3 driver=e1000e
0000:00:01.0 0x8086:0x10d3 driver=e1000e
eth0             DOWN           52:54:00:12:34:58 <BROADCAST,MULTICAST> 
eth1             DOWN           52:54:00:12:34:59 <BROADCAST,MULTICAST> 

### 23:35:38 detach dom0:00_06.0 = guest 0000:00:01.0 (eth1): unassign + qvm-device pci detach
Unassigned. To detach you can now restart domain or run: 
 	qvm-pci detach e2e-u18-pv dom0:00_06.0
unassign rc=0
Error: Got empty response from qubesd. See journalctl in dom0 for details.
detach rc=1

### 23:35:43 qubesd journal since the detach
  File "/usr/lib/python3.13/site-packages/jinja2/environment.py", line 942, in handle_exception
    raise rewrite_traceback_stack(source=source)
  File "/usr/share/qubes/templates/libvirt/devices/pci.xml", line 2, in top-level template code
    {% if options.get('no-strict-reset', False) %}
    ^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/jinja2/environment.py", line 490, in getattr
    return getattr(obj, attribute)
jinja2.exceptions.UndefinedError: 'options' is undefined

### 23:35:43 guest journal since the detach (qrexec service call + kernel)
2026-12-12T23:35:40+00:00 e2e-u18-pv audit[750]: AUDIT2300 pid=750 uid=0 auid=0 ses=4 subj=system_u:system_r:local_login_t:s0-s0:c0.c1023 msg='op=pam_selinux default-context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c
2026-12-12T23:35:40+00:00 e2e-u18-pv qrexec-agent[750]: pam_unix(qrexec:session): session opened for user root(uid=0) by root(uid=0)
2026-12-12T23:35:40+00:00 e2e-u18-pv audit[750]: AUDIT1105 pid=750 uid=0 auid=0 ses=4 subj=system_u:system_r:local_login_t:s0-s0:c0.c1023 msg='op=PAM:session_open grantors=pam_selinux,pam_loginuid,pam_selinux,pam_keyinit
2026-12-12T23:35:40+00:00 e2e-u18-pv kernel: e1000e 0000:00:00.0 eth0: removed PHC
2026-12-12T23:35:40+00:00 e2e-u18-pv audit[750]: AUDIT1106 pid=750 uid=0 auid=0 ses=4 subj=system_u:system_r:local_login_t:s0-s0:c0.c1023 msg='op=PAM:session_close grantors=pam_selinux,pam_loginuid,pam_selinux,pam_keyini
2026-12-12T23:35:40+00:00 e2e-u18-pv audit[750]: AUDIT1104 pid=750 uid=0 auid=0 ses=4 subj=system_u:system_r:local_login_t:s0-s0:c0.c1023 msg='op=PAM:setcred grantors=pam_rootok acct="root" exe="/usr/lib/qubes/qrexec-age
2026-12-12T23:35:40+00:00 e2e-u18-pv qrexec-agent[750]: pam_unix(qrexec:session): session closed for user root
2026-12-12T23:35:40+00:00 e2e-u18-pv qrexec-agent[748]: 2026-12-12 23:35:40.434 qrexec-agent[748]: qrexec-agent-data.c:309:handle_new_process_common: pid 750 exited with 0
2026-12-12T23:35:40+00:00 e2e-u18-pv systemd-logind[490]: Removed session 4.
2026-12-12T23:35:43+00:00 e2e-u18-pv qrexec-agent[783]: 2026-12-12 23:35:43.612 qrexec-agent[783]: qrexec-agent-data.c:274:handle_new_process_common: executed: user:QUBESRPC qubes.VMRootShell+ dom0 (pid 785)
2026-12-12T23:35:43+00:00 e2e-u18-pv audit[785]: AUDIT1100 pid=785 uid=0 auid=4294967295 ses=4294967295 subj=system_u:system_r:local_login_t:s0-s0:c0.c1023 msg='op=PAM:authentication grantors=pam_rootok acct="root" exe="
2026-12-12T23:35:43+00:00 e2e-u18-pv audit[785]: AUDIT1103 pid=785 uid=0 auid=4294967295 ses=4294967295 subj=system_u:system_r:local_login_t:s0-s0:c0.c1023 msg='op=PAM:setcred grantors=pam_rootok acct="root" exe="/usr/li
2026-12-12T23:35:43+00:00 e2e-u18-pv audit[785]: AUDIT2300 pid=785 uid=0 auid=0 ses=5 subj=system_u:system_r:local_login_t:s0-s0:c0.c1023 msg='op=pam_selinux default-context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c
2026-12-12T23:35:43+00:00 e2e-u18-pv qrexec-agent[785]: pam_unix(qrexec:session): session opened for user root(uid=0) by root(uid=0)
2026-12-12T23:35:43+00:00 e2e-u18-pv audit[785]: AUDIT1105 pid=785 uid=0 auid=0 ses=5 subj=system_u:system_r:local_login_t:s0-s0:c0.c1023 msg='op=PAM:session_open grantors=pam_selinux,pam_loginuid,pam_selinux,pam_keyinit

### 23:35:44 guest after
0000:00:00.0 0x8086:0x10d3 driver=
0000:00:01.0 0x8086:0x10d3 driver=e1000e
eth1             DOWN           52:54:00:12:34:59 <BROADCAST,MULTICAST> 

### 23:35:44 dom0 after
Vdev Device
00.0 0000:00:05.0
00.0 0000:00:06.0
hostdevs in live libvirt XML: 2
dom0:00_05.0  Network: Intel Corporation 82574L Gigabit Network Connection  e2e-u18-pv (attached)
dom0:00_06.0  Network: Intel Corporation 82574L Gigabit Network Connection  e2e-u18-pv (attached)
```

</details>
<details><summary>After (commit 1 only), HVM sys-net: clear error, nothing changes (live/11, HVM part)</summary>

```
### 23:55:56 HVM (sys-net): unassign + detach dom0:00_04.0 from running sys-net
dom0:00_03.0  Network: Intel Corporation 82574L Gigabit Network Connection  sys-net (attached)
dom0:00_04.0  Network: Intel Corporation 82574L Gigabit Network Connection  sys-net (attached)
Unassigned. To detach you can now restart domain or run: 
 	qvm-pci detach sys-net dom0:00_04.0
unassign rc=0
Error: Cannot detach PCI device dom0:00_04.0 from running qube sys-net, restart the qube instead
detach rc=1
dom0:00_03.0  Network: Intel Corporation 82574L Gigabit Network Connection  sys-net (attached)
dom0:00_04.0  Network: Intel Corporation 82574L Gigabit Network Connection  sys-net (attached)
e1000e functions in sys-net: 2
```

</details>
<details><summary>After (commit 1 only), PV: right NIC removed; restart then fails in libvirt (live/12)</summary>

```
boot_id=2c9cd599-70c1-4fa5-b6a1-1b61b3f50be6 host=dom0 date=2026-12-13T00:05:07Z
nested Qubes OS 4.3.2 lab under KVM (intel-iommu, 4x emulated e1000e), KSM on at L0
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
xen-libs-4.19.6-7.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
python3-libvirt-10.5.0-3.fc41.x86_64
virt_caps              : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1
xen_version            : 4.19.6
rpm-shipped pci.py: 73198b15e70df39ab8b613dec8cdfcb7e34d1abd0921f3f093445bf0dfdd1e41  -
installed pci.py:   7b73b566738ee32fc74e01bc3c4b06141b9cf38c686ebbd834c7c33670b99c7a  -

### 00:05:07 HVM regression check left over from 11-after-fix-pv-and-hvm.txt: sys-net after its restart with 00_03.0 and 00_04.0
dom0:00_03.0  Network: Intel Corporation 82574L Gigabit Network Connection  sys-net (attached)
dom0:00_04.0  Network: Intel Corporation 82574L Gigabit Network Connection  sys-net (attached)
0000:00:06.0 0x8086:0x10d3 driver=e1000e
0000:00:07.0 0x8086:0x10d3 driver=e1000e
eth0             UP             52:54:00:12:34:56 <BROADCAST,MULTICAST,UP,LOWER_UP> 
eth1             UP             52:54:00:12:34:57 <BROADCAST,MULTICAST,UP,LOWER_UP> 
e2e-u18-pv virt_mode=pv domid=21
dev-0 = "0000:00:05.0"
vdev-0 = "0000:00:00.00"
dev-1 = "0000:00:06.0"
vdev-1 = "0000:00:01.00"

### 00:05:10 PV guest before
0000:00:00.0 0x8086:0x10d3 driver=e1000e
0000:00:01.0 0x8086:0x10d3 driver=e1000e
eth0             DOWN           52:54:00:12:34:58 <BROADCAST,MULTICAST> 
eth1             DOWN           52:54:00:12:34:59 <BROADCAST,MULTICAST> 

### 00:05:11 PV: detach dom0:00_06.0 = guest 0000:00:01.0 (eth1)
Unassigned. To detach you can now restart domain or run: 
 	qvm-pci detach e2e-u18-pv dom0:00_06.0
unassign rc=0
detach rc=0

### 00:05:17 qubesd journal since the detach
(end of journal)

### 00:05:17 guest kernel since the detach
2026-12-13T00:05:13+00:00 e2e-u18-pv kernel: e1000e 0000:00:01.0 eth1: removed PHC
2026-12-13T00:05:13+00:00 e2e-u18-pv kernel: pcifront pci-0: Rescanning PCI Frontend Bus 0000:00

### 00:05:17 PV guest after
0000:00:00.0 0x8086:0x10d3 driver=e1000e
eth0             DOWN           52:54:00:12:34:58 <BROADCAST,MULTICAST> 

### 00:05:19 dom0 after
Vdev Device
00.0 0000:00:05.0
dev-0 = "0000:00:05.0"
num_devs = "1"
vdev-0 = "0000:00:00.00"
hostdevs in live libvirt XML: 1
dom0:00_05.0  Network: Intel Corporation 82574L Gigabit Network Connection  e2e-u18-pv (attached)

### 00:05:19 PV: detach the remaining single NIC dom0:00_05.0 (guest 0000:00:00.0)
Unassigned. To detach you can now restart domain or run: 
 	qvm-pci detach e2e-u18-pv dom0:00_05.0
unassign rc=0
detach rc=0
pci devices in guest: 0
hostdevs in live libvirt XML: 0
devices attached per qvm-device: 0

### 00:05:23 regression: re-assign both, restart the PV qube
assign 00_05.0 rc=0
assign 00_06.0 rc=0
[... the same 'Start failed: ... in use by driver xenlight' line repeats while the script polls; full log in live/12 ...]
```

</details>
<details><summary>Why the restart failed: libvirt could not release the device; virtxend restart clears it (live/13)</summary>

```
boot_id=2c9cd599-70c1-4fa5-b6a1-1b61b3f50be6 host=dom0 date=2026-12-13T00:07:00Z
nested Qubes OS 4.3.2 lab under KVM (intel-iommu, 4x emulated e1000e), KSM on at L0
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
xen-libs-4.19.6-7.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
python3-libvirt-10.5.0-3.fc41.x86_64
virt_caps              : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1
xen_version            : 4.19.6
0000:00:05.0 dom0 driver: pciback
0000:00:06.0 dom0 driver: pciback

### 00:07:00 xl pci-assignable-list
0000:00:06.0 
0000:00:05.0 

### 00:07:00 libvirt libxl driver log around the detaches and the failed start
2026-12-13T00:05:14+00:00 dom0 virtxend[2654]: unsupported configuration: pci backend driver type 'default' is not supported
2026-12-13T00:05:14+00:00 dom0 virtxend[2654]: Failed to allocate PCI device list: unsupported configuration: pci backend driver type 'default' is not supported
2026-12-13T00:05:20+00:00 dom0 virtxend[2654]: unsupported configuration: pci backend driver type 'default' is not supported
2026-12-13T00:05:20+00:00 dom0 virtxend[2654]: Failed to allocate PCI device list: unsupported configuration: pci backend driver type 'default' is not supported

### 00:07:00 qubes state
e2e-u18-hvm|Halted|hvm
e2e-u18-pv|Halted|pv
dom0:00_03.0  any device  *sys-net (required: no-strict-reset=True)
dom0:00_04.0  any device  *sys-net (required: no-strict-reset=True)
dom0:00_05.0  any device  *e2e-u18-pv (required: no-strict-reset=True)
dom0:00_06.0  any device  *e2e-u18-pv (required: no-strict-reset=True)

### 00:07:01 restart virtxend (drops libvirt's in-memory active hostdev list), then start the PV qube again
active
start rc=0
0000:00:00.0 0x8086:0x10d3 driver=e1000e
0000:00:01.0 0x8086:0x10d3 driver=e1000e
eth0             DOWN           52:54:00:12:34:58 <BROADCAST,MULTICAST> 
eth1             DOWN           52:54:00:12:34:59 <BROADCAST,MULTICAST> 
0000:00:05.0 dom0 driver: pciback
0000:00:06.0 dom0 driver: pciback
### END rc=0
```

</details>
<details><summary>After (commits 1 and 2), PV and HVM: detach, restart and sys-net regression (live/14)</summary>

```
boot_id=2c9cd599-70c1-4fa5-b6a1-1b61b3f50be6 host=dom0 date=2026-12-13T00:10:06Z
nested Qubes OS 4.3.2 lab under KVM (intel-iommu, 4x emulated e1000e), KSM on at L0
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
xen-libs-4.19.6-7.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
python3-libvirt-10.5.0-3.fc41.x86_64
virt_caps              : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1
xen_version            : 4.19.6

### 00:10:06 template now (rpm-shipped sha 90daa976b8d1190e, installed sha 8fa4d8af4bd25e62)
<hostdev type="pci" managed="yes"
{% if options.get('no-strict-reset', False) %}
 nostrictreset="yes"
{% endif %}
>
    <driver name="xen"/>
    <source
{% if options.get('permissive', False) %}
     writeFiltering="no"
{% endif %}
{% if power_mgmt %}
     powerManagementFiltering="no"
{% endif %}
    >
        <address
            domain="0x{{ device.segment }}"
            bus="0x{{ device.bus }}"
            slot="0x{{ device.device }}"
            function="0x{{ device.function }}" />
    </source>
</hostdev>

{# vim : set ft=jinja ts=4 sts=4 sw=4 et : #}
pci.py installed sha: 7b73b566738ee32f (fixed v2 = 7b73b566...)
qubesd active

### 00:10:11 restart e2e-u18-pv so its domain XML comes from the new template
start rc=0
    <hostdev mode='subsystem' type='pci' managed='yes' nostrictreset='yes'>
      <driver name='xen'/>
    <hostdev mode='subsystem' type='pci' managed='yes' nostrictreset='yes'>
      <driver name='xen'/>
0000:00:00.0 0x8086:0x10d3 driver=e1000e
0000:00:01.0 0x8086:0x10d3 driver=e1000e
eth0             DOWN           52:54:00:12:34:58 <BROADCAST,MULTICAST> 
eth1             DOWN           52:54:00:12:34:59 <BROADCAST,MULTICAST> 
0000:00:05.0 dom0 driver: pciback
0000:00:06.0 dom0 driver: pciback

### 00:10:36 PV: live detach dom0:00_06.0 (guest 00:01.0)
Unassigned. To detach you can now restart domain or run: 
 	qvm-pci detach e2e-u18-pv dom0:00_06.0
detach rc=0
virtxend messages since the detach:
(end)
0000:00:00.0 0x8086:0x10d3 driver=e1000e
eth0             DOWN           52:54:00:12:34:58 <BROADCAST,MULTICAST> 
0000:00:05.0 dom0 driver: pciback
0000:00:06.0 dom0 driver: pciback
0000:00:06.0 

### 00:10:42 PV: live detach the last NIC dom0:00_05.0
Unassigned. To detach you can now restart domain or run: 
 	qvm-pci detach e2e-u18-pv dom0:00_05.0
detach rc=0
virtxend messages since the detach:
(end)
0000:00:05.0 dom0 driver: pciback
0000:00:06.0 dom0 driver: pciback
hostdevs in live libvirt XML: 0

### 00:10:47 regression: live attach dom0:00_06.0 back to the running PV qube (manual attach is allowed on 4.3.53)
Error: PCI devices cannot be attached manually, did you mean `qvm-pci assign --required ...`
attach rc=1
hostdevs in live libvirt XML: 0

### 00:11:29 regression: and live detach it again
Error: "'pci device 00_06.0 not attached to e2e-u18-pv'"
detach rc=1
0000:00:05.0 dom0 driver: pciback
0000:00:06.0 dom0 driver: pciback

### 00:12:11 regression: re-assign both, restart the PV qube WITHOUT restarting virtxend
assign 00_05.0 rc=0
assign 00_06.0 rc=0
restart rc=0
0000:00:00.0 0x8086:0x10d3 driver=e1000e
0000:00:01.0 0x8086:0x10d3 driver=e1000e
eth0             DOWN           52:54:00:12:34:58 <BROADCAST,MULTICAST> 
eth1             DOWN           52:54:00:12:34:59 <BROADCAST,MULTICAST> 

### 00:12:32 regression (HVM): restart sys-net with its two NICs under the new template
restart sys-net rc=0
dom0:00_03.0  Network: Intel Corporation 82574L Gigabit Network Connection  sys-net (attached)
dom0:00_04.0  Network: Intel Corporation 82574L Gigabit Network Connection  sys-net (attached)
0000:00:06.0 0x8086:0x10d3 driver=e1000e
0000:00:07.0 0x8086:0x10d3 driver=e1000e
eth0             UP             52:54:00:12:34:56 <BROADCAST,MULTICAST,UP,LOWER_UP> 
eth1             UP             52:54:00:12:34:57 <BROADCAST,MULTICAST,UP,LOWER_UP> 
### END rc=0
```

</details>
<details><summary>After (all three commits): readable error when the in-qube unbind fails, normal detach, restart (live/18)</summary>

```
### H: commits 1+2 code, commit-3 tests 2026-12-13T00:21:38Z
ERROR: qubes.tests.devices_pci/TC_10_PCI/test_024_pre_detach_pci_service_fails
Ran 26 tests in 0.765s
FAILED (errors=1)
### I: all three commits
Ran 26 tests in 0.747s
OK
5abbfcc23d53ab369d141172c31aa602cfc296bd19b3e1904996c251347ee86e  qubes/ext/pci.py
259ac8b814e2d7b0ccec06230b632f6b8626053ac89d3a9b6b3e211e0f482b4b  qubes/tests/devices_pci.py
3e7a907825b3ac921d22d79bc1be049fd90ef744c8a7d27e3d509bd4771abc83  templates/libvirt/devices/pci.xml
boot_id=2c9cd599-70c1-4fa5-b6a1-1b61b3f50be6 host=dom0 date=2026-12-13T00:21:41Z
nested Qubes OS 4.3.2 lab under KVM (intel-iommu, 4x emulated e1000e), KSM on at L0
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
xen-libs-4.19.6-7.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
python3-libvirt-10.5.0-3.fc41.x86_64
virt_caps              : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1
xen_version            : 4.19.6

### 00:21:41 install all three changes on 4.3.53: pci.py v3 + template
pci.py rpm 73198b15e70df39a installed 515d51073f422b19
pci.xml rpm 90daa976b8d1190e installed 8fa4d8af4bd25e62
qubesd active
0000:00:00.0 0x8086:0x10d3 driver=e1000e
0000:00:01.0 0x8086:0x10d3 driver=e1000e
eth0             DOWN           52:54:00:12:34:58 <BROADCAST,MULTICAST> 
eth1             DOWN           52:54:00:12:34:59 <BROADCAST,MULTICAST> 

### 00:21:48 stock agent service, driver of guest 0000:00:01.0 unbound by hand, detach dom0:00_06.0
Unassigned. To detach you can now restart domain or run: 
 	qvm-pci detach e2e-u18-pv dom0:00_06.0
unassign rc=0
Error: Failed to detach PCI device dom0:00_06.0: Command 'qubes.DetachPciDevice' returned non-zero exit status 1.
detach rc=1
qubesd journal since the detach:
ERROR: vm.e2e-u18-pv: Failed to detach PCI device '00_06.0' on the fly, changes will be seen after VM restart.
    raise subprocess.CalledProcessError(
subprocess.CalledProcessError: Command 'qubes.DetachPciDevice' returned non-zero exit status 1.
(end)
hostdevs in live libvirt XML: 2

### 00:21:52 bind the driver again and retry the detach
detach rc=0
0000:00:00.0 0x8086:0x10d3 driver=e1000e
eth0             DOWN           52:54:00:12:34:58 <BROADCAST,MULTICAST> 
hostdevs in live libvirt XML: 1

### 00:22:00 regression: re-assign 06, restart the PV qube without restarting virtxend
restart rc=0
0000:00:00.0 0x8086:0x10d3 driver=e1000e
0000:00:01.0 0x8086:0x10d3 driver=e1000e
eth0             DOWN           52:54:00:12:34:58 <BROADCAST,MULTICAST> 
eth1             DOWN           52:54:00:12:34:59 <BROADCAST,MULTICAST> 
### END rc=0
```

</details>
<details><summary>Agent: stock qubes.DetachPciDevice vs. the guarded copy, device without a driver (live/17)</summary>

```
boot_id=2c9cd599-70c1-4fa5-b6a1-1b61b3f50be6 host=dom0 date=2026-12-13T00:18:16Z
nested Qubes OS 4.3.2 lab under KVM (intel-iommu, 4x emulated e1000e), KSM on at L0
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
xen-libs-4.19.6-7.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
python3-libvirt-10.5.0-3.fc41.x86_64
virt_caps              : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1
xen_version            : 4.19.6
guest PCI devices: 2

### 00:18:34 guest before; then unbind the driver of 0000:00:01.0 (eth1) by hand
0000:00:00.0 0x8086:0x10d3 driver=e1000e
0000:00:01.0 0x8086:0x10d3 driver=e1000e
eth0             DOWN           52:54:00:12:34:58 <BROADCAST,MULTICAST> 
eth1             DOWN           52:54:00:12:34:59 <BROADCAST,MULTICAST> 
ls: cannot access '/sys/bus/pci/devices/0000:00:01.0/driver': No such file or directory

### 00:18:36 stock agent service (qubes-core-agent-linux main):
#!/usr/bin/sh
read -r dev
BDF=0000:$dev
echo "$BDF" > "/sys/bus/pci/devices/$BDF/driver/unbind"
Unassigned. To detach you can now restart domain or run: 
 	qvm-pci detach e2e-u18-pv dom0:00_06.0
unassign rc=0
Error: Got empty response from qubesd. See journalctl in dom0 for details.
detach rc=1
--- Logging error ---
    raise subprocess.CalledProcessError(
subprocess.CalledProcessError: Command 'qubes.DetachPciDevice' returned non-zero exit status 1.
TypeError: not all arguments converted during string formatting
Message: "Failed to detach PCI device '00_06.0' on the fly, changes will be seen after VM restart."
Arguments: (CalledProcessError(1, 'qubes.DetachPciDevice', b'', b'/etc/qubes-rpc/qubes.DetachPciDevice: line 4: /sys/bus/pci/devices/0000:00:01.0/driver/unbind: No such file or directory\n'),)
hostdevs in live libvirt XML: 2

### 00:18:40 agent service that treats 'no driver bound' as nothing to do (in-guest copy, root volume is discarded at shutdown)
#!/bin/sh
read -r dev
BDF=0000:$dev
[ -e "/sys/bus/pci/devices/$BDF/driver" ] || exit 0
echo "$BDF" > "/sys/bus/pci/devices/$BDF/driver/unbind"
detach rc=0
0000:00:00.0 0x8086:0x10d3 driver=e1000e
eth0             DOWN           52:54:00:12:34:58 <BROADCAST,MULTICAST> 
hostdevs in live libvirt XML: 1
dom0:00_05.0  Network: Intel Corporation 82574L Gigabit Network Connection  e2e-u18-pv (attached)

### 00:18:46 restore: re-assign 06, restart the PV qube (also discards the in-guest service edit)
restart rc=0
0000:00:00.0 0x8086:0x10d3 driver=e1000e
0000:00:01.0 0x8086:0x10d3 driver=e1000e
eth0             DOWN           52:54:00:12:34:58 <BROADCAST,MULTICAST> 
eth1             DOWN           52:54:00:12:34:59 <BROADCAST,MULTICAST> 
edited service lines left after restart (0 = stock): 0
### END rc=0
```

</details>
<details><summary>HVM experiment: device_del sent straight to the stubdomain QEMU, guest never ejects (live/16)</summary>

```
boot_id=2c9cd599-70c1-4fa5-b6a1-1b61b3f50be6 host=dom0 date=2026-12-13T00:15:37Z
nested Qubes OS 4.3.2 lab under KVM (intel-iommu, 4x emulated e1000e), KSM on at L0
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
xen-libs-4.19.6-7.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
python3-libvirt-10.5.0-3.fc41.x86_64
virt_caps              : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1
xen_version            : 4.19.6

### 00:15:37 move dom0:00_06.0 from e2e-u18-pv to the throwaway HVM qube e2e-u18-hvm
shutdown pv rc=0
unassign from pv rc=0
assign to hvm rc=0
start hvm rc=0
domid=29 virt_mode=hvm stubdom=30

### 00:16:33 guest before
0000:00:00.0 0x8086:0x1237 driver=
0000:00:01.0 0x8086:0x7000 driver=
0000:00:01.1 0x8086:0x7010 driver=ata_piix
0000:00:01.3 0x8086:0x7113 driver=
0000:00:02.0 0x5853:0x0001 driver=xen-platform-pci
0000:00:04.0 0x1234:0x1111 driver=
0000:00:05.0 0x8086:0x24cd driver=ehci-pci
0000:00:06.0 0x8086:0x10d3 driver=e1000e
eth0             DOWN           52:54:00:12:34:59 <BROADCAST,MULTICAST> 

### 00:16:35 QEMU view (HMP through libxl's QMP connection to the stubdomain): info pci
  Bus  0, device   0, function 0:
      id ""
  Bus  0, device   1, function 0:
      id ""
  Bus  0, device   1, function 1:
      id ""
  Bus  0, device   1, function 3:
      id ""
  Bus  0, device   2, function 0:
      id ""
  Bus  0, device   4, function 0:
      id ""
  Bus  0, device   5, function 0:
      id "ehci"
  Bus  0, device   6, function 0:
    Class 0000: PCI device 8086:10d3
      id "pci-pt-00_06.0"

### 00:16:35 device_del pci-pt-00_06.0 (what libxl would send if do_pci_remove got past its list check)

device_del rc=0
pci-pt-00_06.0 entries left in QEMU: 1

### 00:16:56 guest kernel since device_del (ACPI eject handling)
-- No entries --

### 00:16:57 guest after
0000:00:00.0 0x8086:0x1237 driver=
0000:00:01.0 0x8086:0x7000 driver=
0000:00:01.1 0x8086:0x7010 driver=ata_piix
0000:00:01.3 0x8086:0x7113 driver=
0000:00:02.0 0x5853:0x0001 driver=xen-platform-pci
0000:00:04.0 0x1234:0x1111 driver=
0000:00:05.0 0x8086:0x24cd driver=ehci-pci
0000:00:06.0 0x8086:0x10d3 driver=e1000e
eth0             DOWN           52:54:00:12:34:59 <BROADCAST,MULTICAST> 

### 00:16:58 dom0 view after (libxl/libvirt still think it is attached; expected, since only QEMU was told)
Vdev Device
00.0 0000:00:06.0
hostdevs in live libvirt XML: 1

### 00:16:58 clean up: shut the HVM qube down (libxl tears the device down with the domain), give 06 back to the PV qube
shutdown hvm rc=0
06 back to pv rc=0
06 assignable again (1 = free): 1
### END rc=0
### HVM guest (sys-net): PCI hotplug slots and ACPI hotplug drivers
1
10
11
12
13
14
15
16
17
18
slots: 31
[    0.238233] CPU topo: Allowing 2 present CPUs plus 0 hotplug CPUs
[   10.739780] acpi PNP0A03:00: _OSC: OS supports [ASPM ClockPM Segments MSI EDR HPX-Type3]
[   10.740657] acpi PNP0A03:00: _OSC: not requesting OS control; OS requires [ExtendedConfig ASPM ClockPM MSI]
[   10.741788] acpi PNP0A03:00: fail to add MMCONFIG information, can't access extended configuration space under this bridge
### stubdomain console of e2e-u18-hvm around the device_del (00:16:35)
740:[2026-12-13 00:16:35] from-unix: {"QMP": {"version": {"qemu": {"micro": 2, "minor": 0, "major": 9}, "package": ""}, "capabilities": ["oob"]}}

741:[2026-12-13 00:16:35] 
742:[2026-12-13 00:16:35] wrote 110 bytes to vchan
743:[2026-12-13 00:16:35] from-vchan: 
744:[2026-12-13 00:16:35] from-vchan: {"execute":"qmp_capabilities","id":2020372737}

745:[2026-12-13 00:16:35] 
746:[2026-12-13 00:16:35] from-unix: {"return": {}, "id": 2020372737}

747:[2026-12-13 00:16:35] 
748:[2026-12-13 00:16:35] wrote 34 bytes to vchan
749:[2026-12-13 00:16:35] from-vchan: {"execute":"human-monitor-command","id":2020372736,"arguments":{"command-line":"info pci"}}

750:[2026-12-13 00:16:35] 
751:[2026-12-13 00:16:35] from-unix: {"return": "  Bus  0, device   0, function 0:\r\n    Host bridge: PCI device 8086:1237\r\n      PCI subsystem 1af4:1100\r\n      id \"\"\r\n  Bus  0, device   1, function 0:\r\n    IS
752:[2026-12-13 00:16:35] 
753:[2026-12-13 00:16:35] wrote 1854 bytes to vchan
754:[2026-12-13 00:16:35] vchan client disconnected
755:[2026-12-13 00:16:36] from-unix: {"QMP": {"version": {"qemu": {"micro": 2, "minor": 0, "major": 9}, "package": ""}, "capabilities": ["oob"]}}

756:[2026-12-13 00:16:36] 
757:[2026-12-13 00:16:36] wrote 110 bytes to vchan
758:[2026-12-13 00:16:36] from-vchan: 
759:[2026-12-13 00:16:36] from-vchan: {"execute":"qmp_capabilities","id":2020372737}

### HVM guest console of e2e-u18-hvm around the device_del
819:[2026-12-13 00:16:34]          Starting .[0;1;39msystemd-hostnamed.service.[0m - Hostname Service...

820:[2026-12-13 00:16:34] [.[0;32m  OK  .[0m] Started .[0;1;39msystemd-hostnamed.service.[0m - Hostname Service.

821:[2026-12-13 00:16:34] [.[0;32m  OK  .[0m] Started .[0;1;39msession-2.scope.[0m - Session 2 of User root.

822:[2026-12-13 00:16:35] [.[0;32m  OK  .[0m] Finished .[0;1;39mqubes-sync-time.service.[0m - Update time from ClockVM.

823:[2026-12-13 00:16:35] [.[0;32m  OK  .[0m] Started .[0;1;39msession-3.scope.[0m - Session 3 of User root.

824:[2026-12-13 00:16:42] .[!p.]104.\.[0m.[?7h.[1G.[0J.[6n.[32766;32766H.[6n[2026-12-13 00:16:44] .[!p.]104.\.[0m.[?7h.[1G.[0J.[6n.[32766;32766H.[6n.]3008;start=8edb9d70196448faa6514b4749ddd48d;user=r
825:[2026-12-13 00:16:46] Fedora Linux 44 (Forty Four)
826:[2026-12-13 00:16:46] Kernel 6.18.64-1.qubes.fc41.x86_64 on x86_64 (hvc0)
827:[2026-12-13 00:16:46] 
828:[2026-12-13 00:16:46] Fedora Linux 44 (Forty Four)
### stubdomain console: the device_del exchange
731:[2026-12-13 00:16:01] {"timestamp": {"seconds": 1797120961, "microseconds": 215539}, "event": "DEVICE_DELETED", "data": {"path": "/machine/unattached/device[8]"}}

732:[2026-12-13 00:16:01] {"timestamp": {"seconds": 1797120961, "microseconds": 217910}, "event": "DEVICE_DELETED", "data": {"path": "/machine/unattached/device[7]"}}

733:[2026-12-13 00:16:01] {"timestamp": {"seconds": 1797120961, "microseconds": 218150}, "event": "DEVICE_DELETED", "data": {"path": "/machine/unattached/device[6]"}}

734:[2026-12-13 00:16:01] {"timestamp": {"seconds": 1797120961, "microseconds": 218284}, "event": "DEVICE_DELETED", "data": {"path": "/machine/peripheral-anon/device[3]"}}

735:[2026-12-13 00:16:01] {"timestamp": {"seconds": 1797120961, "microseconds": 218305}, "event": "DEVICE_DELETED", "data": {"path": "/machine/peripheral-anon/device[0]"}}

751:[2026-12-13 00:16:35] from-unix: {"return": "  Bus  0, device   0, function 0:\r\n    Host bridge: PCI device 8086:1237\r\n      PCI subsystem 1af4:1100\r\n      id \"\"\r\n  Bus  0, device   1, function 0:\r\n    ISA bridge: PCI device 8086:7000\r\n      PCI subsystem 1af4:1100\r\n      id \"\"
764:[2026-12-13 00:16:36] from-vchan: {"execute":"human-monitor-command","id":2020372736,"arguments":{"command-line":"device_del pci-pt-00_06.0"}}

781:[2026-12-13 00:16:36] from-unix: {"return": "  Bus  0, device   0, function 0:\r\n    Host bridge: PCI device 8086:1237\r\n      PCI subsystem 1af4:1100\r\n      id \"\"\r\n  Bus  0, device   1, function 0:\r\n    ISA bridge: PCI device 8086:7000\r\n      PCI subsystem 1af4:1100\r\n      id \"\"
796:[2026-12-13 00:16:37] from-unix: {"return": "  Bus  0, device   0, function 0:\r\n    Host bridge: PCI device 8086:1237\r\n      PCI subsystem 1af4:1100\r\n      id \"\"\r\n  Bus  0, device   1, function 0:\r\n    ISA bridge: PCI device 8086:7000\r\n      PCI subsystem 1af4:1100\r\n      id \"\"
811:[2026-12-13 00:16:38] from-unix: {"return": "  Bus  0, device   0, function 0:\r\n    Host bridge: PCI device 8086:1237\r\n      PCI subsystem 1af4:1100\r\n      id \"\"\r\n  Bus  0, device   1, function 0:\r\n    ISA bridge: PCI device 8086:7000\r\n      PCI subsystem 1af4:1100\r\n      id \"\"
826:[2026-12-13 00:16:39] from-unix: {"return": "  Bus  0, device   0, function 0:\r\n    Host bridge: PCI device 8086:1237\r\n      PCI subsystem 1af4:1100\r\n      id \"\"\r\n  Bus  0, device   1, function 0:\r\n    ISA bridge: PCI device 8086:7000\r\n      PCI subsystem 1af4:1100\r\n      id \"\"
841:[2026-12-13 00:16:40] from-unix: {"return": "  Bus  0, device   0, function 0:\r\n    Host bridge: PCI device 8086:1237\r\n      PCI subsystem 1af4:1100\r\n      id \"\"\r\n  Bus  0, device   1, function 0:\r\n    ISA bridge: PCI device 8086:7000\r\n      PCI subsystem 1af4:1100\r\n      id \"\"
```

</details>
<details><summary>Unit tests: commit 1 (live/09)</summary>

```
### A: pristine upstream main (original pci.py + original tests) 2026-12-12T23:52:41Z
Ran 24 tests in 0.663s
OK
### B: pre-fix (original pci.py + new tests; xenstore mock returns bytes like xen.lowlevel.xs)
FAIL: qubes.tests.devices_pci/TC_10_PCI/test_020_pre_detach_pci_executes_service
FAIL: qubes.tests.devices_pci/TC_10_PCI/test_023_pre_detach_pci_no_pciback_record
Ran 25 tests in 0.667s
FAILED (failures=2)
FAIL: qubes.tests.devices_pci/TC_10_PCI/test_020_pre_detach_pci_executes_service
    raise AssertionError(msg)
AssertionError: Expected mock to have been awaited once. Awaited 0 times.
FAIL: qubes.tests.devices_pci/TC_10_PCI/test_023_pre_detach_pci_no_pciback_record
AssertionError: QubesException not raised
FAILED (failures=2)
### C: post-fix (fixed pci.py + new tests)
qubes.tests.devices_pci/TC_10_PCI/test_020_pre_detach_pci_executes_service ... ok
qubes.tests.devices_pci/TC_10_PCI/test_023_pre_detach_pci_no_pciback_record
Ran 25 tests in 0.647s
OK
Without a xen-pciback record (HVM qube) detaching fails. ... ok
71891252d77317f7eb90289d2757c398c93bda0afdb25d0552cbbb45844bc9f8  pci.py.orig
9e4c422c96780bf46f1c910658d5e3f61e33163490ee929774fb32adf60a1593  qubes/ext/pci.py
0ccc6a2946d74bf8a9fe9fa176baa543f3fa42e04b5d7dadaf9ab6ccf3c88bd2  devices_pci.py.orig
10017618ff95da41e9b51746602ad95b381d443735ad8169846f97987ef03c28  qubes/tests/devices_pci.py
```

</details>
<details><summary>Unit tests: commit 2, and the same 9 qubesvm failures on unchanged main (live/15, live/15b)</summary>

```
### D: commit 1 only (fixed pci.py, original template, commit-1 tests) 2026-12-13T00:15:27Z
Ran 25 tests in 0.617s
OK
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_620_qdb_standalone
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_621_qdb_vm_with_network [ipv4]
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_621_qdb_vm_with_network [ipv6]
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_621_qdb_vm_with_network [ipv6_just_appvm]
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_621_qdb_vm_with_network [proxy_ipv4]
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_621_qdb_vm_with_network [proxy_ipv6]
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_622_qdb_guivm_keyboard_layout
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_626_qdb_keyboard_layout_change
FAIL: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_251_kernel_invalid
Ran 109 tests in 9.992s
FAILED (failures=1, errors=8, skipped=5)
### E: pre-commit-2 (original template, commit-2 tests)
ERROR: qubes.tests.devices_pci/TC_10_PCI/test_020_pre_detach_pci_executes_service
Ran 25 tests in 1.237s
FAILED (errors=1)
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_620_qdb_standalone
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_621_qdb_vm_with_network [ipv4]
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_621_qdb_vm_with_network [ipv6]
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_621_qdb_vm_with_network [ipv6_just_appvm]
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_621_qdb_vm_with_network [proxy_ipv4]
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_621_qdb_vm_with_network [proxy_ipv6]
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_622_qdb_guivm_keyboard_layout
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_626_qdb_keyboard_layout_change
FAIL: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_251_kernel_invalid
FAIL: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_600_libvirt_xml_hvm_pcidev
FAIL: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_600_libvirt_xml_hvm_pcidev_s0ix
Ran 109 tests in 12.943s
FAILED (failures=3, errors=8, skipped=5)
### F: post-commit-2 (new template, commit-2 tests)
Ran 25 tests in 0.714s
OK
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_620_qdb_standalone
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_621_qdb_vm_with_network [ipv4]
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_621_qdb_vm_with_network [ipv6]
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_621_qdb_vm_with_network [ipv6_just_appvm]
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_621_qdb_vm_with_network [proxy_ipv4]
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_621_qdb_vm_with_network [proxy_ipv6]
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_622_qdb_guivm_keyboard_layout
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_626_qdb_keyboard_layout_change
FAIL: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_251_kernel_invalid
Ran 109 tests in 10.090s
FAILED (failures=1, errors=8, skipped=5)
a5718c834ea3eaedaf67f80cbd9998d46c27fa93f3c5af52eef0a714c8049a05  pci.xml.orig
3e7a907825b3ac921d22d79bc1be049fd90ef744c8a7d27e3d509bd4771abc83  templates/libvirt/devices/pci.xml
bb69e732a4b4f12f7e5867aae5eb2a732d50cfb4016c2745ddbd40852cb610f0  qubesvm.py.orig
79263851e5ba24d0b5da13ed7335d77c12f299ba81e8140db33b18475b2825a5  qubes/tests/vm/qubesvm.py
b9555f6f6982b63de989e0b3c3d29a821d6ecb089c475a925abd722b85f74963  qubes/tests/devices_pci.py
9e4c422c96780bf46f1c910658d5e3f61e33163490ee929774fb32adf60a1593  qubes/ext/pci.py
### END rc=0

### G: pristine upstream main (original pci.py, template, tests) 2026-12-13T00:16:48Z
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_620_qdb_standalone
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_621_qdb_vm_with_network [ipv4]
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_621_qdb_vm_with_network [ipv6]
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_621_qdb_vm_with_network [ipv6_just_appvm]
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_621_qdb_vm_with_network [proxy_ipv4]
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_621_qdb_vm_with_network [proxy_ipv6]
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_622_qdb_guivm_keyboard_layout
ERROR: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_626_qdb_keyboard_layout_change
FAIL: qubes.tests.vm.qubesvm/TC_90_QubesVM/test_251_kernel_invalid
Ran 109 tests in 10.071s
FAILED (failures=1, errors=8, skipped=5)
TypeError: TC_90_QubesVM.test_620_qdb_standalone() missing 1 required positional argument: 'mock_timezone'
TypeError: TC_90_QubesVM.test_251_kernel_invalid() missing 1 required positional argument: 'self'
### restore the fixed tree
### END rc=0
```

</details>
