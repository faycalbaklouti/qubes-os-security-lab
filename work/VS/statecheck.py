import re,subprocess,os,sys
os.chdir('/srv/qubes-lab/tracker')
rows=[l.rstrip('\n').split('\t') for l in open(sys.argv[1])]
files=subprocess.run(['git','ls-files','*.md'],capture_output=True,text=True).stdout.split()
files=[f for f in files if not f.startswith('ops/') and '/raw/' not in f]
text={f:open(f,encoding='utf-8',errors='replace').read() for f in files}
for repo,num,kind,state,reason,title in rows:
    short=repo.split('/')[1]
    if short=='qubes-issues': pat=rf'(qubes-issues#{num}\b|issues/{num}\b|`#{num}`|\[#{num}\])'
    else: pat=rf'({re.escape(short)}#{num}\b|{re.escape(short)}/(pull|issues)/{num}\b)'
    hits=0; bad=[]
    for f,t in text.items():
        for m in re.finditer(pat,t):
            hits+=1
            win=t[m.end():m.end()+90]
            lab=re.match(r'[^\n]{0,60}?\(?(open|merged|closed)\b',win, re.I)
            if lab:
                l=lab.group(1).lower()
                ok=(l==state) or (l=='closed' and state=='merged')
                if not ok: bad.append(f"{f}: …{t[max(0,m.start()-60):m.end()+90]!r}")
    if hits==0: print(f"UNTRACKED {repo}#{num} {kind} {state} {reason} | {title[:80]}")
    for b in bad[:4]: print(f"MISMATCH {repo}#{num} actual={state}: {b[:330]}")
