set -u
cd /root/adv20/files
U=$(qvm-prefs a20-dvm uuid)
sed "s/__DVM_UUID__/$U/" /root/adv20/run/30-adv20.policy.in > 30-adv20.policy.new
rm -rf /root/adv20/lint; mkdir -p /root/adv20/lint/policy.d && cp -a /etc/qubes/policy.d/. /root/adv20/lint/policy.d/ && cp 30-adv20.policy.new /root/adv20/lint/policy.d/30-adv20.policy
qubes-policy-lint /root/adv20/lint/policy.d/30-adv20.policy && install -m 644 30-adv20.policy.new /etc/qubes/policy.d/30-adv20.policy; echo "lab A policy installed rc=$? $(sha256sum < /etc/qubes/policy.d/30-adv20.policy | cut -c1-16)"
