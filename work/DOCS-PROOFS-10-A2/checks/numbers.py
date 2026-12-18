import re
import subprocess
import sys
from collections import Counter

BASE = "c0a633427556545c632c1a8999a2c9b04116a8a0"
T = "/srv/lanes/DOCS-PROOFS-10-A2/tracker"
NUM = re.compile(r"(?<![\w.])\d+(?:[.,:]\d+)*(?![\w])")


def numbers(text):
    return Counter(NUM.findall(text))


for p in sys.argv[1:]:
    old = subprocess.run(["git", "-C", T, "show", f"{BASE}:{p}"], capture_output=True, text=True, check=True).stdout
    new = open(f"{T}/{p}").read()
    a, b = numbers(old), numbers(new)
    gone = sorted(set(a) - set(b))
    added = sorted(set(b) - set(a))
    print(f"== {p.split('/')[1]}: gone {gone} | added {added}")
