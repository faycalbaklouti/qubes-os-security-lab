
import os

base = "/srv/qubes-lab/runs/completion-20261212/EXP-U54-BSD-GUESTS-ver/work/qubes-bsd-guests"

print("=== 0031-qvhci non-qvhci.c hunks ===")
with open(os.path.join(base, "openbsd/kernel-patches/0031-qvhci-usb-host-controller.patch")) as f:
    txt = f.read()
parts = txt.split("\ndiff ")
print(parts[0])
for p in parts[1:]:
    hdr = p.splitlines()[0]
    if "qvhci.c" not in hdr:
        print("\ndiff " + p)

print("\n=== common/qrexec-bsd 0008 patch ===")
with open(os.path.join(base, "common/qrexec-bsd/series/qubes-core-qrexec/0008-agent-run-services-as-the-target-user-without-PAM-fi.patch")) as f:
    print(f.read())

print("\n=== gui-agent-bsd 0002 key files ===")
with open(os.path.join(base, "common/gui-agent-bsd/0002-bsd-OpenBSD-build-script-and-guest-side-files.patch")) as f:
    g = f.read()
for p in g.split("\ndiff --git "):
    hdr = p.splitlines()[0]
    if any(k in hdr for k in ["qubes-img-rgba.c", "qubes-desktop-run", "qubes.GetImageRGBA", "qubes.StartApp", "qubes.SelectFile", "qubes.SelectDirectory", "qubes.ShowInTerminal", "qubes.VMExecGUI", "qubes-run-xorg"]):
        print("==== " + hdr + " ====")
        print(p)

