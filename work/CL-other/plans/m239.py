TARGET = ('mirage/qubes-mirage-firewall', 239)
CACHE = '/tmp/opencode/CL-other/items/mirage__qubes-mirage-firewall__239.md'
def transform(b, h):
    a = 'when picking a DNS source port.\n'
    assert b.count(a) == 1
    b = b.replace(a, a + '\nUpdate (12 Dec): item 2 (unresolved drop rules) is fixed in #242, tested end to end on Qubes OS 4.3.2. '
                  'Items 1 and 3 need larger changes and are not in that PR.\n', 1)
    old = '; not booted against a live OpenBSD HVM.'
    assert b.count(old) == 1
    b = b.replace(old, '. The bare-metal runs below came later. In the first one, a real OpenBSD 7.6 HVM gateway was used with '
                  'the patched firewall only: Mirage resolved the blocked name through OpenBSD\'s `unbound`, sent 0 of 5 packets '
                  'to the blocked address and forwarded 3 of 3 to the allowed one. The stock firewall was not run against that '
                  'gateway; its fail-open on an unresolved drop rule is in the second trace, which uses an HVM qube standing in '
                  'for OpenBSD.', 1)
    s_old = '<summary>Bare-metal Qubes OS 4.3.2: OpenBSD 7.6 HVM gateway with stock and patched firewall</summary>'
    assert b.count(s_old) == 1
    b = b.replace(s_old, '<summary>Bare-metal Qubes OS 4.3.2: real OpenBSD 7.6 HVM gateway, patched firewall only</summary>', 1)
    return b
