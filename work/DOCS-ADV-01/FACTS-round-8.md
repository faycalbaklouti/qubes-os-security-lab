# DOCS-ADV-01: sources for the facts that changed after round 7

Collected on 15 December 2026 between 21:10 and 21:35 UTC. Each item quotes the source verbatim, so you can check the pages against it without searching.

## 1. Xen packages and advisories (00a, RETRACTED-00c, RETRACTED-00f, README of folder 01)

Qubes `qubes-vmm-xen`, branch `release4.3` (`git log --format="%h %ci %s" -6 origin/release4.3`):

```
60777e8 2026-12-15 21:33:50 +0100 version 4.19.6-9
b645d88 2026-12-15 21:33:39 +0100 Apply XSA-552 patches
b65c59e 2026-12-15 14:23:55 +0100 version 4.19.6-8
3bc16d3 2026-12-15 14:23:26 +0100 archlinux: adjust build deps: iasl->acpica
6891a9a 2026-12-15 14:14:37 +0100 Apply XSA-537 and XSA-538 patches
9a0e6ec 2026-12-04 05:38:32 +0100 version 4.19.6-7
```

Files and functions the new patches change (`grep -E '^(\+\+\+|@@)'`):

```
0511-xsa537.patch: xen/common/memory.c, xenmem_add_to_physmap()
0512-xsa538.patch: xen/arch/x86/mm/p2m-pt.c, p2m_pt_set_entry()
0513-xsa552-4.19-1.patch: xen/arch/x86/domain.c do_vcpu_op(), xen/arch/x86/x86_64/domain.c compat_vcpu_op(), xen/common/domain.c common_vcpu_op(), xen/include/public/vcpu.h
0514-xsa552-4.19-2.patch: xen/arch/x86/domain.c time_area_populate()/do_vcpu_op(), asm/domain.h, xen/arch/x86/x86_64/domain.c compat_vcpu_op(), xen/common/domain.c map_guest_area()
11325-xen-419-ioreq-p2m-uaf.patch (this repository, 00a): xen/arch/x86/hvm/ioreq.c, xen/common/ioreq.c, xen/include/xen/ioreq.h
11327-02-xen-419-vcpu-time-area-uaf.patch (this repository): xen/arch/x86/domain.c do_vcpu_op(), xen/arch/x86/x86_64/domain.c compat_vcpu_op(), xen/common/domain.c map_guest_area()
```

The same hunk in `0514-xsa552-4.19-2.patch` and in this repository's `11327-02`:

```
@@ -1638,7 +1638,8 @@ int map_guest_area(struct vcpu *v, paddr_t gaddr, unsigned int size,
             write_atomic(&vcpu_info(v, evtchn_pending_sel), ~0);
         vcpu_mark_events_pending(v);
 
-        force_update_vcpu_system_time(v);
+        if ( v == current )
+            force_update_vcpu_system_time(v);
     }
```

xenbits advisory list and advisory-552 (https://xenbits.xen.org/xsa/advisory-552.html):

```
XSA-552  Public release 2026-12-15 19:21  CVE-2026-142569  x86: race between update and replacement of a vCPU's time area
XSA-543  Public release 2026-12-03 21:20  CVE-2026-142564  x86: insufficient grant unmapping checks for HVM domains
ISSUE DESCRIPTION: x86 guests can register, for each vCPU, an area of their memory which Xen keeps updated with time information. A guest can modify the registration for one vCPU from another vCPU, resulting in an update to the time information in the area. If multiple modifications rate, the new contents can be written into an address which has been unmapped, or reused for a new purpose.
CREDITS: This issue was discovered by an automated scan run by AMD. It was subsequently reported by Anthropic's OSS-Scanner service.
DEPLOYMENT DURING EMBARGO: The issue was (also) reported in public.
```

No advisory in the list up to XSA-552 concerns the ioreq server or legacy ioreq GFNs.

qubes-secpack QSB-126 and QSB-130:

```
Qubes Security Bulletin 126   2026-12-04
On 2026-12-03, the Xen Project published XSA-543, "x86: insufficient grant unmapping checks for HVM domains" (CVE-2026-142564)

Qubes Security Bulletin 130   2026-12-15   Xen memory handling issues (XSA-537, XSA-538)
For Qubes 4.3, in dom0: - Xen packages, version 4.19.6-8
```

yum.qubes-os.org r4.3 host/fc41, checked 2026-12-15 21:13 and 21:27 UTC (newest version per repository):

```
current          | kernel 6.18.64-1; kernel-latest 7.3.5-1; kernel-612 6.12.118-1; kernel-qubes-vm 6.18.64-1; kernel-latest-qubes-vm 7.3.5-1; kernel-612-qubes-vm 6.12.118-1; xen-hypervisor 4.19.6-7; qubes-gui-daemon 4.3.18-1
current-testing  | kernel 6.18.68-1; kernel-latest 7.3.9-1; kernel-612 6.12.122-1; kernel-qubes-vm 6.18.68-1; kernel-latest-qubes-vm 7.3.9-1; kernel-612-qubes-vm 6.12.122-1; xen-hypervisor 4.19.6-9; qubes-gui-daemon 4.3.20-1
security-testing | kernel 6.18.66-2; kernel-latest 7.3.7-2; kernel-612 6.12.120-2; kernel-qubes-vm 6.18.66-2; kernel-latest-qubes-vm 7.3.7-2; kernel-612-qubes-vm 6.12.120-2; xen-hypervisor 4.19.6-9; qubes-gui-daemon 4.3.20-1
```

At 13:20 UTC the same day `current` still had `xen-hypervisor` 4.19.6-5.

## 2. Linux stable releases (01-HIGH, 06-MEDIUM, README of folder 01)

kernel.org ChangeLogs, `grep -n` for the commit subjects of the XSA-544, XSA-546 and XSA-547 fixes:

```
ChangeLog-7.3.9:    5419 xen-netback: reset the hash configuration when the control ring goes away
                    5466 xen-netback: serialise multicast filter list updates across queues
                    5521 xen/blkback: avoid freeing xenbus-device before end of use
                    5544 xen/events: take xenbus device reference for events
ChangeLog-6.12.122: 2902, 2949, 3004, 3027 (the same four subjects)
ChangeLog-6.18.68:  5279, 5326, 5381, 5404 (the same four subjects)
ChangeLog-7.3.8, ChangeLog-6.12.121: none of the four subjects
```

QSB-129, Patching section:

```
For Qubes 4.3, in dom0:
- Linux kernel packages, version 7.3.7-2, 6.18.66-2, 6.12.120-2
...
By default, qube kernels are provided by dom0. However, advanced users may instead opt to install a different kernel inside of a qube
```

## 3. Stock qubesd firewall loading (05-MEDIUM)

qubes-core-admin tag `v4.3.53`, `qubes/vm/mix/net.py`:

```
    @property
    def firewall(self):
        if self._firewall is None:
            self._firewall = qubes.firewall.Firewall(self)
        return self._firewall
...
    @qubes.events.handler("domain-start")
    async def on_domain_started_net(self, event, **kwargs):
        ...
        if self.netvm:
            self.netvm.reload_firewall_for_vm(self)  # pylint: disable=no-member
```

`qubes/firewall.py`: `Firewall.__init__(self, vm, load=True)` calls `self.load()`. `load()` reads `firewall.xml` or calls `load_defaults()` and schedules nothing; only `save()` computes `nearest_expire` and schedules the timer.

## 4. Other sources

- Trace 28, lines 11 to 24: `table ip qubes { chain forward { ... iifgroup 1 counter packets 0 bytes 0 drop } }` on `fw-net-test`, then TEST 1 (#11318), and later tests for #11319 and #11321 only.
- Trace 33: `enable rc=-1 errno=22 (Invalid argument)` on the paths that enable the ioreq server before its pages are mapped; `PROBE_MAPPED=0`; runs from dom0, `sys-usb-dm` and `sys-net-dm`.
- `proofs/QubesOS__qubes-core-agent-linux__705/README.md`: forward chain after the change `policy drop` + `iifgroup { 2, 3 } accept` + `iifgroup "default" meta iifkind "bridge" accept`; "container on `br-l4` -> uplink 4/4 | 4/4"; "uplink `isp0` -> docker-style bridge `br-l4` 4/4 replies | 0/4"; "Inbound `docker -p` port forwards from an uplink now need a `custom-forward` rule (stated in the PR); not run."
- `patches/verified/core-python/11317b-...-main.patch`: `DANGEROUS_RESTORED_FEATURES = ( 'tag-created-vm-with', ...`
- `verification/maintainer-triage/11317-bounded-restore-observation.md`: "`untrusted` was given a leftover `backup-restore-mgmt` tag and `tag-created-vm-with` feature".
- qubes-gui-daemon commit `9795a4e` "Always block on vchan I/O by default": "Fixes: QubesOS/qubes-issues#8887".
- GitHub API, QubesOS/qubes-issues#11367: state closed, state_reason not_planned, closed_by `github-actions[bot]`, closed_at 2026-12-11T09:59:42Z.
- `reproducers/H12-01-to-04-firewall-nftables/test_c2_and_c4.py` line 40: `=== TEST C2B: conntrack_get_connections() skips ICMP/ICMPv6/GRE/6in4 ===`.
