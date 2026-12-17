#!/bin/bash
set -eo pipefail
cd /srv/e2e/EXP-U69/build/linux
O=/srv/e2e/EXP-U69/build/out-guest
mkdir -p $O
cp /srv/e2e/EXP-U69/build/out/.config $O/.config
./scripts/config --file $O/.config -d PROVE_LOCKING -d DEBUG_VM -d DEBUG_OBJECTS -d DEBUG_OBJECTS_FREE -d DEBUG_OBJECTS_WORK \
  -d DEBUG_OBJECTS_TIMERS -d DEBUG_ATOMIC_SLEEP -d KFENCE -d DEBUG_LIST -d SLUB_DEBUG \
  -d DEBUG_LOCK_ALLOC -d LOCKDEP -d DEBUG_WW_MUTEX_SLOWPATH -d LOCK_STAT -d DEBUG_RT_MUTEXES -d DEBUG_SPINLOCK -d DEBUG_MUTEXES \
  -d DEBUG_RWSEMS -d PROVE_RCU -d DEBUG_KERNEL_DC --set-str LOCALVERSION -u69guest
make -s O=$O olddefconfig
for o in PROVE_LOCKING LOCKDEP DEBUG_LOCK_ALLOC DEBUG_VM KFENCE XEN_NETDEV_FRONTEND XEN_PV PREEMPT; do printf '%s=%s\n' $o "$(grep -E "^CONFIG_$o=" $O/.config | cut -d= -f2)"; done
nice -n 10 make -s O=$O -j28 bzImage modules > /srv/e2e/EXP-U69/logs/kbuild-guest.make.log 2>&1 || { tail -30 /srv/e2e/EXP-U69/logs/kbuild-guest.make.log; exit 1; }
make -s O=$O kernelrelease
ls -la $O/arch/x86/boot/bzImage
echo GUEST_KBUILD_DONE
