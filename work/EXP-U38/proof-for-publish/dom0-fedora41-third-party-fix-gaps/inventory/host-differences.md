# Package lists of the two dom0s

Both are Qubes OS 4.3.2 with dom0 kernel 6.18.66-2 and Xen 4.19.6 (facts files in this folder).

| Host | Kind | rpm -qa | SHA-256 of rpm-qa.tsv | boot_id | KSM |
|---|---|---|---|---|---|
| bare-metal-dom0 | bare metal | 1372 | e137276a9a67441f5af7886a68109d958aa4eb4a23d89dae70ff6095b541b3d0 | 3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d | off (ksm_run=0) |
| nested-dom0 | nested Qubes lab on the KVM host (KVM) | 1369 | 4221f73cfd0b6b92610cf44e850d4d444c139547c536c6d6aeee08b9e07e7116 | 67a87fa9-1d40-4abe-a6a0-7488be1aa60a | dom0 ksm_run=0, KSM on at L0 |

Collected read-only on 14 Dec 2026 06:45 UTC with `scripts/inv.sh` (rpm, dnf5 cache-only, /proc).

1346 NEVRAs are the same on both hosts. The differences do not touch any class (a) or (b) package except libvirt:

- bare-metal-dom0 had a libvirt test build `10.5.0-3.test` installed by another lane (another test, logged in /root/e2e/SWAP.log at 06:30 UTC) while the inventory ran. The nested dom0 has the stock `libvirt-10.5.0-3.fc41`. libvirt is class (c) here.
- bare-metal-dom0 also has EFI boot packages, NetworkManager (lab networking) and a newer kernel; the nested dom0 keeps kernel 6.18.64-1 installed besides 6.18.66-2.

Only on bare-metal-dom0: NetworkManager-1:1.50.3-1.fc41.x86_64, efi-filesystem-5-13.fc41.noarch, efibootmgr-18-7.fc41.x86_64, efivar-libs-39-6.fc41.x86_64, grub2-efi-x64-1000:2.06-8.fc41.x86_64, grub2-tools-extra-1000:2.06-8.fc41.x86_64, libndp-1.9-2.fc41.x86_64, libvirt-client-1000:10.5.0-3.test.fc41.x86_64, libvirt-daemon-1000:10.5.0-3.test.fc41.x86_64, libvirt-daemon-common-1000:10.5.0-3.test.fc41.x86_64, libvirt-daemon-driver-interface-1000:10.5.0-3.test.fc41.x86_64, libvirt-daemon-driver-libxl-1000:10.5.0-3.test.fc41.x86_64, libvirt-daemon-driver-nodedev-1000:10.5.0-3.test.fc41.x86_64, libvirt-daemon-lock-1000:10.5.0-3.test.fc41.x86_64, libvirt-daemon-plugin-lockd-1000:10.5.0-3.test.fc41.x86_64, libvirt-daemon-proxy-1000:10.5.0-3.test.fc41.x86_64, libvirt-daemon-xen-1000:10.5.0-3.test.fc41.x86_64, libvirt-libs-1000:10.5.0-3.test.fc41.x86_64, nvme-cli-2.10.2-2.fc41.x86_64, python3-libvirt-1000:10.5.0-3.test.fc41.x86_64, qubes-core-dom0-4.4.1-1.rbmain.fc41.noarch

Only on the nested dom0: ethtool-2:6.15-3.fc41.x86_64, kernel-1000:6.18.64-1.qubes.fc41.x86_64, kernel-devel-1000:6.18.64-1.qubes.fc41.x86_64, kernel-modules-1000:6.18.64-1.qubes.fc41.x86_64, kernel-qubes-vm-1000:6.18.64-1.qubes.fc41.x86_64, libvirt-client-1000:10.5.0-3.fc41.x86_64, libvirt-daemon-1000:10.5.0-3.fc41.x86_64, libvirt-daemon-common-1000:10.5.0-3.fc41.x86_64, libvirt-daemon-driver-interface-1000:10.5.0-3.fc41.x86_64, libvirt-daemon-driver-libxl-1000:10.5.0-3.fc41.x86_64, libvirt-daemon-driver-nodedev-1000:10.5.0-3.fc41.x86_64, libvirt-daemon-lock-1000:10.5.0-3.fc41.x86_64, libvirt-daemon-plugin-lockd-1000:10.5.0-3.fc41.x86_64, libvirt-daemon-proxy-1000:10.5.0-3.fc41.x86_64, libvirt-daemon-xen-1000:10.5.0-3.fc41.x86_64, libvirt-libs-1000:10.5.0-3.fc41.x86_64, python3-libvirt-1000:10.5.0-3.fc41.x86_64, qubes-core-dom0-4.3.53-1.fc41.noarch
