import json,glob,os
it=sorted(glob.glob("/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/TIGHTEN-POSTS-20261214-r01-*.json"))
assert len(it)==1, it
p=it[0]; d=json.load(open(p)); u=json.load(open("/srv/qubes-lab/runs/completion-20261212/TIGHTEN-COMMENTS/r01/queue-update.json"))
if "superseded_planned" not in d: d["superseded_planned"]=d.get("planned")
if "notes_previous" not in d: d["notes_previous"]=d.get("notes")
d["withdrawn_planned"]=d.get("planned"); d["planned"]=[]
d["rewrite"]=u["rewrite"]; d["notes"]=u["notes"]; d["not_before"]=""
tmp=p+".tmp"; json.dump(d,open(tmp,"w"),indent=1); os.replace(tmp,p); print("updated",os.path.basename(p), "planned", d["planned"], "withdrawn_planned", d["withdrawn_planned"])
