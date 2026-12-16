# Source excerpts for checking FACTS-libxl.md

Cut on 16 Dec 2026 from: Xen stable-4.19 (raw files from github.com/xen-project/xen, identical to the copies the facts were read from; Qubes OS 4.3 ships Xen 4.19.6 per QubesOS/qubes-vmm-xen release4.3 `version`); `grep -ci stubdom tools/libs/light/libxl_nic.c` gives 0 on stable-4.19 and on master; QubesOS/qubes-core-admin at the #1029 head 5d9c809f (its base 54618967 is upstream main); QubesOS/qubes-vmm-xen-stubdom-linux.

### tools/libs/light/libxl_dm.c lines 2085-2112 (xen stable-4.19)
  2085	    default:
  2086	        LOGED(ERROR, guest_domid, "unknown device model version %d",
  2087	              guest_config->b_info.device_model_version);
  2088	        return ERROR_INVAL;
  2089	    }
  2090	}
  2091	
  2092	static void libxl__dm_vifs_from_hvm_guest_config(libxl__gc *gc,
  2093	                                    libxl_domain_config * const guest_config,
  2094	                                    libxl_domain_config *dm_config)
  2095	{
  2096	    int i, nr = guest_config->num_nics;
  2097	
  2098	    GCNEW_ARRAY(dm_config->nics, nr);
  2099	
  2100	    for (i=0; i<nr; i++) {
  2101	        dm_config->nics[i] = guest_config->nics[i];
  2102	        dm_config->nics[i].nictype = LIBXL_NIC_TYPE_VIF;
  2103	        if (dm_config->nics[i].ifname)
  2104	            dm_config->nics[i].ifname = GCSPRINTF("%s" TAP_DEVICE_SUFFIX,
  2105	                                                  dm_config->nics[i].ifname);
  2106	    }
  2107	
  2108	    dm_config->num_nics = nr;
  2109	}
  2110	
  2111	static int libxl__vfb_and_vkb_from_hvm_guest_config(libxl__gc *gc,
  2112	                                        const libxl_domain_config *guest_config,

### tools/libs/light/libxl_dm.c lines 2750-2765 (xen stable-4.19)
  2750	    libxl__stub_dm_spawn_state *sdss =
  2751	        CONTAINER_OF(stubdom_dmss, *sdss, pvqemu);
  2752	    STATE_AO_GC(sdss->dm.spawn.ao);
  2753	    uint32_t dm_domid = sdss->pvqemu.guest_domid;
  2754	    libxl_domain_config *d_config = stubdom_dmss->guest_config;
  2755	
  2756	    if (rc) goto out;
  2757	
  2758	    if (d_config->num_nics > 0) {
  2759	        libxl__multidev_begin(ao, &sdss->multidev);
  2760	        sdss->multidev.callback = stubdom_pvqemu_cb;
  2761	        libxl__add_nics(egc, ao, dm_domid, d_config, &sdss->multidev);
  2762	        libxl__multidev_prepared(egc, &sdss->multidev, 0);
  2763	        return;
  2764	    }
  2765	

### tools/libs/light/libxl_nic.c lines 90-102 (xen stable-4.19)
    90	        return ERROR_FAIL;
    91	
    92	    rc = libxl__resolve_domid(gc, nic->backend_domname, &nic->backend_domid);
    93	    if (rc < 0) return rc;
    94	
    95	    switch (libxl__domain_type(gc, domid)) {
    96	    case LIBXL_DOMAIN_TYPE_HVM:
    97	        if (!nic->nictype) {
    98	            if (hotplug)
    99	                nic->nictype = LIBXL_NIC_TYPE_VIF;
   100	            else
   101	                nic->nictype = LIBXL_NIC_TYPE_VIF_IOEMU;
   102	        }

### tools/libs/light/libxl_nic.c lines 545-553 (xen stable-4.19)
   545	static LIBXL_DEFINE_UPDATE_DEVID(nic)
   546	static LIBXL_DEFINE_DEVICE_FROM_TYPE(nic)
   547	
   548	LIBXL_DEFINE_DEVID_TO_DEVICE(nic)
   549	LIBXL_DEFINE_DEVICE_ADD(nic)
   550	LIBXL_DEFINE_DEVICES_ADD(nic)
   551	LIBXL_DEFINE_DEVICE_REMOVE(nic)
   552	
   553	DEFINE_DEVICE_TYPE_STRUCT(nic, VIF, nics,

### tools/libs/light/libxl_pci.c lines 1680-1695 (xen stable-4.19)
  1680	        goto out;
  1681	    }
  1682	
  1683	    rc = pci_info_xs_write(gc, pci, "domid", GCSPRINTF("%u", domid));
  1684	    if (rc) goto out;
  1685	
  1686	    libxl__device_pci_reset(gc, pci->domain, pci->bus, pci->dev, pci->func);
  1687	
  1688	    stubdomid = libxl_get_stubdom_id(ctx, domid);
  1689	    if (stubdomid != 0) {
  1690	        pas->callback = device_pci_add_stubdom_wait;
  1691	
  1692	        do_pci_add(egc, stubdomid, pas); /* must be last */
  1693	        return;
  1694	    }
  1695	

### tools/libs/light/libxl_pci.c lines 2270-2292 (xen stable-4.19)
  2270	    if (!isstubdom) {
  2271	        rc = xc_deassign_device(CTX->xch, domid, pci_encode_bdf(pci));
  2272	        if (rc < 0 && (prs->hvm || errno != ENOSYS))
  2273	            LOGED(ERROR, domainid, "xc_deassign_device failed");
  2274	    }
  2275	
  2276	    stubdomid = libxl_get_stubdom_id(CTX, domid);
  2277	    if (stubdomid != 0) {
  2278	        libxl_device_pci *pci_s;
  2279	        libxl__ao_device *const stubdom_aodev = &prs->stubdom_aodev;
  2280	
  2281	        GCNEW(pci_s);
  2282	        libxl_device_pci_init(pci_s);
  2283	        libxl_device_pci_copy(CTX, pci_s, pci);
  2284	
  2285	        libxl__prepare_ao_device(ao, stubdom_aodev);
  2286	        stubdom_aodev->action = LIBXL__DEVICE_ACTION_REMOVE;
  2287	        stubdom_aodev->callback = pci_remove_stubdom_done;
  2288	        stubdom_aodev->update_json = prs->aodev->update_json;
  2289	        libxl__device_pci_remove_common(egc, stubdomid, pci_s,
  2290	                                        prs->force, stubdom_aodev);
  2291	        return;
  2292	    }

### qubes/vm/mix/net.py lines 240-245 (QubesOS/qubes-core-admin at 5d9c809f, PR #1029 head on upstream 54618967)
   240	
   241	    @qubes.stateless_property
   242	    def gateway(self):
   243	        """Gateway for other domains that use this domain as netvm."""
   244	        return self.visible_ip if self.provides_network else None
   245	

### qubes/vm/mix/net.py lines 429-488 (QubesOS/qubes-core-admin at 5d9c809f, PR #1029 head on upstream 54618967)
   429	    def attach_network(self):
   430	        """Attach network in this machine to it's netvm."""
   431	
   432	        if not self.is_running():
   433	            raise qubes.exc.QubesVMNotRunningError(self)
   434	        if self.netvm is None:
   435	            raise qubes.exc.QubesVMError(
   436	                self, "netvm should not be {}".format(self.netvm)
   437	            )
   438	
   439	        if not self.netvm.is_running():  # pylint: disable=no-member
   440	            # pylint: disable=no-member
   441	            self.log.info("Starting NetVM ({0})".format(self.netvm.name))
   442	            self.netvm.start()
   443	
   444	        self.netvm.set_mapped_ip_info_for_vm(self)
   445	
   446	        if self.is_paused():
   447	            self.log.warning(
   448	                "Deferred attaching libvirt net device because qube is paused"
   449	            )
   450	            return
   451	        self.libvirt_domain.attachDevice(
   452	            self.app.env.get_template("libvirt/devices/net.xml").render(vm=self)
   453	        )
   454	
   455	    def detach_network(self):
   456	        """Detach machine from it's netvm"""
   457	
   458	        if not self.is_running():
   459	            raise qubes.exc.QubesVMNotRunningError(self)
   460	        deferred_from = self.features.get("deferred-netvm-original", None)
   461	        if self.netvm is None and deferred_from is None:
   462	            raise qubes.exc.QubesVMError(
   463	                self, "netvm should not be {}".format(self.netvm)
   464	            )
   465	
   466	        # Properties extracted from libvirt_domain to support deferred netvm.
   467	        root = lxml.etree.fromstring(self.libvirt_domain.XMLDesc())
   468	        eth = root.find(".//interface[@type='ethernet']")
   469	
   470	        if self.is_paused():
   471	            self.log.warning(
   472	                "Deferred detaching libvirt net device because qube is paused"
   473	            )
   474	            if deferred_from is not None or eth is None:
   475	                return
   476	            backend = eth.find("backenddomain")
   477	            if backend is None:
   478	                return
   479	            backend_name = backend.get("name")
   480	            if backend_name not in self.app.domains:
   481	                return
   482	            self.features["deferred-netvm-original"] = str(backend_name)
   483	            return
   484	
   485	        if eth is None:
   486	            return
   487	        self.libvirt_domain.detachDevice(lxml.etree.tostring(eth).decode())
   488	

### templates/libvirt/xen.xml lines 200-213 (QubesOS/qubes-core-admin at 5d9c809f, PR #1029 head on upstream 54618967)
   200	                    {% endif %}
   201	                    {% if vm.netvm %}
   202	                      {% if vm.features.check_with_template('linux-stubdom', True) %}
   203	                        cmdline="{{ qemu_opts_common }} -qubes-net:client_ip={{ vm.ip -}}
   204	                            ,dns_0={{ vm.dns[0] -}}
   205	                            ,dns_1={{ vm.dns[1] -}}
   206	                            ,gw={{ vm.netvm.gateway -}}
   207	                            ,netmask={{ vm.netmask }}"
   208	                      {% else %}
   209	                        cmdline="{{ qemu_opts_common }} -net lwip,client_ip={{ vm.ip -}}
   210	                            ,server_ip={{ vm.dns[1] -}}
   211	                            ,dns={{ vm.dns[0] -}}
   212	                            ,gw={{ vm.netvm.gateway -}}
   213	                            ,netmask={{ vm.netmask }}"

### rootfs/init lines 60-100 (QubesOS/qubes-vmm-xen-stubdom-linux at 33cfacf)
    60	            -L "module-null-sink" \
    61	            -L "module-null-source" &
    62	    fi
    63	    dm_args=$(echo "$dm_args" | sed 's/^\(hda-duplex\)$/\0,audiodev=qemupa/')
    64	fi
    65	
    66	# Extract network parameters and remove them from dm_args
    67	net_args=$(echo "$dm_args" | sed -n '/^-qubes-net:/p')
    68	dm_args=$(echo "$dm_args" | sed '/^-qubes-net:/d')
    69	
    70	get_net_arg() {
    71	    echo "$net_args" | sed -n 's/^.*[:,]'$1'=\([^,]\+\).*$/\1/p'
    72	}
    73	
    74	if test -e /sys/class/net/eth0; then
    75	    ip link set eth0 address fe:ff:ff:ff:ff:fe
    76	    ip addr flush eth0
    77	    ip link set eth0 up
    78	    brctl addbr br0
    79	    brctl addif br0 eth0
    80	    ip link set br0 up
    81	    net_dns_0=$(get_net_arg "dns_0")
    82	    net_dns_1=$(get_net_arg "dns_1")
    83	    net_client_ip=$(get_net_arg "client_ip")
    84	    net_netmask=$(get_net_arg "netmask")
    85	    net_gw=$(get_net_arg "gw")
    86	    udhcpd -f -I $net_gw - <<EOC &
    87	start $net_client_ip
    88	end $net_client_ip
    89	max_leases 1
    90	
    91	interface br0
    92	
    93	lease_file /dev/null
    94	
    95	opt dns $net_dns_0 $net_dns_1
    96	opt subnet $net_netmask
    97	opt router $net_gw
    98	EOC
    99	else
   100	    echo "No network interface named eth0."

### rootfs/init lines 125-136 (QubesOS/qubes-vmm-xen-stubdom-linux at 33cfacf)
   125	) >/tmp/qmp/qemu.in &
   126	
   127	(
   128	set +x
   129	cat /tmp/qmp/qemu.out | tee /proc/self/fd/2 | \
   130	while IFS= read -r line; do
   131	    if [ $(echo "\\${line}" | grep -cim1 '"event": "DEVICE_DELETED", "data": {"device": "nic0",') -eq 1 ]; then
   132	        /etc/qemu-ifdown
   133	    fi
   134	done
   135	) &
   136	

### rootfs/qemu-ifdown lines 1-6 (QubesOS/qubes-vmm-xen-stubdom-linux at 33cfacf)
     1	#!/bin/sh
     2	
     3	echo "$0 $*"
     4	
     5	echo vif-0 > /sys/bus/xen/drivers/vif/unbind
     6	xenstore-rm device/vif/0

### rootfs/gen lines 88-96 (QubesOS/qubes-vmm-xen-stubdom-linux at 33cfacf)
    88	inst build/qrexec/agent/qrexec-agent /bin/qrexec-agent
    89	inst build/qrexec/agent/qrexec-client-vm /bin/qrexec-client-vm
    90	inst build/qrexec/agent/qrexec-fork-server /bin/qrexec-fork-server
    91	echo "root:x:0:0:root:/root:/bin/sh" > "$rootfs_dir"/etc/passwd
    92	echo "bus/usb/00[1-9]/00[2-9] 0:0 660 *sh /bin/qusb.sh" > "$rootfs_dir"/etc/mdev.conf
    93	fi
    94	
    95	for i in write watch rm ls list; do
    96	    ln -s xenstore-read "$rootfs_dir/bin/xenstore-$i"


### tools/libs/light/libxl_internal.h lines 3759-3802 (xen stable-4.19)
  3759	#define LIBXL_DEFINE_DEVICE_ADD(type)                                   \
  3760	    int libxl_device_##type##_add(libxl_ctx *ctx,                       \
  3761	        uint32_t domid, libxl_device_##type *type,                      \
  3762	        const libxl_asyncop_how *ao_how)                                \
  3763	    {                                                                   \
  3764	        AO_CREATE(ctx, domid, ao_how);                                  \
  3765	        libxl__ao_device *aodev;                                        \
  3766	                                                                        \
  3767	        GCNEW(aodev);                                                   \
  3768	        libxl__prepare_ao_device(ao, aodev);                            \
  3769	        aodev->action = LIBXL__DEVICE_ACTION_ADD;                       \
  3770	        aodev->callback = device_addrm_aocomplete;                      \
  3771	        aodev->update_json = true;                                      \
  3772	        libxl__device_##type##_add(egc, domid, type, aodev);            \
  3773	                                                                        \
  3774	        return AO_INPROGRESS;                                           \
  3775	    }
  3776	
  3777	#define LIBXL_DEFINE_DEVICES_ADD(type)                                  \
  3778	    void libxl__add_##type##s(libxl__egc *egc, libxl__ao *ao, uint32_t domid, \
  3779	                              libxl_domain_config *d_config,            \
  3780	                              libxl__multidev *multidev)                \
  3781	    {                                                                   \
  3782	        AO_GC;                                                          \
  3783	        int i;                                                          \
  3784	        for (i = 0; i < d_config->num_##type##s; i++) {                 \
  3785	            libxl__ao_device *aodev = libxl__multidev_prepare(multidev);  \
  3786	            libxl__device_##type##_add(egc, domid, &d_config->type##s[i], \
  3787	                                       aodev);                          \
  3788	        }                                                               \
  3789	    }
  3790	
  3791	#define LIBXL_DEFINE_DEVICE_REMOVE_EXT(type, remtype, removedestroy, f) \
  3792	    int libxl_device_##type##_##removedestroy(libxl_ctx *ctx,           \
  3793	        uint32_t domid, libxl_device_##type *type,                      \
  3794	        const libxl_asyncop_how *ao_how)                                \
  3795	    {                                                                   \
  3796	        AO_CREATE(ctx, domid, ao_how);                                  \
  3797	        libxl__device *device;                                          \
  3798	        libxl__ao_device *aodev;                                        \
  3799	        int rc;                                                         \
  3800	                                                                        \
  3801	        GCNEW(device);                                                  \
  3802	        rc = libxl__device_from_##type(gc, domid, type, device);        \

### tools/libs/light/libxl_internal.h lines 3884-3888 (xen stable-4.19)
  3884	#define LIBXL_DEFINE_DEVICE_REMOVE(type)                                \
  3885	    LIBXL_DEFINE_DEVICE_REMOVE_EXT(type, generic, remove,               \
  3886	                                   LIBXL__FORCE_AUTO)                   \
  3887	    LIBXL_DEFINE_DEVICE_REMOVE_EXT(type, generic, destroy,              \
  3888	                                   LIBXL__FORCE_ON)

### tools/libs/light/libxl_device.c lines 1443-1460 (xen stable-4.19)
  1443	int libxl__wait_for_device_model_deprecated(libxl__gc *gc,
  1444	                                 uint32_t domid, char *state,
  1445	                                 libxl__spawn_starting *spawning,
  1446	                                 int (*check_callback)(libxl__gc *gc,
  1447	                                                       uint32_t domid,
  1448	                                                       const char *state,
  1449	                                                       void *userdata),
  1450	                                 void *check_callback_userdata)
  1451	{
  1452	    char *path;
  1453	    uint32_t dm_domid = libxl_get_stubdom_id(CTX, domid);
  1454	
  1455	    path = DEVICE_MODEL_XS_PATH(gc, dm_domid, domid, "/state");
  1456	    return libxl__xenstore_child_wait_deprecated(gc, domid,
  1457	                                     LIBXL_DEVICE_MODEL_START_TIMEOUT,
  1458	                                     "Device Model", path, state, spawning,
  1459	                                     check_callback, check_callback_userdata);
  1460	}

### grep -n libxl_get_stubdom_id over libxl_device.c, libxl_nic.c, libxl_pci.c, libxl_internal.h (xen stable-4.19)
libxl_device.c:1453:    uint32_t dm_domid = libxl_get_stubdom_id(CTX, domid);
libxl_pci.c:1045:    dm_domid = libxl_get_stubdom_id(CTX, domid);
libxl_pci.c:1159:                    libxl_get_stubdom_id(CTX, domid), domid, "/state");
libxl_pci.c:1266:        if (libxl_get_stubdom_id(CTX, qmp->domid) == 0)
libxl_pci.c:1535:    if (!libxl_get_stubdom_id(CTX, domid))
libxl_pci.c:1688:    stubdomid = libxl_get_stubdom_id(ctx, domid);
libxl_pci.c:1709:    int stubdomid = libxl_get_stubdom_id(CTX, pas->domid);
libxl_pci.c:1877:    dm_domid = libxl_get_stubdom_id(CTX, domid);
libxl_pci.c:1978:                libxl_get_stubdom_id(CTX, domid), domid, "/state");
libxl_pci.c:2276:    stubdomid = libxl_get_stubdom_id(CTX, domid);
libxl_pci.c:2562:        stubdom_domid = libxl_get_stubdom_id(CTX, domid);

### QubesOS/qubes-vmm-xen release4.3 (60777e8, 2026-12-15): patches touching libxl_nic.c or libxl_device.c
85 *.patch files; only 0606-libxl-do-not-require-filling-backend_domid-to-remove.patch touches libxl_device.c (subject: "libxl: do not require filling backend_domid to remove device"); `grep -ci stubdom` on it gives 0; none touches libxl_nic.c.

### Live trace, PR #1029 proof page (nested Qubes OS 4.3.2, Linux stubdomain, signed qubes-core-dom0 4.3.55-1)
```
### 19:40:23 qvm-prefs test-hvm netvm test-fwb
    exit code 0
    test-hvm     netvm=test-fwb   ip=10.137.0.25  running  vif: backend-domid=115 state=1
    test-hvm-dm  stubdomain vif: backend-domid=114 state=4
  19:40:55 capture 2-after-netvm-fwb: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa   hvm=19
    in test-fwb   hvm=0
```
