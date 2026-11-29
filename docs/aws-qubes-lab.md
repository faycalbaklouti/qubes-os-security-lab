# Remote AWS Qubes OS 4.3.2 Test Environment

## Host Architecture
- **AWS Region**: `eu-central-1`
- **Instance Type**: `m8i.8xlarge` (32 vCPUs — Intel Xeon 6975P-C Granite Rapids, 128 GiB RAM, 300 GB gp3 EBS @ 6000 IOPS / 400 MB/s)
- **Nested Virtualization**: `CpuOptions.NestedVirtualization=enabled` (`kvm_intel nested=1`, `/dev/kvm` hardware-accelerated VT-x)
- **Guest Hypervisor**: Official PGP-verified `Qubes-R4.3.2-x86_64.iso` (Xen 4.19 + Fedora dom0 + Qubes templates) booted inside QEMU/KVM (`-machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx,+invtsc -smp 16 -m 32768`)
- **Unattended Installation**: Native Qubes GRUB `QUBES_OEM` Kickstart volume installing `qubesteststub` (from `QubesOS/openqa-tests-qubesos`), Xen `com1` serial logging, and `serial-getty@hvc1.service` virtio-console access for automated dom0 testing
- **Network Isolation**: SSH restricted by security group; QEMU VNC bound strictly to `127.0.0.1:5901` (accessible only via SSH local port forwarding)
