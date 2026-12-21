#!/usr/bin/env python3
import ctypes
import glob
import sys

domid = int(sys.argv[1])
target = int(sys.argv[2])
candidates = sorted(glob.glob("/usr/lib*/libxenctrl.so.*"))
if not candidates:
    sys.exit("libxenctrl.so not found")
xc = ctypes.CDLL(candidates[-1])
xc.xc_interface_open.restype = ctypes.c_void_p
xc.xc_interface_open.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_uint]
xc.xc_domain_set_target.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint32]
xc.xc_interface_close.argtypes = [ctypes.c_void_p]
xch = xc.xc_interface_open(None, None, 0)
if not xch:
    sys.exit("xc_interface_open failed")
rc = xc.xc_domain_set_target(xch, domid, target)
print(f"xc_domain_set_target(dm=d{domid}, target=d{target}) = {rc}")
xc.xc_interface_close(xch)
sys.exit(0 if rc == 0 else 1)
