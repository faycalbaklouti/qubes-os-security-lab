import re, subprocess, sys
ref, path = sys.argv[1], sys.argv[2]
names = sys.argv[3:]
src = subprocess.run(["git", "-C", "/srv/qubes-lab/repos/xen", "show", ref + ":" + path], capture_output=True, text=True, check=True).stdout.split("\n")
for name in names:
    pat = re.compile(r"^[A-Za-z_].*\b" + re.escape(name) + r"\s*\(")
    found = False
    for i, l in enumerate(src):
        if not pat.match(l) or l.rstrip().endswith(";"):
            continue
        j = i
        while j < len(src) and not src[j].startswith("{"):
            if src[j].rstrip().endswith(";") and j > i:
                break
            j += 1
        if j >= len(src) or not src[j].startswith("{"):
            continue
        k = j
        while k < len(src) and not src[k].startswith("}"):
            k += 1
        print("@@ %s %s:%d-%d" % (name, path, i + 1, k + 1))
        for n in range(i, k + 1):
            print("%d: %s" % (n + 1, src[n]))
        found = True
        break
    if not found:
        print("@@ %s NOT FOUND in %s" % (name, path))
