#!/usr/bin/env python3
import sys

p = sys.argv[1]
s = open(p).read()
old = 'if [ "${PAM_SERVICE:-}" = "su" ]; then\n'
assert s.count(old) == 1, s
open(p, "w").write(s.replace(old, 'if [ "${PAM_SERVICE:-}" = "su" ] || [ "${PAM_SERVICE:-}" = "su-l" ]; then\n'))
