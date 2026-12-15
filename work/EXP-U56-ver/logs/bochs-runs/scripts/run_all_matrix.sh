#!/bin/sh
set -u
D=/srv/qubes-lab/runs/EXP-U56-ver/bochs
S=$D/scripts
chmod +x "$S"/*.sh
mkdir -p "$D/runs"

echo "=== PHASE A: SINGLE-DOMAIN BOCHS MATRIX ($(date -u +%FT%TZ)) ==="
cat <<'EOF' | xargs -P 4 -L 1 sh -c 'sh "$0" "$1" "$2" "$3" "$4" "${5:-1}" "${6:-}"' "$S/bochs_run_one.sh"
4.22.0-stock test-pv64-pv-ldt-return 1 600 1
4.22.0-stock test-pv64-pv-ldt-return 0 600 1
4.22.0-fixed test-pv64-pv-ldt-return 1 600 1
4.22.0-fixed test-pv64-pv-ldt-return 0 600 1
4.22.0-reverted test-pv64-pv-ldt-return 1 600 1
staging-stock test-pv64-pv-ldt-return 1 600 1
staging-stock test-pv64-pv-ldt-return 0 600 1
4.22.0-r44dev test-pv64-pv-ldt-return 1 600 1
4.22.0-r44dev test-pv64-pv-ldt-return 0 600 1
4.22.0-stock test-pv64-pv-ldt-return-2vcpu 1 900 2
4.22.0-stock test-pv64-pv-ldt-return-2vcpu 0 900 2
4.22.0-fixed test-pv64-pv-ldt-return-2vcpu 1 900 2
4.22.0-reverted test-pv64-pv-ldt-return-2vcpu 1 900 2
staging-stock test-pv64-pv-ldt-return-2vcpu 1 900 2
4.22.0-r44dev test-pv64-pv-ldt-return-2vcpu 1 900 2
4.22.0-stock test-pv64-pv-fred-leak-probe 1 900 1
4.22.0-stock test-pv64-pv-fred-leak-probe 0 900 1
4.22.0-fixed test-pv64-pv-fred-leak-probe 1 900 1
4.22.0-fixed test-pv64-example 1 400 1
4.22.0-fixed test-pv64-selftest 1 400 1
4.22.0-fixed test-pv64-pv-iopl 1 400 1 hypercall
4.22.0-fixed test-pv64-pv-iopl 1 400 1 vmassist
4.22.0-fixed test-pv64-xsa-296 1 400 2
EOF
echo "PHASE-A-DONE ($(date -u +%FT%TZ))"

echo "=== PHASE B: MULTI-DOMAIN (XDOM + DOM0-VICTIM) BOCHS MATRIX ($(date -u +%FT%TZ)) ==="
cat <<'EOF' | xargs -P 4 -L 1 sh -c 'sh "$0" "$1" "$2" "$3" "$4" "$5" "$6"' "$S/bochs_run_multidom.sh"
xdom 4.22.0-stock 1 2400 xdom-rebuilt-initramfs.cpio.gz U56-XDOM-END
xdom 4.22.0-fixed 1 2400 xdom-rebuilt-initramfs.cpio.gz U56-XDOM-END
xdom 4.22.0-reverted 1 2400 xdom-rebuilt-initramfs.cpio.gz U56-XDOM-END
xdom 4.22.0-stock 0 2400 xdom-rebuilt-initramfs.cpio.gz U56-XDOM-END
xdom staging-stock 1 2400 xdom-rebuilt-initramfs.cpio.gz U56-XDOM-END
xdom 4.22.0-r44dev 1 2400 xdom-rebuilt-initramfs.cpio.gz U56-XDOM-END
dom0v 4.22.0-stock 1 2400 dom0v-initramfs.cpio.gz U56VER-DOM0V-END
dom0v 4.22.0-fixed 1 2400 dom0v-initramfs.cpio.gz U56VER-DOM0V-END
dom0v 4.22.0-reverted 1 2400 dom0v-initramfs.cpio.gz U56VER-DOM0V-END
dom0v 4.22.0-stock 0 2400 dom0v-initramfs.cpio.gz U56VER-DOM0V-END
dom0v staging-stock 1 2400 dom0v-initramfs.cpio.gz U56VER-DOM0V-END
dom0v 4.22.0-r44dev 1 2400 dom0v-initramfs.cpio.gz U56VER-DOM0V-END
EOF
echo "PHASE-B-DONE ($(date -u +%FT%TZ))"
echo "ALL-BOCHS-MATRIX-DONE"
