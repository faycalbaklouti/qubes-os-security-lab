#!/bin/bash
set -euo pipefail
mkdir -p /root/xl044
make -C /opt/xtf -j4

SYMVER=$(readelf -V /usr/lib/libxenctrl.so | awk '/libxenctrl_[0-9]/ { gsub(/[()]/, "", $NF); print $NF; exit }')
echo "Detected SYMVER=$SYMVER"
cat > /root/xl044/skip_unmap.map <<EOF
$SYMVER {
    global: xc_domain_memory_mapping;
    local: *;
};
EOF
gcc -Wall -Wextra -Werror -shared -fPIC -O2 \
    -DLIBXENCTRL_SYMVER="\"$SYMVER\"" \
    -Wl,--version-script=/root/xl044/skip_unmap.map \
    -o /root/xl044/skip_unmap.so /root/xl044/skip_unmap.c -ldl

cat > /root/xl044/qemu-skip-unmap.sh <<'EOF'
#!/bin/bash
export XL044_DM_LOG="${XL044_DM_LOG:-/tmp/xl044-dm.log}"
export LD_PRELOAD=/root/xl044/skip_unmap.so
exec /usr/lib/xen/bin/qemu-system-i386 "$@"
EOF
chmod +x /root/xl044/qemu-skip-unmap.sh

gcc -Wall -Wextra -Werror -O2 -o /root/xl044/xl044-ctl /root/xl044/ctl.c -lxenctrl -lxenforeignmemory
echo "BUILD_OK"
