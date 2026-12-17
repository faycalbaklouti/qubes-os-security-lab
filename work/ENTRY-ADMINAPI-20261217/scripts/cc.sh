
cd /srv/qubes-lab/runs/completion-20261212
echo "######## EXP-U7 covered-clean (grep api/admin api/misc features-request NotifyTools NotifyUpdates ext/)"
grep -n -iE 'api/(admin|misc|internal)|features-request|FeaturesRequest|NotifyTools|NotifyUpdates|ext/(core_features|services|supported_features|windows|gui|audio|admin|utils|vm_config|custom_persist|relay)|ImportBegin|volume.Import' EXP-U7/covered-clean.md | head -60
echo "######## EXP-U2 covered-clean (api/admin device handlers)"
grep -n -iE 'api/admin|vm_device|device\.[a-z]+\.(Attach|Assign|Available|Attached|Assigned|Detach|Unassign|Set)|backend|denied' EXP-U2/covered-clean.md | head -60
echo "######## EXP-U36 covered-clean (api lines)"
grep -n -iE 'api/admin|api/misc|api/internal|Dom0HomeSize|ext/admin|reboot|deferred|active_template|PROHIBITED' EXP-U36/covered-clean.md | head -40
echo "######## UPSTREAM-DELTA-GAP ranges"; head -40 UPSTREAM-DELTA-GAP-20261216/raw/range-commits.tsv 2>/dev/null; ls UPSTREAM-DELTA-GAP-20261216/raw | head
echo "######## tracker extracted_entrypoints.json"; python3 -c "
import json;d=json.load(open('/srv/qubes-lab/tracker/verification/full-tcb-proof-2026-12-10/extracted_entrypoints.json'))
print(type(d), (list(d.keys())[:20] if isinstance(d,dict) else len(d)))
s=json.dumps(d)[:1500]; print(s)"
echo "######## tracker docs/audits list"; ls /srv/qubes-lab/tracker/docs/audits/ | head -60
