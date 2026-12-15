cd /srv/qubes-lab/runs/completion-20261212
grep -rIl --include='*.md' --include='*.json' --include='*.jsonl' --include='*.txt' -e 'amount of duplication' . 2>/dev/null | head -20
echo ---
grep -rIh --include='*.md' --include='*.txt' -e 'amount of duplication' . 2>/dev/null | cut -c1-600 | sort -u | head -10
echo --- queue items on topic
for f in JUDGE-QUEUE/items/EXP-U25-upgrade-devices-file.json JUDGE-QUEUE/items/EXP-U9-ver-l01-initramfs-lvm-devices.json; do echo "== $f"; ls -la $f 2>&1; python3 -c "
import json,sys,textwrap
j=json.load(open(sys.argv[1]))
for k,v in j.items():
    print(k, ':', (v if not isinstance(v,str) else textwrap.shorten(v, 900)))
" $f 2>&1; done
ls JUDGE-QUEUE/done | grep -i -E 'U9|U25|255|11407' ; ls JUDGE-QUEUE/held | grep -i -E 'U9|U25|255|11407'; ls JUDGE-QUEUE/claimed | grep -i -E 'U9|U25|255|11407'
