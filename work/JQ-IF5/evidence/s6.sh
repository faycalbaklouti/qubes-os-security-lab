#!/bin/bash
set -eu
Q=/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE
L=/srv/qubes-lab/runs/completion-20261212/JQ-IF5
U=$L/upload
echo "== boot $(cat /proc/sys/kernel/random/boot_id) $(hostname) $(date -u +%FT%TZ)"
for f in held/IF5-9323-pr.md held/IF5-9582-pr.md items/IF5-9323-pr-spaced.json; do [ -e $Q/$f ] && { echo "EXISTS, not overwriting: $Q/$f"; exit 1; }; done
cp $U/held-IF5-9323-pr.md $Q/held/IF5-9323-pr.md
cp $U/held-IF5-9582-pr.md $Q/held/IF5-9582-pr.md
cp $U/IF5-9323-pr-spaced.json $Q/items/IF5-9323-pr-spaced.json
python3 -c "import json; json.load(open('$Q/items/IF5-9323-pr-spaced.json')); print('spaced manifest: valid JSON')"
cp $U/pr-9323-title.txt $U/pr-9323-body.md $U/SUMMARY.md $L/
mkdir -p $L/evidence
{ echo "# get_dns_resolved() origin/main vs IF5 33e5bd82 on modelled resolved states (fake dbus/qubesdb, no live system)"; echo "# run $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id); cal main=$(git -C $L/work/cal rev-parse origin/main)"; python3 $L/chk9582.py; } > $L/evidence/chk9582.out 2>&1
cat $L/evidence/chk9582.out
mv $L/chk9582.py $L/s1.sh $L/s2.sh $L/s3.sh $L/s4.sh $L/s5.sh $L/evidence/
mv $L/s3.out $L/evidence/s3.out
cp $L/work/ctx.txt $L/evidence/ctx.txt
cp $L/work/dnat-origin_main.py $L/evidence/qubes-setup-dnat-to-ns.main.py
cp $L/work/dnat-if5_fix_dnat-dns-default-route-resolved.py $L/evidence/qubes-setup-dnat-to-ns.if5-33e5bd82.py
sed -i 's#/srv/qubes-lab/runs/completion-20261212/JQ-IF5/work/cal#'"$L"'/work/cal#' $L/evidence/chk9582.py
rm -rf $L/work $U
printf 'done\n' > $L/STATUS
echo "---- queue state for IF5 items"
cd $Q && ls -d claimed/IF5-* && ls done | grep IF5 || echo "(no done/ records for IF5)"; ls held | grep IF5; ls items | grep IF5
echo "---- lane dir"; ls -la $L $L/evidence; cat $L/STATUS
