
import os, sys, xml.etree.ElementTree as ET
def load(p):
    res = {}
    for tc in ET.parse(p).getroot().iter("testcase"):
        key = tc.get("classname") + "::" + tc.get("name")
        st = "passed"
        for child in tc:
            if child.tag in ("failure", "error"):
                st = "failed" if child.tag == "failure" else "error"
                break
            if child.tag == "skipped":
                st = "skipped"
        # a test can appear several times (subtests); keep the worst outcome
        order = {"passed": 0, "skipped": 1, "failed": 2, "error": 3}
        if key not in res or order[st] > order[res[key]]:
            res[key] = st
    return res
up, br = load(sys.argv[1]), load(sys.argv[2])
bad = ("failed", "error")
from collections import Counter
print("origin/main:", os.path.basename(sys.argv[1]), dict(Counter(up.values())), "tests:", len(up))
print("branch:     ", os.path.basename(sys.argv[2]), dict(Counter(br.values())), "tests:", len(br))
only_branch = sorted(k for k, v in br.items() if v in bad and up.get(k) not in bad)
only_up = sorted(k for k, v in up.items() if v in bad and br.get(k) not in bad)
both = sorted(k for k, v in br.items() if v in bad and up.get(k) in bad)
new_tests = sorted(k for k in br if k not in up)
gone = sorted(k for k in up if k not in br)
print("FAILING ONLY ON BRANCH (%d):" % len(only_branch)); [print("  " + k) for k in only_branch]
print("failing only on origin/main (%d):" % len(only_up)); [print("  " + k) for k in only_up]
print("failing on both (%d, pre-existing / environment):" % len(both)); [print("  " + k) for k in both]
print("tests only on branch (%d):" % len(new_tests)); [print("  %s -> %s" % (k, br[k])) for k in new_tests]
print("tests missing on branch (%d):" % len(gone)); [print("  " + k) for k in gone]

