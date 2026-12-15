
import json, re, glob, os
RUNS="/srv/qubes-lab/runs/completion-20261212"
files=[l.strip() for l in open(RUNS+"/DOCS-PAGES/files.txt") if l.strip()]
pat=re.compile(r"https://github\.com/faycalbaklouti/qubes-os-security-lab/(?:blob|tree|raw)/([^/\s)#]+)/([^\s)#\"'>\\\]]+)(?:#([\w\-.%]+))?")
rows=[]; plain={}
srcs=glob.glob(RUNS+"/GITHUB-SNAPSHOT/*.json")+glob.glob(RUNS+"/JUDGE-QUEUE/done/*")+glob.glob(RUNS+"/JUDGE-QUEUE/items/*.json")
for p in srcs:
    try: s=open(p,encoding="utf-8",errors="replace").read()
    except Exception: continue
    for m in pat.finditer(s):
        ref,path,frag=m.groups()
        path=path.rstrip(".,;:")
        if path in files:
            plain[(path,ref)]=plain.get((path,ref),0)+1
            if frag: rows.append({"src":os.path.basename(p),"ref":ref,"to":path,"frag":frag})
print(json.dumps({"rows":rows,"plain":[[k[0],k[1],v] for k,v in sorted(plain.items())],"scanned":len(srcs)}))
