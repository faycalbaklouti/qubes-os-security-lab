#!/bin/bash
# Live run for QubesOS/qubes-core-admin-client#546 in dom0, run as root by
# locked_run.sh under /root/e2e/LOCK. qvm-template installs the test packages
# as the dom0 user; their symlinks point at scratch canaries under
# /home/user/rv3c546, so no other dom0 file is touched. Arms: stock 4.3.36,
# PYTHONPATH trees of main (without the fix), the PR head and the branch,
# RPMs built from release4.3 plus the fix, then stock again.
D=/home/user/rv3c546
E=/root/e2e/RV3C546
EXPECTED_ROOT=c86df7c8f2321d6594a89789fc0f75c5ee24e8f893938f73284fb62f78b24bd0
cd "$D" || exit 1

qvmt_py() { python3 -c 'import qubesadmin.tools.qvm_template as m; print(m.__file__)'; }

header() {
    echo "### host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) date $(date -u +%FT%TZ)"
    rpm -q qubes-core-admin-client python3-qubesadmin rpm tar
    sha256sum "$(qvmt_py)"
}

reset_canaries() {
    rm -f canary-a canary-b canary-c
    python3 -c "
open('canary-a', 'w').write('RV3C546-CANARY-A dom0 user file\n' * 64)
open('canary-c', 'w').write('RV3C546-CANARY-C dom0 user file\n' * 64)
open('canary-b', 'w').write('RV3C546-CANARY-B dom0 user file, must not leave dom0\n' * 20000)
"
    truncate -s 1M canary-b
    chown user:user canary-a canary-b canary-c
}

show() { echo "$1 $2: $(stat -c %s "$2") bytes, sha256 $(sha256sum < "$2" | cut -c1-16)"; }

root_path() {
    local vid
    vid=$(qvm-volume info "$1:root" vid)
    case $vid in
        qubes_dom0/*) echo "/dev/$vid" ;;
        *) echo "/var/lib/qubes/$vid.img" ;;
    esac
}

check_qube() {
    local vm=$1 lv
    if qvm-check -q "$vm" 2>/dev/null; then
        lv=$(root_path "$vm")
        echo "qube $vm: EXISTS ($(qvm-prefs "$vm" klass))"
        if [ "$vm" = rv3c546-link-rootimg ]; then
            if cmp -s -n 1048576 "$lv" canary-b; then
                echo "  root volume first 1 MiB == dom0 file canary-b: YES"
            else
                echo "  root volume first 1 MiB == dom0 file canary-b: no"
            fi
        else
            echo "  virt_mode $(qvm-prefs "$vm" virt_mode), template-name $(qvm-features "$vm" template-name), menu-items $(qvm-features "$vm" menu-items)"
            echo "  root volume size $(qvm-volume info "$vm:root" size)"
            echo "  root volume sha256 (16 MiB) $(head -c 16777216 "$lv" | sha256sum | cut -d' ' -f1)"
            echo "  built root.img sha256       $EXPECTED_ROOT"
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
    local label=$1 pypath=$2 pkg=$3 vm=rv3c546-$3 canary='' envset
    case $pkg in
        link-part00) canary=canary-a ;;
        link-rootimg) canary=canary-b ;;
        hidden-dir) canary=canary-c ;;
    esac
    echo
    echo "=== [$label] $pkg"
    reset_canaries
    [ -n "$canary" ] && show before "$canary"
    if [ -n "$pypath" ]; then envset="PYTHONPATH=$pypath"; else envset="RV3C546_INSTALLED=1"; fi
    echo "\$ runuser -u user -- env $envset qvm-template install --nogpgcheck --skip-start $D/rpms/qubes-template-$vm-1.0-1.noarch.rpm"
    runuser -u user -- env "$envset" qvm-template install --nogpgcheck --skip-start \
        "$D/rpms/qubes-template-$vm-1.0-1.noarch.rpm" 2>&1 | grep -v '^\s*$' | tail -6
    echo "exit status: ${PIPESTATUS[0]}"
    [ -n "$canary" ] && show after "$canary"
    check_qube "$vm"
    cleanup_qube "$vm"
}

leftovers() {
    echo "### leftover: $(find /var/tmp -maxdepth 1 -name 'tmp*' -user user -newer "$E/run_e2e.sh" | wc -l) new /var/tmp/tmp* dirs of user, rv3c546 qubes: $(qvm-ls --raw-list | grep -c '^rv3c546-')"
}

install_stock() {
    echo
    echo "### reinstall the signed stock 4.3.36 packages"
    echo "\$ rpm -K $E/stock/*.rpm"
    rpm -K "$E"/stock/*.rpm
    echo "\$ rpm -Uvh --oldpackage --replacepkgs $E/stock/*.rpm"
    rpm -Uvh --oldpackage --replacepkgs "$E"/stock/*.rpm 2>&1 | grep -v '^\s*$' | tail -6
    rpm -q qubes-core-admin-client python3-qubesadmin
    echo "\$ rpm -V qubes-core-admin-client python3-qubesadmin"
    rpm -V qubes-core-admin-client python3-qubesadmin; echo "rpm -V exit status: $?"
    sha256sum "$(qvmt_py)"
}

header
STOCK_SUM=$(sha256sum "$(qvmt_py)" | cut -d' ' -f1)
for t in main prhead rev; do sha256sum "$D/trees/$t/qubesadmin/tools/qvm_template.py"; done
cat "$D/trees/SOURCES"
leftovers
for p in link-part00 link-rootimg hidden-dir normal-split normal-flat; do run "installed 4.3.36" "" $p; done
for p in link-part00 link-rootimg hidden-dir; do run "main e0746d6, no fix" "$D/trees/main" $p; done
for p in link-part00 link-rootimg hidden-dir; do run "PR head 1657a8a" "$D/trees/prhead" $p; done
for p in link-part00 link-rootimg hidden-dir normal-split normal-flat; do run "branch 0757ba1" "$D/trees/rev" $p; done
leftovers

echo
echo "### install the 4.3.36 RPMs built from release4.3 plus the fix"
trap install_stock EXIT
cat "$E/rev/SOURCE_COMMIT"
echo "\$ rpm -Uvh $E/rev/*.rpm"
rpm -Uvh "$E"/rev/*.rpm 2>&1 | grep -v '^\s*$' | tail -6
header
echo "\$ rpm -V qubes-core-admin-client python3-qubesadmin"
rpm -V qubes-core-admin-client python3-qubesadmin; echo "rpm -V exit status: $?"
for p in link-part00 link-rootimg hidden-dir normal-split normal-flat; do run "installed 4.3.36-1.rv3c546" "" $p; done
leftovers

trap - EXIT
install_stock
[ "$(sha256sum "$(qvmt_py)" | cut -d' ' -f1)" = "$STOCK_SUM" ] \
    && echo "qvm_template.py equals the stock file again" || echo "WARNING: qvm_template.py differs from the stock file"
for p in link-part00 hidden-dir; do run "installed 4.3.36 again" "" $p; done
leftovers
rm -f canary-a canary-b canary-c
