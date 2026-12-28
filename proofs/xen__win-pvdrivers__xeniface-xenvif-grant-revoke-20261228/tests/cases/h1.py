CASE = {
    "name": "h1_xeniface_stopsharing",
    "source": "h1_xeniface_stopsharing.c",
    "revs": [
        {"label": "pinned-7b8732c", "git": "repo-xeniface", "rev": "7b8732c",
         "cflags": ["-Wno-error=unused-parameter"]},
        {"label": "upstream-e2ae4b0", "git": "repo-xeniface", "rev": "e2ae4b0",
         "cflags": ["-Wno-error=unused-but-set-variable"]},
        {"label": "patched", "git": "repo-xeniface", "rev": "patched"},
    ],
    "extract": [
        {"inc": "gnttab_macro.inc", "path": "include/gnttab_interface.h", "kind": "define", "name": "XENBUS_GNTTAB"},
        {"inc": "ctx_enum.inc", "path": "src/xeniface/ioctls.h", "kind": "struct", "name": "_XENIFACE_GNTTAB_CONTEXT_TYPE"},
        {"inc": "ctx_struct.inc", "path": "src/xeniface/ioctls.h", "kind": "struct", "name": "_XENIFACE_GNTTAB_CONTEXT"},
        {"inc": "stopsharing.inc", "path": "src/xeniface/ioctl_gnttab.c", "kind": "function", "name": "GnttabStopSharing"},
    ],
    "scenarios": ["normal_kernel", "normal_user", "kernel_revoke_fails", "user_revoke_fails"],
    "expected": {
        "pinned-7b8732c": {"normal_kernel": "ASAN:heap-use-after-free", "normal_user": "ASAN:heap-use-after-free",
                           "kernel_revoke_fails": "ASAN:heap-use-after-free", "user_revoke_fails": "ASAN:heap-use-after-free"},
        "upstream-e2ae4b0": {"normal_kernel": "OK", "normal_user": "OK",
                             "kernel_revoke_fails": "ASAN:heap-use-after-free", "user_revoke_fails": "ASAN:heap-use-after-free"},
        "patched": {"normal_kernel": "OK", "normal_user": "OK", "kernel_revoke_fails": "OK", "user_revoke_fails": "OK"},
    },
}
