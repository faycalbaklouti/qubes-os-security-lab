
set -u
cd /srv/qubes-lab/runs/completion-20261212/ENTRY-ADMINAPI-20261217/src
echo "==== generate-admin-policy (main)"; cat qubes-core-admin@main/qubes-rpc-policy/generate-admin-policy | head -120
echo "==== diff generate-admin-policy main vs 4.3"; diff qubes-core-admin@main/qubes-rpc-policy/generate-admin-policy <email>/qubes-rpc-policy/generate-admin-policy && echo same
echo "==== grep salt/spec for admin grants"
grep -rnE 'admin-(global|local)-(ro|rwx)|admin-policy-(ro|rwx)|include/admin|admin\.[A-Za-z]+\.' --include='*.sls' --include='*.jinja' --include='*.top' --include='*.spec*' --include='*.policy' --include='*.py' --include='*.sh' qubes-mgmt-salt*@main qubes-mgmt-salt*@release4.3 qubes-gui-daemon@main <email> qubes-remote-desktop@master qubes-desktop-linux-manager@main qubes-core-admin-linux@main qubes-app-linux-usb-proxy@main qubes-gui-agent-linux@main 2>/dev/null | grep -vE '/tests?/' | head -150
