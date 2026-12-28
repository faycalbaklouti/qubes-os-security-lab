
import types, contextlib, io
from qubes import device_protocol as server
from qubesadmin import device_protocol as client
vm = types.SimpleNamespace(name="sys-usb", app=None)
for label, attrs in (
    ("quote and '=' at the end      ", dict(manufacturer="x' _interfaces=", name="Ultra")),
    ("backslash before the quote    ", dict(manufacturer="x\\' _interfaces=", name="Ultra")),
    ("two values, second ends in '='", dict(manufacturer="x' _vendor=", name="y' _product=")),
    ("value ending in '='           ", dict(manufacturer="SanDisk", name="self=")),
):
    dev = server.DeviceInfo(server.Port(vm, "1-1", "usb"), vendor="SanDisk Corp.", product="Ultra",
        interfaces=[server.DeviceInterface("u030101")], device_id="0781:5581:SN1234:u030101", **attrs)
    wire = f"{dev.port_id}:{dev.device_id} ".encode() + dev.serialize()
    with contextlib.redirect_stderr(io.StringIO()):
        got = client.DeviceInfo.deserialize(wire, vm)
    print(f"  {label} {type(got).__name__:13} {got.description!r}")
