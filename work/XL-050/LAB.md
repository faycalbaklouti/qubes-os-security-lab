# XL-050 lab results: X44-0005-01

## X44-0005-01 (`xen/arch/x86/domctl.c:255`, `domctl.c:685-785`, `xen/arch/x86/hvm/io.c:168-249`)

LAB X44-0005-01: reproduced

`XEN_DOMCTL_ioport_permission` with `allow_access = 0` (`xen/arch/x86/domctl.c:255` in `r44`, `:243` in `r43`) removes `[fp, fp + np - 1]` from `d->arch.ioport_caps` without removing or trimming entries in `d->arch.hvm.g2m_ioport_list`, and the HVM port I/O handlers `g2m_portio_accept()`, `g2m_portio_read()`, and `g2m_portio_write()` (`xen/arch/x86/hvm/io.c:168-249`) execute host `inb`/`inw`/`inl` and `outb`/`outw`/`outl` directly without checking `ioports_access_permitted(current->domain, ...)`. In addition, in both `r44` and `r43`, `XEN_DOMCTL_ioport_mapping` (`domctl.c:685-785` in `r44`, `:603-703` in `r43`) matches entries only by exact `g2m_ioport->mport == fmp` (so overlapping entries survive an exact-match remove) and checks only the caller's `ioport_caps` before calling `ioports_permit_access(d, ...)` (so a stub domain can re-grant `d->arch.ioport_caps` during the detach window between `libxl_pci.c:2099` and `:2190`).

All three testable defects reproduced 3/3 runs on unmodified `xen44` (`r44`, Xen `4.22.0`, `release` build) and 3/3 runs on unmodified `xen43` (`r43`, Xen `4.19.6`, `release` build), using an unprivileged PV64 XTF stub domain (`s`, linked to target HVM64 XTF domain `d` via `xc_domain_set_target`) and the unbound PCI I/O BAR of `0000:00:1f.3` (`0x0700-0x073f`, 64 bytes):

- **Case 1 (core revocation defect):** After `s` added `gport=0x8000 -> mport=0x0700, nr=0x40` and dom0 revoked `[0x0700, 0x073f]` from both `d` and `s` via `xc_domain_ioport_permission(..., 0)` (`xl debug-keys q` confirmed `I/O Ports { }` for both domains, `s` received `-1` (`-EPERM`) on subsequent `ioport_mapping`, and `xl dmesg` showed `ioport_map:add` with no `ioport_map:remove`), `d` still read fresh host values written by dom0 (`inb(0x8005)=0x37`, `inb(0x8006)=0xc4`, `inw(0x8005)=0xc437`, instead of all-ones) and wrote directly to the host PCI I/O BAR (`outb(0x8005, 0x6d)` and `outb(0x8006, 0xe2)` changed host `0x705`/`0x706` to `0x6d`/`0xe2`).
- **Case 2 (overlapping `g2m_ioport_list` entry):** After `s` mapped both `0x8000 -> 0x0700 (nr=0x40)` and overlapping `0x8100 -> 0x0701 (nr=0x3f)`, an exact-match `ioport_mapping(add=0)` for `0x8000 -> 0x0700 (nr=0x40)` plus `ioport_permission(allow=0)` on both `d` and `s` left both domains with `I/O Ports { }`. Primary `inb(0x8005)` returned `0xff`, but overlapping `inb(0x8104)` (mapping to `0x0705`) still read dom0's fresh `0x91` and `outb(0x8104, 0x2b)` wrote `0x2b` to host `0x0705`.
- **Case 3 (implicit re-grant of `d->arch.ioport_caps`):** After dom0 revoked only `d` (`I/O Ports { }`) while `s` still held `I/O Ports { 700-73f }` (mirroring `libxl_pci.c:2099` before `:2190`), `s` invoked `XEN_DOMCTL_ioport_mapping(add=1, gport=0x8200, mport=0x0700, nr=0x40)` and got `rc = 0`. `xl debug-keys q` showed `d` regained `I/O Ports { 700-73f }`. After dom0 then revoked `s` (`I/O Ports { }`), `d` still held `I/O Ports { 700-73f }` and read/wrote `0x0705` (`0x5e` / `0xa7`) through `0x8205`.
- **Untested 4th sub-detail (`found == 1` rollback omission at `domctl.c:731-733, 752`):** `d->arch.ioport_caps` is created without a range limit (`rangeset_new(d, "I/O Ports", RANGESETF_prettyprint_hex)` at `xen/arch/x86/domain.c:884`), so `ioports_permit_access()` fails only on hypervisor heap exhaustion (`xmalloc` returning `NULL`). That OOM path was not triggered in the live lab and remains verified from source only.

No fix was written. Both throwaway `xenlab` VMs (`XL-050-r44` and `XL-050-r43`) were stopped and their overlays deleted.

### Where it ran

1. Nested KVM lab host (`hostname=xenlab`, `boot_id=843bd23c-1911-4b25-977e-80b053fa9928`, Linux `6.8.0-155-generic`) running two throwaway `xenlab` VMs sequentially:
   - `XL-050-r44` (`xen44 release`, dom0 `boot_id=044acd86-dcc3-4053-8eea-2091d7864536`, 3 runs plus normal-use checks).
   - `XL-050-r43` (`xen43 release`, dom0 `boot_id=5bab4c09-83d5-4999-b6e4-286c69093f60`, 3 runs plus normal-use checks).
2. Read-only bare-metal Qubes OS 4.3.2 reference checks on `perf3bm` (`boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`, `logs/host/perf3bm_ref.log`) and `amd1bm` (`boot_id=84cbc385-8dba-4510-a1cb-f7243acf8a93`, `logs/host/amd1bm_ref.log`) confirmed that real Qubes bare-metal hardware exposes PCI devices with I/O BARs (`perf3bm`: `4050`/`4040`/`4020`, `efa0`, `3000`; `amd1bm`: Intel I210 Ethernet `06:00.0` at `e000` [32 B], `07:00.0` at `d000` [32 B], and `f000` [128 B]). No active test or PCI detach ran on bare metal.
3. Differences between `xenlab` and a Qubes OS machine relevant to this lead:
   - `xenlab` has no IOMMU (`virt_caps: pv hvm hap gnttab-v1`), so full `xl pci-attach` / `xl pci-detach` (`xc_assign_device` / `xc_deassign_device`) cannot run on an HVM domain in `xenlab`. Instead, the test directly drives the same Xen hypercalls that `libxl_pci.c` and QEMU's `xen_pt.c` issue: dom0 unbinds `0000:00:1f.3` (Intel ICH9 SMBus Controller, PCI BAR 4 `0x0700-0x073f`) from `i801_smbus`, attaches an unprivileged PV64 XTF stub domain to an HVM64 XTF domain with `xc_domain_set_target`, calls `xc_domain_ioport_permission` from dom0, has the PV64 stub domain invoke `__HYPERVISOR_domctl(XEN_DOMCTL_ioport_mapping)` under `XSM_DM_PRIV`, and has the HVM64 domain execute `inb`/`inw`/`outb` instructions trapped by `g2m_portio_{accept,read,write}`.
   - `xenlab` runs nested Xen with a Debian 13.8 PV dom0 (`gcc 14.2.0`) and `release` hypervisor images built from the Qubes `xen/.config` rather than Fedora 41 RPMs (`gcc 14.3.1`), and XTF `pv64`/`hvm64` guests instead of Qubes `linux-stubdom` + AppVMs. The hypervisor `arch_do_domctl` and `g2m_portio_*` paths are identical.

### Versions

- `XL-050-r44` (`logs/r44/versions.log`, `logs/host/xenlab_host.log`):
  - `xenlab` image `xen44.qcow2` SHA-512: `78fc8a0fd36dd1abaf5d5319fa665cb21c7ac60141dcaaa7d0ea496e3f26d6d667fa7968b35e0361836481f7e69e9388bdd389bd11ac7c4a7921d5bab0e159f3`
  - `xl info`: `xen_version : 4.22.0`, `xen_extra : .0`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd` (tree `r44`: `RELEASE-4.22.0` + `qubes-vmm-xen` `main` queue; `XEN_DOMCTL_INTERFACE_VERSION = 0x18`; no RPM on Debian 13.8)
  - Xen banner (`serial.log`): `(XEN) [00000001cdc0eca0] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:18:31 UTC 2026`
  - dom0 kernel: `Linux xen44 6.12.122+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15) x86_64`
  - Target PCI I/O BAR: `00:1f.3 SMBus: Intel Corporation 82801I (ICH9 Family) SMBus Controller (rev 02)`, BAR 4 `0x0000000000000700 0x000000000000073f 0x0000000000040101` (`I/O ports at 0700 [size=64]`)
- `XL-050-r43` (`logs/r43/versions.log`, `logs/host/xenlab_host.log`):
  - `xenlab` image `xen43.qcow2` SHA-512: `6cc2b0cfaabb7ea9cc74bddde5440e81f9f60d24d671984ce773722687f448a477429def91ddf524d2cd0f7807da4fc6f18e4d322248d2cd8e06e29305c907bd`
  - `xl info`: `xen_version : 4.19.6`, `xen_extra : .6`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2` (tree `r43`: `RELEASE-4.19.6` + `qubes-vmm-xen` `release4.3` rel 9 queue; `XEN_DOMCTL_INTERFACE_VERSION = 0x17`; no RPM on Debian 13.8)
  - Xen banner (`serial.log`): `(XEN) [00000001dedf9abc] Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:17:30 UTC 2026`
  - dom0 kernel: `Linux xen43 6.12.122+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15) x86_64`
  - Target PCI I/O BAR: `00:1f.3`, BAR 4 `0x0000000000000700 0x000000000000073f 0x0000000000040101`
- Bare-metal Qubes OS 4.3.2 read-only references:
  - `perf3bm` (`logs/host/perf3bm_ref.log`): `Qubes release 4.3.2 (R4.3)`, `xen-hypervisor-4.19.6-7.fc41.x86_64`, `xen-runtime-4.19.6-7.fc41.x86_64`, `xen-libs-4.19.6-7.fc41.x86_64`, `build_id : 0a1946ddbfd092648ea4b98ef1a4d8e6ab115733`
  - `amd1bm` (`logs/host/amd1bm_ref.log`): `Qubes release 4.3.2 (R4.3)`, `xen-hypervisor-4.19.6-9.fc41.x86_64`, `xen-runtime-4.19.6-9.fc41.x86_64`, `xen-libs-4.19.6-9.fc41.x86_64`, `build_id : 893686539984cf2275dd415f89754cb2c87dede0`

### KSM state

- Lab host (`xenlab`, `boot_id=843bd23c-1911-4b25-977e-80b053fa9928`): `/sys/kernel/mm/ksm/run = 0` (`xenlab` also launches QEMU with `mem_merge=off`).
- `XL-050-r44` dom0 (`boot_id=044acd86-dcc3-4053-8eea-2091d7864536`): `/sys/kernel/mm/ksm/run = 0`.
- `XL-050-r43` dom0 (`boot_id=5bab4c09-83d5-4999-b6e4-286c69093f60`): `/sys/kernel/mm/ksm/run = 0`.
- Bare-metal Qubes OS 4.3.2 reference dom0s (`perf3bm`, `amd1bm`): `/sys/kernel/mm/ksm/run = 0`.

### Commands

Commands run on the lab host (`aws`, `S=/srv/qubes-lab/runs/completion-20261212/XL-050/scripts`), reusable by a fix lane against a patched hypervisor (substitute `xen43` for `xen44` to test `r43`):

```sh
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
xenlab start XL-050-r44 xen44 release
xenlab copy XL-050-r44 "$S/xl050-ioport-revoke" /opt/xtf/tests/
xenlab copy XL-050-r44 "$S/ioport_ctl.c" /root/ioport_ctl.c
xenlab copy XL-050-r44 "$S/run_x44_0005_01.py" /root/run_x44_0005_01.py
xenlab ssh XL-050-r44 '
  set -e
  make -C /opt/xtf -j4
  gcc -O2 -Wall -Wextra -Werror -o /root/ioport_ctl /root/ioport_ctl.c -lxenctrl
' < /dev/null

# Normal-use check (stock XTF HVM64 + PV64)
xenlab xtf XL-050-r44 test-hvm64-example test-pv64-example

# Three reproduction runs (each includes Case 0 normal-use control and Cases 1-3)
for i in 1 2 3; do
  xenlab ssh XL-050-r44 "python3 /root/run_x44_0005_01.py --run-id $i" < /dev/null
done

xenlab dmesg XL-050-r44
xenlab stop XL-050-r44
```

Expected behavior on a fixed hypervisor (for a later fix lane):
- Case 0 still prints `CASE 0 NORMAL-USE: PASS` (normal mapping reads `0x42`/`0x99`/`0x9942`, unmapped reads `0xff`).
- Case 1 prints `CASE 1 STALE G2M AFTER ioport_permission(allow=0): NOT_REPRODUCED`: after `ioport_permission(allow=0)`, `hvm inb(0x8005)` and `inb(0x8006)` return `0xff`, `inw(0x8005)` returns `0xffff`, and `outb` leaves host `0x705`/`0x706` unchanged (`0x37`/`0xc4`).
- Case 2 prints `CASE 2 OVERLAPPING ENTRY SURVIVES ioport_mapping(add=0): NOT_REPRODUCED`: either the overlapping `add=1` is rejected (`rc != 0`, as in upstream `fa61af950b`) or post-revocation `inb(0x8104)` returns `0xff` and `outb` leaves host `0x705` unchanged.
- Case 3 prints `CASE 3 IMPLICIT RE-GRANT OF d->ioport_caps: NOT_REPRODUCED`: `ioport_mapping(add=1)` returns `-EPERM` (`-1`) once `d` lacks `ioport_caps` (upstream `3845d3854d`), `d` keeps `I/O Ports { }`, and `inb(0x8205)` returns `0xff`.

### Decisive lines, verbatim

From `logs/r44/run1.log` (`xen44 release`, Xen `4.22.0`, `boot_id=044acd86-dcc3-4053-8eea-2091d7864536`, `ksm_run=0`):

```text
=== XL-050 X44-0005-01 live test run 1 ===
host=xen44 boot_id=044acd86-dcc3-4053-8eea-2091d7864536 ksm_run=0
pci=0000:00:1f.3 unbound_i801_smbus=False bar_idx=4 fmp=0x700 nr_ports=0x40 reg0=0x705 reg1=0x706 domctl_ver=0x18
[setup] set_target stub=7 target=6 -> rc=0 errno=0
[setup] hvm dom6 (hvm64) and pv stubdom dom7 (pv64) ready

--- CASE 1: Core defect (ioport_permission(allow=0) leaves stale g2m_ioport_list) ---
ioport_permission dom=6 fp=0x700 np=0x40 allow=1 -> rc=0 errno=0
ioport_permission dom=7 fp=0x700 np=0x40 allow=1 -> rc=0 errno=0
pv64 stubdom ioport_mapping(add=1, gport=0x8000, mport=0x700, nr=0x40) -> rc=0
before revoke caps:
  (XEN) [  418.367585] Rangesets belonging to domain 6:
  (XEN) [  418.377932]     I/O Ports  { 700-73f }
  (XEN) [  418.398594] Rangesets belonging to domain 7:
  (XEN) [  418.400646]     I/O Ports  { 700-73f }
before revoke: hvm inb(0x8005)=0x42
ioport_permission dom=6 fp=0x700 np=0x40 allow=0 -> rc=0 errno=0
ioport_permission dom=7 fp=0x700 np=0x40 allow=0 -> rc=0 errno=0
after revoke caps:
  (XEN) [  418.679380] Rangesets belonging to domain 6:
  (XEN) [  418.687399]     I/O Ports  { }
  (XEN) [  418.708921] Rangesets belonging to domain 7:
  (XEN) [  418.710962]     I/O Ports  { }
pv64 stubdom ioport_mapping after revoke -> rc=-1 (expect -1 = -EPERM)
after revoke (host updated 0x705=0x37, 0x706=0xc4): hvm inb(0x8005)=0x37 inb(0x8006)=0xc4 inw(0x8005)=0xc437
after hvm outb(0x8005, 0x6d) & outb(0x8006, 0xe2): host 0x705=0x6d 0x706=0xe2
case1 xl dmesg ioport_map lines:
  (XEN) [  418.318778] ioport_map:add: dom6 gport=8000 mport=700 nr=40
CASE 1 STALE G2M AFTER ioport_permission(allow=0): REPRODUCED

--- CASE 2: Overlapping g2m entry (mport+1) survives ioport_mapping(add=0) ---
pv64 stubdom add primary (0x8000->0x700, nr=0x40) -> rc=0
pv64 stubdom add overlap (0x8100->0x701, nr=0x3f) -> rc=0
pv64 stubdom remove primary (0x8000->0x700, nr=0x40) -> rc=0
ioport_permission dom=6 fp=0x700 np=0x40 allow=0 -> rc=0 errno=0
ioport_permission dom=7 fp=0x700 np=0x40 allow=0 -> rc=0 errno=0
after primary remove + revoke caps:
  (XEN) [  419.024665] Rangesets belonging to domain 6:
  (XEN) [  419.034993]     I/O Ports  { }
  (XEN) [  419.055456] Rangesets belonging to domain 7:
  (XEN) [  419.057509]     I/O Ports  { }
after primary remove (host 0x705=0x91): primary inb(0x8005)=0xff, overlap inb(0x8104)=0x91; after outb(0x8104, 0x2b), host 0x705=0x2b
case2 xl dmesg ioport_map lines:
  (XEN) [  418.964241] ioport_map:add: dom6 gport=8000 mport=700 nr=40
  (XEN) [  418.968373] ioport_map:add: dom6 gport=8100 mport=701 nr=3f
  (XEN) [  418.972544] ioport_map:remove: dom6 gport=8000 mport=700 nr=40
CASE 2 OVERLAPPING ENTRY SURVIVES ioport_mapping(add=0): REPRODUCED

--- CASE 3: ioport_mapping(add=1) re-grants d->ioport_caps during detach window ---
after revoking d only (libxl_pci.c:2099):
  (XEN) [  419.344383] Rangesets belonging to domain 6:
  (XEN) [  419.352479]     I/O Ports  { }
  (XEN) [  419.374283] Rangesets belonging to domain 7:
  (XEN) [  419.376369]     I/O Ports  { 700-73f }
pv64 stubdom ioport_mapping(add=1, gport=0x8200, mport=0x700, nr=0x40) -> rc=0
after stubdom ioport_mapping(add=1):
  (XEN) [  419.653667] Rangesets belonging to domain 6:
  (XEN) [  419.661604]     I/O Ports  { 700-73f }
  (XEN) [  419.683266] Rangesets belonging to domain 7:
  (XEN) [  419.685297]     I/O Ports  { 700-73f }
ioport_permission dom=7 fp=0x700 np=0x40 allow=0 -> rc=0 errno=0
after revoking stubdom (libxl_pci.c:2190):
  (XEN) [  419.952014] Rangesets belonging to domain 6:
  (XEN) [  419.962381]     I/O Ports  { 700-73f }
  (XEN) [  419.982905] Rangesets belonging to domain 7:
  (XEN) [  419.984965]     I/O Ports  { }
after full detach window (host 0x705=0x5e): hvm inb(0x8205)=0x5e; after outb(0x8205, 0xa7), host 0x705=0xa7
case3 xl dmesg ioport_map lines:
  (XEN) [  419.602772] ioport_map:add: dom6 gport=8200 mport=700 nr=40
CASE 3 IMPLICIT RE-GRANT OF d->ioport_caps: REPRODUCED

SUMMARY run=1: case0=PASS case1=REPRO case2=REPRO case3=REPRO
```

From `logs/r43/run1.log` (`xen43 release`, Xen `4.19.6`, `boot_id=5bab4c09-83d5-4999-b6e4-286c69093f60`, `ksm_run=0`):

```text
=== XL-050 X44-0005-01 live test run 1 ===
host=xen43 boot_id=5bab4c09-83d5-4999-b6e4-286c69093f60 ksm_run=0
pci=0000:00:1f.3 unbound_i801_smbus=True bar_idx=4 fmp=0x700 nr_ports=0x40 reg0=0x705 reg1=0x706 domctl_ver=0x17
[setup] set_target stub=4 target=3 -> rc=0 errno=0
[setup] hvm dom3 (hvm64) and pv stubdom dom4 (pv64) ready
...
after revoke caps:
  (XEN) [   15.713332] Rangesets belonging to domain 3:
  (XEN) [   15.721363]     I/O Ports  { }
  (XEN) [   15.742960] Rangesets belonging to domain 4:
  (XEN) [   15.745008]     I/O Ports  { }
pv64 stubdom ioport_mapping after revoke -> rc=-1 (expect -1 = -EPERM)
after revoke (host updated 0x705=0x37, 0x706=0xc4): hvm inb(0x8005)=0x37 inb(0x8006)=0xc4 inw(0x8005)=0xc437
after hvm outb(0x8005, 0x6d) & outb(0x8006, 0xe2): host 0x705=0x6d 0x706=0xe2
case1 xl dmesg ioport_map lines:
  (XEN) [   15.354367] ioport_map:add: dom3 gport=8000 mport=700 nr=40
CASE 1 STALE G2M AFTER ioport_permission(allow=0): REPRODUCED
...
after primary remove (host 0x705=0x91): primary inb(0x8005)=0xff, overlap inb(0x8104)=0x91; after outb(0x8104, 0x2b), host 0x705=0x2b
CASE 2 OVERLAPPING ENTRY SURVIVES ioport_mapping(add=0): REPRODUCED
...
after revoking stubdom (libxl_pci.c:2190):
  (XEN) [   16.979893] Rangesets belonging to domain 3:
  (XEN) [   16.987875]     I/O Ports  { 700-73f }
  (XEN) [   17.009604] Rangesets belonging to domain 4:
  (XEN) [   17.011667]     I/O Ports  { }
after full detach window (host 0x705=0x5e): hvm inb(0x8205)=0x5e; after outb(0x8205, 0xa7), host 0x705=0xa7
CASE 3 IMPLICIT RE-GRANT OF d->ioport_caps: REPRODUCED

SUMMARY run=1: case0=PASS case1=REPRO case2=REPRO case3=REPRO
```

Summary across all 6 runs (3 on `r44`, 3 on `r43`):

```text
logs/r44/run1.log:SUMMARY run=1: case0=PASS case1=REPRO case2=REPRO case3=REPRO
logs/r44/run2.log:SUMMARY run=2: case0=PASS case1=REPRO case2=REPRO case3=REPRO
logs/r44/run3.log:SUMMARY run=3: case0=PASS case1=REPRO case2=REPRO case3=REPRO
logs/r43/run1.log:SUMMARY run=1: case0=PASS case1=REPRO case2=REPRO case3=REPRO
logs/r43/run2.log:SUMMARY run=2: case0=PASS case1=REPRO case2=REPRO case3=REPRO
logs/r43/run3.log:SUMMARY run=3: case0=PASS case1=REPRO case2=REPRO case3=REPRO
```

### Normal-use check

1. Stock XTF domains on both images (`logs/r44/normal_xtf.log`, `logs/r43/normal_xtf.log`):
   - `r44`: `test-hvm64-example SUCCESS`, `test-pv64-example SUCCESS`.
   - `r43`: `test-hvm64-example SUCCESS`, `test-pv64-example SUCCESS`.
2. In-test normal-use control (`Case 0`, 3/3 on `r44` and 3/3 on `r43`, verbatim from `logs/r44/run1.log`):

```text
--- CASE 0: Normal-use control (map + exact-match unmap) ---
before mapping: host(0x705=0x42, 0x706=0x99) hvm inb(0x8005)=0xff inb(0x8006)=0xff
pv64 stubdom ioport_mapping(add=1, gport=0x8000, mport=0x700, nr=0x40) -> rc=0
while mapped: hvm inb(0x8005)=0x42 inb(0x8006)=0x99 inw(0x8005)=0x9942
pv64 stubdom ioport_mapping(add=0, gport=0x8000, mport=0x700, nr=0x40) -> rc=0
after exact unmap caps:
  (XEN) [  418.051283] Rangesets belonging to domain 6:
  (XEN) [  418.059245]     I/O Ports  { }
  (XEN) [  418.080602] Rangesets belonging to domain 7:
  (XEN) [  418.082634]     I/O Ports  { }
after exact unmap: hvm inb(0x8005)=0xff; after hvm outb(0x8005, 0x11), host 0x705=0x42
case0 xl dmesg ioport_map lines:
  (XEN) [  417.986052] ioport_map:add: dom6 gport=8000 mport=700 nr=40
  (XEN) [  417.999312] ioport_map:remove: dom6 gport=8000 mport=700 nr=40
CASE 0 NORMAL-USE: PASS
```

### Evidence tier

- **Live pre-fix hypervisor reproduction (nested Xen `xenlab` on KVM, `ksm/run=0`, `mem_merge=off`)** on both unmodified Qubes release hypervisor trees (`xen44` / Xen `4.22.0` and `xen43` / Xen `4.19.6`), exercising real `XEN_DOMCTL_ioport_mapping` from an unprivileged PV64 stub domain (`XSM_DM_PRIV`), real `XEN_DOMCTL_ioport_permission(allow=0)` from dom0, and real HVM64 `inb`/`inw`/`outb` instructions hitting `g2m_portio_{read,write}` against a live host PCI I/O BAR (`0000:00:1f.3`, `0x0700-0x073f`).
- Scope caveat: full `xl pci-attach`/`xl pci-detach` with IOMMU device passthrough was not exercised because `xenlab` exposes no virtual IOMMU; bare-metal Qubes hosts were queried read-only only to confirm real PCI I/O BAR presence. The `found == 1` OOM rollback omission (`domctl.c:731-733, 752`) was not triggered and rests on source inspection only.
