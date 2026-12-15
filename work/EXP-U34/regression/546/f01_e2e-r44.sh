#!/bin/bash
# EXP-U34 regression run of qubes-core-admin-client#546 on the R4.4 development lab (adapted from the EXP-U1b-ver
# f01_e2e.sh: lane names, and only the installed qvm-template, which is main here). Template packages with symlinks,
# installed by qvm-template as the dom0 user. Canaries are throwaway files under /home/user/e2e-u34-546.
D=/home/user/e2e-u34-546
cd "$D" || exit 1
echo "### host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) date $(date -u +%FT%TZ) (nested lab u34, KSM on at L0)"
rpm -q qubes-core-admin-client python3-qubesadmin rpm tar
sha256sum /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_template.py
echo "(main 9bd168a qvm_template.py sha256: d0c265549cfdf4dff726918010ad31fe6ecc3ce4f58f3e57c22a9436986b69ee)"
xl info 2>/dev/null | grep -E '^xen_(major|minor|extra)'

reset_canaries() {
    rm -f canary-a canary-b
    python3 -c "
open('canary-a','w').write('U1BVER-CANARY-A dom0 user file\n' * 64)
open('canary-b','w').write('U1BVER-CANARY-B dom0 user file, must not leave dom0\n' * 20164)
"
    truncate -s 1M canary-b
    chown user:user canary-a canary-b
}

show_canaries() {
    echo "canary-a: $(stat -c %s canary-a) bytes, sha256 $(sha256sum < canary-a | cut -c1-16)"
}

check_qube() {
    local vm=$1
    if qvm-check -q "$vm" 2>/dev/null; then
        echo "qube $vm: EXISTS ($(qvm-prefs "$vm" klass))"
        local lv=/dev/qubes_dom0/vm-$vm-root
        if [ -e "$lv" ]; then
            echo "  root volume: $(qvm-volume info "$vm:root" size) bytes, first line: $(head -c 120 "$lv" | head -1)"
            if cmp -s -n 1048576 "$lv" canary-b; then
                echo "  root volume first 1 MiB == dom0 file canary-b: YES"
            else
                echo "  root volume first 1 MiB == dom0 file canary-b: no"
            fi
        else
            echo "  (no $lv)"
        fi
    else
        echo "qube $vm: not created"
    fi
}

cleanup_qube() {
    qvm-check -q "$1" 2>/dev/null && qvm-remove -f "$1" >/dev/null 2>&1
    qvm-check -q "$1" 2>/dev/null && echo "WARNING: $1 still present"
}

run() {
    local label=$1 rpmfile=$2 vm=$3
    echo
    echo "=== [$label] qvm-template install --nogpgcheck --skip-start $rpmfile"
    reset_canaries
    show_canaries
    echo "\$ runuser -u user -- qvm-template install --nogpgcheck --skip-start $D/$rpmfile"
    runuser -u user -- qvm-template install --nogpgcheck --skip-start "$D/$rpmfile" 2>&1 | grep -v '^\s*$' | tail -6
    echo "exit status: ${PIPESTATUS[0]}"
    show_canaries
    check_qube "$vm"
    cleanup_qube "$vm"
}

case "$1" in
before)
    run "installed R4.4 (main), case A" qubes-template-e2e-u34-546a-1.0-1.noarch.rpm e2e-u34-546a
    run "installed R4.4 (main), case B" qubes-template-e2e-u34-546b-1.0-1.noarch.rpm e2e-u34-546b
    ;;
regression)
    echo
    echo "=== [installed R4.4 (main)] normal template package (split root.img, template.conf, appmenus)"
    echo "\$ runuser -u user -- qvm-template install --nogpgcheck --skip-start $D/qubes-template-e2e-u34-546legit-1.0-1.noarch.rpm"
    runuser -u user -- qvm-template install --nogpgcheck --skip-start "$D/qubes-template-e2e-u34-546legit-1.0-1.noarch.rpm" 2>&1 | grep -v '^\s*$' | tail -4
    echo "exit status: ${PIPESTATUS[0]}"
    echo "klass: $(qvm-prefs e2e-u34-546legit klass), virt_mode: $(qvm-prefs e2e-u34-546legit virt_mode), template-name: $(qvm-features e2e-u34-546legit template-name), menu-items: $(qvm-features e2e-u34-546legit menu-items)"
    echo "root volume size: $(qvm-volume info e2e-u34-546legit:root size)"
    echo "root volume sha256 (16 MiB): $(head -c 16777216 /dev/qubes_dom0/vm-e2e-u34-546legit-root | sha256sum | cut -d' ' -f1)"
    echo "expected root.img sha256:     c6156fde2f476905812f602e6fda85a0716d80453094c56668640478cae6323d"
    cleanup_qube e2e-u34-546legit
    ;;
esac
echo
echo "### leftover: $(ls -d /var/tmp/tmp* 2>/dev/null | wc -l) /var/tmp/tmp* dirs, qubes: $(qvm-ls --raw-list | grep -c e2e-u34-546)"
