#!/usr/bin/env python3
import ctypes
import os
import sys
import threading
import time

XTL_DEBUG = 2
XTL_INFO = 4
XTL_WARN = 5
LIBXL_EVENTMASK_ALL = 0xffffffffffffffff


def main():
    if len(sys.argv) < 2:
        print("usage: bm_suspend_test.py <domid> [INFO|DEBUG] [t2_delay_s]", file=sys.stderr)
        sys.exit(2)
    domid = int(sys.argv[1])
    lvl_name = sys.argv[2] if len(sys.argv) >= 3 else "INFO"
    t2_delay = float(sys.argv[3]) if len(sys.argv) >= 4 else 3.0
    lvl = XTL_DEBUG if lvl_name == "DEBUG" else XTL_INFO

    libc = ctypes.CDLL("libc.so.6")
    libc.fdopen.argtypes = [ctypes.c_int, ctypes.c_char_p]
    libc.fdopen.restype = ctypes.c_void_p

    libxtl = ctypes.CDLL("libxentoollog.so.1")
    libxtl.xtl_createlogger_stdiostream.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_uint]
    libxtl.xtl_createlogger_stdiostream.restype = ctypes.c_void_p
    libxtl.xtl_logger_destroy.argtypes = [ctypes.c_void_p]

    libxl = ctypes.CDLL("libxenlight.so.4.19")
    libxl.libxl_ctx_alloc.argtypes = [ctypes.POINTER(ctypes.c_void_p), ctypes.c_int, ctypes.c_uint, ctypes.c_void_p]
    libxl.libxl_ctx_alloc.restype = ctypes.c_int
    libxl.libxl_ctx_free.argtypes = [ctypes.c_void_p]
    libxl.libxl_domain_suspend_only.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_void_p]
    libxl.libxl_domain_suspend_only.restype = ctypes.c_int
    libxl.libxl_event_check.argtypes = [ctypes.c_void_p, ctypes.POINTER(ctypes.c_void_p), ctypes.c_uint64, ctypes.c_void_p, ctypes.c_void_p]
    libxl.libxl_event_check.restype = ctypes.c_int
    libxl.libxl_event_free.argtypes = [ctypes.c_void_p, ctypes.c_void_p]

    err_fp = libc.fdopen(2, b"w")
    logger = libxtl.xtl_createlogger_stdiostream(err_fp, lvl, 1)
    ctx = ctypes.c_void_p()
    rc = libxl.libxl_ctx_alloc(ctypes.byref(ctx), 0, 0, logger)
    if rc != 0:
        print(f"libxl_ctx_alloc failed rc={rc}", file=sys.stderr)
        sys.exit(1)

    t2_res = {"rc": 0, "block_s": 0.0}

    def run_t2():
        time.sleep(t2_delay)
        s = time.monotonic()
        ev = ctypes.c_void_p()
        r = libxl.libxl_event_check(ctx, ctypes.byref(ev), LIBXL_EVENTMASK_ALL, None, None)
        e = time.monotonic()
        if ev.value:
            libxl.libxl_event_free(ctx, ev)
        t2_res["rc"] = r
        t2_res["block_s"] = e - s

    th = threading.Thread(target=run_t2)
    th.start()

    t0 = time.monotonic()
    s_rc = libxl.libxl_domain_suspend_only(ctx, domid, None)
    t1 = time.monotonic()

    th.join()
    print(
        f"BM_SUSPEND_RESULT domid={domid} lvl={lvl_name} t1_rc={s_rc} "
        f"t1_elapsed_s={t1 - t0:.3f} t2_rc={t2_res['rc']} t2_block_s={t2_res['block_s']:.3f}",
        flush=True,
    )

    libxl.libxl_ctx_free(ctx)
    libxtl.xtl_logger_destroy(logger)


if __name__ == "__main__":
    main()
