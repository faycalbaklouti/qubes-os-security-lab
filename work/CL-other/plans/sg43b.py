TARGET = ('QubesOS/qubes-app-linux-split-gpg2', 43)
CACHE = '/tmp/opencode/CL-other/items/QubesOS__qubes-app-linux-split-gpg2__43.md'
def transform(b, h):
    old = '`pylint` (10.00/10).\nFixes QubesOS/qubes-issues#11366'
    assert b.count(old) == 1
    return b.replace(old, '`pylint` (10.00/10).\n\nFixes QubesOS/qubes-issues#11366', 1)
