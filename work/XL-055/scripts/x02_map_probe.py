#!/usr/bin/env python3
import ctypes, sys

lib = ctypes.CDLL("/usr/lib/libxenctrl.so.4.22", use_errno=True)
lib.xc_interface_open.restype = ctypes.c_void_p
lib.xc_interface_open.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_uint]
lib.xc_physdev_map_pirq_msi.argtypes = [
    ctypes.c_void_p, ctypes.c_uint32, ctypes.c_int,
    ctypes.POINTER(ctypes.c_int), ctypes.c_int, ctypes.c_int,
    ctypes.c_int, ctypes.c_uint64
]
lib.xc_physdev_map_pirq_msi.restype = ctypes.c_int

xch = lib.xc_interface_open(None, None, 0)
assert xch

domid = int(sys.argv[1])
inuse_irq = int(sys.argv[2])
devfn = int(sys.argv[3], 0)
pirq = ctypes.c_int(-1)
rc = lib.xc_physdev_map_pirq_msi(xch, domid, inuse_irq, ctypes.byref(pirq), devfn, 0, 1, 0)
print(f"xc_physdev_map_pirq_msi(d{domid}, irq={inuse_irq}, devfn={devfn:#x}, MSI) rc={rc} errno={ctypes.get_errno()} pirq={pirq.value}")
