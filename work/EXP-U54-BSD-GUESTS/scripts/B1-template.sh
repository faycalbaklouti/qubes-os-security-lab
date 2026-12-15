#!/bin/bash
set -u
L=/root/completion-20261212/EXP-U54-BSD-GUESTS
cd "$L" || exit 1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@"; echo "[rc=$?]"; }
T=openbsd-8

say "environment"
run cat /proc/sys/kernel/random/boot_id
run date -u
run qvm-ls --raw-data --fields NAME,STATE,CLASS,NETVM,MEMORY,VIRT_MODE $T
run qvm-features $T

say "guide step 2: memory and start-up time for the template"
run qvm-prefs $T memory 2048
run qvm-prefs $T qrexec_timeout 240
run qvm-prefs $T netvm
run qvm-prefs $T maxmem

say "start the template (it has no netvm)"
T0=$(date +%s)
run qvm-start $T
echo "start took $(( $(date +%s) - T0 )) s"
run qvm-run -p -u root $T 'cat /var/run/qubes-rc-done; uptime'

say "checks inside the template"
echo "\$ qvm-run -p -u root $T 'cat > /root/guest-check.sh' < guest-check.sh"
qvm-run -p -u root $T 'cat > /root/guest-check.sh' < guest-check.sh; echo "[rc=$?]"
run qvm-run -p -u root $T 'sh /root/guest-check.sh'

say "updates path from the template: proxy on 127.0.0.1:8082, base patches missing (syspatch -c)"
run qvm-run -p -u root $T '. /usr/local/libexec/qubes/qubes-update-env; echo "proxy=${QUBES_UPDATES_PROXY:-none} http_proxy=${http_proxy:-} repo=${QUBES_PKG_REPO:-off}"; cat /etc/installurl; fstat | grep -E ":8082|\\*:22" | head'
echo "\$ syspatch -c (patches that are available and not installed)"
qvm-run -p -u root $T '. /usr/local/libexec/qubes/qubes-update-env; syspatch -c; echo "[rc=$?]"' 2>&1
echo "\$ signed list of base patches fetched through the proxy (first lines)"
qvm-run -p -u root $T '. /usr/local/libexec/qubes/qubes-update-env; ftp -V -o - https://cdn.openbsd.org/pub/OpenBSD/syspatch/8.0/amd64/SHA256.sig | head -3; echo "[rc=$?]"' 2>&1
echo "\$ direct connection without the proxy (the template has no netvm, so this must fail)"
qvm-run -p -u root $T 'unset http_proxy https_proxy; ftp -V -w 8 -o /dev/null https://cdn.openbsd.org/pub/OpenBSD/8.0/amd64/SHA256.sig; echo "[rc=$?]"' 2>&1 | tail -3
say "what the template asked dom0 for"
run qvm-features $T
run qvm-service $T
run qvm-run -p -u root $T 'cat /var/log/qubes/qubes-readvertise.log; tail -n 5 /var/log/qubes/qubes-update-check.log 2>/dev/null'
echo "B1-RESULT done"
