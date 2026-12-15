#!/usr/bin/env python3
"""Write one JUDGE-QUEUE manifest per Xen RFC mail series (lane XK-e2e2, run on aws)."""
import json
import os
import sys

R = "/srv/qubes-lab/runs/completion-20261212"
K = R + "/XK-e2e2/kits"
Q = R + "/JUDGE-QUEUE/items"
proof = sys.argv[1]

COMMON = ("Anonymous [RFC PATCH] to xen-devel, no Signed-off-by (pseudonym; note below --- explains and asks a "
          "maintainer to take it over), AI disclosure included, base xen.git staging fd1959f8f6f5 (still staging HEAD "
          "on 12 Dec 2026, checked with git fetch). Every Fixes: tag checked with git cat-file. From: must stay "
          "faycalbaklouti <uugzozefng@proton.me>. Send with send.sh in the kit dir after copying the kit to the local "
          "qube (hsend.py is local); hold the mail lock and do the hydroxide swap as in README.md. Not mailed before "
          "(F-mail-ledger and ACTIONS.md checked). Published XSAs up to XSA-551 checked: none covers this. ")
ITEMS = [
    ("01-vpic-poll-lock", True, "2026-12-15T13:00:00Z",
     "x86/vPIC poll flag race. Stock release Xen BUG_ON(irq < 0) at vpic.c:169 from a 2-vCPU HVM guest, 2 of 2 runs "
     "within a minute (unmodified staging, nested KVM); patched: 1,000,000 iterations, no crash; regression XTF "
     "selftest + HVM save/restore. Cc security@xenproject.org: demonstrated guest-triggered host crash in a release "
     "build, already public since 5 Dec in our tracker. not_before: XSA-533/534/536-541 are embargoed until "
     "2026-12-15 12:00 UTC with unknown titles; after that time check xenbits.xen.org/xsa and drop or rewrite this "
     "mail if one of them is this bug. Title suffix rules do not apply to mail."),
    ("02-vcpu-time-remote-update", True, "2026-12-15T13:00:00Z",
     "Remote vCPU secondary time area update. Stock debug Xen FATAL PAGE FAULT in update_secondary_system_time() "
     "via compat_vcpu_op, 2 of 2 runs (hvm32); release-build consequence (write into a page after its references "
     "were dropped) NOT shown and the note says so. Patched: no fault, 0 late writes in 200k x2 modes x2 builds. "
     "Cc security@: write after unmap from an unprivileged guest demonstrated (debug crash), release impact cannot "
     "be ruled out; public since 3 Dec. The fix's trade-off (remote registration no longer fills the area at once) "
     "is stated. not_before: same embargoed-XSA check as 01."),
    ("03-gnttab-eperm", False, "",
     "Debug-build ASSERT only; release build returns GNTST_bad_page (shown live), so NO security@ Cc. Mentions the "
     "same pattern in hvmemul_acquire_page() as untested."),
    ("xen-hvm-mtrr-save", False, "", "Functional bug, no security claim. Stock loses ranges 1-7 on save/restore."),
    ("xen-hypfs-path-buffer", False, "", "dom0-only (XSM_PRIV) race, no security claim; arm64 builds done."),
    ("xen-libxl-qmp-early-reply", False, "",
     "Toolstack robustness; the bad QMP peer was a fake server in dom0 standing in for a device model (stub domain "
     "case not tested, stated). No security@."),
    ("xen-vchan-socket-proxy-eagain", False, "",
     "Tools; Cc Marek Marczykowski-Gorecki as author of vchan-socket-proxy. EAGAIN induced by a second reader on the "
     "same socket (stated). No security@."),
    ("xen-vtd-fault-regs-rmrr", False, "",
     "Series 0/2 + 1/2 + 2/2 (cover letter From fixed, MISRA 20.7 parentheses and CODING_STYLE spaces in dmar.h). "
     "Tested only on QEMU's emulated intel-iommu with a QEMU build that has 4 fault registers (stated). No security@."),
]

for kit, sec, nb, notes in ITEMS:
    d = os.path.join(K, kit)
    files = sorted(os.path.join(d, f) for f in os.listdir(d) if f.endswith(".patch"))
    m = {
        "id": "XKe2e2-xen-" + kit,
        "lane": "XK-e2e2",
        "kind": "mail",
        "target": "new thread on xen-devel@lists.xenproject.org (recipients.txt; Cc security@xenproject.org: %s)"
                  % ("yes" if sec else "no"),
        "planned": files + [os.path.join(d, "recipients.txt"), os.path.join(d, "send.sh")],
        "proof": proof,
        "not_before": nb,
        "notes": COMMON + notes,
    }
    p = os.path.join(Q, m["id"] + ".json")
    with open(p, "w") as f:
        json.dump(m, f, indent=1, ensure_ascii=False)
        f.write("\n")
    print(p)
