
import json,glob,collections,sys,os
paths=sys.argv[1:]
for p in paths:
  for f in sorted(glob.glob(p)):
    c=collections.Counter(); first=last=None
    for line in open(f,errors='replace'):
      try: e=json.loads(line)
      except: continue
      m=e.get('message') if isinstance(e.get('message'),dict) else e
      role=m.get('role') if isinstance(m,dict) else None
      if role!='assistant': continue
      mod=m.get('model') or e.get('model') or (m.get('provider'),)
      c[str(mod)]+=1
      ts=e.get('timestamp') or m.get('timestamp')
      first=first or ts; last=ts
    print(f, os.path.getsize(f), dict(c), first, last)
