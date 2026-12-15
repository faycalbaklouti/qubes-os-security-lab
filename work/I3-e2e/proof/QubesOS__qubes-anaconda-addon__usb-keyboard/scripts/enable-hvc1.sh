# test transport only: root getty on the virtio console hvc1 (same on every disk)
sudo ln -sfn /usr/lib/systemd/system/serial-getty@.service $MNT/etc/systemd/system/getty.target.wants/serial-getty@hvc1.service
sudo ls -la $MNT/etc/systemd/system/getty.target.wants/
