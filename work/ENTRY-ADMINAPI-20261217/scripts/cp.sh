
set -u
cd /srv/qubes-lab/runs/completion-20261212/ENTRY-ADMINAPI-20261217/src
tar -czf /srv/qubes-lab/runs/completion-20261212/ENTRY-ADMINAPI-20261217/logs/core-src.tgz qubes-core-admin@main/qubes/api qubes-core-admin@main/qubes/ext <email>/qubes/api <email>/qubes/ext qubes-core-admin@main/qubes/device_protocol.py <email>/qubes/device_protocol.py qubes-core-admin@main/qubes/devices.py <email>/qubes/devices.py qubes-core-admin@main/qubes/firewall.py <email>/qubes/firewall.py qubes-core-admin@main/qubes-rpc <email>/qubes-rpc qubes-core-admin@main/qubes/utils.py <email>/qubes/utils.py
git -C /srv/qubes-lab/repos/qubes-core-admin show 56b3b941 > /srv/qubes-lab/runs/completion-20261212/ENTRY-ADMINAPI-20261217/logs/reboot-56b3b941.diff
git -C /srv/qubes-lab/repos/qubes-core-admin show 0843cf91 > /srv/qubes-lab/runs/completion-20261212/ENTRY-ADMINAPI-20261217/logs/decorator-0843cf91.diff
ls -la /srv/qubes-lab/runs/completion-20261212/ENTRY-ADMINAPI-20261217/logs/
