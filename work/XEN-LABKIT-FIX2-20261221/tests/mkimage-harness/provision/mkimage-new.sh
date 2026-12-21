#!/bin/bash
# mkimage.sh NAME STEP - build the xenlab base image NAME in a Debian 13 builder VM.
#   NAME  xen44 (trees/r44, Xen 4.22.0) or xen43 (trees/r43, Xen 4.19.6)
#   STEP  boot       copy the Debian image, boot it with a cloud-init seed, wait for ssh
#         push       copy the Xen tree, qemu-xen, XTF and the provisioning files in
#         provision  run provision.sh in the VM and wait until it ends (log: provision.log in the VM)
#         reboot     reboot the builder VM (into Xen once provisioned) and wait for the new boot
#         finalize   check the build, clean up, power off, write images/NAME.qcow2 and its checksum
# Runs as the kit owner (ubuntu) on the lab host.
set -euo pipefail

K=/srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-FIX2-20261221/tests/mkimage-harness/provision/kit
[ "$(id -un)" = "$(stat -c %U "$K")" ] || { echo "run $0 as $(stat -c %U "$K")" >&2; exit 1; }
NAME=${1:-} STEP=${2:-}
case $NAME in
xen44) TREE=r44 XENVER=4.22.0 QEMUTAG=qemu-xen-4.22.0 PORT=22391 ;;
xen43) TREE=r43 XENVER=4.19.6 QEMUTAG=qemu-xen-4.19.1 PORT=22392 ;;
*) echo "usage: $0 xen44|xen43 boot|push|provision|reboot|finalize" >&2; exit 2 ;;
esac
B=$K/build/$NAME
KEY=$K/keys/xenlab_ed25519
SSH=(ssh -i "$KEY" -p "$PORT" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null
	-o LogLevel=ERROR -o BatchMode=yes -o ConnectTimeout=5 -o ServerAliveInterval=15 -o ServerAliveCountMax=4
	<email>)
mkdir -p "$B"

# Wait until the VM answers ssh from a boot other than $1 (any boot without $1).
wait_ssh() {
	local id
	for _ in $(seq 1 120); do
		id=$("${SSH[@]}" cat /proc/sys/kernel/random/boot_id 2>/dev/null) && [ -n "$id" ] && [ "$id" != "${1:-}" ] && return 0
		sleep 5
	done
	echo "no ssh on port $PORT after 10 minutes" >&2
	return 1
}

case $STEP in
boot)
	if [ ! -f "$B/work.qcow2" ]; then
		cp "$K/images/debian-13-generic-amd64.qcow2" "$B/work.qcow2"
		qemu-img resize -q "$B/work.qcow2" 32G
	fi
	printf '#cloud-config\ndisable_root: false\nssh_pwauth: false\nssh_authorized_keys:\n  - %s\n' \
		"$(cat "$KEY.pub")" > "$B/user-data"
	printf 'instance-id: xenlab-%s\nlocal-hostname: %s\n' "$NAME" "$NAME" > "$B/meta-data"
	rm -f "$B/seed.img"
	mkfs.vfat -n CIDATA -C "$B/seed.img" 1024 > /dev/null
	mcopy -i "$B/seed.img" "$B/user-data" "$B/meta-data" ::
	qemu-system-x86_64 -name "xenlab-build-$NAME,process=xenlab-build-$NAME" \
		-machine q35,accel=kvm,mem-merge=off -cpu host,+invtsc -smp 12 -m 16384 \
		-drive file="$B/work.qcow2",format=qcow2,if=virtio,cache=unsafe,discard=unmap \
		-drive file="$B/seed.img",format=raw,if=virtio,readonly=on \
		-netdev user,id=n0,hostfwd=tcp:127.0.0.1:$PORT-:22 -device virtio-net-pci,netdev=n0 \
		-serial file:"$B/serial.log" -display none -pidfile "$B/qemu.pid" -daemonize
	wait_ssh
	"${SSH[@]}" 'cloud-init status --wait >/dev/null; cloud-init status; uname -r; df -h /'
	;;
push)
	tar -C "$K/src" -cf - "$TREE" | "${SSH[@]}" \
		"rm -rf /usr/src/$TREE /usr/src/xen-$XENVER && tar --no-same-owner -C /usr/src -xf - && mv /usr/src/$TREE /usr/src/xen-$XENVER && chmod -R u+w /usr/src/xen-$XENVER"
	tar -C "$K/src" -cf - "$QEMUTAG" | "${SSH[@]}" "rm -rf /usr/src/$QEMUTAG && tar --no-same-owner -C /usr/src -xf -"
	tar -C "$K/src" -cf - xtf | "${SSH[@]}" "rm -rf /opt/xtf && tar --no-same-owner -C /opt -xf -"
	"${SSH[@]}" "cat > /srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-FIX2-20261221/tests/mkimage-harness/provision/root/provision.sh" < "$K/build/provision.sh"
	"${SSH[@]}" "cat > /srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-FIX2-20261221/tests/mkimage-harness/provision/root/08_xenlab" < "$K/build/08_xenlab"
	;;
provision)
	shift 2
	# Start provision.sh unless it runs already, so running this step again only waits.
	# One started here is waited for as this shell's job, because pgrep doesn't
	# see it until setsid and nohup have run bash.
	"${SSH[@]}" "if pgrep -f '^bash /srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-FIX2-20261221/tests/mkimage-harness/provision/root/provision.sh' > /dev/null; then
			while pgrep -f '^bash /srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-FIX2-20261221/tests/mkimage-harness/provision/root/provision.sh' > /dev/null; do sleep 5; done
		else
			setsid nohup bash /srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-FIX2-20261221/tests/mkimage-harness/provision/root/provision.sh $NAME $XENVER $QEMUTAG $* >> /srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-FIX2-20261221/tests/mkimage-harness/provision/root/provision.log 2>&1 < /dev/null &
			wait \$!
		fi
		tail -n 1 /srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-FIX2-20261221/tests/mkimage-harness/provision/root/provision.log" | grep "provision $NAME finished" || {
		echo "provision.sh did not finish; see /srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-FIX2-20261221/tests/mkimage-harness/provision/root/provision.log in the VM (if ssh dropped, run this step again to go on waiting)" >&2
		exit 1
	}
	;;
reboot)
	old=$("${SSH[@]}" cat /proc/sys/kernel/random/boot_id)
	"${SSH[@]}" 'systemctl reboot' || true
	wait_ssh "$old"
	;;
finalize)
	"${SSH[@]}" "cd /var/lib/xenlab-build && ls packages tools xen xtf system /boot/xen-$XENVER.gz /boot/xen-$XENVER~debug.gz > /dev/null" || {
		echo "$NAME is not fully provisioned; run the provision step first" >&2
		exit 1
	}
	"${SSH[@]}" 'set -e
		mv /srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-FIX2-20261221/tests/mkimage-harness/provision/root/provision.log /usr/src/xenlab/provision.log
		rm -f /srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-FIX2-20261221/tests/mkimage-harness/provision/root/provision.sh /srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-FIX2-20261221/tests/mkimage-harness/provision/root/08_xenlab
		apt-get clean
		rm -rf /var/lib/apt/lists/* /srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-FIX2-20261221/tests/mkimage-harness/provision/root/.cache
		cloud-init clean --logs --seed >/dev/null 2>&1 || true
		journalctl --rotate >/dev/null 2>&1 || true
		journalctl --vacuum-time=1s >/dev/null 2>&1 || true
		rm -f /srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-FIX2-20261221/tests/mkimage-harness/provision/root/.bash_history
		fstrim -av
		sync'
	pid=$(cat "$B/qemu.pid")
	"${SSH[@]}" 'systemctl poweroff' || true
	while kill -0 "$pid" 2> /dev/null; do sleep 2; done
	rm -f "$K/images/$NAME.qcow2.new"
	qemu-img convert -O qcow2 "$B/work.qcow2" "$K/images/$NAME.qcow2.new"
	chmod 0444 "$K/images/$NAME.qcow2.new"
	sum=$(sha512sum < "$K/images/$NAME.qcow2.new")
	# xenlab start records this checksum, and ignores the file once it is older than the image.
	# Under the lock, the finalize of the other image can't rewrite the file meanwhile, and
	# the touched image stays newer than the file until its own line is in.
	sums=$K/images/XENLAB.SHA512SUMS
	exec 9>> "$K/images/.XENLAB.SHA512SUMS.lock"
	flock 9
	touch "$K/images/$NAME.qcow2.new"
	mv -f "$K/images/$NAME.qcow2.new" "$K/images/$NAME.qcow2"
	touch "$sums"
	{ grep -v "  $NAME.qcow2\$" "$sums" || true; echo "${sum%% *}  $NAME.qcow2"; } > "$sums.new"
	mv -f "$sums.new" "$sums"
	exec 9>&-
	rm -f "$B/work.qcow2"
	qemu-img info "$K/images/$NAME.qcow2"
	;;
*)
	echo "unknown step '$STEP'" >&2
	exit 2
	;;
esac
