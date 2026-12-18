cd /root/e2e/FORUM-TB-FREEZE-20261218
pkill -TERM -f '[s]weep.sh E2back'
L=$(pgrep -af '[t]bf_run.py' | grep -o 'label [^ ]*' | cut -d' ' -f2)
[ -n "$L" ] && bash scripts/stop.sh $L e2e-tbf-dvm now
for i in $(seq 60); do pgrep -f '[b]atch.sh E2back' >/dev/null || break; sleep 1; done
mkdir -p logs/superseded && mv logs/E2back-2.jsonl logs/superseded/ 2>/dev/null; mv logs/E2back-1.jsonl logs/superseded/E2back-1-step-at-start.jsonl
echo "$(date -u +%FT%TZ) note: E2back sweep restarted; first version launched before qrexec was ready, so its 'delay' values collapsed to boot end (kept in logs/superseded)" >> logs/notes.txt
qvm-ls --raw-data --fields name,class,template | grep DispVM
