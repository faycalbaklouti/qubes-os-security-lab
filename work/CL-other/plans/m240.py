TARGET = ('mirage/qubes-mirage-firewall', 240)
CACHE = '/tmp/opencode/CL-other/items/mirage__qubes-mirage-firewall__240.md'
def transform(b, h):
    old = 'Not yet built with the full Mirage opam toolchain.'
    assert b.count(old) == 1
    return b.replace(old, "Update (12 Dec): the fix is in #241, built with the project's Dockerfile and tested end to end on "
                     'Qubes OS 4.3.2 (the same five NAT source ports after every boot of `main`, different ones with the fix).', 1)
