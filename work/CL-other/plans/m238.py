TARGET = ('mirage/qubes-mirage-firewall', 238)
CACHE = '/tmp/opencode/CL-other/items/mirage__qubes-mirage-firewall__238.md'
def transform(b, h):
    a = 'rather than dropped.\n'
    assert b.count(a) == 1
    upd = ('\nUpdate (12 Dec): item 1 is fixed in #242, tested end to end on Qubes OS 4.3.2. Item 2 is not a bug and is not in that PR: '
           'since 87df5bd ("Read firewall rules from QubesDB"), traffic to another client qube is checked against the sending '
           "qube's own firewall rules on purpose, instead of being dropped by a fixed rule.\n")
    return b.replace(a, a + upd, 1)
