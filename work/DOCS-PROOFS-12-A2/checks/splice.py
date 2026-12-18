#!/usr/bin/env python3
import re
import subprocess
import sys

T, f = sys.argv[1], sys.argv[2]
base = subprocess.run(["git", "-C", T, "show", "HEAD:" + f], capture_output=True, text=True, check=True).stdout
path = T + "/" + f
new = open(path).read()

models = re.findall(r"<!-- models: [^>]+-->.*?<!-- /models: [^>]+-->", base, re.S)
fences = [m.group(0) for m in re.finditer(r"^(```|~~~)[^\n]*\n.*?^\1[ \t]*$", base, re.S | re.M)]
ifences = [m.group(0) for m in re.finditer(r"^([ \t]+)(```|~~~)[^\n]*\n.*?^\1\2[ \t]*$", base, re.S | re.M)]


def pick(kind, items, n):
    if n >= len(items):
        sys.exit("%s: no %s %d in base (has %d)" % (f, kind, n, len(items)))
    return items[n]


new = re.sub(r"^@@MODELS@@$", lambda m: pick("models section", models, 0), new, flags=re.M)
new = re.sub(r"^@@FENCE (\d+)@@$", lambda m: pick("fence", fences, int(m.group(1))), new, flags=re.M)
new = re.sub(r"^@@IFENCE (\d+)@@$", lambda m: pick("indented fence", ifences, int(m.group(1))), new, flags=re.M)
left = re.findall(r"@@[A-Z]+[^@]*@@", new)
if left:
    sys.exit("%s: unresolved placeholders %s" % (f, left))
open(path, "w").write(new)
print("%s: %d models, %d fences, %d indented fences in base; spliced" % (f, len(models), len(fences), len(ifences)))
