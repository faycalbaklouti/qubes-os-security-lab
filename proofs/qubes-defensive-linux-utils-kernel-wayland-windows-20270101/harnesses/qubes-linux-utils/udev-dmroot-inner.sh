#!/bin/bash
# Runs inside a private mount namespace (see udev-dmroot-check.sh). It builds
# a fake /dev with a block device node for xvda3, so that the real script
# qubes-dmroot-udev sees the layout of a qube whose root volume is a partition.
#
# usage: udev-dmroot-inner.sh SCRIPT LOGFILE
set -o errexit -o nounset -o pipefail

script="$1"
log="$2"
stubs="$(mktemp -d)"

mount -t tmpfs none /dev
mount -t tmpfs none /run
mknod -m 666 /dev/null c 1 3
mknod /dev/xvda3 b 202 3
mkdir /dev/mapper
ln -s ../xvda3 /dev/mapper/dmroot

cat > "${stubs}/udevadm" <<EOF
#!/bin/sh
echo "udevadm \$*" >> "${log}"
EOF
cat > "${stubs}/systemctl" <<'EOF'
#!/bin/sh
exit 0
EOF
chmod +x "${stubs}/udevadm" "${stubs}/systemctl"

# the script has no pipefail-free path, so it needs bash as /bin/sh does on Fedora
PATH="${stubs}:${PATH}" bash "${script}" 2>/dev/null
