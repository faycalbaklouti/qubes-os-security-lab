#!/usr/bin/env python3
import qubes.device_protocol as dp

print("=== Q44-G-0094-02: DeviceSerializer.unpack_properties trailing '=' ===")
print("Module:", dp.__file__)

payload_bytes = b" ".join([
    dp.DeviceSerializer.pack_property("vendor", "RealVendor"),
    dp.DeviceSerializer.pack_property("name", "SanDisk' _interfaces="),
    dp.DeviceSerializer.pack_property("attachment", "vault"),
    dp.DeviceSerializer.pack_property("interfaces", "u080650u030101"),
])
print("Serialized bytes:", payload_bytes)
props, opts = dp.DeviceSerializer.unpack_properties(payload_bytes)
print("Unpacked properties:", props)
print("Unpacked options:", opts)
merged = dict(props)
merged.update(opts)
print("Merged (as in DeviceInfo._deserialize line 1216):", merged)
assert "interfaces" in opts
assert merged["interfaces"] == ""
print("CONFIRMED: trailing '=' in name split into option key '_interfaces' and wiped interfaces.")

p2 = b" ".join([
    dp.DeviceSerializer.pack_property("vendor", "RealVendor"),
    dp.DeviceSerializer.pack_property("name", "SanDisk' _vendor="),
    dp.DeviceSerializer.pack_property("serial", "12345"),
])
print("\nCase B serialized:", p2)
props2, opts2 = dp.DeviceSerializer.unpack_properties(p2)
print("Case B properties:", props2)
print("Case B options:", opts2)
merged2 = dict(props2)
merged2.update(opts2)
print("Case B merged (props.update(opts)):", merged2)
assert merged2["vendor"] == ""
print(f"CONFIRMED: vendor overwritten from 'RealVendor' to {merged2['vendor']!r}")

p3 = b" ".join([
    dp.DeviceSerializer.pack_property("serial", "device_id="),
    dp.DeviceSerializer.pack_property("interfaces", "b******"),
])
print("\nCase C serialized:", p3)
props3, opts3 = dp.DeviceSerializer.unpack_properties(p3)
print("Case C properties:", props3, "options:", opts3)
assert "device_id" in props3

p4 = b" ".join([
    dp.DeviceSerializer.pack_property("mode", "manual"),
    dp.DeviceSerializer.pack_property("note", "x' _read-only="),
    dp.DeviceSerializer.pack_property("other", "no"),
])
pa4, oa4 = dp.DeviceSerializer.unpack_properties(p4)
print("\nCase D injected assign:", pa4, oa4)
assert "read-only" in oa4
