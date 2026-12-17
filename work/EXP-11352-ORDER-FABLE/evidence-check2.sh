set -u
R=/srv/qubes-lab/runs/completion-20261212
SRC=$R/EXP-11352-ORDER/proof-for-publish/QubesOS__qubes-issues__11352__start-up-and-shutdown
DST=$R/EXP-11352-ORDER-FABLE/proof-for-publish/QubesOS__qubes-issues__11352__start-up-and-shutdown
echo "--- NAMES.md (source, first 30 lines):"; head -30 $SRC/NAMES.md
echo "--- scrub grep without boot_id:"
grep -rInE '\b(aws[0-9]?|e2e1|lab[23]|perf[23](bm)?|amd2|<third-party server>|<local-dispvm>|qdb-test|qperf|hetzner|vultr)\b|/srv/(qubes-lab|lanes)|completion-2026|/root/e2e|EXP-[A-Z0-9]|\bi-0[0-9a-f]{8,}|ip-172|ubuntu@|\blane\b|faycal|burazicu|proton' $DST | grep -v '^Binary' | head -40
echo "--- count of hits:"; grep -rIlE '\b(aws[0-9]?|e2e1|lab[23]|perf[23](bm)?|amd2|<third-party server>|<local-dispvm>|qdb-test|qperf)\b|/srv/(qubes-lab|lanes)|completion-2026|/root/e2e|EXP-[A-Z0-9]|ip-172|ubuntu@' $DST | wc -l
echo "--- qube names used in logs (distinct words after 'qvm-' commands):"
grep -rhoE 'qvm-[a-z-]+ [^ ]+( [^ ]+)?' $DST --include=*.log --include=*.txt | awk '{print $1, $2, $3}' | sort | uniq -c | sort -rn | head -25
echo "--- dom0 env:"; cat $DST/dom0-env.txt; echo; cat $DST/second-check/dom0-env.txt