#!/usr/bin/env python3
import sys

TREES = {
    "r44": "<lanes>/qubeswave/trees/r44/qubes-core-admin",
    "r43": "<lanes>/qubeswave/trees/r43/qubes-core-admin",
}

def run_tree(tag, path):
    print(f"================ TREE: {tag} ({path}) ================")
    for mod in list(sys.modules):
        if mod == "qubes" or mod.startswith("qubes."):
            del sys.modules[mod]
    sys.path.insert(0, path)
    try:
        import qubes.device_protocol as dp
        import qubes.exc

        class FakeDomains(dict):
            def __getitem__(self, key):
                if key not in self:
                    raise KeyError(key)
                return super().__getitem__(key)

        class FakeApp:
            def __init__(self):
                self.domains = FakeDomains()

        class FakeVM:
            def __init__(self, name, app):
                self.name = name
                self.app = app
            def __str__(self):
                return self.name

        app = FakeApp()
        sys_usb = FakeVM("sys-usb", app)
        vault = FakeVM("vault", app)
        work = FakeVM("work", app)
        app.domains["sys-usb"] = sys_usb
        app.domains["vault"] = vault
        app.domains["work"] = work

        dev = dp.VirtualDevice(dp.Port(sys_usb, "1-1", "usb"), device_id="1234:5678")

        for probe_vm in ("vault", "nonexistent-secret-qube"):
            payload = (
                b"devclass='usb' backend_domain='sys-usb' port_id='1-1' "
                b"device_id='1234:5678' mode='manual' "
                + f"frontend_domain='{probe_vm}'".encode()
            )
            try:
                asn = dp.DeviceAssignment.deserialize(payload, expected_device=dev)
                print(f"PROBE frontend_domain={probe_vm!r:26s} -> DESERIALIZED (frontend_domain={asn.frontend_domain.name!r})")
            except qubes.exc.ProtocolError as exc:
                print(f"PROBE frontend_domain={probe_vm!r:26s} -> ProtocolError({str(exc)!r})")

        bad_payload = (
            b"devclass='usb' backend_domain='sys-usb' port_id='1-1' "
            b"device_id='1234:5678' mode='INVALID_MODE' frontend_domain='vault'"
        )
        try:
            dp.DeviceAssignment.deserialize(bad_payload, expected_device=dev)
        except qubes.exc.ProtocolError as exc:
            print(f"CHECK_ORDER bad_mode+vault -> ProtocolError({str(exc)!r})")

        bad_kwarg = (
            b"devclass='usb' backend_domain='sys-usb' port_id='1-1' "
            b"device_id='1234:5678' mode='manual' bogus_kw='1'"
        )
        try:
            dp.DeviceAssignment.deserialize(bad_kwarg, expected_device=dev)
        except qubes.exc.ProtocolError as exc:
            print(f"CHECK_EXTRA_KWARG          -> ProtocolError({str(exc)!r})")
    finally:
        sys.path.pop(0)

if __name__ == "__main__":
    for tag, p in TREES.items():
        run_tree(tag, p)
