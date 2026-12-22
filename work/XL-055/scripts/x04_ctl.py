#!/usr/bin/env python3
import ctypes, sys

lib = ctypes.CDLL("/usr/lib/libxenctrl.so.4.22", use_errno=True)
lib.xc_interface_open.restype = ctypes.c_void_p
lib.xc_interface_open.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_uint]
lib.xc_physdev_unmap_pirq.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_int]
lib.xc_physdev_unmap_pirq.restype = ctypes.c_int
lib.xc_domain_unbind_msi_irq.argtypes = [
    ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint32, ctypes.c_uint32, ctypes.c_uint32
]
lib.xc_domain_unbind_msi_irq.restype = ctypes.c_int

xch = lib.xc_interface_open(None, None, 0)
assert xch, "xc_interface_open failed"

op = sys.argv[1]
domid = int(sys.argv[2])
pirq = int(sys.argv[3])

if op == "unmap":
    rc = lib.xc_physdev_unmap_pirq(xch, domid, pirq)
    print(f"xc_physdev_unmap_pirq(d{domid}, pirq={pirq}) rc={rc} errno={ctypes.get_errno()}")
    sys.exit(0 if rc == 0 else 1)
elif op == "unbind_msi":
    gvec = int(sys.argv[4], 0)
    gflags = int(sys.argv[5], 0)
    rc = lib.xc_domain_unbind_msi_irq(xch, domid, gvec, pirq, gflags)
    print(f"xc_domain_unbind_msi_irq(d{domid}, gvec={gvec:#x}, pirq={pirq}, gflags={gflags:#x}) rc={rc} errno={ctypes.get_errno()}")
    sys.exit(0 if rc == 0 else 1)
else:
    sys.exit(2)
