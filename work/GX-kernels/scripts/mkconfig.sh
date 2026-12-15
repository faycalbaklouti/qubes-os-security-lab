#!/bin/bash
# Produce the shared .config for both GX kernels.
set -euo pipefail
D=/srv/qubes-lab/runs/completion-20261212/GX-kernels
Q=/srv/qubes-lab/repos/qubes-linux-kernel
QREV=$(git -C $Q rev-parse origin/main)
mkdir -p $D/config $D/cfgbuild
git -C $Q show $QREV:config-base > $D/config/config-base
git -C $Q show $QREV:config-qubes > $D/config/config-qubes
echo "qubes-linux-kernel $QREV" > $D/config/SOURCE
cat > $D/config/config-gx <<'EOF'
CONFIG_KASAN=y
CONFIG_KASAN_GENERIC=y
CONFIG_KASAN_INLINE=y
CONFIG_KASAN_VMALLOC=y
CONFIG_DEBUG_VM=y
CONFIG_KPROBES=y
CONFIG_DEBUG_KMEMLEAK=y
# CONFIG_DEBUG_KMEMLEAK_DEFAULT_OFF is not set
CONFIG_DEBUG_KMEMLEAK_MEM_POOL_SIZE=40000
CONFIG_DEBUG_KMEMLEAK_AUTO_SCAN=y
CONFIG_DEBUG_INFO_DWARF5=y
# CONFIG_DEBUG_INFO_DWARF_TOOLCHAIN_DEFAULT is not set
CONFIG_DEBUG_INFO_REDUCED=y
# CONFIG_DEBUG_INFO_BTF is not set
CONFIG_XEN_PV=y
CONFIG_XEN_PVH=y
CONFIG_XEN_BLKDEV_FRONTEND=m
CONFIG_XEN_BLKDEV_BACKEND=m
CONFIG_XEN_NETDEV_FRONTEND=m
CONFIG_XEN_NETDEV_BACKEND=m
CONFIG_XEN_GNTDEV=m
CONFIG_XEN_GRANT_DEV_ALLOC=m
CONFIG_BLK_DEV_LOOP=m
CONFIG_LOCALVERSION=""
# CONFIG_LOCALVERSION_AUTO is not set
CONFIG_SYSTEM_TRUSTED_KEYS=""
EOF
cd $D/src
git checkout -q stock
KCONFIG_CONFIG=$D/cfgbuild/.config scripts/kconfig/merge_config.sh -m -O $D/cfgbuild \
  $D/config/config-base $D/config/config-qubes $D/config/config-gx > $D/logs/merge_config.log 2>&1
make -s O=$D/cfgbuild olddefconfig >> $D/logs/merge_config.log 2>&1
cp $D/cfgbuild/.config $D/config/gx.config
# verify the requested options survived olddefconfig
rc=0
while read -r line; do
  case "$line" in
    CONFIG_*=*) grep -qxF "$line" $D/config/gx.config || { echo "MISSING: $line"; rc=1; } ;;
    "# CONFIG_"*" is not set") o=${line#\# }; o=${o% is not set}; grep -q "^$o=" $D/config/gx.config && { echo "STILL SET: $o"; rc=1; } ;;
  esac
done < $D/config/config-gx
exit $rc
