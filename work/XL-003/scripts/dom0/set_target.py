#!/usr/bin/python3
# XL-003: make domain DOMID the device-model domain of TARGET (XEN_DOMCTL_set_target), the call
# libxl makes for a qube's stub domain. usage: set_target.py DOMID TARGET
import ctypes
import glob
import sys

domid, target = int(sys.argv[1]), int(sys.argv[2])
lib = sorted(glob.glob("/usr/lib64/libxenctrl.so.*"))[-1]
xc = ctypes.CDLL(lib)
xc.xc_interface_open.restype = ctypes.c_void_p
xch = xc.xc_interface_open(None, None, 0)
if not xch:
    sys.exit("xc_interface_open failed")
rc = xc.xc_domain_set_target(ctypes.c_void_p(xch), ctypes.c_uint32(domid), ctypes.c_uint32(target))
print(f"{lib}: xc_domain_set_target({domid}, {target}) = {rc}")
xc.xc_interface_close(ctypes.c_void_p(xch))
sys.exit(0 if rc == 0 else 1)
