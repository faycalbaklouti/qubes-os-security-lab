#!/bin/bash
# mkimage.sh NAME STEP - build the xenlab base image NAME in a Debian 13 builder VM.
#   NAME  xen44 (trees/r44, Xen 4.22.0) or xen43 (trees/r43, Xen 4.19.6)
#   STEP  boot       copy the Debian image, boot it with a cloud-init seed, wait for ssh
#         push       copy the Xen tree, qemu-xen, XTF and the provisioning files in
#         provision  start provision.sh in the VM (log: provision.log in the VM)
#         reboot     reboot the builder VM (into Xen once provisioned) and wait for ssh
#         finalize   clean up, power off, write images/NAME.qcow2
# Runs as the kit owner (ubuntu) on the lab host.
set -euo pipefail

K=/srv/qubes-lab/xenlab-fix/test/buildtest
NAME=${1:-} STEP=${2:-}
case $NAME in
xen44) TREE=r44 XENVER=4.22.0 QEMUTAG=qemu-xen-4.22.0 PORT=22402 ;;
xen43) TREE=r43 XENVER=4.19.6 QEMUTAG=qemu-xen-4.19.1 PORT=22392 ;;
*) echo "usage: $0 xen44|xen43 boot|push|provision|reboot|finalize" >&2; exit 2 ;;
esac
B=$K/build/$NAME
KEY=$K/keys/xenlab_ed25519
SSH=(ssh -i "$KEY" -p "$PORT" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null
	-o LogLevel=ERROR -o BatchMode=yes -o ConnectTimeout=5 <email>)
mkdir -p "$B"

wait_ssh() {
	for _ in $(seq 1 120); do
		"${SSH[@]}" true 2>/dev/null && return 0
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
	"${SSH[@]}" "cat > /root/provision.sh" < "$K/build/provision.sh"
	"${SSH[@]}" "cat > /root/08_xenlab" < "$K/build/08_xenlab"
	;;
provision)
	shift 2
	"${SSH[@]}" "setsid nohup bash /root/provision.sh $NAME $XENVER $QEMUTAG $* >> /root/provision.log 2>&1 < /dev/null & echo started"
	;;
reboot)
	"${SSH[@]}" 'systemctl reboot' || true
	sleep 10
	wait_ssh
	;;
finalize)
	"${SSH[@]}" 'set -e
		mv /root/provision.log /usr/src/xenlab/provision.log
		rm -f /root/provision.sh /root/08_xenlab
		apt-get clean
		rm -rf /var/lib/apt/lists/* /root/.cache
		cloud-init clean --logs --seed >/dev/null 2>&1 || true
		journalctl --rotate >/dev/null 2>&1 || true
		journalctl --vacuum-time=1s >/dev/null 2>&1 || true
		rm -f /root/.bash_history
		fstrim -av
		sync'
	pid=$(cat "$B/qemu.pid")
	"${SSH[@]}" 'systemctl poweroff' || true
	while kill -0 "$pid" 2> /dev/null; do sleep 2; done
	rm -f "$K/images/$NAME.qcow2.new"
	qemu-img convert -O qcow2 "$B/work.qcow2" "$K/images/$NAME.qcow2.new"
	chmod 0444 "$K/images/$NAME.qcow2.new"
	mv -f "$K/images/$NAME.qcow2.new" "$K/images/$NAME.qcow2"
	rm -f "$B/work.qcow2"
	qemu-img info "$K/images/$NAME.qcow2"
	;;
*)
	echo "unknown step '$STEP'" >&2
	exit 2
	;;
esac
