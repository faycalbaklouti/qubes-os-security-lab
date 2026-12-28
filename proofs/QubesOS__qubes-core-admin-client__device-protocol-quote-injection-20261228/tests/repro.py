
import itertools, sys, types
from qubes import device_protocol as server
from qubesadmin import device_protocol as client

vm = types.SimpleNamespace(name="sys-usb", app=None)

def roundtrip(**attrs):
    args = dict(vendor="SanDisk Corp.", product="Ultra", serial="SN1234")
    args.update(attrs)
    dev = server.DeviceInfo(
        server.Port(vm, "1-1", "usb"),
        interfaces=[server.DeviceInterface("u030101")],
        device_id="0781:5581:SN1234:u030101",
        **args,
    )
    wire = f"{dev.port_id}:{dev.device_id} ".encode() + dev.serialize()
    got = client.DeviceInfo.deserialize(wire, vm)
    print(f"  sent      {attrs}")
    print(f"  received  {type(got).__name__}: description={got.description!r}")
    if not isinstance(got, client.UnknownDevice):
        print(f"            vendor={got.vendor!r} manufacturer={got.manufacturer!r} name={got.name!r}")
        print(f"            interfaces={[repr(i) for i in got.interfaces]} data={got.data}")

print("control"); roundtrip(manufacturer="SanDisk", name="Ultra")
print("interfaces injection"); roundtrip(manufacturer="x' _interfaces=", name="Ultra")
print("vendor/product injection"); roundtrip(manufacturer="x' _vendor=", name="y' _product=")
print("value ending in ="); roundtrip(manufacturer="SanDisk", name="self=")
print("backslash before quote"); roundtrip(manufacturer="x\\' _interfaces=", name="Ultra")
print("trailing backslash"); roundtrip(manufacturer="SanDisk", name="Ultra\\")
