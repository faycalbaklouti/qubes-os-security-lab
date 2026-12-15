
import re, sys
P = "/srv/lanes/REV-193-MARMAREK-A2/proof/QubesOS__qubes-gui-daemon__193"
def grab(path, pats, cut=None):
    out = []
    for line in open(path, errors="replace"):
        line = line.rstrip("\n")
        if any(re.search(p, line) for p in pats):
            out.append(line if cut is None else line[:cut])
    return "\n".join(out)
t1 = ("# bare-metal Qubes OS 4.3.2 dom0; kit/t193a2.sh; per build: 5 minimized tries, 105 race tries\n"
      "# (15 for each wait of 0, 0.5, 1, 2, 3, 5 and 10 ms), 5 reuse tries; stock packages restored at the end\n" +
      grab(f"{P}/logs/run-a2-1.log", [r"^== 20", r"^   xfwm4-", r"^######## ", r"race delay_us=0 tries", r"^\[[\w-]+\] SUMMARY", r"rpm -V qubes-gui-daemon:", r"throwaway qube removed"]))
t3 = ("# Qubes OS 4.3.2 dom0 in a KVM virtual machine; kit/t193a2c.sh; xfwm4, then i3 4.25.1\n" +
      grab(f"{P}/logs/run-a2-3.log", [r"^== 20", r"^######## ", r"quick trial=0", r"race delay_us=0 tries", r"^\[[\w-]+\] SUMMARY", r"installed: i3", r"rpm -V qubes-gui-daemon:", r"throwaway qube removed"]))
t4 = ("# same virtual machine; kit/t193a2d.sh; the qube's own GUI agent, qubes-guid started by qvm-start-daemon\n" +
      grab(f"{P}/logs/run-a2-4.log", [r"^== 20", r"^######## ", r"qubes-guid started by qvm-start-daemon", r"^\[[\w-]+\] .* (PASS|FAIL) ", r"rpm -V qubes-gui-daemon:", r"throwaway qube removed"], cut=260))
tb = ("# Fedora 41 container; build/rpmb.sh and build/check.sh\n" +
      open(f"{P}/build/build-final.log").read().strip() + "\n" +
      grab(f"{P}/build/BUILT.txt", [r"^main ", r"^final "], cut=120) + "\n" +
      grab(f"{P}/build/black-final.log", [r"would be left unchanged"]))
src = open(sys.argv[1]).read()
for k, v in (("TRACE_A2_1", t1), ("TRACE_A2_3", t3), ("TRACE_A2_4", t4), ("TRACE_BUILD", tb)):
    src = src.replace(k, v)
open(sys.argv[2], "w").write(src)
print(len(src), "chars")
