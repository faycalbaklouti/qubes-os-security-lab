set -u
R=/srv/qubes-lab/runs/completion-20261212
for f in EXP-U17-fablecr/SUMMARY.md EXP-U17-sec2/SUMMARY.md L4-wg2/SUMMARY.md IF1/triage.md IF7/triage.md; do
  echo "######## $f"
  grep -n -e '10914' -e '11017' -e 'transport_rpc' -e 'collect_targets_for_ask' -e 'policy_source' $R/$f | cut -c1-700 | head -12
done
echo "######## held: EXP-U17-rev-02 / ver-02 (qubes-core-qrexec)"
cat $R/JUDGE-QUEUE/held/EXP-U17-rev-02-qubes-core-qrexec.md | cut -c1-1500 | head -60
echo "---- item json"
cat $R/JUDGE-QUEUE/items/EXP-U17-rev-02-qubes-core-qrexec.json | cut -c1-2500
echo
echo "---- EXP-U17 SUMMARY head"
sed -n '1,40p' $R/EXP-U17/SUMMARY.md | cut -c1-900
