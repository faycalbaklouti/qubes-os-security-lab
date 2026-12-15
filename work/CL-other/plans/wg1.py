TARGET = ('James333666999/qubes-core-wg', 1)
CACHE = '/tmp/opencode/CL-other/items/James333666999__qubes-core-wg__1.md'
def transform(b, h):
    old = "Happy to open a PR with the patch if you'd like."
    assert b.count(old) == 1
    return b.replace(old, 'The patch is also open as PR #2.', 1)
