import re,subprocess,sys
T='/srv/qubes-lab/tracker'; C='cc1506dfa32a3022668034cbbebe7fe867d9a022'; P='proofs/QubesOS__qubes-manager__issue-10996'
def show(p): return subprocess.run(['git','-C',T,'show',f'{C}:{P}/{p}'],capture_output=True,text=True,errors='replace').stdout
names=['run-10996-before.log','10996-before-terminal.log','run-10996-after.log','10996-after-terminal.log','regress-10996.log','A-tests-only-on-main.log','baseline-main.log','A-full-suite.log']
lines=set()
for n in names:
    s=show('logs/'+n); print(n,len(s)); lines|=set(l.rstrip() for l in s.splitlines())
body=open(sys.argv[1]).read()
folds=re.findall(r'```\n(.*?)\n```',body,re.S)
sub={'<qube-a>':'e2e-if3-a','<qube-b>':'e2e-if3-b','<qube-c>':'e2e-if3-c','<qube-d>':'e2e-if3.dot'}
print('folds',len(folds)); miss=[]
for fo in folds:
    for l in fo.splitlines():
        if l in ('...','(empty)') or l.startswith('$ '): continue
        c=l
        for k,v in sub.items(): c=c.replace(k,v)
        if c.rstrip() not in lines: miss.append(l)
print('unmatched (not log lines):'); [print('   ',m) for m in miss]
r=show('README.md'); sh=show('scripts/in-ctr-test.sh')
print('script has pytest cmd:', 'xvfb-run -a python3 -m pytest -p no:cacheprovider -vv' in sh, '| run-tests:', 'xvfb-run -a ./run-tests.sh' in sh)
for k in ['4.3.2','virtual machine','4.3.25-1','scripted','memory','libxl','unit test','rename','shut','single','422 passed','424 passed','status 134','63ea5bd']:
    print(repr(k), k.lower() in r.lower())
print('----README----'); print(r)
