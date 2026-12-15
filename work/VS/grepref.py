import re,subprocess,sys,os
os.chdir('/srv/qubes-lab/tracker')
refs=sys.argv[1:]
for ref in refs:
    repo,num=ref.split('#')
    short=repo.split('/')[1]
    if short=='qubes-issues':
        pats=[f'issues/{num}\\b',f'#{num}\\b']
    else:
        pats=[f'{short}#{num}\\b',f'{short}/(pull|issues)/{num}\\b']
    pat='|'.join(pats)
    r=subprocess.run(['git','grep','-n','-E',pat,'--','.',':!ops',':!proofs/*/raw'],capture_output=True,text=True).stdout.splitlines()
    files=sorted(set(l.split(':')[0] for l in r))
    print(f'== {ref}: {len(r)} hits in {len(files)} files')
    stat=[l for l in r if re.search(r'(?i)merged|closed|declin|not.planned|approved|answered|replied',l)]
    for l in (stat or r)[:3]:
        f,ln,txt=l.split(':',2)
        m=re.search(pat,txt); i=m.start() if m else 0
        print('  ',f,ln,txt[max(0,i-150):i+200].replace('\n',' '))
