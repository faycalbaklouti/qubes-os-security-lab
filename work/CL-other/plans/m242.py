TARGET = ('mirage/qubes-mirage-firewall', 242)
CACHE = '/tmp/opencode/CL-other/items/mirage__qubes-mirage-firewall__242.md'
SHA = 'be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2'
P = 'proofs/mirage__qubes-mirage-firewall__241-242/raw/'
CUT = '--- firewall console'

EXCERPT = '''What the netvm received from the firewall, verbatim from the traces below:

```text
# accept proto=udp specialtarget=dns, drop. Stock forwards the three non-DNS probes:
1797065158.128 vif511.0 UDP 10.137.0.4:54262 > 198.51.100.7:9999 payload=b'A-ext-9999'
1797065158.129 vif511.0 UDP 10.137.0.4:37580 > 198.51.100.7:53 payload=b'A-ext-53'
1797065160.132 vif511.0 UDP 10.137.0.4:30132 > 10.139.1.1:9999 payload=b'A-dns-9999'
# With this PR only the DNS queries to 10.139.1.1:53 and 10.139.1.2:53 leave the firewall.

# drop dsthost=evil.example (198.51.100.66), accept, DNS not answering. Stock forwards the SYNs:
1797065228.027 vif515.0 TCP 10.137.0.4:14816 > 198.51.100.66:80 flags=S
# With this PR only the DNS queries for evil.example leave the firewall.
```
'''


def transform(b, h):
    anchor = '\nWith default rules both kernels behave the same'
    assert anchor in b
    b = b.replace(anchor, '\n' + EXCERPT + anchor, 1)
    start = b.index('Full traces of the runs above')
    end = b.rindex('Written with AI assistance.')
    stock_links = ', '.join(f'[{lab}]({h.link(SHA, P + "out/" + d + "/run.txt")})' for lab, d in
                            [('DNS answering', 'B-dnsok-stock'), ('default rules', 'C-normal-stock')])
    blocks = [
        h.block('#238: <code>accept proto=udp specialtarget=dns</code>, <code>drop</code>; stock, then this PR',
                [h.part(SHA, P + 'out/A-238-stock/run.txt', CUT), h.part(SHA, P + 'out/A-238-patched/run.txt', CUT)]),
        h.block('#239: <code>drop dsthost=evil.example</code>, <code>accept</code>, DNS not answering; stock, then this PR',
                [h.part(SHA, P + 'out/B-dnsdown-stock/run.txt', CUT), h.part(SHA, P + 'out/B-dnsdown-242/run.txt', CUT)]),
        h.block('Regression runs with this PR: DNS answering, <code>accept dsthost=good.example</code>, default rules, live rule change',
                [h.part(SHA, P + 'out/B-dnsok-242/run.txt', CUT),
                 h.part(SHA, P + 'out/E-acceptdsthost-dnsdown-242/run.txt', CUT),
                 h.part(SHA, P + 'out/E-acceptdsthost-dnsok-242/run.txt', CUT),
                 h.part(SHA, P + 'out/C-normal-242/run.txt', CUT),
                 h.part(SHA, P + 'out/C-normal-242/reload.txt')]),
        h.block('Versions and kernel hashes', [h.part(SHA, P + 'versions.txt')]),
    ]
    sec = ('Full traces of the runs above (verbatim; only lab host names removed):\n\n'
           'Firewall console output and packet captures are in the linked files. '
           f'The stock runs with the same regression cases: {stock_links}.\n\n' + '\n'.join(blocks) + '\n')
    return b[:start] + sec + b[end:]
