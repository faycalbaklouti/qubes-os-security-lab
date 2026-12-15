TARGET = ('QubesOS/qubes-app-linux-pdf-converter', 67)
CACHE = '/tmp/opencode/CL-other/items/QubesOS__qubes-app-linux-pdf-converter__67.md'
EX = '''Case 1 (`qvm-convert-pdf /tmp/doc.pdf`), verbatim from the traces below:

```text
# main 7ea66b6
error: doc.pdf: [Errno 18] Invalid cross-device link: '/tmp/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'
Total Sanitized Files:  0/1
exit code: 1
# this branch
Total Sanitized Files:  1/1
exit code: 0
-- ~/QubesUntrustedPDFs:
doc.pdf
```

'''
def transform(b, h):
    anchor = 'The new `TC_Archive` test fails on main'
    assert b.count(anchor) == 1
    for l in ["error: doc.pdf: [Errno 18] Invalid cross-device link: '/tmp/doc.pdf' -> '/home/user/QubesUntrustedPDFs/doc.pdf'", 'Total Sanitized Files:  1/1']:
        assert l in b
    return b.replace(anchor, EX + anchor, 1)
