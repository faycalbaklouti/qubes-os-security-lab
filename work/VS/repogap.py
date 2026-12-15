import json,re,glob,os,csv
os.chdir('/srv/qubes-lab/tracker')
L='/srv/qubes-lab/runs/completion-20261212/VS'
cnt=json.load(open(f'{L}/adv_artifact_counts.json'))
arts=json.load(open(f'{L}/gh_audit.json'))
artrepos={r['repo'].split('/')[1].lower() for r in arts}
man=open('docs/audit-completion-and-submission-manifest-2026-12-11.md').read().lower()
ledger=set(re.findall(r'^\| `([^`]+)`',man.split('## not sent upstream, and why')[1].split('\n## ')[0],re.M))
for a in sorted(glob.glob('advisories/0[23]-*/*.md')):
    if a.endswith('README.md'): continue
    fold=a.split('/')[1][:2]; aid=f"{fold}/{os.path.basename(a).split('-')[0]}"
    if cnt.get(aid,1)!=0: continue
    t=open(a).read()
    # patch file paths referenced
    pf=set(re.findall(r'patches/verified/[\w./-]+?\.(?:patch|diff)',t))
    repos=set()
    for p in pf:
        b=os.path.basename(p).lower()
        m=re.match(r'(?:\d+[a-z]?-)?((?:qubes|xen|linux|whonix|kicksecure|anon|sdwdate|onion|tor|tb|apparmor|qvm|split|wyng|securedrop|mirage|corridor|hardened|kloak)[\w.-]*?)(?:-(?:main|r43|release|v\d|pass2|s\d|p\d|\d{4,}).*)?\.(patch|diff)$',b)
        repos.add(m.group(1) if m else b)
    up=re.search(r'^> \*\*Upstream[^\n]*',t,re.M)
    unmatched=sorted(r for r in repos if not any(r.startswith(x.lower()) or x.lower() in r for x in artrepos|ledger))
    print(f"== {aid} {os.path.basename(a)[:70]}\n   upstream-line: {(up.group(0)[:200] if up else 'NONE')}\n   patchfiles={len(pf)} unmatched-repos={unmatched[:12]}")
