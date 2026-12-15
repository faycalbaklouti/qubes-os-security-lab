set -u
R=/srv/qubes-lab/runs/completion-20261212
echo "### claims mentioning our candidate issues"
grep -n -e 10914 -e 10913 -e 11017 -e 10916 -e 10917 $R/ISSUE-FIX-CLAIMS.txt || echo "none claimed"
echo "### other lanes mentioning the same code or issues"
grep -l -e '10914' -e '11017' -e 'transport_rpc' -e 'collect_targets_for_ask' -e 'policy_source' $R/*/SUMMARY.md $R/*/triage.md $R/*/findings.json 2>/dev/null | head -30
echo "### judge queue entries touching qubes-core-qrexec"
grep -l -i 'qubes-core-qrexec' $R/JUDGE-QUEUE/items/*.json 2>/dev/null | head -20
ls $R/JUDGE-QUEUE/held 2>/dev/null | grep -i -e u17 -e qrexec | head
ls $R/JUDGE-QUEUE/done 2>/dev/null | grep -i -e u17 -e qrexec | head
echo "### upstream RemoteVM tests: qrexec tests/policy/parser.py"
cd $R/ADV20-REMOTEVM/src/qubes-core-qrexec
grep -n -i -e remotevm -e relayvm -e transport_rpc -e requested_source -e policy_source qrexec/tests/policy/parser.py | head -80
echo "### core-admin integ tests for RemoteVM"
grep -n -i -e remotevm -e relayvm -e transport_rpc -e 'source-qube' /srv/qubes-lab/repos/qubes-core-admin/qubes/tests/integ/misc.py | head -40
