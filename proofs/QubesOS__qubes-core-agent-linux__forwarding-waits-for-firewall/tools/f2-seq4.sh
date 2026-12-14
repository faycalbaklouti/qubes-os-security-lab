#!/bin/bash
# EXP-U27-ver finding-02 sequence on lab lab-u27v (lab host). usage: f2-seq.sh STEP...   steps: setup stock reviewed requires reverted
set -u
W=/srv/e2e/runs/EXP-U27-ver; D0=/srv/e2e/lab-u27v/d0; CALL="bash /root/completion-20261212/EXP-U27-ver/tools/call.sh"; RD=/root/completion-20261212/EXP-U27-ver
exec >> $W/logs/f2-seq.log 2>&1
run() { # function runname args...
  local fn=$1 name=$2; shift 2
  echo "-- $(date -u +%FT%TZ) $fn $name $* (L0 load $(cut -d' ' -f1 /proc/loadavg))"
  timeout 1500 $D0 "$CALL $fn $name $*" < /dev/null | tail -n 4
  mkdir -p $W/out2
  timeout 300 $D0 "tar -C $RD/runs -cf - $name" < /dev/null | tar -C $W/out2 -xf -
  python3 $W/analyze-phases.py $W/out2/$name > /dev/null
  [ "$fn" = f2_case ] && python3 $W/analyze-f2.py $W/out2/$name | sed -n "5,12p"
}
install() { # variant
  echo "-- $(date -u +%FT%TZ) install variant $1 into the template clone"
  timeout 60 $D0 "mkdir -p $RD/f2" < /dev/null
  case $1 in
    stock)    U=stock; S=stock ;;
    reviewed) U=reviewed; S=reviewed ;;
    requires) U=requires; S=stock ;;
    final)    U=final; S=final ;;
  esac
  sha256sum $W/f2/$U/qubes-network.service $W/f2/$S/network-proxy-setup.sh
  timeout 60 $D0 "cat > $RD/f2/$1-qubes-network.service" < $W/f2/$U/qubes-network.service
  timeout 60 $D0 "cat > $RD/f2/$1-network-proxy-setup.sh" < $W/f2/$S/network-proxy-setup.sh
  timeout 1700 $D0 "$CALL f2_install setup $1" < /dev/null
}
for step in "$@"; do
  echo "==== $(date -u +%FT%TZ) L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run) (nested lab, KSM on at L0) step $step"
  case $step in
    setup)
      timeout 1700 $D0 "bash -s" < $W/scripts/create.sh | tail -n 12
      bash $W/push-tools.sh
      timeout 600 $D0 "$CALL f2_setup setup" < /dev/null ;;
    setup-existing)
      bash $W/scripts/reboot-bringup.sh
      bash $W/push-tools.sh
      timeout 600 $D0 "$CALL f2_setup setup" < /dev/null ;;
    stock1)
      run f2_case f2-stock-none none
      run f2_case f2-stock-always-1 always ;;
    stocknet)
      run f2_netrestart f2-stock-netrestart ;;
    reviewed2)
      install reviewed
      run f2_netrestart f2-reviewed-netrestart
      run f2_case f2-reviewed-always-2 always ;;
    restore)
      install stock ;;
    final)
      install final
      run f2_case f2-final-always always
      run f2_case f2-final-once once
      run f2_case f2-final-none none
      run f2_mkw f2-final-mkw
      run f2_disabled f2-final-disabled
      run f2_netrestart f2-final-netrestart
      run f2_case f2-final-always-2 always ;;
    reverted2)
      install stock
      run f2_case f2-reverted2-always always ;;
    stock)
      run f2_case f2-stock-none none
      run f2_case f2-stock-always-1 always
      run f2_case f2-stock-always-2 always
      run f2_case f2-stock-once once
      run f2_mkw f2-stock-mkw
      run f2_disabled f2-stock-disabled ;;
    reviewed)
      install reviewed
      run f2_case f2-reviewed-always always
      run f2_case f2-reviewed-once once
      run f2_case f2-reviewed-none none
      run f2_mkw f2-reviewed-mkw
      run f2_disabled f2-reviewed-disabled ;;
    requires)
      install requires
      run f2_case f2-requires-always always
      run f2_case f2-requires-once once
      run f2_mkw f2-requires-mkw ;;
    reverted)
      install stock
      run f2_case f2-reverted-always always ;;
  esac
done
echo "==== $(date -u +%FT%TZ) f2-seq done: $*"
