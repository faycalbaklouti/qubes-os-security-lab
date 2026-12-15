set -u
R=/srv/qubes-lab/runs/completion-20261212
D=$R/EXP-11352-ORDER-FABLE/proof-for-publish/QubesOS__qubes-issues__11352__start-up-and-shutdown
for run in A5-fail-once-d0 A5-fail-always-d0; do
  echo "=== $run events.log"; cat $D/runs/$run/events.log | head -40
  echo "--- $run fw journal lines about qubes-firewall/qubes-network (first 25)"
  grep -hE 'qubes-firewall|qubes-network|Failed|ModuleNotFound|ImportError|forward' $D/runs/$run/fw-end.txt | head -25
done
echo "=== template-env (nftables/systemd/agent)"; grep -E 'nftables|systemd-2|^systemd|qubes-core-agent' $D/template-env.txt | head -10
echo "=== injector files"; cat $D/injector-once.txt; echo; cat $D/injector-always.txt; echo; cat $D/injector-removed.txt; echo; sha256sum $D/tools/sitecustomize.py
echo "=== a4 exception (head)"; head -25 $D/a4-qubesd-exception.txt
echo "=== E1 journal window"; cat $D/E1-journal-window.txt