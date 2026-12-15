import re,sys
for f in sys.argv[1:]:
    b=open(f).read()
    print('#####',f,len(b))
    pos=0
    for m in re.finditer(r'<details>(.*?)</details>',b,re.S):
        print(b[pos:m.start()].rstrip())
        inner=m.group(1)
        s=re.search(r'<summary>(.*?)</summary>',inner,re.S)
        print(f'   [DETAILS {len(inner)}B: {s.group(1).strip() if s else "?"}]')
        pos=m.end()
    print(b[pos:].rstrip())
