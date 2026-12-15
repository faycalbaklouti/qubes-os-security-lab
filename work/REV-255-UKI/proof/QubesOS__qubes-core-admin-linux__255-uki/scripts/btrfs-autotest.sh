#!/bin/bash
# run once per boot by r255-btrfs-test.service until both stages are done
F=/root/r255files
S=$(cat $F/stage 2>/dev/null || echo A)
case $S in
A) bash $F/btrfs-test.sh A > $F/result-A.txt 2>&1; echo B > $F/stage; sync; systemctl poweroff ;;
B) sleep 30; bash $F/btrfs-test.sh B > $F/result-B.txt 2>&1; echo done > $F/stage; sync; systemctl poweroff ;;
esac
