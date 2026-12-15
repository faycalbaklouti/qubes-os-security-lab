rm -rf /root/adv20/lint; mkdir -p /root/adv20/lint/policy.d && cp -a /etc/qubes/policy.d/. /root/adv20/lint/policy.d/ && cp /root/adv20/run/30-adv20-b.policy /root/adv20/lint/policy.d/30-adv20.policy
qubes-policy-lint /root/adv20/lint/policy.d/30-adv20.policy && install -m 644 /root/adv20/run/30-adv20-b.policy /etc/qubes/policy.d/30-adv20.policy; echo "lab B policy installed rc=$?"
logger -t adv20 "ADV20 CASE arm1-stock-AIR BEGIN"
