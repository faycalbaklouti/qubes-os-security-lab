#!/bin/bash
# EXP-U1b-ver F01 live end-to-end: template package with symlinks, installed
# by qvm-template as the dom0 user. Canaries are throwaway files under
# /home/user/u1bver; no real dom0 file is touched.
D=/home/user/u1bver
cd "$D" || exit 1
echo "### host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) date $(date -u +%FT%TZ)"
rpm -q qubes-core-admin-client python3-qubesadmin rpm tar
sha256sum /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_template.py
echo "(v4.3.36 qvm_template.py sha256: 86c489a75832f5165cf0a92f4dac693a05f5c31d5430b6828ed9290d333a19fb)"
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
    local label=$1 pypath=$2 rpmfile=$3 vm=$4
    echo
    echo "=== [$label] qvm-template install --nogpgcheck --skip-start $rpmfile"
    reset_canaries
    show_canaries
    if [ -n "$pypath" ]; then
        envset="PYTHONPATH=$pypath"
    else
        envset="QVMT_INSTALLED=1"
    fi
    echo "\$ runuser -u user -- env $envset qvm-template install --nogpgcheck --skip-start $D/$rpmfile"
    runuser -u user -- env "$envset" qvm-template install --nogpgcheck --skip-start "$D/$rpmfile" 2>&1 | grep -v '^\s*$' | tail -6
    echo "exit status: ${PIPESTATUS[0]}"
    show_canaries
    check_qube "$vm"
    cleanup_qube "$vm"
}

case "$1" in
before)
    run "installed 4.3.36, case A" "" qubes-template-u1bver-a-1.0-1.noarch.rpm u1bver-a
    run "installed 4.3.36, case B" "" qubes-template-u1bver-b-1.0-1.noarch.rpm u1bver-b
    run "main 9bd168a, case A" "$D/trees/main" qubes-template-u1bver-a-1.0-1.noarch.rpm u1bver-a
    run "main 9bd168a, case B" "$D/trees/main" qubes-template-u1bver-b-1.0-1.noarch.rpm u1bver-b
    ;;
after)
    run "main 9bd168a + fix, case A" "$D/trees/fixed" qubes-template-u1bver-a-1.0-1.noarch.rpm u1bver-a
    run "main 9bd168a + fix, case B" "$D/trees/fixed" qubes-template-u1bver-b-1.0-1.noarch.rpm u1bver-b
    ;;
regression)
    for v in "installed 4.3.36|" "main 9bd168a + fix|$D/trees/fixed"; do
        label=${v%%|*}; pp=${v#*|}
        echo
        echo "=== [$label] normal template package (split root.img, template.conf, appmenus)"
        [ -n "$pp" ] && envset="PYTHONPATH=$pp" || envset="QVMT_INSTALLED=1"
        echo "\$ runuser -u user -- env $envset qvm-template install --nogpgcheck --skip-start $D/qubes-template-u1bver-legit-1.0-1.noarch.rpm"
        runuser -u user -- env "$envset" qvm-template install --nogpgcheck --skip-start "$D/qubes-template-u1bver-legit-1.0-1.noarch.rpm" 2>&1 | grep -v '^\s*$' | tail -4
        echo "exit status: ${PIPESTATUS[0]}"
        echo "klass: $(qvm-prefs u1bver-legit klass), virt_mode: $(qvm-prefs u1bver-legit virt_mode), template-name: $(qvm-features u1bver-legit template-name), menu-items: $(qvm-features u1bver-legit menu-items)"
        echo "root volume size: $(qvm-volume info u1bver-legit:root size)"
        echo "root volume sha256 (16 MiB): $(head -c 16777216 /dev/qubes_dom0/vm-u1bver-legit-root | sha256sum | cut -d' ' -f1)"
        echo "expected root.img sha256:     c6156fde2f476905812f602e6fda85a0716d80453094c56668640478cae6323d"
        cleanup_qube u1bver-legit
    done
    ;;
esac
echo
echo "### leftover: $(ls -d /var/tmp/tmp* 2>/dev/null | wc -l) /var/tmp/tmp* dirs, qubes: $(qvm-ls --raw-list | grep -c u1bver)"
