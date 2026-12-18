#!/usr/bin/env python3
import sys

TRACKER = sys.argv[1]
ADV = "advisories/04-community-projects/11-MEDIUM-virglrenderer-amdgpu-gem-blob-size.md"
AUDIT = "docs/audits/exp-u35-2026-12-14.md"
F01 = "proofs/QubesOS__qubes-virtgpu-host__xen-grant-lifetime/README.md"
RG = "proofs/magma-gpu__rutabaga_gfx__cross-domain-guest-commands/README.md"
F05 = "proofs/virgl__virglrenderer__amdgpu-shmem-null-deref/README.md"
EDITS = [
    (ADV, "and no Qubes OS package repository has the VirtIO-GPU device server that is planned for it",
     "and none of the Qubes OS package repositories checked has the VirtIO-GPU device server that is planned for it"),
    (ADV, " virglrenderer publishes no security contact, and its comparable fixes of 2026 went in as public merge requests.", ""),
    (AUDIT, "None of this code ships in Qubes OS. No Qubes OS repository has the device server, and its published parts",
     "Qubes OS doesn't ship this stack. None of the Qubes OS repositories checked has the device server, and its published parts"),
    (AUDIT, "virglrenderer developers on 16 December 2026. \n", "virglrenderer developers on 16 December 2026.\n"),
    (AUDIT, "The audit covered all six Rust source files and the entire frontend.",
     "The audit covered all six Rust source files of the server and the entire frontend."),
    (AUDIT, "no Qubes OS repository has a package of it, and the published frontend can't drive the server.",
     "none of the Qubes OS repositories checked has a package of it, and the published frontend can't drive the server."),
    (AUDIT, " The developer of the server should get it at that point.", ""),
    (AUDIT, "Upstream fixed both bugs on main in June and July 2026,", "Upstream fixed both bugs of finding 6 on main in June and July 2026,"),
    (AUDIT, "The verification pass spot-checked these against fresh clones. The review read every entry that dismissed a memory-safety candidate.\n\n", ""),
    (AUDIT, "- qubes-virtgpu-host main is unchanged, and no Qubes OS repository has a package of it",
     "- qubes-virtgpu-host main is unchanged, and none of the Qubes OS repositories checked has a package of it"),
    (F01, "and no Qubes OS repository has a package of it ([package check]",
     "and none of the Qubes OS repositories checked has a package of it ([package check]"),
    (RG, "All harness runs used a build host without Xen or a GPU on 14 December 2026, with KSM on.",
     "Every run was a harness run, on a build host without Xen or a GPU, on 14 December 2026, with KSM on."),
    (F05, "All harness runs used a build host without a GPU on 14 December 2026, with KSM on.",
     "Every run was a harness run, on a build host without a GPU, on 14 December 2026, with KSM on."),
]
for path, old, new in EDITS:
    full = f"{TRACKER}/{path}"
    text = open(full).read()
    count = text.count(old)
    if count != 1:
        sys.exit(f"{path}: expected one match, found {count}: {old[:70]!r}")
    open(full, "w").write(text.replace(old, new))
    print(f"{path}: {old[:60]!r} -> {new[:60]!r}")
