import asyncio, sys, types, pathlib, unittest.mock as mock

fake_lv = types.ModuleType("libvirt")
fake_lv.libvirtError = type("libvirtError", (Exception,), {})
fake_lv.VIR_ERR_NO_NODE_DEVICE = 1
fake_lv.VIR_ERR_INTERNAL_ERROR = 2
for idx, nm in enumerate(["DEFINED", "UNDEFINED", "STARTED", "SUSPENDED", "RESUMED", "STOPPED", "SHUTDOWN", "PMSUSPENDED", "CRASHED"]):
    setattr(fake_lv, f"VIR_DOMAIN_EVENT_{nm}", idx)
fake_lv.VIR_DOMAIN_NOSTATE = 0
fake_lv.VIR_DOMAIN_RUNNING = 1
fake_lv.VIR_DOMAIN_BLOCKED = 2
fake_lv.VIR_DOMAIN_PAUSED = 3
fake_lv.VIR_DOMAIN_SHUTDOWN = 4
fake_lv.VIR_DOMAIN_SHUTOFF = 5
fake_lv.VIR_DOMAIN_CRASHED = 6
fake_lv.VIR_DOMAIN_PMSUSPENDED = 7
sys.modules["libvirt"] = fake_lv

for rel in ["r44", "r43"]:
    print(f"================ [{rel}] Lead 12 Verification ================")
    for k in list(sys.modules):
        if k == "qubes" or k.startswith("qubes.") or k == "qrexec" or k.startswith("qrexec."):
            del sys.modules[k]
    repo = f"<lanes>/qubeswave/trees/{rel}/qubes-core-admin"
    qrexec_repo = f"<lanes>/qubeswave/trees/{rel}/qubes-core-qrexec"
    sys.path.insert(0, qrexec_repo)
    sys.path.insert(0, repo)
    import qubes.device_protocol as dp
    import qubes.devices as qdev
    import qubes.ext.pci as qpci
    import qubes.ext.block as qblock
    import qubes.api.admin as qadmin
    import qubes.utils as qutils
    import qubes.exc as qexc

    ep_map = {"pci": qpci.PCIDevice, "block": qblock.BlockDevice}
    qutils.get_entry_point_one = lambda group, name: ep_map[name]

    class FakeDomains(dict):
        def __getitem__(self, k):
            if isinstance(k, str):
                return super().__getitem__(k)
            if hasattr(k, "name"):
                return super().__getitem__(k.name)
            return super().__getitem__(k)

    class FakeVM:
        def __init__(self, name, qid, app):
            self.name = name
            self.qid = qid
            self.app = app
            self.devices = {}
        def __str__(self): return self.name
        def __repr__(self): return f"<VM {self.name} qid={self.qid}>"
        def is_running(self): return False
        def fire_event(self, event, **kw):
            if event == "device-get:pci":
                return list(pci_ext.on_device_get_pci(self, event, **kw))
            if event == "device-list:pci":
                return list(pci_ext.on_device_list_pci(self, event))
            return []
        async def fire_event_async(self, event, **kw):
            return []

    bind_calls = []
    class FakeNodeDev:
        def __init__(self, name): self.name = name
        def XMLDesc(self):
            return f"<device><name>{self.name}</name><capability type='pci'><class>0x010802</class><product id='0x1234'>NVMe</product><vendor id='0x8086'>Intel</vendor></capability></device>"
        def dettach(self): bind_calls.append(("dettach", self.name))
    class FakeLibvirtConn:
        def listDevices(self, cap): return []
        def listAllDevices(self): return []
        def nodeDeviceLookupByName(self, name):
            bind_calls.append(("lookup", name))
            return FakeNodeDev(name)

    app = types.SimpleNamespace(
        domains=FakeDomains(),
        vmm=types.SimpleNamespace(offline_mode=False, libvirt_conn=FakeLibvirtConn()),
        save=lambda: None,
    )
    dom0 = FakeVM("dom0", 0, app)
    work = FakeVM("work", 5, app)
    vault = FakeVM("vault", 9, app)
    for vm in (dom0, work, vault):
        app.domains[vm.name] = vm
        app.domains[vm.qid] = vm
        vm.devices["pci"] = qdev.DeviceCollection(vm, "pci")
        vm.devices["block"] = qdev.DeviceCollection(vm, "block")

    pci_ext = qpci.PCIDeviceExtension()
    qpci._cache_get.cache_clear()

    print("  --- [12A-1] Q44-G-0105-03: from_qarg KeyError oracle BEFORE fire_event_for_permission ---")
    for probe_vm in ["vault", "no-such-vm"]:
        perm_called = []
        api = object.__new__(qadmin.QubesAdminAPI)
        api.app = app
        api.src = work
        api.dest = work
        api.arg = f"{probe_vm}+xvda+_"
        api.fire_event_for_permission = lambda **kw: perm_called.append(kw)
        try:
            asyncio.run(api.vm_device_unassign("block") if rel == "r44" else api.vm_device_unassign(endpoint="block", untrusted_payload=b""))
            res = "OK"
        except Exception as e:
            res = f"{type(e).__name__}: {e}"
        print(f"    vm_device_unassign(arg={api.arg!r}): perm_called={bool(perm_called)} exc={res}")

    print("  --- [12A-2] Q44-G-0105-03: frontend_domain oracle + spoofed frontend_domain stored in AssignedCollection ---")
    for fe_probe in ["no-such-vm", "vault", "dom0"]:
        perm_called = []
        api = object.__new__(qadmin.QubesAdminAPI)
        api.app = app
        api.src = work
        api.dest = work
        api.arg = "work+xvda+*"
        api.fire_event_for_permission = lambda **kw: perm_called.append(kw)
        payload = f"mode='auto-attach' frontend_domain='{fe_probe}'".encode()
        try:
            asyncio.run(api.vm_device_assign("block", payload))
            res = "ASSIGNED_OK"
        except Exception as e:
            res = f"{type(e).__name__}: {e}"
        print(f"    vm_device_assign(fe={fe_probe!r}): perm_called={bool(perm_called)} result={res}")
    stored = list(work.devices["block"].get_assigned_devices())
    print(f"    work.devices[block] stored assignments ({len(stored)}): {[(str(a.frontend_domain), str(a.backend_domain), a.port_id, a.serialize()) for a in stored]}")

    print("  --- [12B-1] Q44-G-0111-02: on_device_get_pci missing vm.qid != 0 check vs on_device_list_pci ---")
    list_work = list(pci_ext.on_device_list_pci(work, "device-list:pci"))
    with mock.patch.object(qpci, "path_to_sbdf", return_value="0000_00_1f.0"):
        get_work = work.devices["pci"]["00_1f.0"]
    print(f"    on_device_list_pci(work qid=5): {list_work}")
    print(f"    work.devices[pci][00_1f.0]: type={type(get_work).__name__} backend={get_work.backend_domain} libvirt_name={get_work.libvirt_name}")

    print("  --- [12B-2] Q44-G-0111-02: non-canonical BDF aliasing + bridged raw BDF bypasses is_pci_path ---")
    with mock.patch.object(qpci, "path_to_sbdf", side_effect=lambda p: {"00_1c.0-00_00.0": "0000_02_00.0", "00_1f.0": "0000_00_1f.0"}.get(p)):
        d_canon = qpci.PCIDevice(dp.Port(dom0, "00_1c.0-00_00.0", "pci"))
        d_raw_bdf = qpci.PCIDevice(dp.Port(dom0, "02_00.0", "pci"))
        d_seg_bdf = qpci.PCIDevice(dp.Port(dom0, "0000_02_00.0", "pci"))
        d_spoof_vm = qpci.PCIDevice(dp.Port(work, "02_00.0", "pci"))
    print(f"    is_pci_path(00_1c.0-00_00.0)={qutils.is_pci_path('00_1c.0-00_00.0')} -> libvirt_name={d_canon.libvirt_name}")
    print(f"    is_pci_path(02_00.0)={qutils.is_pci_path('02_00.0')} -> libvirt_name={d_raw_bdf.libvirt_name} (SAME={d_raw_bdf.libvirt_name==d_canon.libvirt_name})")
    print(f"    is_pci_path(0000_02_00.0)={qutils.is_pci_path('0000_02_00.0')} -> libvirt_name={d_seg_bdf.libvirt_name} (SAME={d_seg_bdf.libvirt_name==d_canon.libvirt_name})")
    print(f"    non-dom0 backend work + 02_00.0 -> backend={d_spoof_vm.backend_domain} libvirt_name={d_spoof_vm.libvirt_name} (SAME={d_spoof_vm.libvirt_name==d_canon.libvirt_name})")

    print("  --- [12B-3] Q44-G-0111-02: on_domain_pre_start binds dom0 physical PCI from non-dom0 backend assignment ---")
    bind_calls.clear()
    qpci._cache_get.cache_clear()
    spoof_assign = dp.DeviceAssignment(d_spoof_vm, mode=dp.AssignmentMode.REQUIRED)
    work.devices["pci"]._set.add(spoof_assign)
    pci_ext.on_domain_pre_start(work, "domain-pre-start")
    print(f"    bind_pci_to_pciback calls on dom0 libvirt_conn: {bind_calls}")
    sys.path.pop(0); sys.path.pop(0)
