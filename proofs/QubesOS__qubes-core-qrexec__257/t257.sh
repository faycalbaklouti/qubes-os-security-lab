#!/bin/bash
# PR QubesOS/qubes-core-qrexec#257: second concurrent 1 MiB qrexec call at the gntalloc limit.
set -u
L=/root/e2e/L3/log257; mkdir -p $L
exec > >(tee $L/run.log) 2>&1
echo "== $(date -u +%FT%TZ) dom0 $(uname -r) xen $(xl info | awk '/xen_version/{print $3}')"
cat /etc/qubes/policy.d/30-e2e-l3.policy
for v in e2e-l3-cstock e2e-l3-c257 e2e-l3-b; do qvm-check -q $v 2>/dev/null && qvm-remove -f $v; done
qvm-create -q -C AppVM -t e2e-l3-tpl -l red --prop netvm= e2e-l3-cstock
qvm-create -q -C AppVM -t e2e-l3-t257 -l red --prop netvm= e2e-l3-c257
qvm-create -q -C AppVM -t e2e-l3-tpl -l red --prop netvm= e2e-l3-b
for v in e2e-l3-cstock e2e-l3-c257 e2e-l3-b; do qvm-tags $v add e2e-l3; qvm-start $v; done
qvm-run -q -u root --pass-io e2e-l3-b 'mkdir -p /usr/local/etc/qubes-rpc; printf "#!/bin/sh\nsleep 40\necho service-ran-in-\$(hostname)\n" > /usr/local/etc/qubes-rpc/test.L3Hold; chmod +x /usr/local/etc/qubes-rpc/test.L3Hold; printf "#!/bin/sh\nwc -c\n" > /usr/local/etc/qubes-rpc/test.L3Count; chmod +x /usr/local/etc/qubes-rpc/test.L3Count'
for c in e2e-l3-cstock e2e-l3-c257; do
  echo; echo "=== caller $c: $(qvm-run -q -u root --pass-io $c 'rpm -q qubes-core-qrexec-vm')"
  qvm-run -q -u root --pass-io $c 'echo 1024 > /sys/module/xen_gntalloc/parameters/limit; echo gntalloc limit=$(cat /sys/module/xen_gntalloc/parameters/limit)'
  qvm-run -q --pass-io $c 'qrexec-client-vm --buffer-size=1048576 e2e-l3-b test.L3Hold > /tmp/first.out 2>&1 < /dev/null & sleep 8
    s=$(date +%s); qrexec-client-vm --buffer-size=1048576 e2e-l3-b test.L3Hold < /dev/null > /tmp/second.out 2>&1; rc=$?; e=$(date +%s)
    echo "second 1 MiB call: exit=$rc after $((e-s)) s"; echo "second call output:"; sed "s/^/  /" /tmp/second.out
    wait; echo "first call output:"; sed "s/^/  /" /tmp/first.out'
  echo "caller agent log (warnings/errors during the test):"
  qvm-run -q -u root --pass-io $c 'journalctl -q -u qubes-qrexec-agent --since "-3 min" | grep -iE "vchan|retry|buffer|fail" | tail -5'
  echo "target agent log:"
  qvm-run -q -u root --pass-io e2e-l3-b 'journalctl -q -u qubes-qrexec-agent --since "-3 min" | grep -viE "^$" | tail -6'
done
echo; echo "=== regression: default-size calls and normal 1 MiB call with the default limit"
for c in e2e-l3-cstock e2e-l3-c257; do
  qvm-run -q -u root --pass-io $c 'echo 65536 > /sys/module/xen_gntalloc/parameters/limit'
  qvm-run -q --pass-io $c 'for i in 1 2 3; do echo -n "default-size call: $(head -c 1000000 /dev/zero | qrexec-client-vm e2e-l3-b test.L3Count 2>&1) rc=$? / "; done; echo -n "1 MiB-buffer call: $(head -c 50000000 /dev/zero | qrexec-client-vm --buffer-size=1048576 e2e-l3-b test.L3Count 2>&1) rc=$?"; echo' 2>&1 | sed "s/^/$c: /"
done
echo "== done $(date -u +%FT%TZ)"
