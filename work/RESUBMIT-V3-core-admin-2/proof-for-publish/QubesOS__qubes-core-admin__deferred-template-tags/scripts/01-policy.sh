#!/bin/bash
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "== 80-whonix.policy"; cat -n /etc/qubes/policy.d/80-whonix.policy
echo "== rules naming Whonix or Kicksecure tags in the other policy files"
grep -n -E "anon-vm|anon-gateway|sdwdate-gui|whonix|kicksecure" /etc/qubes/policy.d/*.policy /etc/qubes/policy.d/include/* 2>/dev/null | grep -v "80-whonix.policy"
echo "== 90-default.policy lines 25-60"; sed -n 25,60p /etc/qubes/policy.d/90-default.policy
rpm -qf /etc/qubes/policy.d/80-whonix.policy /etc/qubes/policy.d/90-default.policy
