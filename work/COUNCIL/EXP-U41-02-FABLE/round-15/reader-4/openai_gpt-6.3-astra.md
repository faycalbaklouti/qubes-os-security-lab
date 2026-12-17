1. This report accompanies two proposed fixes for MAC address filtering in the `igb` driver. It describes how a guest can disrupt traffic to the host and how a guest can inherit traffic intended for a previous guest.

2. Hosts that assign SR-IOV virtual functions (VFs) to guests are affected. A guest can take over the host's receive address entry, leaving the host unable to receive traffic for its own MAC address. A subsequent guest assigned the same VF can receive traffic matching filters left by its predecessor. Setting the VF's MAC on the host and leaving trust off prevents new filter requests.

3. The first patch clears VF filters on reset. The second preserves existing filter ownership when another function requests the same address. The report shows that the host receives its traffic again, but the requesting guest still receives copies.

4. The report explains the two causes, but doesn't explain why the proposed ownership behavior is preferable to rejecting conflicting requests. It also doesn't explain why the separate filter removal bug remains outside the series.

5. I'd ask whether the patched result of `pf=3/3 guest=3/3` is intentional and what security guarantee the series provides. I'd also want confirmation on physical hardware, an explanation of the five remaining failed checks, and a working link to the actual patches and test results.

6. I would skip the entire temporary section before the subject line, the model attribution list and the appended scripts on a first reading. Within the report, I'd skim these sentences:

   - “Models of other families reviewed the patches and the texts.”
   - “The Assisted-by lines below name each model and its part.”
   - “The scripts below cover more cases.”
   - “They are also on the proof page of the series.”
   - “The same file asks for security@kernel.org in Cc when a report goes to two maintainers.”
   - “The series also applies to net main 11c49aab6956, to net-next main 23a60e911818 and to mainline db76e4b3b62c.”
   - “Both causes are in drivers/net/ethernet/intel/igb/igb_main.c.”
   - “New VFs start with no MAC set and with trust off.”
   - “It needs root, Python 3, iproute2, ethtool, ping and dmesg.”
   - “It also needs an igb port with SR-IOV whose VFs igbvf drives in the same kernel, and a second NIC on the same wire.”
   - “Both scripts take the first network device that virtio_net drives as that second NIC, so other hardware needs that line changed.”
   - “The kernel was x86_64 defconfig with IGB, IGBVF, PCI_IOV, MACVLAN, VLAN_8021Q, PACKET, VIRTIO_NET, NET_NS, DEVTMPFS and BLK_DEV_INITRD built in.”
   - “It ran from a small initramfs whose shell init mounted /proc, /sys, /dev, /tmp and /run first:”
   - “It imports igb_vf_filter_test.py, so keep both in one directory.”
   - “guest_init.py runs in each guest.”
   - “A shell init starts it after mounting the proc, sysfs and devtmpfs file systems.”
   - “The host kernel also has KVM, KVM_INTEL, INTEL_IOMMU, IRQ_REMAP, VFIO_PCI and VFIO_IOMMU_TYPE1 (the CPU was an Intel Xeon).”
   - “Its initramfs has qemu-system-x86_64 and, under /guest, the guest kernel and initramfs.”
   - “The host machine got an emulated IOMMU and the same five -device and -netdev options as above:”
   - “Both scripts print one CHECK line per expectation and exit with the number of failed checks.”
   - “Written with AI assistance.”

7. Yes, if there were such a section. The report presents its test results inline. I'd open the supporting evidence to understand why the guest still receives all three frames after the ownership fix, despite the check passing.
