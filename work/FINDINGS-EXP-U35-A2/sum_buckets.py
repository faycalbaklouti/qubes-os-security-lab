import collections
import re
import sys

for path in sys.argv[1:]:
    classes = collections.Counter()
    for line in open(path):
        m = re.match(r"\s*(\d+)\s+(\S.*)", line)
        if not m:
            continue
        n, sig = int(m.group(1)), m.group(2)
        if "asan-oom" in sig:
            key = "out-of-memory " + sig.rsplit(":", 1)[-1]
        elif "GUEST_HANDLE" in sig:
            key = "todo GUEST_HANDLE"
        elif "common.rs:158" in sig:
            key = "empty ring"
        else:
            key = sig[:70]
        classes[key] += n
    print(path, sum(classes.values()))
    for key, n in classes.most_common():
        print(f"  {n:5d} {key}")
