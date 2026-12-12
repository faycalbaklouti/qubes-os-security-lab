<details>
<summary>Before: Qubes OS 4.3.2 dom0 booted on stock release4.3 xen-hypervisor 4.19.6-7 (9a0e6ec386ae) wedges on leaked domctl_lock</summary>

```text
=== BEFORE (Booted into STOCK xen-hypervisor-4.19.6-7.stock.9a0e6ec386ae) ===
boot_id: c5834f6e-6977-4f96-bd5b-8f55b5a41a42 hostname: dom0
xen-hypervisor-4.19.6-7.stock.9a0e6ec386ae.fc41.x86_64
xen_extra              : .6
xen_version            : 4.19.6
cc_compile_date        : Sat Dec 12 09:54:25 UTC 2026
Baseline xl list BEFORE calling XEN_DOMCTL_createdomain(domain=123):
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  4080     8     r-----     103.1
1) XEN_DOMCTL_createdomain(explicit domain=123, iface=0x17) -> ret=-1 errno=22 (Invalid argument)
2) Lock-free XEN_DOMCTL_getdomaininfo(dom0) -> ret=0

TIMEOUT waiting for __END_36ff5ce8a1__
AWS3_ALL_2071_251_226_COMPLETE
```

Raw log: __RAW_BASE__/e2e-pr226-live-xen-reboot.log (plus 32,752-domain `-ENOMEM` exhaustion trace on shipped `4.19.6-7`: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/dea665bf92126e1ef60cc28555806bb69fbb4b59/proofs/QubesOS__qubes-issues__11354/README.md)
</details>

<details>
<summary>After & regression: Qubes OS 4.3.2 dom0 booted on PR #226 xen-hypervisor 4.19.6-7 (efc337f0f399) keeps domctl_lock free and boots a PVH guest qube</summary>

```text
=== 1. AFTER (Booted into PR #226 xen-hypervisor-4.19.6-7.pr226.efc337f0f399) ===
boot_id: e11bf3c0-1aa7-4c25-9ad8-fa12cc354b9a hostname: dom0
xen-hypervisor-4.19.6-7.pr226.efc337f0f399.fc41.x86_64
xen_extra              : .6
xen_version            : 4.19.6
xen_changeset          : 
cc_compile_date        : Sat Dec 12 09:27:38 UTC 2026
(XEN) Built-in command line: ept=exec-sp spec-ctrl=unpriv-mmio
 Xen 4.19.6
(XEN) Xen version 4.19.6 (@[unknown]) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)) debug=n Sat Dec 12 09:27:38 UTC 2026
(XEN) Latest ChangeSet: 
(XEN) build-id: d48d67b0d6b9cf31bcc8bf4031dd00d7cc40182c
(XEN) Console output is synchronous.
(XEN) Bootloader: GRUB 2.06
(XEN) Command line: placeholder console=vga,com1 com1=115200,8n1 loglvl=all guest_loglvl=all spec-ctrl=no noreboot sync_console dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
(XEN) Xen image load base address: 0x7f600000
(XEN) Video information:
(XEN)  VGA is text mode 80x25, font 8x16
(XEN)  VBE/DDC methods: V1 V2; EDID transfer time: 1 seconds
(XEN) Disc information:
(XEN)  Found 1 MBR signatures
(XEN)  Found 1 EDD information structures
(XEN) CPU Vendor: Intel, Family 6 (0x6), Model 173 (0xad), Stepping 1 (raw 000a06d1)
(XEN) Xen-e820 RAM map:
(XEN)  [0000000000000000, 000000000009fbff] (usable)
--- Running /var/tmp/l8/probe226 (XEN_DOMCTL_createdomain with explicit domain=123 + follow-up domctl) ---
1) XEN_DOMCTL_createdomain(explicit domain=123, iface=0x17) -> ret=-1 errno=22 (Invalid argument)
2) Lock-free XEN_DOMCTL_getdomaininfo(dom0) -> ret=0
3) Locked XEN_DOMCTL_createdomain(auto) -> ret=0 errno=0 (Success) allocated_domid=1
4) Locked XEN_DOMCTL_destroydomain(d1) -> ret=0
probe226 exit_code=0
--- Regression: xl list + starting & shutting down a real Xen PVH guest VM after rejected createdomain(123) ---
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  4080     8     r-----      94.4
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  4080     8     r-----     118.1
test-pvh-guest                             2   450     2     r-----      62.5
6.18.64-1.qubes.fc41.x86_64
.6
```

Raw log (test qube named `test-pvh-guest` above): __RAW_BASE__/e2e-pr226-live-xen-reboot.log
</details>
