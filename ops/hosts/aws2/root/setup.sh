#!/bin/bash
set -u
exec > /root/infra3-setup.log 2>&1
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get -y full-upgrade
avail=$(for p in $(sort -u /root/pkgs.txt); do apt-cache show "$p" >/dev/null 2>&1 && echo "$p" || echo "MISSING $p" >&2; done)
apt-get -y install --no-install-recommends $avail || apt-get -y install $avail
apt-get -y install qemu-kvm libvirt-daemon-system ffmpeg
id ubuntu >/dev/null 2>&1 || useradd -m -s /bin/bash -G sudo ubuntu
for g in kvm libvirt; do getent group $g && usermod -aG $g ubuntu; done
install -d -m 700 -o ubuntu -g ubuntu /home/ubuntu/.ssh
install -m 600 -o ubuntu -g ubuntu /root/.ssh/authorized_keys /home/ubuntu/.ssh/authorized_keys
echo 'ubuntu ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/90-ubuntu; chmod 440 /etc/sudoers.d/90-ubuntu
install -d -o ubuntu -g ubuntu /srv/qubes-lab /srv/qubes-lab/runs
cat > /etc/systemd/system/ksm-on.service <<'U'
[Unit]
Description=Enable KSM (lab capacity)
[Service]
Type=oneshot
ExecStart=/bin/sh -c 'echo 1 > /sys/kernel/mm/ksm/run; echo 1000 > /sys/kernel/mm/ksm/pages_to_scan'
RemainAfterExit=yes
[Install]
WantedBy=multi-user.target
U
systemctl daemon-reload; systemctl enable --now ksm-on.service
sudo -u ubuntu git lfs install
echo SETUP-DONE
