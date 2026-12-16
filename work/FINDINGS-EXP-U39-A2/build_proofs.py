
import os, re, sys, shutil
S = "/srv/lanes/FINDINGS-EXP-U39-A2/src/pfp"
FW = "/srv/lanes/EXP-U39-XEN-FABLE/work"
TR = "/srv/lanes/FINDINGS-EXP-U39-A2/tracker/proofs"
SCRUB = [("TABLET_SEEN_BY_U39_NEXT","TABLET_SEEN_BY_NEXT_OWNER"),("u39-next","next-owner"),("u39tab","tab"),
 ("/srv/e2e/u39xf","<lab>"),("/root/u39xf","/root/lab"),("/tmp/u39xf-","/tmp/lab-"),("U39XF-PROBE","LAB-PROBE"),
 ("u39xf-dmprobe","dmprobe"),("u39xf","lab"),("u39cmd","probecmd"),("u39out","probeout"),("u39_maskall_leak","maskall_leak"),
 ("/root/u39/","/root/lab/"),("U39/src/","lab/src/"),("u39_","probe_"),("u39/","probe/"),("EXP-U39","audit")]
FORBID = re.compile(r"u39|U39|u55v|U55V|\baws[0-9]?\b|EXP-U|FINDINGS|lanes4|e2e1|perf[23]bm|<local-dispvm>|completion-2026|/srv/|/home/user|\bi-0[0-9a-f]{7,}")
IPV4 = re.compile(r"\b(?:[0-9]{1,3}\.){3}[0-9]{1,3}\b")
ALLOW_IP = {"10.0.2.2","127.0.0.1"}
m = []
def add(src, dst): m.append((src, dst))
V1="xenproject__xen__vtd-multi-msi-irte-overwrite"; V2="xenproject__xen__msi-mode-switch-mmio-ro"; V3="xenproject__xen__multi-msi-explicit-pirq-crash"
V45="xenproject__xen__pt-irq-msi-type-checks"; V6="xenproject__xen__quarantine-mfn0-wipe"; V7="xenproject__xen__msix-host-maskall-leak"; V8="xenproject__xen__h3-msix-desc-rcu-nested-vtd"
def traces(v, dstdir):
    for f in sorted(os.listdir(f"{S}/{v}/traces")): add(f"{S}/{v}/traces/{f}", f"{dstdir}/traces/{f}")
# 01
d=f"{TR}/{V1}"; traces(V1, f"{d}/source-builds"); add(f"{S}/{V1}/poc/dmprobe-main.c", f"{d}/source-builds/poc/dmprobe-main.c")
for a,b in [("run01-shipped","shipped-build"),("run01-fixall","test-build-all-seven"),("run01-reverted","reverted-build")]: add(f"{FW}/lablogs/{a}.log", f"{d}/shipped-hypervisor/logs/{b}.log")
SH_COMMON = ["dm-install.sh","restore-stubdom.sh","dmcmd.sh"]
for s in SH_COMMON+["run01.sh","dm01.py"]: add(f"{FW}/lab/{s}", f"{d}/shipped-hypervisor/scripts/{s}")
add(f"{FW}/poc/u39xf-dmprobe.c", f"{d}/shipped-hypervisor/poc/dmprobe.c")
# 02 (subfolder of the existing proof folder)
d=f"{TR}/xenproject__xen__msi-enable-breaks-msix-for-next-owner/write-protection-runs"; traces(V2, d); add(f"{S}/{V2}/poc/dmprobe-main.c", f"{d}/poc/dmprobe-main.c")
# 03
d=f"{TR}/{V3}"; traces(V3, f"{d}/source-builds"); add(f"{S}/{V3}/poc/dmprobe-main.c", f"{d}/source-builds/poc/dmprobe-main.c")
for a,b in [("dm03-shipped","shipped-build"),("dm03-fixall","test-build-all-seven"),("dm03-reverted","reverted-build")]: add(f"{FW}/lablogs/{a}.log", f"{d}/shipped-hypervisor/logs/{b}.log")
for s in SH_COMMON+["dm-run.sh"]: add(f"{FW}/lab/{s}", f"{d}/shipped-hypervisor/scripts/{s}")
add(f"{FW}/poc/u39xf-dmprobe.c", f"{d}/shipped-hypervisor/poc/dmprobe.c")
# 04 + 05
d=f"{TR}/{V45}"; traces(V45, f"{d}/source-builds"); add(f"{S}/{V45}/poc/dmprobe-main.c", f"{d}/source-builds/poc/dmprobe-main.c")
for a,b in [("dm04-shipped","04-shipped-build-sys-net"),("dm04u-shipped","04-shipped-build-sys-usb"),("dm04u-fixall","04-test-build-all-seven"),("dm04u-reverted","04-reverted-build"),
            ("dm05-shipped","05-shipped-build"),("dm05-fixall","05-test-build-all-seven"),("dm05-reverted","05-reverted-build")]: add(f"{FW}/lablogs/{a}.log", f"{d}/shipped-hypervisor/logs/{b}.log")
for s in SH_COMMON+["dm-run.sh"]: add(f"{FW}/lab/{s}", f"{d}/shipped-hypervisor/scripts/{s}")
add(f"{FW}/poc/u39xf-dmprobe.c", f"{d}/shipped-hypervisor/poc/dmprobe.c")
# 06
d=f"{TR}/{V6}"; traces(V6, d); add(f"{S}/{V6}/poc/run_vtd_c7.sh", f"{d}/poc/run_vtd_c7.sh")
# 07
d=f"{TR}/{V7}"; traces(V7, d); add(f"{S}/{V7}/poc/u39_maskall_leak.py", f"{d}/poc/maskall_leak.py")
# 08 (subfolder of the existing proof folder)
d=f"{TR}/xenproject__xen__msix-desc-free-race/first-stress-runs"; traces(V8, d)
for f in ["msix-race-main.c","h3-hammer-main.c"]: add(f"{S}/{V8}/poc/{f}", f"{d}/poc/{f}")
bad = 0; nfiles = 0; changed = {}
for src, dst in m:
    if os.path.exists(dst): print("EXISTS, not overwritten:", dst); bad += 1; continue
    txt = open(src, "rb").read().decode("utf-8", "surrogateescape")
    orig = txt
    for a, b in SCRUB:
        if a in txt: changed[a] = changed.get(a, 0) + txt.count(a); txt = txt.replace(a, b)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    open(dst, "wb").write(txt.encode("utf-8", "surrogateescape"))
    os.chmod(dst, 0o755 if dst.endswith((".sh",".py")) else 0o644)
    nfiles += 1
    for i, line in enumerate(txt.splitlines(), 1):
        if FORBID.search(line) or any(ip not in ALLOW_IP for ip in IPV4.findall(line)):
            bad += 1; print("FORBIDDEN", dst.replace(TR+"/",""), i, line[:160])
print("files written:", nfiles, "forbidden hits:", bad)
print("replacements:", changed)
