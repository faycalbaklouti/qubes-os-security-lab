
cd /srv/qubes-lab/runs/completion-20261212
echo "#### firewall.py line cites"; grep -rnoE 'qubes/firewall\.py:[0-9]+[^|]{0,120}' --include='*.md' . 2>/dev/null | grep -v ENTRY-ADMINAPI | awk -F: '{print $1}' | sort | uniq -c | sort -rn | head -15
echo "#### vm_firewall_set / firewall.Set cites"; grep -rnE 'vm_firewall_set|firewall\.Set.{0,40}(admin\.py|:[0-9])' --include='*.md' . 2>/dev/null | grep -v ENTRY-ADMINAPI | head -10
echo "#### volume handler cites (Info Revert Resize Clear Set.rw ephemeral ListSnapshots revisions)"; grep -rnE '(vm_volume_(info|revert|resize|clear|set_rw|set_ephemeral|listsnapshots|set_revisions)|volume\.(Info|Revert|Resize|Clear|Set\.rw|Set\.ephemeral|ListSnapshots|Set\.revisions_to_keep)).{0,60}(admin\.py:?[0-9]+|:[0-9]{3,4})' --include='*.md' . 2>/dev/null | grep -v ENTRY-ADMINAPI | head -15
echo "#### device attach backend scope mentions"; grep -rniE '(pci|block|usb)\.(Attach|Assign).{0,80}(backend|out-of-scope|dom0\+|from dom0)' --include='*.md' . 2>/dev/null | grep -v ENTRY-ADMINAPI | head -15
echo "#### EXP-U23 calls on device Attach/Assign outcomes"; for f in EXP-U23/lab-dom0/calls-full2-gui.jsonl; do python3 - "$f" <<'PY'
import json,sys,collections
c=collections.Counter()
ex=collections.defaultdict(list)
for line in open(sys.argv[1]):
    try: r=json.loads(line)
    except Exception: continue
    m=r.get('method') or r.get('m') or ''
    if '.device.' in m and any(x in m for x in ('Attach','Assign')):
        k=(m, r.get('outcome') or r.get('result') or r.get('status'))
        c[k]+=1
        if len(ex[k])<3: ex[k].append({kk:r.get(kk) for kk in ('target','dest','arg','payload','outcome','resp','response','exc') if kk in r})
for k,v in sorted(c.items()): print(v,k, ex[k][:2])
print(list(json.loads(open(sys.argv[1]).readline()).keys()))
PY
done
