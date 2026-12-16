
R=/srv/qubes-lab/runs/completion-20261212
echo "===== submissions.md lines on 11352 / 1042 / 2248 / forwarding"
grep -n -i -e '11352' -e 'core-admin#1042' -e 'core-admin/pull/1042' -e '2248' -e 'forwarding' /srv/qubes-lab/tracker/docs/submissions.md | head -40
stat -c '%y %n' /srv/qubes-lab/tracker/docs/submissions.md
echo "===== snapshot index entries for core-admin 1042 and core-agent-linux"
python3 - <<'PY'
import json
d=json.load(open('/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT/INDEX.json'))
print('taken_at', d['taken_at'], 'items', len(d['items']))
for x in d['items']:
    s=json.dumps(x)
    if 'qubes-core-admin/pull/1042' in s or 'qubes-core-agent-linux' in s or '6733' in s or '2248' in s:
        print(x)
PY
echo "===== judge queue mentions of 11352 / 7762330926"
for d in items claimed done held; do
  grep -l -e '11352' -e '7762330926' $R/JUDGE-QUEUE/$d/* 2>/dev/null | while read f; do echo "$d: $(stat -c '%y' "$f") $f"; done
done
echo "===== recent lanes named like 11352"
ls -d $R/*11352* $R/*RYRONA* 2>/dev/null
