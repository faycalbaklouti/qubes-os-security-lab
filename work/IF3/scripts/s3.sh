set -u
sed -n 40,110p /usr/lib/python3.13/site-packages/qrexec/policy/admin_client.py
echo "## admin.py 165-245"
sed -n 165,245p /usr/lib/python3.13/site-packages/qrexec/policy/admin.py
echo "## qrexec services"; ls /etc/qubes-rpc/ | grep -i policy; cat /etc/qubes-rpc/policy.Get 2>/dev/null | head -20; file /etc/qubes-rpc/policy.Get
