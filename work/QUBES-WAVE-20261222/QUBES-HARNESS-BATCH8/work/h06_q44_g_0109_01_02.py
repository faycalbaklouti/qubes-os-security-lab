import sys, os, subprocess, tempfile, ctypes, socket, struct, threading

QDB_BUILD = "<lanes>/QUBES-HARNESS-BATCH8/work/build_qubesdb"

def run_tree(rel):
    admin_path = f"<lanes>/qubeswave/trees/{rel}/qubes-core-admin"
    sys.path.insert(0, admin_path)
    sys.path.insert(1, f"<lanes>/qubeswave/trees/{rel}/qubes-core-qrexec")
    sys.path.insert(2, f"<lanes>/qubeswave/trees/{rel}/qubes-gui-daemon")
    sys.path.insert(2, f"<lanes>/QUBES-HARNESS-BATCH8/work/meta/{rel}")
    sys.path.insert(3, QDB_BUILD)
    import qubes
    import qubes.ext
    import qubes.ext.block
    import qubes.device_protocol
    import qubesdb

    exts = qubes.ext.get_extensions()

    class MemQdb:
        def __init__(self, data):
            self._d = dict(data)
        def read(self, path):
            if len(path) >= 64:
                raise qubesdb.Error(0, "Success")
            return self._d.get(path)
        def close(self): pass
        def list(self, prefix):
            if len(prefix) >= 64:
                raise qubesdb.Error(0, "Success")
            return sorted(k for k in self._d if k.startswith(prefix))

    with tempfile.TemporaryDirectory() as td:
        xml_path = os.path.join(td, "qubes.xml")
        app = qubes.Qubes.create_empty_store(store=xml_path, offline_mode=True)
        try:
            tpl = app.add_new_vm("TemplateVM", name="tpl", label="black")
            vm = app.add_new_vm("AppVM", name="sys-usb", template=tpl, label="red")
            vm.events_enabled = True
            vm.is_running = lambda: True
            app.vmm._offline_mode = False

            vm._qdb_connection_watch = None
            vm._qdb_connection = MemQdb({
                "/qubes-block-devices/sda/desc": b"disk",
                "/qubes-block-devices/sda/size": b"1024",
                "/qubes-block-devices/sda/mode": b"w",
                "/qubes-block-devices/sda/parent": b"sda",
            })
            dev_self = vm.devices["block"]["sda"]
            print(f"  dev_self={type(dev_self).__name__} port={dev_self.port_id!r}")
            try:
                _ = dev_self.device_id
                print("SUB1a (self-cycle sda->sda): NO ERROR")
            except RecursionError as e:
                print(f"SUB1a (self-cycle sda->sda): RAISED RecursionError: {e}")

            vm._qdb_connection = MemQdb({
                "/qubes-block-devices/sda/desc": b"diskA",
                "/qubes-block-devices/sda/parent": b"sdb",
                "/qubes-block-devices/sdb/desc": b"diskB",
                "/qubes-block-devices/sdb/parent": b"sda",
            })
            dev_mut = vm.devices["block"]["sda"]
            try:
                _ = dev_mut.device_id
                print("SUB1b (mutual-cycle sda<->sdb): NO ERROR")
            except RecursionError as e:
                print(f"SUB1b (mutual-cycle sda<->sdb): RAISED RecursionError: {e}")

            long_parent = b"a" * 50
            vm._qdb_connection = MemQdb({
                "/qubes-block-devices/sda/desc": b"diskLong",
                "/qubes-block-devices/sda/parent": long_parent,
            })
            dev_long = vm.devices["block"]["sda"]
            try:
                _ = dev_long.parent_device
                print("SUB2 (50-byte parent -> 73-byte QDB path): NO ERROR")
            except qubesdb.Error as e:
                print(f"SUB2 (50-byte parent -> 73-byte QDB path): RAISED qubesdb.Error: {e!r}")

            lib = ctypes.CDLL(os.path.join(QDB_BUILD, "libqubesdb.so"), use_errno=True)
            lib.qdb_list.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.POINTER(ctypes.c_uint)]
            lib.qdb_list.restype = ctypes.c_void_p
            dummy_handle = ctypes.c_void_p(0x1234)
            list_len = ctypes.c_uint(0)
            overlong = f"/qubes-block-devices/{long_parent.decode()}/".encode()
            ctypes.set_errno(0)
            ptr0 = lib.qdb_list(dummy_handle, overlong, ctypes.byref(list_len))
            err0 = ctypes.get_errno()
            ctypes.set_errno(2)
            ptr2 = lib.qdb_list(dummy_handle, overlong, ctypes.byref(list_len))
            err2 = ctypes.get_errno()
            print(
                f"REAL libqubesdb.so qdb_list(len={len(overlong)} >= QDB_MAX_PATH=64): "
                f"with_errno_0 -> ret={ptr0} errno={err0} (qdbpy_list raises qubesdb.Error!); "
                f"with_errno_ENOENT(2) -> ret={ptr2} errno={err2} (qdbpy_list returns []/None?)"
            )
        finally:
            app.vmm._offline_mode = True
            app.close()

if __name__ == "__main__":
    if len(sys.argv) == 2:
        run_tree(sys.argv[1])
    else:
        for rel in ("r44", "r43"):
            print(f"\n================ TREE: {rel} ================")
            r = subprocess.run([sys.executable, __file__, rel], capture_output=True, text=True)
            print(r.stdout, end="")
            if r.stderr:
                print("STDERR:", r.stderr, end="")
