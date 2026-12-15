#!/usr/bin/env python3
"""Make the mail kits: format-patch, notes below ---, cover letters,
checkpatch, git am check, get_maintainer recipients."""
import os
import re
import shutil
import subprocess
import textwrap

L = "/srv/qubes-lab/runs/completion-20261212/G-linux-rfc"
WT = f"{L}/linux"
BASE = "c7e6e95444f8ce006354c276220cbcf1948d086a"

DEFUNCT = ("@novell.com", "@citrix.com", "@tycho.nsa.gov", "bob.liu@oracle.com")

NOTE = """\
No Signed-off-by: I post under a pseudonym, and the DCO asks for a known
identity. If the change looks right, could a maintainer take it over and
sign it off under their own name? The change was prepared with an AI
coding assistant.
"""

SERIES = [
    dict(name="usbip", branch="g-usbip-stub", prefix="RFC PATCH",
         subject="usbip: fix use-after-free and cleanup bugs in stub and vhci",
         blurb="""\
Four fixes for usbip found while auditing the USB passthrough path of
Qubes OS, where usbip-host runs in the USB qube and vhci_hcd in the qube
that uses the device.

Patches 1 and 2 fix use-after-free bugs in usbip-host that the usbip
client can trigger: CMD_UNLINK keeps using stub_priv after dropping the
lock, and the submit loop reads priv->num_urbs after the last URB may
have completed and been freed. Patch 3 fixes the error path of
stub_recv_cmd_submit() when an allocation fails. Patch 4 makes
vhci_hcd give back URBs that were unlinked but never sent when the
connection goes away; today usb_kill_urb() waits for them forever.

Testing: each fix comes with a userspace test that builds the affected
functions verbatim from this tree, with small stand-ins for the USB
core, locks and allocator, under -fsanitize=address,undefined. Every
test fails on the base commit (use-after-free, NULL dereference, or a
URB that is never given back) and passes with the patch; a regression
test of the normal submit/complete/unlink path passes before and after.
The touched objects build with W=1 and -Werror at every commit. Nothing
was run on hardware or in a live kernel.

These do not overlap with the usbip v2 series I posted earlier (bounds
checks in usbip_common.c, URB flag masking, stub_rx length and SG
checks); patch 3 touches stub_recv_cmd_submit() too, and both series
apply on top of each other in either order.
""",
         tests={
             1: "Testing: userspace test with the real stub_rx/stub_tx/stub_main functions under ASan; the URB completing right after the unlock (or inside usb_unlink_urb()) gives a heap-use-after-free before this patch and passes after it.",
             2: "Testing: same harness; a URB that completes before the loop condition is re-checked gives a heap-use-after-free before this patch and passes after it.",
             3: "Testing: same harness with allocation failures injected; usb_alloc_urb() failing for the third of five URBs gives a heap-use-after-free in stub_device_cleanup_urbs(), and a failing array allocation a NULL dereference, before this patch. Both pass after it, with no leaks.",
             4: "Testing: userspace test with the real vhci_urb_dequeue(), vhci_cleanup_unlink_list() and pickup_urb_and_free_priv(); an unlinked URB on priv_tx is never given back before this patch and is given back once after it. URBs already sent, and URBs not unlinked, behave as before.",
         }),
    dict(name="xen-netfront", branch="g-netfront", prefix="RFC PATCH net",
         subject="xen-netfront: RX single fetch and ring reference init",
         blurb="""\
Two fixes for xen-netfront.

Patch 1 makes xennet_fill_frags() use the offset and size that
xennet_get_responses() already checked, instead of copying the RX
response from the shared ring a second time. A backend that rewrites
the slot in between can make the fragment point far past the granted
page. Patch 2 initialises the ring references of new queues, so the
error path of talk_to_netback() does not end foreign access to grant
reference 0.

Testing: patch 1 has a userspace test that builds xennet_get_responses()
and xennet_fill_frags() verbatim from this tree under ASan, with the
backend rewriting slot 1 after its first copy. Before the patch the
fragment ends up at offset 4000 with size 3000 and reading it is out of
bounds; after the patch it keeps offset 0 and size 200. Patch 2 was
checked by reading the code only. Both objects build with W=1 and
-Werror. Nothing was run against a live backend.
""",
         tests={
             1: "Testing: userspace test (real xennet_get_responses()/xennet_fill_frags(), ASan): out-of-bounds read before, clean after. Not run against a live backend.",
             2: "Testing: code reading and a W=1 -Werror build only; the failing setup_netfront() path was not exercised.",
         }),
    dict(name="xen-netback", branch="g-netback", prefix="RFC PATCH net",
         subject=None, blurb=None,
         tests={1: "Testing: userspace test that builds xenvif_ctrl_action(), xenvif_ctrl_work_todo() and xenvif_ctrl_irq_fn() and the ring.h macros verbatim, with process_ctrl_request() replaced by a counter. With req_prod = req_cons - 1 the unpatched code goes past one ring of requests on a single event (the test stops it there); the patched code processes none and skips the EOI. A normal batch of three requests is handled the same before and after. netback.o builds with W=1 and -Werror. Not run against a live frontend."}),
    dict(name="xen-blkfront", branch="g-blkfront", prefix="RFC PATCH",
         subject="xen-blkfront: survive a misbehaving backend",
         blurb="""\
Three small fixes for xen-blkfront error and reconnect paths.

Patches 1 and 2 stop a block backend that runs in another guest from
crashing the frontend kernel with a BUG_ON() by writing its xenbus state
again: after the device was closed (patch 1), and after the device was
disabled because of a bogus response (patch 2). Patch 3 initialises the
ring references of new rings so that a failed setup_blkring() does not
end foreign access to grant reference 0.

The backend-in-another-guest case is common in Qubes OS, where a USB
qube exports block devices to other qubes with qvm-block.

Testing: code reading and W=1 -Werror builds of xen-blkfront.o at each
commit. None of the three paths was exercised at runtime.
""",
         tests={
             1: "Testing: code reading and a W=1 -Werror build only.",
             2: "Testing: code reading and a W=1 -Werror build only.",
             3: "Testing: code reading and a W=1 -Werror build only.",
         }),
    dict(name="xen-blkback", branch="g-blkback", prefix="RFC PATCH",
         subject="xen-blkback: two connect error path fixes",
         blurb="""\
Two small fixes for the connect error paths of xen-blkback.

Patch 1 keeps a ring inactive until read_per_ring_refs() succeeded, so a
frontend that leaves out its event-channel or ring-ref no longer
triggers the pending_free WARN_ON() in xen_blkif_disconnect(). Patch 2
clears ring->xenblkd after stopping the threads when kthread_run() fails
for a later ring.

Testing: code reading and W=1 -Werror builds of xenbus.o at each commit.
Neither path was exercised at runtime.
""",
         tests={
             1: "Testing: code reading and a W=1 -Werror build only.",
             2: "Testing: code reading and a W=1 -Werror build only.",
         }),
    dict(name="xen", branch="g-xen", prefix="RFC PATCH",
         subject="xen: three small fixes (mmu_pv, gntalloc, pciback)",
         blurb="""\
Three independent small fixes for the Xen tree.

Patch 1 frees the unused discontig frames array in
alloc_discontig_frames() with the order it was allocated with. Patch 2
fixes the undo path of gntalloc's add_grefs(), which underflows
gref_size by one (after which every later allocation fails with
-ENOSPC) and can leak a page. Patch 3 stops pciback from
re-initialising its global AER wait queue for every device it takes
over.

Testing: patches 1 and 2 have userspace tests that build the functions
verbatim from this tree under ASan/UBSan. alloc_discontig_frames() with
two racing callers frees an order-1 block as order 2 before patch 1 and
uses the right order after it. add_grefs() with alloc_page() or the
grant failing for the third of four grefs leaves gref_size at UINT_MAX
(and leaks the page in the grant case) before patch 2, and at 0 with no
leak after it. Patch 3 was checked by reading the code only. The
touched objects build with W=1 and -Werror at every commit.
""",
         tests={
             1: "Testing: userspace test with the real alloc_discontig_frames(); wrong free order before, right order after.",
             2: "Testing: userspace test with the real add_grefs()/__del_gref() under ASan/LSan; gref_size underflow and page leak before, clean after.",
             3: "Testing: code reading and a W=1 -Werror build only.",
         }),
]


def run(cmd, cwd=WT, check=True, **kw):
    p = subprocess.run(cmd, cwd=cwd, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, **kw)
    if check and p.returncode:
        raise SystemExit(f"FAILED {cmd}\n{p.stdout}")
    return p.stdout


def add_note(path, text):
    t = open(path).read()
    head, sep, tail = t.partition("\n---\n")
    assert sep, path
    open(path, "w").write(head + sep + text.rstrip("\n") + "\n\n" + tail)


def main():
    kits = f"{L}/kits"
    if os.path.exists(kits):
        shutil.rmtree(kits)
    os.makedirs(kits)
    summary = []
    for s in SERIES:
        out = f"{kits}/{s['name']}"
        n = int(run(["git", "rev-list", "--count", f"{BASE}..{s['branch']}"]).strip())
        args = ["git", "-c", "user.name=faycalbaklouti", "-c", "user.email=uugzozefng@proton.me", "format-patch", "-q", "--no-signature", f"--subject-prefix={s['prefix']}",
                "--base", BASE, "-o", out, f"{BASE}..{s['branch']}"]
        if n > 1:
            args.insert(7, "--cover-letter")
        run(args)
        files = sorted(f for f in os.listdir(out) if f.endswith(".patch"))
        for f in files:
            m = re.match(r"(\d{4})-", f)
            idx = int(m.group(1))
            p = f"{out}/{f}"
            if idx == 0:
                t = open(p).read()
                t = t.replace("*** SUBJECT HERE ***", s["subject"])
                t = t.replace("*** BLURB HERE ***", s["blurb"].rstrip("\n") + "\n\n" + NOTE.rstrip("\n"))
                open(p, "w").write(t)
            else:
                note = textwrap.fill(s["tests"][idx], 72) + "\n"
                if n == 1:
                    note = NOTE + "\n" + note
                add_note(p, note)
        patches = [f"{out}/{f}" for f in files if not f.startswith("0000-")]
        cp = run(["perl", "scripts/checkpatch.pl", "--strict", "--no-signoff", *patches], check=False)
        open(f"{out}/checkpatch.log", "w").write(cp)
        # git am onto a clean detached base
        tmp = f"{L}/am-tmp"
        run(["git", "worktree", "remove", "--force", tmp], check=False)
        run(["git", "worktree", "add", "-q", "--detach", tmp, BASE])
        am = run(["git", "am", "-q", *patches], cwd=tmp, check=False)
        diff = run(["git", "diff", "--stat", s["branch"]], cwd=tmp, check=False)
        open(f"{out}/git-am.log", "w").write(f"$ git am (onto {BASE})\n{am}\n$ git diff --stat {s['branch']} (expected empty)\n{diff}")
        run(["git", "worktree", "remove", "--force", tmp])
        gm = run(["perl", "scripts/get_maintainer.pl", "--no-rolestats", "--no-git-fallback", *patches], check=False)
        gm_roles = run(["perl", "scripts/get_maintainer.pl", "--no-git-fallback", *patches], check=False)
        to, cc, dropped = [], [], []
        for line in gm_roles.splitlines():
            addr = line.split(" (")[0].strip()
            if "konrad.wilk@oracle.com" in addr or not addr:
                continue
            if any(d in addr for d in DEFUNCT):
                dropped.append(addr)
                continue
            (to if ("maintainer" in line and "list" not in line) else cc).append(addr)
        open(f"{out}/recipients.txt", "w").write(
            "# scripts/get_maintainer.pl --no-git-fallback (konrad.wilk@oracle.com dropped: bounces)\n"
            + "To: " + ", ".join(to) + "\nCc: " + ", ".join(cc)
            + "\n\n# dropped, addresses of former employers that no longer work:\n# " + ", ".join(dropped)
            + "\n\n# raw output\n" + gm_roles)
        tot = re.findall(r"total: (\d+) errors, (\d+) warnings, (\d+) checks", cp)
        summary.append(f"{s['name']}: {len(patches)} patch(es), checkpatch {tot}, am: {'clean' if not am.strip() and not diff.strip() else 'CHECK'}")
    open(f"{kits}/KITS.txt", "w").write("\n".join(summary) + "\n")
    print("\n".join(summary))


if __name__ == "__main__":
    main()
