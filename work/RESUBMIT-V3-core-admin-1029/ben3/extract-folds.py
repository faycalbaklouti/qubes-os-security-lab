
import re
log = open("/srv/lanes/RESUBMIT-V3-core-admin-1029/ben3/proof/QubesOS__qubes-core-admin__netvm-detach-failure/logs/live/run-g.log").read().splitlines()
names = [("e2e-r1044t-neta","net-a"),("e2e-r1044t-netb","net-b"),("e2e-r1044t-netc","net-c"),("e2e-r1044t-q1","qube-1"),("e2e-r1044t-q2","qube-2"),("e2e-r1044t-q3","qube-3")]
def m(s):
    for a,b in names: s = s.replace(a,b)
    return s
def block(arm):
    i = next(k for k,l in enumerate(log) if l.startswith("### ") and (arm + " failing change: qubes-prefs") in l)
    out = ["$ qubes-prefs default_netvm net-b"]
    j = i + 1
    while not log[j].startswith("--- " + arm + " after "):
        l = log[j]
        if l.startswith("  | "): out.append(l[4:])
        elif l.strip().startswith("exit code"): out.append(l.strip())
        elif l.startswith("  j WARNING") or l.startswith("  j ERROR") or l.startswith("  j libvirt.libvirtError"): out.append(l[4:])
        j += 1
    j += 1
    while log[j].strip() and not log[j].startswith("  ping") and not log[j].startswith("--- "):
        l = log[j]
        if l.startswith("default_netvm") or l.startswith("domids") or "qube-2" not in m(l) or True:
            out.append(l.strip() if l.startswith("  ") else l)
        j += 1
    while j < len(log) and log[j].startswith("  ping"):
        out.append(log[j].strip()); j += 1
    return "\n".join(m(x) for x in out)
for arm in ("stock", "draft", "revision"):
    print("#####", arm); print(block(arm))
