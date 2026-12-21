#!/bin/bash
# build-xen.sh [STEP...]
#
# Builds Xen 4.22.0 with the qubes-vmm-xen main patches (the xenlab kit's tree
# r44) for this bare-metal host and installs it next to Ubuntu, the way the
# kit's build/provision.sh builds its xen44 image.  Run it as the owner of
# /srv/qubes-lab/xenbm; the install parts use sudo.
# Steps (default: all, in this order): prepare tools xen xtf system.
# A finished step leaves a marker in $B/state and is skipped when the script
# runs again; delete the marker to redo a step.
set -euo pipefail

XENVER=4.22.0
QEMUTAG=qemu-xen-4.22.0
KIT=/srv/qubes-lab/xenlab/src
B=/srv/qubes-lab/xenbm
SRC=$B/src/xen-$XENVER
QSRC=$B/src/$QEMUTAG
BLD=$B/build
STATE=$B/state
J=$(nproc)
STEPS=${*:-prepare tools xen xtf system}

# GCC 14.2, the version of the kit's Debian 13 builder (Ubuntu 24.04 defaults
# to GCC 13.3).  The symlinks are made in the prepare step.
export PATH=$B/toolchain/bin:$PATH

step_prepare() {
	local t
	mkdir -p "$B/src" "$BLD" "$B/toolchain/bin" "$B/config"
	for t in gcc g++ cpp gcc-ar gcc-nm gcc-ranlib gcov; do
		ln -sfn "/usr/bin/$t-14" "$B/toolchain/bin/$t"
	done
	ln -sfn /usr/bin/gcc-14 "$B/toolchain/bin/cc"
	ln -sfn /usr/bin/g++-14 "$B/toolchain/bin/c++"
	# The kit's copies stay untouched; everything builds in our own copies.
	rm -rf "$SRC" "$QSRC"
	cp -a "$KIT/r44" "$SRC"
	chmod -R u+w "$SRC"
	cp -a "$KIT/$QEMUTAG" "$QSRC"
	# Out-of-tree hypervisor builds need a source tree without xen/.config.
	mv "$SRC/xen/.config" "$B/config/qubes-xen.config"
	sudo rm -rf /opt/xtf
	sudo cp -a "$KIT/xtf" /opt/xtf
	sudo chown -R "$(id -un):$(id -gn)" /opt/xtf
}

# Tools as the Qubes spec configures them (xen.spec.in) and as the kit builds
# them: qemu-xen from the tag Config.mk pins, installed straight into /.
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
	sudo env PATH="$PATH" make install-tools QEMU_UPSTREAM_LOC="$QSRC"
	sudo ldconfig
}

# Release: the Qubes package config (xen/.config).  Debug: the Qubes spec's
# own recipe (CONFIG_DEBUG, CONFIG_FRAME_POINTER, CONFIG_TRACEBUFFER, then
# olddefconfig).  Installed under the names the Qubes package uses.
step_xen() {
	local b suffix
	mkdir -p "$BLD/release" "$BLD/debug"
	cp "$B/config/qubes-xen.config" "$BLD/release/.config"
	make -C "$SRC/xen" O="$BLD/release" olddefconfig
	make -C "$SRC/xen" O="$BLD/release" -j"$J"
	cp "$BLD/release/.config" "$BLD/debug/.config"
	printf 'CONFIG_DEBUG=y\nCONFIG_FRAME_POINTER=y\nCONFIG_TRACEBUFFER=y\n' >> "$BLD/debug/.config"
	make -C "$SRC/xen" O="$BLD/debug" olddefconfig
	make -C "$SRC/xen" O="$BLD/debug" -j"$J"
	for b in release debug; do
		suffix=
		[ "$b" = debug ] && suffix='~debug'
		sudo install -m 0644 "$BLD/$b/xen.gz" "/boot/xen-$XENVER$suffix.gz"
		sudo install -m 0644 "$BLD/$b/.config" "/boot/xen-$XENVER$suffix.config"
		sudo install -D -m 0644 "$BLD/$b/xen-syms" "/usr/lib/debug/xen-syms-$XENVER$suffix"
		sudo install -m 0644 "$BLD/$b/xen-syms.map" "/usr/lib/debug/xen-syms-$XENVER$suffix.map"
	done
	diff "$B/config/qubes-xen.config" "$BLD/release/.config" > "$B/config/release-vs-qubes-config.diff" || true
	diff "$BLD/release/.config" "$BLD/debug/.config" > "$B/config/debug-vs-release-config.diff" || true
}

step_xtf() {
	make -C /opt/xtf -j"$J"
}

step_system() {
	sudo systemctl enable xenstored.service xenconsoled.service xen-init-dom0.service \
		xen-qemu-dom0-disk-backend.service
	sudo systemctl disable xendomains.service xen-watchdog.service 2> /dev/null || true
	# The Ubuntu kernel has no balloon driver; dom0 keeps its fixed dom0_mem.
	sudo sed -i -E 's/^#?autoballoon=.*/autoballoon="off"/' /etc/xen/xl.conf
	# 42_xenbm makes the Xen entries; 20_linux_xen would add its own for /boot/xen-*.gz.
	dpkg-statoverride --list /etc/grub.d/20_linux_xen > /dev/null ||
		sudo dpkg-statoverride --update --add root root 0644 /etc/grub.d/20_linux_xen
	sudo install -m 0755 "$B/grub/42_xenbm" /etc/grub.d/42_xenbm
	sudo install -m 0644 "$B/grub/90-xenbm.cfg" /etc/default/grub.d/90-xenbm.cfg
	sudo update-grub
	# Under Xen, dom0's /sys/hypervisor/uuid is all zeros, so cloud-init doesn't
	# recognise AWS, skips the IMDSv2 token, gets 401 for 4 minutes and falls
	# back to DataSourceNone.  It then takes every switch between Xen and plain
	# Ubuntu for a new instance and regenerates the SSH host keys.
	sudo touch /etc/cloud/cloud-init.disabled
}

mkdir -p "$STATE"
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
echo "=== $(date -u +%FT%TZ) build-xen finished: $STEPS"
