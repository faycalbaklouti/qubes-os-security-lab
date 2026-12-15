TARGET = ('mirage/qubes-mirage-firewall', 241)
CACHE = '/tmp/opencode/CL-other/items/mirage__qubes-mirage-firewall__241.md'
SHA = 'be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2'
P = 'proofs/mirage__qubes-mirage-firewall__241-242/raw/'
CUT = '--- firewall console'


def transform(b, h):
    start = b.index('Full traces of the runs above')
    end = b.rindex('Written with AI assistance.')
    blocks = [
        h.block('<code>main</code>: boot 1, then boot 2 (same source ports)',
                [h.part(SHA, P + 'out/D-stock-boot1/run.txt', CUT), h.part(SHA, P + 'out/D-stock-boot2/run.txt', CUT)]),
        h.block('This PR: boot 1, boot 2, then a live rule change with <code>qvm-firewall</code>',
                [h.part(SHA, P + 'out/D-241-boot1/run.txt', CUT), h.part(SHA, P + 'out/D-241-boot2/run.txt', CUT),
                 h.part(SHA, P + 'out/D-241-boot2/reload.txt')]),
        h.block('Versions and kernel hashes', [h.part(SHA, P + 'versions.txt')]),
    ]
    sec = ('Full traces of the runs above (verbatim; only lab host names removed):\n\n'
           'The NAT source ports in the table are the first five ports in each capture below. '
           'Firewall console output and packet captures are in the linked files.\n\n' + '\n'.join(blocks) + '\n')
    return b[:start] + sec + b[end:]
