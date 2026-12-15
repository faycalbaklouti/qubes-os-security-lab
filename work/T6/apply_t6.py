#!/usr/bin/env python3
"""Lane T6: apply section-3 bookkeeping to the tracker checkout (run on AWS)."""
import glob
import os
import shutil

T = "/srv/qubes-lab/tracker"
SRC = "/srv/qubes-lab/runs/completion-20261212/T6/not-sent-accounting-2026-12-12.md"
DOC = "docs/not-sent-accounting-2026-12-12.md"
shutil.copy(SRC, os.path.join(T, DOC))

# Manifest rows
m = os.path.join(T, "docs/audit-completion-and-submission-manifest-2026-12-11.md")
s = open(m, encoding="utf-8").read()
L = "not-sent-accounting-2026-12-12.md"
rows = {
    "| `qubes-anaconda-addon` (1) | Pending. |":
    "| `qubes-anaconda-addon` (1) | Corrected 12 Dec: not sent yet. Initial setup ignores unticking \"Automatically accept USB keyboard\" (still on `main`); only unit tests exist. Worth an issue and PR after a nested-VM installer run shows the `sys-usb` keyboard policy before and after ([status](" + L + "#3-e-qubes-anaconda-addon)). |",
    "| `qubes-gui-agent-xen-hvm-stubdom` (4) | Pending. |":
    "| `qubes-gui-agent-xen-hvm-stubdom` (4) | Corrected 12 Dec: not sent. Contained to the qube's own stubdomain; the surface release was fixed on `main` by Qubes (`e859d11`, `766724f`); the legacy-branch file (`33`) is end of life. Only the viewer-disconnect fix (full-tcb `17`) would justify a PR, after a bare-metal run shows the HVM qube dying on stock ([status](" + L + "#3-c-qubes-stubdomain-repositories)). |",
    "| `qubes-vmm-xen-stubdom-linux` (4) | Pending. |":
    "| `qubes-vmm-xen-stubdom-linux` (4) | Corrected 12 Dec: not sent. `vchan-socket-proxy` and `init` read only dom0's trusted QMP socket and `dm-argv`; the log rate limit (`22`) stays in the stubdomain. Only the `Patch0005` config write-back fix would justify a PR, after a passthrough run shows a wrong value written on stock ([status](" + L + "#3-c-qubes-stubdomain-repositories)). |",
}
for a, b in rows.items():
    assert s.count(a) == 1, a
    s = s.replace(a, b)

xen_row_start = "| `xen.git/qubes-vmm-xen` (38) |"
i = s.index(xen_row_start)
j = s.index("\n", i)
new_rows = (
    "\n| Linux Xen drivers (`linux-kernel/11331b`, `c`, `e`, `f`, `g`; `p2-linux-618/0006`–`0013`; `s3/S3-05-K3`) | Corrected 12 Dec: `11331e`, `p2/0009`, `p2/0010` and `p2/0013` are in end-to-end tests on bare metal and go out only if those runs confirm them. The rest is not sent: same-domain only (`11331b`, `11331c`), not used by Qubes (`11331g`), needs a compromised stubdomain or a real AER event (`11331f`, `p2/0007`, `p2/0008`), dropped by review (`p2/0011`, `p2/0012`), fixed upstream (`p2/0006`), or a Qubes-only suspend patch with no reproducer (`S3-05-K3`). Roger Pau Monné declined on 11 Dec to carry our anonymous blkback RFC under his name ([status](" + L + "#3-a-linux-kernel-xen-drivers)). |"
    "\n| QEMU (`p3-qemu-902/0001`–`0020`, `s2-qemu-stubdom/01c`, `03`, `04`) | Corrected 12 Dec: not sent, for the same reason as `kit-05`: QEMU's `docs/devel/llm-usage.rst` requires human-written mail and a real-name DCO. Most files backport fixes upstream QEMU already has to the QEMU 9.0.2 of R4.3 stubdomains; `01c` is already fixed on Qubes `main`; `p3/0004` is Qubes-only and follows the stubdomain rows ([status](" + L + "#3-b-qemu)). |"
    "\n| Xen `h10-02`, `m2-04`, `11327b` | Corrected 12 Dec: `h10-02` not sent, no impact demonstrated (advisory 22). `11327b` is covered by the `libxenvchan` RFC of 11 Dec. `m2-04` not sent: the `EAGAIN` path reads libxl's own socket in dom0, and the reconnect-marker part is Qubes patch `0607`, where the stubdomain is already the QMP peer ([status](" + L + "#3-d-xen)). |"
)
s = s[:j] + new_rows + s[j:]
open(m, "w", encoding="utf-8").write(s)

# One pointer per advisory, before its first "## " heading.
notes = {
    "03": "3-e-qubes-anaconda-addon", "09": "3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission",
    "10": "3-a-linux-kernel-xen-drivers", "22": "3-d-xen", "31": "3-d-xen", "46": "3-b-qemu",
}
for n in ["11", "12", "15", "16", "23", "25", "36"]:
    notes[n] = notes["09"]
for n, anchor in sorted(notes.items()):
    f = glob.glob(os.path.join(T, "advisories/02-outside-threat-model-worth-fixing", n + "-*.md"))
    assert len(f) == 1, n
    f = f[0]
    t = open(f, encoding="utf-8").read()
    line = ("> **Corrected 12 Dec: upstream status per patch.** Which fixes on this page went upstream, which are in "
            "end-to-end tests, and why the others were not sent: [unsent patches, 12 Dec](../../docs/" + L + "#" + anchor + ").\n\n")
    if "unsent patches, 12 Dec" in t:
        continue
    k = t.find("\n## ")
    assert k > 0, f
    t = t[:k + 1] + line + t[k + 1:]
    open(f, "w", encoding="utf-8").write(t)
print("ok")
