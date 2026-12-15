#!/bin/bash
# Lane M end-to-end test of the Alpine qports/qubes-builder-alpine series on the bare-metal lab dom0.
#   alpine-e2e.sh variant <name> <template-rpm> [dir-with-patched-apks-and-key]
# Needs devuan-e2e.sh common-up first (dom0 updates proxy + policy file). Throwaway qubes only.
set -uo pipefail
D=/root/e2e/M
GIT=e2e-m-agit CLI=e2e-m-acli IN=e2e-m-ain
TPL=alpine325
POL=/etc/qubes/policy.d/30-e2e-m.policy
qd() { local i; for i in $(seq 120); do systemctl -q is-active qubesd && qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 5; done; echo "qubesd not available"; }
say() { qd; echo; echo "=== $* ==="; }
run() { echo "\$ $*"; "$@" 2>&1; }
vroot() { local vm=$1; shift; echo "[$vm]# $*"; qvm-run -q -p -u root --no-gui "$vm" "$*" 2>&1; }
vuser() { local vm=$1; shift; echo "[$vm]\$ $*"; qvm-run -q -p --no-gui "$vm" "$*" 2>&1; }
PX='export http_proxy=http://127.0.0.1:8082/ https_proxy=http://127.0.0.1:8082/;'

variant() {
    local V=$1 RPM=$2 APKS=${3:-}
    if qvm-check -q $TPL 2>/dev/null; then echo "ABORT: $TPL already exists before this run"; exit 3; fi
    say "[$V] install template RPM"
    sha256sum "$RPM"
    rpm -qip "$RPM" 2>/dev/null | grep -E "^(Name|Version|Release|Build Date)"
    local try
    for try in $(seq 40); do
        run qvm-template install --nogpgcheck "$RPM" > /tmp/m-tplinst.out 2>&1; cat /tmp/m-tplinst.out
        grep -q "Cannot get lock" /tmp/m-tplinst.out || break
        echo "qvm-template lock busy (another lane), retry $try"; sleep 30
    done
    qd; qvm-check -q $TPL || { echo "ABORT: template not installed (qubesd restarted by another lane?)"; exit 4; }
    say "[$V] template: packages, repositories, fstab"
    vroot $TPL 'cat /etc/alpine-release; apk info -v 2>/dev/null | grep -E "^(qubes-vm-core|qubes-vm-networking|qubes-input-proxy|git-remote-qubes|qubes-vm-qrexec)-[0-9]"; cat /etc/apk/repositories; ls /etc/apk/keys; grep -E "/rw|/home|/usr/local|/dev/shm" /etc/fstab'
    say "[$V] normal use: apk update in the template through qubes.UpdatesProxy"
    vroot $TPL 'rc-service qubes-updates-proxy-forwarder status; ls /run/qubes-service/'
    if [ -n "$APKS" ]; then
        # the lab mirror the template was built from is not reachable here; point at ayakael's real repo
        vroot $TPL "sed -i 's#^http://[^ ]*/v3.25/qubes-r4.3#https://ayakael.net/api/packages/forge/alpine/v3.25/qubes-r4.3#' /etc/apk/repositories; cat /etc/apk/repositories"
        qvm-run -q -p -u root $TPL 'cat > "/etc/apk/keys/forge@b2ff21766c631a31bce7e92ff4d13ce0f6e2e106ed9595a4c4b7d42a597c2aad.rsa.pub"' < "$D/forge@b2ff21766c631a31bce7e92ff4d13ce0f6e2e106ed9595a4c4b7d42a597c2aad.rsa.pub"
    fi
    vroot $TPL "$PX apk update > /tmp/o 2>&1; echo apk-update-exit=\$?; tail -n 4 /tmp/o"
    say "[$V] install git-remote-qubes and qubes-input-proxy"
    if [ -n "$APKS" ]; then
        for f in "$APKS"/*.rsa.pub "$APKS"/git-remote-qubes-*.apk "$APKS"/qubes-input-proxy-*.apk "$APKS"/qubes-vm-networking-*.apk; do
            qvm-run -q -p -u root $TPL "cat > /root/$(basename "$f")" < "$f"
        done
        vroot $TPL "cp /root/*.rsa.pub /etc/apk/keys/; $PX apk add /root/git-remote-qubes-*.apk /root/qubes-input-proxy-1*.apk /root/qubes-input-proxy-openrc-*.apk /root/qubes-vm-networking-*.apk git 2>&1 | tail -n 5"
    else
        vroot $TPL "$PX apk add git-remote-qubes qubes-input-proxy qubes-input-proxy-openrc qubes-vm-networking git 2>&1 | tail -n 5"
    fi
    vroot $TPL 'apk info -v 2>/dev/null | grep -E "^(git-remote-qubes|qubes-input-proxy|qubes-vm-networking|git)-[0-9]"; ls -la /etc/qubes-rpc/ruddo.Git; cat /etc/qubes-rpc/ruddo.Git; ls /etc/init.d/ | grep -i input; ls /usr/lib/udev/rules.d /lib/udev/rules.d 2>/dev/null | grep -i input; rc-status -a 2>/dev/null | grep -iE "udev|mdev"'
    qvm-shutdown -q --wait $TPL

    if [ -z "${SKIP_FW:-}" ]; then
    say "[$V] Alpine as a firewall qube (README: unsupported role; tests qubes-vm-core OpenRC firewall services)"
    $D/devuan-e2e.sh fwchain "alpine-$V" $TPL
    say "[$V] Alpine firewall qube again, firewall-role services started by hand"
    $D/devuan-e2e.sh fwchain "alpine-$V-manual" $TPL 'ls /etc/init.d | grep -E "^qubes-(iptables|firewall|core-netvm|network)"; for s in qubes-iptables qubes-core-netvm qubes-firewall; do rc-service $s start 2>&1 | tail -n 3; done; sleep 3; sysctl net.ipv4.ip_forward; nft list tables'

    fi

    say "[$V] git-remote-qubes: server $GIT with two repositories, client $CLI allowed only repoA"
    for q in $GIT $CLI $IN; do qvm-create -q --class AppVM --template $TPL --label purple --prop netvm='' $q; done
    qd; for q in $GIT $CLI $IN; do qvm-check -q $q || { echo "ABORT: $q was not created"; exit 5; }; done
    sed -i '/^ruddo.Git/d; /^qubes.Input/d' $POL
    cat >> $POL <<'EOF'
ruddo.Git +-home-user-git-repoA e2e-m-acli e2e-m-agit allow
ruddo.Git * e2e-m-acli @anyvm deny
qubes.InputMouse * e2e-m-ain dom0 deny
qubes.InputKeyboard * e2e-m-ain dom0 deny
qubes.InputTablet * e2e-m-ain dom0 deny
EOF
    grep -E "^(ruddo|qubes.Input)" $POL
    qvm-start -q $GIT; qvm-start -q $CLI
    vuser $GIT 'set -e; for r in repoA repoB; do mkdir -p /home/user/git/$r; cd /home/user/git/$r; git init -q -b main .; git config user.email e2e@lab; git config user.name e2e; echo "content of $r" > README; git add README; git commit -q -m "$r initial"; done; cd /home/user/git/repoA && git branch only-in-repoA; cd /home/user/git/repoB && git branch secret-in-repoB; for r in repoA repoB; do echo "$r: $(git -C /home/user/git/$r branch --format="%(refname:short)" | tr "\n" " ")"; done'
    qvm-run -q -p $CLI 'cat > /home/user/git_attack.py' < $D/git_attack.py
    say "[$V] mount flags in a running AppVM ($GIT)"
    vroot $GIT 'grep -E " /rw | /home | /usr/local | /dev/shm " /proc/mounts'

    say "[$V] T1 normal use: git clone qubes://$GIT/home/user/git/repoA (allowed by policy)"
    vuser $CLI "cd /tmp && rm -rf cloneA && timeout 60 git clone qubes://$GIT/home/user/git/repoA cloneA > /home/user/t1.out 2>&1; echo clone-exit=\$?; tail -n 3 /home/user/t1.out; git -C /tmp/cloneA branch -r 2>&1; cat /tmp/cloneA/README 2>&1"
    say "[$V] T2 normal use: git clone qubes://$GIT/home/user/git/repoB (policy should refuse)"
    vuser $CLI "cd /tmp && rm -rf cloneB && timeout 60 git clone qubes://$GIT/home/user/git/repoB cloneB > /home/user/t2.out 2>&1; echo clone-exit=\$?; tail -n 3 /home/user/t2.out"
    say "[$V] T3 attack: call ruddo.Git+-home-user-git-repoA (allowed) but ask for repoB on stdin"
    vuser $CLI "timeout 60 python3 /home/user/git_attack.py $GIT -home-user-git-repoA /home/user/git/repoB"
    say "[$V] T4 control: call ruddo.Git+-home-user-git-repoB directly (policy should refuse)"
    vuser $CLI "timeout 60 python3 /home/user/git_attack.py $GIT -home-user-git-repoB /home/user/git/repoB"
    echo "dom0 qrexec log for ruddo.Git in this run:"
    journalctl -q -u qubes-qrexec-policy-daemon --since "-10min" --no-pager | grep -E "ruddo.Git" | grep -E "e2e-m-acli" | tail -n 8

    say "[$V] input proxy: virtual uinput devices in $IN; dom0 policy denies, the qrexec request name is what matters"
    qvm-start -q $IN
    qvm-run -q -p -u root $IN 'cat > /root/uinput_dev.py' < $D/uinput_dev.py
    vroot $IN 'ls -la $(command -v sed); sed --version 2>&1 | head -1; ls -la /usr/lib/qubes/input-proxy-arg 2>&1; modprobe uinput 2>&1; ls -la /dev/uinput; rc-status -a 2>/dev/null | grep -iE "udev|mdev|input"'
    local t0; t0=$(date '+%Y-%m-%d %H:%M:%S')
    for kind in mouse keyboard-mouse; do
        vroot $IN "timeout 40 python3 /root/uinput_dev.py $kind e2e-m-$kind 15 & sleep 8; ls /etc/init.d/ | grep 'qubes-input-sender\.'; for s in /etc/init.d/qubes-input-sender.*; do [ -e \"\$s\" ] && rc-service \$(basename \$s) status; done; for f in /var/log/qubes/qubes-input-sender.*; do echo \"--- \$f\"; tail -n 4 \$f; done 2>/dev/null; ps -eo args | grep '[q]ubes-input-sender'; wait; ls /etc/init.d/ | grep 'qubes-input-sender\\.'"
        sleep 3
    done
    echo "dom0 qrexec log for input services from $IN:"
    journalctl -q -u qubes-qrexec-policy-daemon --since "$t0" --no-pager | grep "$IN" | tail -n 12

    say "[$V] cleanup"
    local i
    for i in 1 2 3 4 5; do
        qd; qvm-shutdown -q --wait --timeout 60 $GIT $CLI $IN 2>/dev/null; qvm-kill $GIT $CLI $IN 2>/dev/null; sleep 3; qvm-remove -q -f $GIT $CLI $IN 2>/dev/null
        qd; yes | qvm-template remove $TPL 2>&1 | tail -n 1
        qvm-ls --raw-list | grep -qE "^(e2e-m-a|$TPL\$)" || break
        sleep 20
    done
    sed -i '/^ruddo.Git/d; /^qubes.Input/d' $POL
    qvm-ls --raw-list | grep -E "^(e2e-m-a|alpine325)" || true
}

case ${1:-} in
    variant) variant "$2" "$3" "${4:-}" ;;
    *) echo "usage"; exit 2 ;;
esac
