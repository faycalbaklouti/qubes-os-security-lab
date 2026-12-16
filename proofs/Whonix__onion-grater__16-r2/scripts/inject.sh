#!/bin/bash
# inject.sh <overlay.qcow2> <name> <nbd-dev> [new-internal-ip]
# Adds the test runner (virtio-serial port "d4") to a throwaway overlay of a Whonix KVM image.
set -eu
img=$1; name=$2; nbd=$3; ip=${4:-}
here=$(cd "$(dirname "$0")" && pwd)
mnt=$(mktemp -d /tmp/d4mnt.XXXX)
sudo qemu-nbd -c "$nbd" "$img"
trap 'sudo umount "$mnt" 2>/dev/null; sudo qemu-nbd -d "$nbd" >/dev/null; rmdir "$mnt"' EXIT
for i in 1 2 3 4 5 6 7 8 9 10; do sudo udevadm settle; sudo blkid "$nbd"p3 >/dev/null 2>&1 && break; sleep 1; done
lsblk -o NAME,SIZE,FSTYPE,LABEL "$nbd"
root=$(for p in "$nbd"p*; do [ "$(sudo blkid -o value -s TYPE "$p")" = ext4 ] && echo "$p"; done | tail -1)
echo "root partition: $root"
sudo mount "$root" "$mnt"
sudo install -m 0755 "$here/d4-runner.py" "$mnt/usr/local/sbin/d4-runner"
sudo tee "$mnt/etc/systemd/system/d4-runner.service" >/dev/null <<EOF
[Unit]
Description=lane D4 throwaway test runner (virtio-serial port d4)
[Service]
ExecStart=/usr/bin/python3 /usr/local/sbin/d4-runner
Restart=always
[Install]
WantedBy=multi-user.target
EOF
sudo ln -sf /etc/systemd/system/d4-runner.service "$mnt/etc/systemd/system/multi-user.target.wants/d4-runner.service"
echo "$name" | sudo tee "$mnt/etc/d4-name" >/dev/null
if [ "$name" = gw ]; then
  sudo mkdir -p "$mnt/root/d4"
  sudo cp -r "$here/../variants/stock" "$here/../variants/fix" "$here/../variants/reverted" "$mnt/root/d4/"
  sudo install -m 0755 "$here/gw.sh" "$mnt/root/d4/gw.sh"
else
  sudo install -m 0755 "$here/og_client.py" "$mnt/usr/local/bin/og_client.py"
fi
if [ -n "$ip" ]; then
  echo "network config files mentioning 10.152.152.11:"
  sudo grep -rl "10\.152\.152\.11" "$mnt/etc" 2>/dev/null || true
  for f in $(sudo grep -rl "address 10\.152\.152\.11" "$mnt/etc" 2>/dev/null); do
    sudo sed -i "s/address 10\.152\.152\.11/address $ip/" "$f"; echo "changed $f"; sudo grep -n "address" "$f"
  done
fi
