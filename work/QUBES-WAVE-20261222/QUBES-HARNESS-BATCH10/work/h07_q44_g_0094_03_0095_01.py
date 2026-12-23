import sys
import io
import contextlib

TREES = {
    "r44": (
        "<lanes>/qubeswave/trees/r44/qubes-core-admin",
        "<lanes>/qubeswave/trees/r44/qubes-app-linux-usb-proxy",
        "<lanes>/qubeswave/trees/r44/qubes-core-qrexec",
    ),
    "r43": (
        "<lanes>/qubeswave/trees/r43/qubes-core-admin",
        "<lanes>/qubeswave/trees/r43/qubes-app-linux-usb-proxy",
        "<lanes>/qubeswave/trees/r43/qubes-core-qrexec",
    ),
}

def run_tree(tag, admin_path, usb_path, qrexec_path):
    print(f"================ TREE: {tag} ================")
    for mod in list(sys.modules):
        if mod in ("qubes", "qubesusbproxy", "qrexec") or mod.startswith(("qubes.", "qubesusbproxy.", "qrexec.")):
            del sys.modules[mod]
    sys.path.insert(0, qrexec_path)
    sys.path.insert(0, usb_path)
    sys.path.insert(0, admin_path)
    try:
        import qubes.device_protocol as dp
        import qubes.ext.admin as admin_ext
        import qubes.exc

        class FakeVM:
            def __init__(self, name, denied=""):
                self.name = name
                self.devices_denied = denied
            def __str__(self):
                return self.name

        class FakeDomains(dict):
            def get_blind(self, k):
                return self.get(k)

        sys_usb = FakeVM("sys-usb")
        dest_all_denied = FakeVM("vault", denied="*******")
        dest_usb_denied = FakeVM("vault2", denied="u******")
        dest_hex_denied = FakeVM("vault3", denied="u0b0000")
        domains = FakeDomains({"sys-usb": sys_usb, "vault": dest_all_denied})

        vd_str = dp.VirtualDevice.from_str("1-1:1234:5678:_______:u030101", "usb", domains=None, backend=sys_usb)
        print(f"PART_0094_03_FROM_STR_7US: input='1-1:1234:5678:_______:u030101' -> device_id={vd_str.device_id!r}")

        di_orig = dp.DeviceInfo(dp.Port(sys_usb, "1-1", "usb"), device_id="1234:5678:_______:u030101")
        wire = f"{di_orig.port_id}:{di_orig.device_id} ".encode() + di_orig.serialize()
        buf = io.StringIO()
        with contextlib.redirect_stderr(buf):
            di_parsed = dp.DeviceInfo.deserialize(wire, expected_backend_domain=sys_usb, expected_devclass="usb")
        print(f"PART_0094_03_DESERIALIZE: type={type(di_parsed).__name__} device_id={di_parsed.device_id!r} stderr={buf.getvalue().strip()!r}")

        vd_port_us = dp.VirtualDevice.from_str("_:1234:5678", "usb", domains=None, backend=sys_usb)
        print(f"PART_0094_03_PORT_US: input='_:1234:5678' -> port_id={vd_port_us.port_id!r}")

        vd_wild = dp.VirtualDevice.from_qarg("_+_", "usb", domains=domains)
        vd_wild3 = dp.VirtualDevice.from_qarg("_+_+_", "usb", domains=domains)
        print(f"PART_0094_03_QARG_WILD: '_+_' -> backend={vd_wild.backend_name!r}, port_id={vd_wild.port_id!r}, devid={vd_wild.device_id!r}, str={str(vd_wild)!r}")
        print(f"PART_0094_03_QARG_WILD3: '_+_+_' -> backend={vd_wild3.backend_name!r}, port_id={vd_wild3.port_id!r}, devid={vd_wild3.device_id!r}, str={str(vd_wild3)!r}")
        try:
            dp.VirtualDevice(dp.AnyPort("usb"), None)
            anyport_guard = "NO_ASSERT"
        except AssertionError:
            anyport_guard = "AssertionError_raised"
        print(f"PART_0094_03_ANYPORT_GUARD: VirtualDevice(AnyPort, None) -> {anyport_guard}")

        ext = admin_ext.AdminExtension()
        for label, raw_ifc, dest in [
            ("LEN7_VS_STAR7", "0301010", dest_all_denied),
            ("LEN7_VS_USTAR6", "0301010", dest_usb_denied),
            ("UPPERHEX_VS_LOWER", "0B0000", dest_hex_denied),
            ("CONTROL_LEN6_VS_USTAR6", "030101", dest_usb_denied),
            ("CONTROL_LOWERHEX", "0b0000", dest_hex_denied),
        ]:
            errbuf = io.StringIO()
            with contextlib.redirect_stderr(errbuf):
                devint = dp.DeviceInterface(raw_ifc, devclass="usb")
            dev = dp.DeviceInfo(dp.Port(sys_usb, "1-1", "usb"), device_id="1234:5678::u030101")
            dev._interfaces = [devint]
            pat = dp.DeviceInterface(dest.devices_denied)
            matched = pat.matches(devint)
            try:
                ext.on_device_attach(None, "admin-permission:admin.vm.device.usb.Attach", dest=dest, arg="sys-usb+1-1", device=dev, mode="manual")
                attach_res = "ALLOWED"
            except qubes.exc.PermissionDenied as exc:
                attach_res = f"DENIED({exc})"
            print(f"PART_0095_01 {label:24s} | repr={repr(devint)!r:12s} vs {dest.devices_denied!r} | matches={matched} | on_device_attach={attach_res}")
    finally:
        sys.path.pop(0)
        sys.path.pop(0)
        sys.path.pop(0)

if __name__ == "__main__":
    for tag, (ap, up, qp) in TREES.items():
        run_tree(tag, ap, up, qp)
