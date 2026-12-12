#!/bin/bash
# Lane M end-to-end test of the Devuan template series on the bare-metal Qubes OS lab dom0.
#   devuan-e2e.sh common-up | variant <name> <rpm> | common-down
# Throwaway qubes only (e2e-m-*). Logs: /root/e2e/M/.
set -uo pipefail
D=/root/e2e/M
NET=e2e-m-dnet FW=e2e-m-dfw CLI=e2e-m-dcli
TPL=devuan6-minimal
qd() { local i; for i in $(seq 120); do systemctl -q is-active qubesd && qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 5; done; echo "qubesd not available"; }
say() { qd; echo; echo "=== $* ==="; }
run() { echo "\$ $*"; "$@" 2>&1; }
vroot() { local vm=$1; shift; echo "[$vm]# $*"; qvm-run -q -p -u root --no-gui "$vm" "$*" 2>&1; }
vuser() { local vm=$1; shift; echo "[$vm]\$ $*"; qvm-run -q -p --no-gui "$vm" "$*" 2>&1; }

common_up() {
    say "dom0 versions"
    rpm -q qubes-core-dom0 xen-hypervisor qubes-core-qrexec-dom0 | cat
    say "temporary updates proxy for throwaway templates (removed in common-down)"
    cat > /etc/qubes/policy.d/30-e2e-m.policy <<'EOF'
# lane M e2e, temporary
qubes.UpdatesProxy * e2e-m-dtpl @default allow target=dom0
qubes.UpdatesProxy * devuan6-minimal @default allow target=dom0
qubes.UpdatesProxy * e2e-m-atpl @default allow target=dom0
qubes.UpdatesProxy * alpine325 @default allow target=dom0
qubes.UpdatesProxy * @anyvm @anyvm deny
qubes.Filecopy * e2e-m-dfw e2e-m-dcli allow
EOF
    printf '#!/bin/sh\nexec socat STDIO TCP:127.0.0.1:18082\n' > /etc/qubes-rpc/qubes.UpdatesProxy
    chmod 755 /etc/qubes-rpc/qubes.UpdatesProxy
    setsid nohup python3 $D/dom0-updates-proxy.py $D/proxy.log >/dev/null 2>&1 < /dev/null &
    echo $! > $D/proxy.pid
    say "upstream qube $NET (fedora-44-xfce, provides_network, no uplink) with UDP responder on 198.51.100.99"
    qvm-create -q --class AppVM --template fedora-44-xfce --label red \
        --prop provides_network=True --prop netvm='' $NET
    run qvm-start $NET
    qvm-run -q -p -u root $NET 'cat > /root/udp_resp.py' < $D/udp_resp.py
    vroot $NET 'ip addr add 198.51.100.99/32 dev lo; nft insert rule ip qubes custom-input meta l4proto udp udp dport { 8888, 9999 } accept; setsid nohup python3 /root/udp_resp.py /root/resp.log >/dev/null 2>&1 < /dev/null & sleep 1; ss -lun | grep -E "8888|9999"'
}

hits() { qvm-run -q -p -u root --no-gui $NET "grep -c 'port=$1' /root/resp.log || true" 2>/dev/null | tail -1; }

send() {   # $1 port $2 n $3 tag
    local before after
    before=$(hits "$1")
    vuser $CLI "python3 /home/user/udp_send.py $1 $2 $3"
    after=$(hits "$1")
    echo "UPSTREAM_HITS $3 port=$1 $((after - before))/$2"
    qvm-run -q -p -u root --no-gui $NET "grep 'port=$1' /root/resp.log | tail -n $((after - before))" 2>/dev/null
}

fw_state() {
    vroot $FW 'sysctl net.ipv4.ip_forward; nft list tables; nft list chain ip qubes-firewall forward 2>&1 | head -8; ps -eo pid,args | grep "[q]ubes-firewall"; rc-service qubes-firewall status; rc-service qubes-network status'
}

PRE=""
restart_chain() {
    qvm-shutdown -q --wait $CLI $FW
    qvm-start -q $FW && qvm-start -q $CLI
    sleep 5
    [ -z "$PRE" ] || vroot $FW "$PRE"
}

fwchain() {
    local V=$1 TPL=$2
    PRE=${3:-}
    say "[$V] create sys-firewall-like qube $FW (Devuan) and client $CLI (fedora, rules: accept udp 8888 to 198.51.100.99, then drop)"
    qvm-create -q --class AppVM --template "$TPL" --label orange --prop provides_network=True --prop netvm=$NET $FW
    qvm-create -q --class AppVM --template fedora-44-xfce --label green --prop netvm=$FW $CLI
    qvm-firewall $CLI reset
    qvm-firewall $CLI del --rule-no 0 2>/dev/null
    qvm-firewall $CLI add accept dsthost=198.51.100.99 proto=udp dstports=8888
    qvm-firewall $CLI add drop
    run qvm-firewall $CLI list
    run qvm-start $FW
    run qvm-start $CLI
    qvm-run -q -p $CLI 'cat > /home/user/udp_send.py' < $D/udp_send.py
    sleep 5
    if [ -n "$PRE" ]; then say "[$V] start the firewall-role services by hand"; vroot $FW "$PRE"; fi

    say "[$V] AppVM $FW: password lock, mount flags, services"
    vroot $FW 'passwd -S root; passwd -S user; findmnt -no TARGET,OPTIONS /rw; findmnt -no TARGET,OPTIONS /home; findmnt -no TARGET,OPTIONS /usr/local; rc-status default 2>/dev/null | grep -E "qubes-(firewall|network|iptables)"'

    say "[$V] S0: qubes-firewall running"
    fw_state; send 9999 5 "$V-S0-blocked"; send 8888 3 "$V-S0-allowed"

    say "[$V] S1: qubes-firewall killed with SIGKILL"
    vroot $FW 'pkill -9 -f "qubes-firewall" ; sleep 2'
    fw_state; send 9999 5 "$V-S1-blocked"; send 8888 3 "$V-S1-allowed"
    restart_chain

    say "[$V] S2: qubes-firewall stopped cleanly (rc-service qubes-firewall stop)"
    vroot $FW 'rc-service qubes-firewall stop; sleep 2'
    fw_state; send 9999 5 "$V-S2-blocked"; send 8888 3 "$V-S2-allowed"
    restart_chain

    say "[$V] S3: qubes-firewall not running when forwarding starts (stop firewall, restart qubes-network)"
    vroot $FW 'rc-service qubes-firewall stop; rc-service qubes-network restart; sleep 2'
    fw_state; send 9999 5 "$V-S3-blocked"; send 8888 3 "$V-S3-allowed"
    restart_chain

    say "[$V] normal use after restart: firewall running again, qrexec command, file copy to $CLI"
    fw_state; send 9999 3 "$V-S4-blocked"; send 8888 3 "$V-S4-allowed"
    vuser $FW 'echo hello from $(hostname); id; uname -r'
    vuser $FW 'echo e2e-m-filecopy > /home/user/e2e-copy.txt && qvm-copy-to-vm e2e-m-dcli /home/user/e2e-copy.txt; echo copy exit=$?'
    vuser $CLI 'cat /home/user/QubesIncoming/e2e-m-dfw/e2e-copy.txt'

    qvm-shutdown -q --wait $CLI $FW
    qvm-remove -q -f $CLI $FW
}

variant() {
    local V=$1 RPM=$2
    say "[$V] install template RPM"
    sha256sum "$RPM"
    rpm -qip "$RPM" 2>/dev/null | grep -E "^(Name|Version|Release|Build Date)"
    local try
    for try in $(seq 40); do
        run qvm-template install --nogpgcheck "$RPM" > /tmp/m-tplinst.out 2>&1; cat /tmp/m-tplinst.out
        grep -q "Cannot get lock" /tmp/m-tplinst.out || break
        echo "qvm-template lock busy (another lane), retry $try"; sleep 30
    done
    say "[$V] template: passwords, fstab, package versions, runlevel"
    vroot $TPL 'passwd -S root; passwd -S user; grep -E "^/dev/xvdb|^/rw/home|^/rw/usrlocal" /etc/fstab; dpkg-query -W -f "\${Package} \${Version}\n" qubes-core-agent qubes-core-agent-networking qubesdb qubes-core-qrexec qubes-gui-agent sudo cron initscripts 2>&1; grep -h "^deb " /etc/apt/sources.list /etc/apt/sources.list.d/*.list 2>/dev/null; cat /etc/machine-id | wc -c'
    say "[$V] normal use: apt-get update in the template through qubes.UpdatesProxy"
    vroot $TPL 'ls /run/qubes-service/; rc-update show default | grep -E "forwarder|qrexec"; rc-status default | grep -E "forwarder|qrexec|sysinit"; ss -ltn | grep 8082; tail -n 5 /var/log/qubes/qubes-updates-proxy-forwarder.err /var/log/qubes/qubes-updates-proxy-forwarder.log 2>/dev/null'
    vroot $TPL 'rc-service qubes-updates-proxy-forwarder status; apt-get -o Acquire::http::Proxy=http://127.0.0.1:8082/ -o Acquire::https::Proxy=http://127.0.0.1:8082/ update > /tmp/o 2>&1; echo "apt-get update exit=$?"; tail -n 8 /tmp/o'
    echo "(second attempt 20 s later, to separate a boot-order race from a broken proxy path)"
    sleep 20
    vroot $TPL 'rc-service qubes-updates-proxy-forwarder status; apt-get -o Acquire::http::Proxy=http://127.0.0.1:8082/ -o Acquire::https::Proxy=http://127.0.0.1:8082/ update > /tmp/o 2>&1; echo "apt-get update exit=$?"; tail -n 4 /tmp/o'
    qvm-shutdown -q --wait $TPL

    fwchain "$V" "$TPL"

    say "[$V] cleanup"
    if [ "${3:-}" = with-script07 ]; then
        for s in 07-v1-as-published 07-v2-proposed; do
            say "[$V] in-place script $s on the installed template, then apt-get update"
            sha256sum $D/$s.sh
            qvm-run -q -p -u root $TPL "cat > /root/$s.sh" < $D/$s.sh
            vroot $TPL "sh /root/$s.sh 2>&1 | tail -n 4; grep '^deb ' /etc/apt/sources.list; passwd -S root; passwd -S user; grep -E '^/dev/xvdb|^/rw/home' /etc/fstab"
            vroot $TPL 'apt-get -o Acquire::http::Proxy=http://127.0.0.1:8082/ -o Acquire::https::Proxy=http://127.0.0.1:8082/ update > /tmp/o 2>&1; echo "apt-get update exit=$?"; tail -n 6 /tmp/o'
        done
        qvm-shutdown -q --wait $TPL
    fi
    yes | qvm-template remove $TPL 2>&1 | tail -n 2
    qvm-ls --raw-list | grep -E "^(e2e-m|devuan6)" || true
}

common_down() {
    say "remove $NET, temporary policy, rpc service and proxy"
    qvm-shutdown -q --wait $NET; qvm-remove -q -f $NET
    rm -f /etc/qubes/policy.d/30-e2e-m.policy /etc/qubes-rpc/qubes.UpdatesProxy
    kill "$(cat $D/proxy.pid)" 2>/dev/null
    ls /etc/qubes/policy.d/ /etc/qubes-rpc/ | grep -E "e2e-m|UpdatesProxy" || echo "dom0 restored"
}

case ${1:-} in
    common-up) common_up ;;
    variant) variant "$2" "$3" "${4:-}" ;;
    fwchain) fwchain "$2" "$3" "${4:-}" ;;
    common-down) common_down ;;
    *) echo "usage"; exit 2 ;;
esac
