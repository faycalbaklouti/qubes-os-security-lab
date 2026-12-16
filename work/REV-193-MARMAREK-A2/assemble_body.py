import re
import sys

P = "/srv/lanes/REV-193-MARMAREK-A2/proof-for-publish/QubesOS__qubes-gui-daemon__193"

KEEP = [r"^== 20", r"^######## ", r"^-- install", r"^   /usr/bin/qubes-guid sha256", r"^\[[\w-]+\] SUMMARY",
        r"^-- restore", r"^   rpm -V ", r"throwaway qube removed"]
VERDICT = r"^\[[\w-]+\] .* (PASS|FAIL) "


def lines(path):
    return [l.rstrip("\n") for l in open(path, errors="replace")]


def pick(src, pats, in_sections=(), skip=()):
    out, sec = [], ""
    for l in src:
        if l.startswith("######## "):
            sec = l[len("######## "):]
        if any(re.search(p, l) for p in skip):
            continue
        if any(re.search(p, l) for p in pats) or any(sec.split(" ")[0] in names and re.search(p, l)
                                                     for names, p in in_sections):
            out.append(re.sub(r" KSM run=\d+", "", l))
    return "\n".join(out)


run1 = ("# dom0 (bare metal), as root, in the kit folder: bash t193a2.sh\n"
        "# for each build, with the qube's GUI agent stopped and the test program in its place:\n"
        "#   python3 m193a2.py test-qube <domid> <build> shots 5 15 0,500,1000,2000,3000,5000,10000 logs/guid-<build>.log 5\n"
        "# stock again: python3 m193a2.py test-qube <domid> stock-again - 5 15 1000,3000 logs/guid-stock-again.log 0\n"
        "# the must-keep list did not start in this run (qvm-start-daemon skipped the qube); runs 4 and 5 cover it\n" +
        pick(lines(f"{P}/logs/run-1.log"), KEEP + [r"race delay_us=0 tries=15"],
             in_sections=[(("main", "final"), r"reuse trial=0 ")]))

run3 = ("# dom0 (KVM virtual machine), as root, in the kit folder: bash t193a2c.sh\n"
        "# main and this commit, test program: M193_TITLE=test-window python3 m193a2.py untrusted-test <domid> <build> shots-c 1 0 0 logs/guid-c-<build>.log 0 5\n"
        "#   then the qube's own GUI agent: python3 mk193.py untrusted-test <build> shots-c (on this commit it stopped at the first\n"
        "#   check: no xterm window in 20 s; runs 4 and 5 repeat the list)\n"
        "# main again: python3 m193a2.py untrusted-test <domid> main-again - 5 15 1000,3000 logs/guid-c-main-again.log 0 5\n"
        "# i3: python3 m193a2.py untrusted-test <domid> <build>-i3 - 0 15 0,500,1000,2000,3000,5000,10000 logs/guid-c-<build>-i3.log 0 0\n"
        "# the quick SUMMARY counts override-redirect windows on the root window, mapped or not; the trial lines show the state\n" +
        pick(lines(f"{P}/logs/run-3.log"), KEEP + [VERDICT, r"installed: i3", r"window manager now"],
             in_sections=[(("main", "final"), r"minimized trial=0 \[4-"), (("main",), r"quick trial=")],
             skip=[r"SUMMARY (race|minimized): .* 0/0$"]))

run4 = ("# dom0 (KVM virtual machine), as root, in the kit folder: VM=test-qube bash t193a2d.sh\n"
        "# for each build: qubes-guid started by qvm-start-daemon, then python3 mk193a2.py test-qube <build> shots-d\n" +
        pick(lines(f"{P}/logs/run-4.log"), KEEP + [r"GUI agent connected", VERDICT]))

run5 = ("# dom0 (KVM virtual machine), as root, in the kit folder: bash t193a2e.sh\n"
        "# for each build: qubes-guid started by qvm-start-daemon, then python3 mk193b.py test-qube <build> shots-e\n"
        "# at the end the qube's shutdown timed out; it was removed right after the run\n" +
        pick(lines(f"{P}/logs/run-5.log"), KEEP + [r"GUI agent connected", r"starting it once more",
                                                    r"orclient quick, 5 tries", VERDICT, r"qrexec connection timeout"]))

earlier_src = lines(f"{P}/logs/earlier/t193m.log")
start = next(i for i, l in enumerate(earlier_src) if l.startswith("######## main ("))
end = next(i for i in range(start + 1, len(earlier_src)) if earlier_src[i].startswith("######## "))
earlier = ("# dom0 on another bare-metal host, as root: bash t193m.sh; for main: python3 mk193.py gui-test main shots\n" +
           pick(earlier_src, [r"^== 20"]).split("\n")[0] + "\n" +
           pick(earlier_src[start:end], [r"^######## ", r"^-- install", r"^   /usr/bin/qubes-guid sha256", VERDICT]))

built = {l.split(" ")[0]: l for l in lines(f"{P}/build/BUILT.txt") if l.startswith(("main ", "final "))}
build = ("# Fedora 41 container with the build dependencies of the package spec; /w holds the qubes-gui-daemon checkout\n"
         "# (scripts: build/check.sh, build/rpmb.sh and build/check-rerun.sh in the proof)\n"
         "# build and lint of main and of this commit (the branch here is the commit before signing, tree 1310f3d9):\n" +
         "\n".join(l for l in lines(f"{P}/build/check-rerun.log") if not l.startswith("# "))
         .replace("podman run --rm -v /srv/build:/w:Z localhost/fedora41-gui-daemon-build ", "") + "\n"
         "# the RPMs installed in the test runs (branch final = 756687c8, the same tree as this commit):\n"
         "$ bash /w/rpmb.sh main rmmain\n" + built["main"] + "\n"
         "$ bash /w/rpmb.sh final rmfinal\n" + built["final"])

src = open(sys.argv[1]).read()
for k, v in (("TRACE_RUN1", run1), ("TRACE_RUN3", run3), ("TRACE_RUN4", run4), ("TRACE_RUN5", run5),
             ("TRACE_EARLIER", earlier), ("TRACE_BUILD", build)):
    if k not in src:
        sys.exit("missing placeholder " + k)
    src = src.replace(k, v)
open(sys.argv[2], "w").write(src)
print(len(src), "chars")
