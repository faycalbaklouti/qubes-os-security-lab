TARGET = ('rust-vmm/rust-vmm', 221)
CACHE = '/tmp/opencode/CL-other/items/rust-vmm__rust-vmm__221.md'
def transform(b, h):
    old = 'Xen ioctls were mocked; not run on live Xen.'
    assert b.count(old) == 1
    return b.replace(old, old + ' Later, the same fixes on the Qubes fork (QubesOS/rust-vmm#1) were run against real grant pages '
                     'shared between two Xen 4.19.6 domains: the unfixed code crashed with `SIGSEGV`, the fixed code passed; '
                     'details and traces are in that PR.', 1)
