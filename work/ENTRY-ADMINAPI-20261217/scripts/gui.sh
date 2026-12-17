
set -u
cd /srv/qubes-lab/runs/completion-20261212/ENTRY-ADMINAPI-20261217/src
for br in main release4.3; do
echo "######## $br template-gui.jinja"; cat -n qubes-mgmt-salt-dom0-virtual-machines@$br/qvm/template-gui.jinja
echo "######## $br sys-audio.sls (30-100)"; sed -n '1,110p' qubes-mgmt-salt-dom0-virtual-machines@$br/qvm/sys-audio.sls | cat -n | sed -n '25,110p'
done
echo "######## sys-gui*.sls list"; ls qubes-mgmt-salt-dom0-virtual-machines@main/qvm/ | grep -iE 'gui|audio|mgmt|vnc|gpu'
echo "######## grep mgmt dvm grants"
grep -rnE 'management_dispvm|mgmt-dvm|SaltLinuxVM|created-by' qubes-mgmt-salt@main qubes-core-admin@main/qubes qubes-core-admin@main/qubes-rpc-policy qubes-core-qrexec@main/policy.d qubes-mgmt-salt-dom0-virtual-machines@main 2>/dev/null | grep -vE '/tests?/' | head -60
