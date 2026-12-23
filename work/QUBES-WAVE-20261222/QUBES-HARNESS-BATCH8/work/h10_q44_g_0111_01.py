import sys, os, asyncio, subprocess, tempfile
from unittest import mock

QDB_BUILD = "<lanes>/QUBES-HARNESS-BATCH8/work/build_qubesdb"

async def run_tree_async(rel):
    admin_path = f"<lanes>/qubeswave/trees/{rel}/qubes-core-admin"
    sys.path.insert(0, admin_path)
    sys.path.insert(1, f"<lanes>/qubeswave/trees/{rel}/qubes-core-qrexec")
    sys.path.insert(2, f"<lanes>/qubeswave/trees/{rel}/qubes-gui-daemon")
    sys.path.insert(3, f"<lanes>/QUBES-HARNESS-BATCH8/work/meta/{rel}")
    sys.path.insert(4, QDB_BUILD)
    import qubes
    import qubes.ext
    import qubes.ext.pci
    import qubes.device_protocol
    import qubes.exc

    exts = qubes.ext.get_extensions()
    pci_ext = qubes.ext.pci.PCIDeviceExtension()
    print(f"SUPPORTED_ASSIGNMENT_MODES={getattr(qubes.ext.pci.PCIDevice, 'SUPPORTED_ASSIGNMENT_MODES', 'N/A')}")

    class FakeProc:
        def __init__(self, out_bytes): self._out = out_bytes
        def __enter__(self): return self
        def __exit__(self, *a): return False
        def communicate(self): return (self._out, b"")

    with tempfile.TemporaryDirectory() as td:
        xml_path = os.path.join(td, "qubes.xml")
        app = qubes.Qubes.create_empty_store(store=xml_path, offline_mode=True)
        try:
            app.default_kernel = None
            dom0 = app.domains["dom0"]
            tpl = app.add_new_vm("TemplateVM", name="tpl", label="black")
            vm = app.add_new_vm("AppVM", name="sys-net", template=tpl, label="red")
            vm.events_enabled = True
            vm.is_running = lambda: True
            vm.is_halted = lambda: False
            type(vm).xid = property(lambda self: 7)

            fake_dev = mock.MagicMock()
            fake_dev.port_id = "00_04.0"
            fake_dev.data = {"sbdf": "0000:00:04.0"}
            port = qubes.device_protocol.Port(dom0, "00_04.0", "pci")

            detach_called = []
            vm._libvirt_domain = mock.MagicMock()
            vm._libvirt_domain.detachDevice.side_effect = lambda xml: detach_called.append(xml)
            type(vm).libvirt_domain = property(lambda self: self._libvirt_domain)

            with mock.patch.object(qubes.ext.pci, "_cache_get", return_value=fake_dev):
                with mock.patch.object(subprocess, "Popen", return_value=FakeProc(b"Vdev Device\n")):
                    called_rpc = []
                    async def fake_rpc(*a, **kw):
                        called_rpc.append((a, kw))
                        return (b"", b"")
                    vm.run_service_for_stdio = fake_rpc
                    await pci_ext.on_device_pre_detached_pci(vm, "device-pre-detach:pci", port)
                    print(f"CASE1_HVM_EMPTY_XL_PCILIST: rpc_called={bool(called_rpc)} detachDevice_called={bool(detach_called)}")

                with mock.patch.object(subprocess, "Popen", return_value=FakeProc(b"Vdev Device\n00.0 0000:00:04.0\n")):
                    async def veto_rpc(*a, **kw):
                        raise subprocess.CalledProcessError(1, "qubes.DetachPciDevice", b"", b"veto")
                    vm.run_service_for_stdio = veto_rpc
                    try:
                        await pci_ext.on_device_pre_detached_pci(vm, "device-pre-detach:pci", port)
                        print("CASE2_GUEST_VETO: NO ERROR")
                    except subprocess.CalledProcessError as e:
                        print(f"CASE2_GUEST_VETO: RAISED CalledProcessError(rc={e.returncode}), detachDevice_called={bool(detach_called)}")

                with mock.patch.object(subprocess, "Popen", return_value=FakeProc(b"Vdev Device\n00.0 0000:00:04.0\n")):
                    async def hang_rpc(*a, **kw):
                        await asyncio.sleep(60)
                    vm.run_service_for_stdio = hang_rpc
                    try:
                        await asyncio.wait_for(
                            pci_ext.on_device_pre_detached_pci(vm, "device-pre-detach:pci", port),
                            timeout=0.25,
                        )
                        print("CASE3_GUEST_HANG: COMPLETED")
                    except asyncio.TimeoutError:
                        print(f"CASE3_GUEST_HANG: HUNG PAST 0.25s (no timeout in pci.py:516), detachDevice_called={bool(detach_called)}")

            import inspect
            src_stdio = inspect.getsource(qubes.vm.qubesvm.QubesVM.run_service_for_stdio)
            has_pipe = ("stdout=subprocess.PIPE" in src_stdio or "PIPE" in src_stdio)
            has_timeout = "timeout" in src_stdio
            print(f"QubesVM.run_service_for_stdio: uses_PIPE={has_pipe} has_timeout_param={has_timeout}")
        finally:
            app.close()

if __name__ == "__main__":
    if len(sys.argv) == 2:
        asyncio.run(run_tree_async(sys.argv[1]))
    else:
        for rel in ("r44", "r43"):
            print(f"\n================ TREE: {rel} ================")
            r = subprocess.run([sys.executable, __file__, rel], capture_output=True, text=True)
            print(r.stdout, end="")
            if r.stderr:
                print("STDERR:", r.stderr, end="")
