set -u
R=/srv/qubes-lab/runs/completion-20261212
SRC=$R/EXP-11352-ORDER/proof-for-publish/QubesOS__qubes-issues__11352__start-up-and-shutdown
DST=$R/EXP-11352-ORDER-FABLE/proof-for-publish/QubesOS__qubes-issues__11352__start-up-and-shutdown
cd $SRC && find . -type f ! -name README.md -exec sha256sum {} + | sort -k2 > /tmp/x11352-src.sha
cd $DST && find . -type f ! -name README.md -exec sha256sum {} + | sort -k2 > /tmp/x11352-dst.sha
echo "src files: $(wc -l < /tmp/x11352-src.sha)  dst files: $(wc -l < /tmp/x11352-dst.sha)"
echo "--- only in src / differing:"; diff <(cut -c1-64,67- /tmp/x11352-src.sha) <(cut -c1-64,67- /tmp/x11352-dst.sha) | head -40
echo "--- second-check and tools listing:"; find $DST/second-check $DST/tools -type f | sed "s|$DST/||" | head -60
echo "--- sizes:"; du -sh $DST; find $DST -type f | wc -l
echo "--- scrub grep (names, paths, addresses):"
grep -rInE '\b(aws[0-9]?|e2e1|lab[23]|perf[23](bm)?|amd2|<third-party server>|<local-dispvm>|qdb-test|qperf|hetzner|vultr)\b|/srv/(qubes-lab|lanes)|completion-2026|/root/e2e|EXP-[A-Z0-9]|\bi-0[0-9a-f]{8,}|\b172\.(1[6-9]|2[0-9]|3[01])\.[0-9]+\.[0-9]+|\b(3|13|18|34|35|44|52|54)\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\b|ip-172|boot_id|ubuntu@' $DST | grep -v '^Binary' | head -40
echo "--- distinct IPv4s:"; grep -rhoE '\b[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\b' $DST | sort | uniq -c | sort -rn | head -30
echo "--- distinct qube-like names in env files:"; cat $DST/qubes-env.txt | head -40
rm -f /tmp/x11352-src.sha /tmp/x11352-dst.sha