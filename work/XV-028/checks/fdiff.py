
import csv,sys,difflib
base='/srv/lanes/xenwave'
def load(tree):
    rows={}
    with open(f'{base}/functions/{tree}/xen/arch/x86/hvm/emulate.c.tsv') as f:
        r=csv.reader(f,delimiter='\t')
        hdr=next(r)
        for row in r:
            rows.setdefault(row[0],[]).append((int(row[1]),int(row[2])))
    return rows
src={t:open(f'{base}/trees/{t}/xen/arch/x86/hvm/emulate.c').read().split('\n') for t in ('r43','r44')}
F={t:load(t) for t in ('r43','r44')}
for fn in ["hvmemul_do_io_addr","hvmemul_virtual_to_linear","hvmemul_phys_mmio_access","hvmemul_find_mmio_cache","linear_read","linear_write","hvmemul_linear_to_phys","hvmemul_rep_stos","hvmemul_read_cr","hvmemul_cache_op","hvmemul_write_cache","hvmemul_acquire_page","hvmemul_cache_disable","hvmemul_linear_mmio_access"]:
    a=F['r43'].get(fn); b=F['r44'].get(fn)
    if not a or not b: print(fn,'MISSING',a,b); continue
    A=[l.strip() for l in src['r43'][a[0][0]-1:a[0][1]] if l.strip()]
    B=[l.strip() for l in src['r44'][b[0][0]-1:b[0][1]] if l.strip()]
    d=[x for x in difflib.unified_diff(A,B,lineterm='',n=0) if not x.startswith(('---','+++','@@'))]
    print(f"{fn}: r43 {a[0]} r44 {b[0]} difflines={len(d)}")
    for x in d[:12]: print('   ',x[:150])
