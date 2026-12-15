<details><summary>Before: stock Xen staging fd1959f (CONFIG_DEBUG=n, dom0 + stubdom + PoD regression)</summary>

```text
host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a host_ksm=1
Warning: Permanently added '[127.0.0.1]:22942' (ED25519) to the list of known hosts.
dom0_boot_id=f1f5793f-4857-4422-9402-16b00295a1d7 dom0_ksm=0
xen_version            : 4.23-unstable
xen_changeset          : Fri Dec 11 13:07:56 2026 +0100 git:fd1959f
xen_commandline        : dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot
cc_compiler            : gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0
=== Part A: dom0 (is_control_domain=1) PoD populate_physmap tests ===
Parsing config from /tmp/pod-target-a.cfg
Created paused HVM target pod-target-a domid=1
dom0_pod(domid=1, gfn=0x100001, order=18) -> rc=1 elapsed_us=51003 (51.003 ms)
dom0_pod(domid=1, gfn=0x100000, order=18) -> rc=1 elapsed_us=7570 (7.570 ms)
dom0_pod(domid=1, gfn=0x100001, order=18) -> rc=1 elapsed_us=58923 (58.923 ms)
dom0_pod(domid=1, gfn=0x200000, order=18) -> rc=1 elapsed_us=4 (0.004 ms)
=== Part B: Non-control XSM_TARGET stubdomain PoD populate_physmap tests ===
Parsing config from /tmp/pod-target-b.cfg
Created paused HVM target pod-target-b domid=2
Parsing config from /tmp/pod-stub.cfg
set_target(stub=3, target=2) -> rc=0
stubdom_wall_ms=173
=== Part C: Normal PoD HVM guest boot regression (memory=128, maxmem=512) ===
Parsing config from /tmp/pod-reg.cfg
--- Xen Test Framework ---
Environment: HVM 64bit (Long mode 4 levels)
XTF Selftests
Test: Exception Table
Test: Userspace execution
Test: NULL unmapped
Test: Unhandled Exception Hook
Test: Exception Table Handler
Test: Custom IDT entry
Test: Driver basic initialisation
Test: vsnprintf() with CRLF expansion
Test: Xenstore read
  Found domid 4
Test result: SUCCESS
```

</details>

<details><summary>After: patched Xen staging fd1959f (CONFIG_DEBUG=n, dom0 + stubdom + PoD regression)</summary>

```text
host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a host_ksm=1
Warning: Permanently added '[127.0.0.1]:22942' (ED25519) to the list of known hosts.
dom0_boot_id=774d4350-ab18-4a83-887e-94bb3ee2957d dom0_ksm=0
xen_version            : 4.23-unstable
xen_changeset          : Fri Dec 11 13:07:56 2026 +0100 git:fd1959f-dirty
xen_commandline        : dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot
cc_compiler            : gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0
=== Part A: dom0 (is_control_domain=1) PoD populate_physmap tests ===
Parsing config from /tmp/pod-target-a.cfg
Created paused HVM target pod-target-a domid=1
dom0_pod(domid=1, gfn=0x100001, order=18) -> rc=1 elapsed_us=76 (0.076 ms)
dom0_pod(domid=1, gfn=0x100000, order=18) -> rc=1 elapsed_us=31 (0.031 ms)
dom0_pod(domid=1, gfn=0x100001, order=18) -> rc=1 elapsed_us=10671 (10.671 ms)
dom0_pod(domid=1, gfn=0x200000, order=18) -> rc=1 elapsed_us=4 (0.004 ms)
=== Part B: Non-control XSM_TARGET stubdomain PoD populate_physmap tests ===
Parsing config from /tmp/pod-target-b.cfg
Created paused HVM target pod-target-b domid=2
Parsing config from /tmp/pod-stub.cfg
set_target(stub=3, target=2) -> rc=0
stubdom_wall_ms=20
=== Part C: Normal PoD HVM guest boot regression (memory=128, maxmem=512) ===
Parsing config from /tmp/pod-reg.cfg
--- Xen Test Framework ---
Environment: HVM 64bit (Long mode 4 levels)
XTF Selftests
Test: Exception Table
Test: Userspace execution
Test: NULL unmapped
Test: Unhandled Exception Hook
Test: Exception Table Handler
Test: Custom IDT entry
Test: Driver basic initialisation
Test: vsnprintf() with CRLF expansion
Test: Xenstore read
  Found domid 4
Test result: SUCCESS
```

</details>

<details><summary>Before: stock Xen staging fd1959f (CONFIG_DEBUG=y, dom0 + stubdom serial)</summary>

```text
host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a host_ksm=1
Warning: Permanently added '[127.0.0.1]:22942' (ED25519) to the list of known hosts.
dom0_boot_id=1ddbcaf3-d2bd-44fe-9c21-fcb0c4afe369 dom0_ksm=0
xen_version            : 4.23-unstable
xen_changeset          : Fri Dec 11 13:07:56 2026 +0100 git:fd1959f
xen_commandline        : dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot
cc_compiler            : gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0
=== Part A: dom0 (is_control_domain=1) PoD populate_physmap tests ===
Parsing config from /tmp/pod-target-a.cfg
Created paused HVM target pod-target-a domid=1
dom0_pod(domid=1, gfn=0x100001, order=18) -> rc=1 elapsed_us=296748 (296.748 ms)
dom0_pod(domid=1, gfn=0x100000, order=18) -> rc=1 elapsed_us=100470 (100.470 ms)
dom0_pod(domid=1, gfn=0x100001, order=18) -> rc=1 elapsed_us=376390 (376.390 ms)
dom0_pod(domid=1, gfn=0x200000, order=18) -> rc=1 elapsed_us=5 (0.005 ms)
=== Part B: Non-control XSM_TARGET stubdomain PoD populate_physmap tests ===
Parsing config from /tmp/pod-target-b.cfg
Created paused HVM target pod-target-b domid=2
Parsing config from /tmp/pod-stub.cfg
set_target(stub=3, target=2) -> rc=0
stubdom_wall_ms=898
=== Part C: Normal PoD HVM guest boot regression (memory=128, maxmem=512) ===
Parsing config from /tmp/pod-reg.cfg
--- Xen Test Framework ---
Environment: HVM 64bit (Long mode 4 levels)
XTF Selftests
Test: Exception Table
Test: Userspace execution
Test: NULL unmapped
Test: Unhandled Exception Hook
Test: Exception Table Handler
Test: Custom IDT entry
Test: Driver basic initialisation
Test: vsnprintf() with CRLF expansion
Test: Xenstore read
  Found domid 4
Test result: SUCCESS

--- Xen serial guest console ---
(d3) --- Xen Test Framework ---
(d3) Environment: PV 64bit (Long mode 4 levels)
(d3) EXP-U4-04 non-control target-domain PoD populate_physmap test
(d3) Stubdom running against target domid=2 (cmdline='target=2')
(d3) CASE order18_odd_gfn              domid=2 gfn=0x100001 order=18 -> rc=1 tsc_delta=820883052
(d3) CASE order18_shattered_aligned    domid=2 gfn=0x100000 order=18 -> rc=1 tsc_delta=304216450
(d3) CASE order18_odd_gfn_repeat       domid=2 gfn=0x100001 order=18 -> rc=1 tsc_delta=1088743963
(d3) CASE order9_aligned_valid         domid=2 gfn=0x300000 order=9 -> rc=1 tsc_delta=16006
(d3) Success: stubdom PoD probe completed
(d3) Test result: SUCCESS
(XEN) HVM d4v0 save: CPU
(XEN) HVM d4 save: PIC
(XEN) HVM d4 save: IOAPIC
(XEN) HVM d4v0 save: LAPIC
(XEN) HVM d4v0 save: LAPIC_REGS
(XEN) HVM d4 save: PCI_IRQ
(XEN) HVM d4 save: ISA_IRQ
(XEN) HVM d4 save: PCI_LINK
(XEN) HVM d4 save: PIT
(XEN) HVM d4 save: RTC
(XEN) HVM d4 save: HPET
(XEN) HVM d4 save: PMTIMER
(XEN) HVM d4v0 save: MTRR
(XEN) HVM d4 save: VIRIDIAN_DOMAIN
(XEN) HVM d4v0 save: CPU_XSAVE
(XEN) HVM d4v0 save: VIRIDIAN_VCPU
(XEN) HVM d4v0 save: VMCE_VCPU
(XEN) HVM d4v0 save: TSC_ADJUST
(XEN) HVM d4v0 save: CPU_MSR
(XEN) HVM restore d4: CPU 0
(d4) --- Xen Test Framework ---
(d4) Environment: HVM 64bit (Long mode 4 levels)
(d4) XTF Selftests
(d4) Test: Exception Table
(d4) Test: Userspace execution
(d4) Test: NULL unmapped
(d4) Test: Unhandled Exception Hook
(d4) Test: Exception Table Handler
(d4) Test: Custom IDT entry
(d4) Test: Driver basic initialisation
(d4) Test: vsnprintf() with CRLF expansion
(d4) Test: Xenstore read
(d4)   Found domid 4
(d4) Test result: SUCCESS
```

</details>

<details><summary>After: patched Xen staging fd1959f (CONFIG_DEBUG=y, dom0 + stubdom serial)</summary>

```text
host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a host_ksm=1
Warning: Permanently added '[127.0.0.1]:22942' (ED25519) to the list of known hosts.
dom0_boot_id=ab6de6e8-cf40-4ca1-8b67-900325e5fbc4 dom0_ksm=0
xen_version            : 4.23-unstable
xen_changeset          : Fri Dec 11 13:07:56 2026 +0100 git:fd1959f-dirty
xen_commandline        : dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot
cc_compiler            : gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0
=== Part A: dom0 (is_control_domain=1) PoD populate_physmap tests ===
Parsing config from /tmp/pod-target-a.cfg
Created paused HVM target pod-target-a domid=1
dom0_pod(domid=1, gfn=0x100001, order=18) -> rc=1 elapsed_us=700 (0.700 ms)
dom0_pod(domid=1, gfn=0x100000, order=18) -> rc=1 elapsed_us=325 (0.325 ms)
dom0_pod(domid=1, gfn=0x100001, order=18) -> rc=1 elapsed_us=104504 (104.504 ms)
dom0_pod(domid=1, gfn=0x200000, order=18) -> rc=1 elapsed_us=5 (0.005 ms)
=== Part B: Non-control XSM_TARGET stubdomain PoD populate_physmap tests ===
Parsing config from /tmp/pod-target-b.cfg
Created paused HVM target pod-target-b domid=2
Parsing config from /tmp/pod-stub.cfg
set_target(stub=3, target=2) -> rc=0
stubdom_wall_ms=150
=== Part C: Normal PoD HVM guest boot regression (memory=128, maxmem=512) ===
Parsing config from /tmp/pod-reg.cfg
--- Xen Test Framework ---
Environment: HVM 64bit (Long mode 4 levels)
XTF Selftests
Test: Exception Table
Test: Userspace execution
Test: NULL unmapped
Test: Unhandled Exception Hook
Test: Exception Table Handler
Test: Custom IDT entry
Test: Driver basic initialisation
Test: vsnprintf() with CRLF expansion
Test: Xenstore read
  Found domid 4
Test result: SUCCESS

--- Xen serial guest console ---
(d3) --- Xen Test Framework ---
(d3) Environment: PV 64bit (Long mode 4 levels)
(d3) EXP-U4-04 non-control target-domain PoD populate_physmap test
(d3) Stubdom running against target domid=2 (cmdline='target=2')
(d3) CASE order18_odd_gfn              domid=2 gfn=0x100001 order=18 -> rc=0 tsc_delta=5848
(d3) CASE order18_shattered_aligned    domid=2 gfn=0x100000 order=18 -> rc=0 tsc_delta=3542
(d3) CASE order18_odd_gfn_repeat       domid=2 gfn=0x100001 order=18 -> rc=0 tsc_delta=5222
(d3) CASE order9_aligned_valid         domid=2 gfn=0x300000 order=9 -> rc=1 tsc_delta=14626
(d3) Success: stubdom PoD probe completed
(d3) Test result: SUCCESS
(XEN) HVM d4v0 save: CPU
(XEN) HVM d4 save: PIC
(XEN) HVM d4 save: IOAPIC
(XEN) HVM d4v0 save: LAPIC
(XEN) HVM d4v0 save: LAPIC_REGS
(XEN) HVM d4 save: PCI_IRQ
(XEN) HVM d4 save: ISA_IRQ
(XEN) HVM d4 save: PCI_LINK
(XEN) HVM d4 save: PIT
(XEN) HVM d4 save: RTC
(XEN) HVM d4 save: HPET
(XEN) HVM d4 save: PMTIMER
(XEN) HVM d4v0 save: MTRR
(XEN) HVM d4 save: VIRIDIAN_DOMAIN
(XEN) HVM d4v0 save: CPU_XSAVE
(XEN) HVM d4v0 save: VIRIDIAN_VCPU
(XEN) HVM d4v0 save: VMCE_VCPU
(XEN) HVM d4v0 save: TSC_ADJUST
(XEN) HVM d4v0 save: CPU_MSR
(XEN) HVM restore d4: CPU 0
(d4) --- Xen Test Framework ---
(d4) Environment: HVM 64bit (Long mode 4 levels)
(d4) XTF Selftests
(d4) Test: Exception Table
(d4) Test: Userspace execution
(d4) Test: NULL unmapped
(d4) Test: Unhandled Exception Hook
(d4) Test: Exception Table Handler
(d4) Test: Custom IDT entry
(d4) Test: Driver basic initialisation
(d4) Test: vsnprintf() with CRLF expansion
(d4) Test: Xenstore read
(d4)   Found domid 4
(d4) Test result: SUCCESS
```

</details>
