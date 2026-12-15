#!/bin/bash
exec 2>&1
echo "=== EXP-U51 status-31 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
echo "### services that include admin-global-rwx"; grep -h "include/admin-global-rwx" /etc/qubes/policy.d/*.policy | awk '{print $2}' | sort -u | tr '\n' ' '; echo
cd /root/completion-20261212/EXP-U51/logs; for n in 83-vmupdate-restart 101-kernels 13-custom-persist; do echo "== $n $(ls $n.done 2>/dev/null)"; [ -f $n.log ] && sed -n '/ARM P\|pvgrub2-pvh/,$p' $n.log | cut -c1-220 | tail -n 14; done; qvm-ls --raw-data -O name,state | grep -v Halted
