
cd /srv/qubes-lab/runs/completion-20261212/ENTRY-ADMINAPI-20261217/src
for br in main release4.3; do echo "#### $br 90-default.policy @dispvm lines"; grep -nE '@dispvm' qubes-core-admin@$br/qubes-rpc-policy/90-default.policy | head -20; done
echo "#### qubes.VMShell.policy / VMExec policy files (main)"; for f in qubes.VMShell.policy qubes.VMExec.policy qubes.VMExecGUI.policy; do echo "== $f"; grep -vE '^\s*(#|$)' qubes-core-admin@main/qubes-rpc-policy/$f; done
echo "#### default_dispvm property definition (main qubesvm.py / dispvm mix)"; grep -n -A14 'default_dispvm = qubes.VMProperty' qubes-core-admin@main/qubes/vm/qubesvm.py | head -40
grep -n -B2 -A14 'def _setter_default_dispvm\|def setter_default_dispvm' qubes-core-admin@main/qubes/vm/*.py qubes-core-admin@main/qubes/vm/mix/*.py | head -40
