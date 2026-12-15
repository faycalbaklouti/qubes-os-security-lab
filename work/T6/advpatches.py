import re, glob, os
T="/srv/qubes-lab/tracker"
for n in ["03","09","11","12","15","16","23","25","36"]:
    f=glob.glob(f"{T}/advisories/02-outside-threat-model-worth-fixing/{n}-*.md")[0]
    txt=open(f).read()
    # status section = before "First-pass text"
    head=txt.split("## First-pass text")[0]
    print("=====",os.path.basename(f))
    m=re.search(r"\|\s*\*\*Fix\*\*\s*\|(.*)\|",head)
    fixrow=m.group(1) if m else ""
    links=sorted(set(re.findall(r"\(((?:\.\./)+patches/[^)#\s]+)\)",head)))
    for l in links: print("  ", os.path.normpath(os.path.join(os.path.dirname(f),l)).replace(T+"/",""))
    for k in ["Severity","How it was shown","Upstream","Submitted","Sent"]:
        mm=re.search(r"\|\s*\*\*"+k+r"[^|]*\*\*\s*\|(.*)\|",head)
        if mm: print("  ["+k+"]", mm.group(1)[:400])
    gh=sorted(set(re.findall(r"(?:QubesOS/)?[\w.-]+#\d+",head)))
    print("  refs:", gh[:40])
