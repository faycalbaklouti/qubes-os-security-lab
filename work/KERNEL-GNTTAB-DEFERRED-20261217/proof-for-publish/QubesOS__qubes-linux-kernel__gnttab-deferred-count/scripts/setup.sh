#!/bin/bash
# dom0 (testhost): create the two throwaway qubes, the test policy and the
# test services. Undone by cleanup.sh.
set -eu
D=/root/gnttab-test
for q in caller peer; do
    qvm-check -q "$q" 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red "$q"
    qvm-prefs "$q" netvm ''
    qvm-prefs "$q" vcpus 2
    qvm-prefs "$q" memory 1000
    qvm-prefs "$q" maxmem 0
    qvm-prefs "$q" include_in_backups False
done
qvm-prefs caller kernel 7.3.9-1.fc41
cat > /etc/qubes/policy.d/30-gnttab-test.policy <<'EOF'
test.GnttabSleep  *  caller  peer  allow
test.GnttabEcho   *  caller  peer  allow
EOF
qvm-start --skip-if-running peer
qvm-run -q -u root -p peer 'mkdir -p /usr/local/etc/qubes-rpc && printf "#!/bin/sh\necho ready\nexec sleep 30\n" > /usr/local/etc/qubes-rpc/test.GnttabSleep && printf "#!/bin/sh\necho ok\n" > /usr/local/etc/qubes-rpc/test.GnttabEcho && chmod 755 /usr/local/etc/qubes-rpc/test.GnttabSleep /usr/local/etc/qubes-rpc/test.GnttabEcho && ls -la /usr/local/etc/qubes-rpc/'
qvm-start --skip-if-running caller
qvm-run -q -u root -p caller 'mkdir -p /rw/gnttab-test'
for f in load.sh counters.sh; do
    qvm-run -q -u root --pass-io caller "cat > /rw/gnttab-test/$f && chmod 755 /rw/gnttab-test/$f" < "$D/$f"
done
qvm-run -q -u root -p caller 'uname -r; cat /proc/cmdline; cat /sys/module/grant_table/parameters/free_per_iteration; sysctl kernel.warn_limit kernel.panic_on_warn; ls /sys/kernel/warn_count /proc/dynamic_debug/control /sys/kernel/tracing/kprobe_events'
