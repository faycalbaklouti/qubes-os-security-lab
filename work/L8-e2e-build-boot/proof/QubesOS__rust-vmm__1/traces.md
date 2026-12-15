<details><summary>Before: stock os-handle (f811a5d) against live Xen 4.19.6 /dev/xen/gntdev</summary>

```text
=== QubesOS/rust-vmm#1 Live Two-Domain Xen 4.19.6 /dev/xen/gntalloc <-> /dev/xen/gntdev Proof ===
Date (UTC): 2026-12-12T10:46:32Z
Host: bare-metal Qubes OS 4.3.2 dom0
Kernel: 6.18.64-1.qubes.fc41.x86_64
release                : 6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
Stock os-handle base SHA: f811a5d05cef9c483b822960f82fd4dee334ad01
PR #1 head SHA:           14af3454e61b36c5cc2005a609ba8d685ebde7d6

--- Check whether Qubes OS 4.3.2 ships a vhost-user Xen-grant QEMU frontend ---
No vhost-user Xen-grant packages installed in Qubes OS 4.3.2
Started real Xen guest 'test-grantvm' at domid=1009
crw-rw----. 1 root qubes 10, 262 Dec 12 10:46 /dev/xen/gntalloc
6.18.64-1.qubes.fc41.x86_64
Guest /dev/xen/gntalloc -> READY base_gref=1289 count=16 contig=1

============================================================
TESTING VARIANT: stock(SHA f811a5d05cef9c483b822960f82fd4dee334ad01)
============================================================
[case check_magic           ] EXIT 0   | live_guest_read='GUEST_GRANT_MAGIC_HELLO_FROM_QUBE'
[case host_addr             ] EXIT 0   | get_host_address(0x100) -> Ok(0x100)
[case zero_len              ] EXIT 0   | zero_len MmapRegion::get_slice(0x100, 0).ptr_guard().len() -> 0
[case unguarded_ref         ] CRASH Some(-1) | stdout='' stderr=''
[case array_cross_page      ] CRASH Some(-1) | stdout='' stderr=''
[case overlap_copy          ] CRASH Some(-1) | stdout='' stderr=''
[case virtio_ring_roundtrip ] EXIT 0   | virtio_ring_roundtrip over GuestMemoryMmap(GRANT|NO_ADVANCE_MAP): OK
```

</details>

<details><summary>After + regression: PR #1 (14af345) against live Xen 4.19.6 /dev/xen/gntdev</summary>

```text
=== QubesOS/rust-vmm#1 Live Two-Domain Xen 4.19.6 /dev/xen/gntalloc <-> /dev/xen/gntdev Proof ===
Date (UTC): 2026-12-12T10:46:32Z
Host: bare-metal Qubes OS 4.3.2 dom0
Kernel: 6.18.64-1.qubes.fc41.x86_64
release                : 6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
Stock os-handle base SHA: f811a5d05cef9c483b822960f82fd4dee334ad01
PR #1 head SHA:           14af3454e61b36c5cc2005a609ba8d685ebde7d6

--- Check whether Qubes OS 4.3.2 ships a vhost-user Xen-grant QEMU frontend ---
No vhost-user Xen-grant packages installed in Qubes OS 4.3.2
Started real Xen guest 'test-grantvm' at domid=1009
crw-rw----. 1 root qubes 10, 262 Dec 12 10:46 /dev/xen/gntalloc
6.18.64-1.qubes.fc41.x86_64
Guest /dev/xen/gntalloc -> READY base_gref=1289 count=16 contig=1

============================================================
TESTING VARIANT: pr1(SHA 14af3454e61b36c5cc2005a609ba8d685ebde7d6)
============================================================
[case check_magic           ] EXIT 0   | live_guest_read='GUEST_GRANT_MAGIC_HELLO_FROM_QUBE'
[case host_addr             ] EXIT 0   | get_host_address(0x100) -> Err(HostAddressNotAvailable)
[case zero_len              ] EXIT 0   | zero_len MmapRegion::get_slice(0x100, 0).ptr_guard().len() -> 0
[case unguarded_ref         ] EXIT 0   | get_atomic_ref -> Err(UnsupportedLazyMapping)
[case array_cross_page      ] EXIT 0   | array_cross_page copy_to=[0x1111222233334444, 0x5555666677778888, 0x9999aaaabbbbcccc, 0xddddeeeeffff0001]
[case overlap_copy          ] EXIT 0   | overlap_copy (16 KiB shifted +16B across real Xen grant pages): mismatches=0/16384
[case virtio_ring_roundtrip ] EXIT 0   | virtio_ring_roundtrip over GuestMemoryMmap(GRANT|NO_ADVANCE_MAP): OK

Guest post-PR#1 memory verification -> GUEST_OBSERVED cross_page_u64=[0x1111222233334444,0x5555666677778888,0x342d261f18110a03,0x6c655e575049423b] virtio_resp='ACK:VIRTIO_PING_OVER_XEN_GRANTS'
=== RUST-VMM #1 LIVE XEN GRANT PROOF COMPLETE ===
```

</details>
