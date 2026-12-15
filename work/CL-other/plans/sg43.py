TARGET = ('QubesOS/qubes-app-linux-split-gpg2', 43)
CACHE = '/tmp/opencode/CL-other/items/QubesOS__qubes-app-linux-split-gpg2__43.md'
def transform(b, h):
    i = b.index('\n- Live Qubes OS 4.3.2 cross-VM `qrexec`')
    j = b.index('\n', i + 1)
    b = b[:i] + b[j:]
    i = b.index('<details><summary>Test scripts')
    j = b.index('</details>', i) + len('</details>')
    blk = b[i:j]
    b = b[:i] + b[j:].lstrip('\n')
    k = b.rindex('Written with AI assistance.')
    return b[:k].rstrip('\n') + '\n\n' + blk + '\n\n' + b[k:]

_t0 = transform
def transform(b, h):
    b = _t0(b, h)
    old = 'On `main`, `SETKEY <[S]>` + `PKDECRYPT`'
    assert b.count(old) == 1
    b = b.replace(old, 'On `main`, with the signing prompt denied (`gpg --detach-sign` exits 2), `SETKEY <[S]>` + `PKDECRYPT`', 1)
    anchor = '\n\n\nFull traces of the end-to-end runs'
    assert b.count(anchor) == 1
    ex = ('\n\nKey lines from the traces below (`main`, then this change):\n\n```text\n'
          'RESULT A: PKDECRYPT returned 257 bytes; pow(result, e, n) == PKCS#1 v1.5 SHA-256 encoding of an unapproved message: True -> valid RSA signature by the [S] subkey without a PKSIGN prompt\n'
          'RESULT C: signed with the [E] subkey\n'
          'RESULT A: SETKEY on the [S] subkey refused: ERR 67108989 Wrong key usage <GPG Agent>\n'
          'RESULT C: SIGKEY on the [E] subkey refused: ERR 67108989 Wrong key usage <GPG Agent>\n```')
    return b.replace(anchor, ex + anchor, 1)
