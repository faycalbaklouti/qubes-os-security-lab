
import subprocess, re, collections, sys
X='/srv/lanes/EXP-U56/src/xen'
built = set(l.strip() for l in open('/srv/lanes/EXP-U56/src/built-src-4.22.0.txt'))
scope_re = re.compile(r'^xen/(arch/x86/(hvm/|x86_emulate/|msr\.c|cpuid\.c|cpu-policy\.c|traps\.c|traps-setup\.c|pv/|mm/|mm\.c|domain\.c|domctl\.c|physdev\.c|xstate\.c|i387\.c|spec_ctrl\.c|hypercall\.c|irq\.c|time\.c|x86_64/(entry|entry-fred)\.S|x86_64/mm\.c|x86_64/domain\.c|emul-i8254\.c|cpu/|vm_event\.c|monitor\.c|pci\.c|usercopy\.c|lib/)|common/(?!efi/|device-tree/|libfdt/)|drivers/(passthrough|vpci|pci|char/console\.c))')
files = [f for f in sorted(built) if scope_re.match(f)]
extra = ['xen/arch/x86/x86_emulate/x86_emulate.c','xen/arch/x86/x86_emulate/private.h','xen/arch/x86/x86_emulate/x86_emulate.h']
files += [e for e in extra if e not in files]
out = collections.OrderedDict()
for f in files:
    d = subprocess.run(['git','-C',X,'diff','-U0','--no-color','RELEASE-4.19.6','RELEASE-4.22.0','--',f],capture_output=True,text=True).stdout
    cur=None
    for line in d.splitlines():
        m = re.match(r'^@@ -\d+(?:,\d+)? \+(\d+)(?:,\d+)? @@ ?(.*)$', line)
        if m:
            fn = m.group(2).strip()
            mm = re.search(r'([A-Za-z_][A-Za-z0-9_]*)\s*\(', fn)
            cur = (f, mm.group(1) if mm else (fn[:40] or '<top>'))
            out.setdefault(cur,[0,0])
            continue
        if cur and line.startswith('+') and not line.startswith('+++'): out[cur][0]+=1
        if cur and line.startswith('-') and not line.startswith('---'): out[cur][1]+=1
with open('/srv/lanes/EXP-U56/src/logs/changed-functions.tsv','w') as fh:
    for (f,fn),(a,r) in out.items():
        fh.write(f'{f}\t{fn}\t{a}\t{r}\n')
byfile = collections.Counter()
for (f,fn),(a,r) in out.items(): byfile[f]+=1
print(len(files),'files', len(out),'function-hunks')

