#!/usr/bin/env python3
"""audit-pass F1: msix_capability_init() early-error returns leave msix->host_maskall = 1.

Run as dom0 on a nested Xen with an e1000e (00:04.0, MSI-X cap at 0xa0) bound to pciback.
Steps:
  1. baseline: write MSI-X control = enable-clear, read it back (expect no MASKALL).
  2. clear PCI_COMMAND MEM decode, ask Xen to map an MSI-X pirq (hits the
     "!memory_decoded" early return in msix_capability_init -> -ENXIO).
  3. restore MEM decode, write the same MSI-X control again through the Xen
     config-write intercept, read it back. If host_maskall leaked, Xen ORs
     PCI_MSIX_FLAGS_MASKALL into the guest/dom0 write.
  4. try a fresh domain assignment and report the result.
"""
import ctypes, subprocess, sys

BDF = "00:04.0"
DEVFN = 0x20            # 04.0
MSIX_CTRL = 0xa2
BAR3 = 0xf10c0000       # arbitrary table_base; only matters for the success path


def setpci(*args):
    return subprocess.run(["setpci", "-s", BDF, *args], capture_output=True,
                          text=True, check=True).stdout.strip()


def ctrl():
    return int(setpci("%x.w" % MSIX_CTRL), 16)


def main():
    libc = ctypes.CDLL("libxenctrl.so.4.19", use_errno=True)
    libc.xc_interface_open.restype = ctypes.c_void_p
    libc.xc_interface_open.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_uint]
    libc.xc_physdev_map_pirq_msi.argtypes = [
        ctypes.c_void_p, ctypes.c_uint32, ctypes.c_int,
        ctypes.POINTER(ctypes.c_int), ctypes.c_int, ctypes.c_int,
        ctypes.c_int, ctypes.c_uint64]
    xch = libc.xc_interface_open(None, None, 0)
    assert xch, "xc_interface_open failed"

    print("initial MSI-X control: 0x%04x" % ctrl())
    setpci("%x.w=0x0004" % MSIX_CTRL)
    print("baseline write 0x0004 -> readback 0x%04x" % ctrl())

    cmd = int(setpci("04.w"), 16)
    setpci("04.w=%04x" % (cmd & ~0x2))
    print("COMMAND 0x%04x -> 0x%04x (MEM decode off)" % (cmd, int(setpci("04.w"), 16)))

    pirq = ctypes.c_int(-1)
    rc = libc.xc_physdev_map_pirq_msi(xch, 0, -1, ctypes.byref(pirq), DEVFN, 0, 0, BAR3)
    err = ctypes.get_errno()
    print("xc_physdev_map_pirq_msi(MEM decode off) rc=%d errno=%d (ENXIO=6)" % (rc, err))

    setpci("04.w=%04x" % cmd)
    print("COMMAND restored to 0x%04x" % int(setpci("04.w"), 16))

    setpci("%x.w=0x0004" % MSIX_CTRL)
    got = ctrl()
    print("post-error write 0x0004 -> readback 0x%04x  %s" % (
        got, "LEAK: MASKALL forced by stale host_maskall" if got & 0x4000
        else "clean"))
    return 0 if not (got & 0x4000) else 3


sys.exit(main())
