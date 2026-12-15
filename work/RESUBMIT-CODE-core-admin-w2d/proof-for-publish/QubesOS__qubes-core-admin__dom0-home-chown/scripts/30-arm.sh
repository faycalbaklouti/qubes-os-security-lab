#!/bin/bash
# One arm of the dom0 home backup run in the private lab.
# usage: 30-arm.sh <prep|A|B|C|cleanup>
#   A: the signed stock package   B: the package rebuilt from the revision
#   C: the stock package again
cd /root/proof
. ./common.sh
S="bash $W/30-lab.sh"
FIX=$W/rpms/qubes-core-dom0-4.3.53-1.pr1030.fc41.noarch.rpm
rm -f $L/30-$1.done
swapped() {
    run sha256sum $PY/backup.py
    run python3 -c 'import inspect, qubes.backup; print("Backup.get_files_to_backup runs chown:", "chown" in inspect.getsource(qubes.backup.Backup.get_files_to_backup))'
    run rpm -V qubes-core-dom0
}
case "$1" in
prep)
    $S env > $L/30-00-env.log 2>&1
    {
        run rpm -K $STOCK
        run sha256sum $STOCK $FIX
        echo "--- qubes of the lab's base image that the wizard would list:"
        rmqube LEFTOVER-1 LEFTOVER-2 LEFTOVER-3 LEFTOVER-4 LEFTOVER-5 LEFTOVER-6
        bash $W/30-gui.sh setup
    } > $L/30-00-prep.log 2>&1
    ;;
A|B|C)
    ARM=$1
    if [ $ARM = B ]; then
        { flock 9; swap_to $FIX "rebuilt from the revision of core-admin#1030"; swapped; } 9> /root/test/LOCK > $L/30-B-0-swap.log 2>&1
    elif [ $ARM = C ]; then
        { flock 9; swap_to $STOCK "stock again"; swapped; } 9> /root/test/LOCK > $L/30-C-0-swap.log 2>&1
    fi
    {
        $S fixture with-immutable
        $S info $ARM
    } > $L/30-$ARM-1-info.log 2>&1
    {
        $S fixture with-immutable
        $S backup $ARM immutable
        [ $ARM = B ] && $S restore $ARM immutable
    } > $L/30-$ARM-2-backup-immutable.log 2>&1
    {
        $S fixture no-immutable
        $S backup $ARM root-owned
        $S restore $ARM root-owned
    } > $L/30-$ARM-3-backup-root-owned.log 2>&1
    [ $ARM != C ] && $S nodom0 $ARM > $L/30-$ARM-4-nodom0.log 2>&1
    $S integ $ARM > $L/30-$ARM-5-integ.log 2>&1
    [ $ARM = B ] && $S mutant > $L/30-B-7-mutant.log 2>&1
    $S fixture with-immutable > $L/30-$ARM-6-gui.log 2>&1
    ;;
cleanup)
    {
        $S cleanup
        bash $W/30-gui.sh unsetup
        run rpm -q qubes-core-dom0
        run rpm -V qubes-core-dom0
        run tail -6 /root/test/SWAP.log
    } > $L/30-Z-cleanup.log 2>&1
    ;;
*)
    echo "usage: 30-arm.sh <prep|A|B|C|cleanup>"
    exit 2
    ;;
esac
touch $L/30-$1.done
