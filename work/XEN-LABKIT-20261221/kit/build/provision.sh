#!/bin/bash
# provision.sh NAME XENVER QEMUTAG [STEP...]
#
# Runs as root inside the Debian 13 builder VM that becomes the xenlab base
# image NAME (xen44 or xen43).  mkimage.sh copies these in first:
#   /usr/src/xen-XENVER   the patched tree (xenwave trees/r44 or trees/r43)
#   /usr/src/QEMUTAG      qemu-xen at the tag the tree's Config.mk pins
#   /opt/xtf              an XTF checkout
#   /root/08_xenlab       the GRUB entry generator
# Steps (default: all, in this order): packages tools xen xtf system.
# A finished step leaves a marker in /var/lib/xenlab-build and is skipped
# when the script runs again.
set -euo pipefail

NAME=$1 XENVER=$2 QEMUTAG=$3
shift 3
STEPS=${*:-packages tools xen xtf system}

SRC=/usr/src/xen-$XENVER
QSRC=/usr/src/$QEMUTAG
BLD=/usr/src/xen-build
CFG=/usr/src/xenlab
STATE=/var/lib/xenlab-build
J=$(nproc)
export DEBIAN_FRONTEND=noninteractive

mkdir -p "$STATE" "$CFG"

step_packages() {
	apt-get update
	apt-get -y -o Dpkg::Options::=--force-confold full-upgrade
	apt-get -y -o Dpkg::Options::=--force-confold install --no-install-recommends \
		build-essential gcc-multilib bison flex gettext git perl \
		python3 python3-dev python3-setuptools python3-venv pkgconf \
		uuid-dev libyajl-dev libncurses-dev libnl-3-dev libnl-route-3-dev \
		libfdt-dev liblzma-dev libzstd-dev libbz2-dev zlib1g-dev liblzo2-dev \
		libsystemd-dev systemd-dev libglib2.0-dev libpixman-1-dev ninja-build \
		acpica-tools seabios libaio-dev libcap-ng-dev libattr1-dev \
		ca-certificates curl wget rsync file bc xz-utils cpio kmod iproute2 \
		socat gdb strace
}

# Tools as the Qubes spec configures them (xen.spec.in), except that the
# device model is qemu-xen built from the pinned tag instead of the system
# QEMU, and the install goes straight into / instead of an RPM.
step_tools() {
	cd "$SRC"
	./configure --prefix=/usr --libdir=/usr/lib --sysconfdir=/etc --localstatedir=/var \
		--enable-systemd --with-systemd=/usr/lib/systemd/system \
		--with-systemd-modules-load=/usr/lib/modules-load.d \
		--with-linux-backend-modules="xen-evtchn xen-gntdev xen-gntalloc xen-blkback xen-netback xen-pciback xen-scsiback xen-acpi-processor" \
		--with-system-seabios=/usr/share/seabios/bios-256k.bin \
		--with-xenstored=xenstored \
		--disable-stubdom --disable-docs --disable-ocamltools --disable-golang \
		--disable-pygrub --disable-pvshim --disable-xsmpolicy --disable-ipxe --disable-rombios
	make -j"$J" build-tools QEMU_UPSTREAM_LOC="$QSRC"
	make install-tools QEMU_UPSTREAM_LOC="$QSRC"
	ldconfig
}

# Release: the Qubes package config (xen/.config).  Debug: the Qubes spec's
# own recipe for its debug hypervisor (CONFIG_DEBUG, CONFIG_FRAME_POINTER,
# CONFIG_TRACEBUFFER, then olddefconfig).  Installed under the names the
# Qubes package uses: /boot/xen-VER.gz and /boot/xen-VER~debug.gz.
step_xen() {
	if [ -f "$SRC/xen/.config" ]; then
		cp "$SRC/xen/.config" "$CFG/qubes-xen.config"
		rm "$SRC/xen/.config"	# out-of-tree builds need a clean source tree
	fi
	mkdir -p "$BLD/release" "$BLD/debug"
	cp "$CFG/qubes-xen.config" "$BLD/release/.config"
	make -C "$SRC/xen" O="$BLD/release" olddefconfig
	make -C "$SRC/xen" O="$BLD/release" -j"$J"
	cp "$BLD/release/.config" "$BLD/debug/.config"
	printf 'CONFIG_DEBUG=y\nCONFIG_FRAME_POINTER=y\nCONFIG_TRACEBUFFER=y\n' >> "$BLD/debug/.config"
	make -C "$SRC/xen" O="$BLD/debug" olddefconfig
	make -C "$SRC/xen" O="$BLD/debug" -j"$J"
	local b suffix
	for b in release debug; do
		suffix=
		[ "$b" = debug ] && suffix='~debug'
		install -m 0644 "$BLD/$b/xen.gz" "/boot/xen-$XENVER$suffix.gz"
		install -m 0644 "$BLD/$b/.config" "/boot/xen-$XENVER$suffix.config"
		install -D -m 0644 "$BLD/$b/xen-syms" "/usr/lib/debug/xen-syms-$XENVER$suffix"
		install -m 0644 "$BLD/$b/xen-syms.map" "/usr/lib/debug/xen-syms-$XENVER$suffix.map"
	done
	diff "$CFG/qubes-xen.config" "$BLD/release/.config" > "$CFG/release-vs-qubes-config.diff" || true
	diff "$BLD/release/.config" "$BLD/debug/.config" > "$CFG/debug-vs-release-config.diff" || true
}

step_xtf() {
	make -C /opt/xtf -j"$J"
}

step_system() {
	systemctl enable xenstored.service xenconsoled.service xen-init-dom0.service \
		xen-qemu-dom0-disk-backend.service
	systemctl disable xendomains.service xen-watchdog.service 2>/dev/null || true
	# Kit VMs must not upgrade themselves or run maintenance jobs during a test.
	systemctl disable apt-daily.timer apt-daily-upgrade.timer man-db.timer \
		e2scrub_all.timer fstrim.timer 2>/dev/null || true
	systemctl mask unattended-upgrades.service 2>/dev/null || true
	sed -i -E 's/^#?autoballoon=.*/autoballoon="off"/' /etc/xen/xl.conf

	sed "s/@XENVER@/$XENVER/g" /root/08_xenlab > /etc/grub.d/08_xenlab
	chmod 0755 /etc/grub.d/08_xenlab
	chmod -x /etc/grub.d/20_linux_xen
	cat > /etc/default/grub.d/90-xenlab.cfg <<-'EOF'
	# xenlab: Xen release entry by default; GRUB menu on the serial port too.
	GRUB_DEFAULT=xen-release
	GRUB_TIMEOUT=1
	GRUB_TIMEOUT_STYLE=menu
	GRUB_TERMINAL="serial console"
	GRUB_SERIAL_COMMAND="serial --unit=0 --speed=115200"
	GRUB_DISABLE_OS_PROBER=true
	EOF
	update-grub

	# Network without cloud-init: DHCP on the virtio NIC, from QEMU's user network.
	cat > /etc/systemd/network/80-xenlab.network <<-'EOF'
	[Match]
	Name=en* eth*

	[Network]
	DHCP=yes
	EOF
	systemctl enable systemd-networkd.service
	rm -f /etc/netplan/50-cloud-init.yaml
	touch /etc/cloud/cloud-init.disabled

	echo "$NAME" > /etc/hostname
	sed -i "/^127.0.1.1 /d" /etc/hosts
	echo "127.0.1.1 $NAME" >> /etc/hosts
	passwd -d root	# root logs in on the serial console without a password
}

for s in $STEPS; do
	if [ -e "$STATE/$s" ]; then
		echo "=== $(date -u +%FT%TZ) $s: already done"
		continue
	fi
	echo "=== $(date -u +%FT%TZ) $s: start"
	"step_$s"
	touch "$STATE/$s"
	echo "=== $(date -u +%FT%TZ) $s: done"
done
echo "=== $(date -u +%FT%TZ) provision $NAME finished: $STEPS"
