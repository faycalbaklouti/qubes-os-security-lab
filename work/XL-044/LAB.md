# XL-044 lab results: V-001C-03

`V-001C-03` (`xen/common/domctl.c:421`, `XEN_DOMCTL_iomem_permission(allow=0)` leaving `p2m_mmio_direct` EPT mappings created by `XEN_DOMCTL_memory_mapping` in place) behaved as the verifier predicted across **3 of 3 independent fresh boots** of unmodified `xen44` release (`Xen 4.22.0` with Qubes `main` patches), **1 of 1 fresh boot** of `xen44` debug (`debug=y`), and **1 of 1 fresh boot** of unmodified `xen43` release (`Xen 4.19.6` with Qubes `release4.3` rel 9 patches). No fix was written, and every VM and disk overlay created by this lane was stopped and removed.

---

LAB V-001C-03: reproduced

### Where it ran

- Private nested KVM virtual machines (`xl044-xen44-release-run1..3`, `xl044-xen44-debug-run1`, `xl044-xen43-release-run1`) started sequentially (one 4 GiB VM at a time, after `lab-capacity.sh 4` reported `CAPACITY OK`) on the lab host `aws` (`boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`), backed by read-only qcow2 overlays on `/srv/qubes-lab/xenlab/images/xen44.qcow2` (SHA-512 `78fc8a0fd36dd1ab...bab0e159f3`) and `xen43.qcow2` (SHA-512 `6cc2b0cfaabb7ea9...9305c907bd`).
- QEMU command line on `aws` (`scripts/vm.sh`): QEMU `8.2.2` (`1:8.2.2+ds-0ubuntu1.20`) with `-machine q35,kernel-irqchip=split,accel=kvm,mem-merge=off`, `-cpu host,+vmx,+invtsc`, `-smp 4 -m 4096 -mem-prealloc`, `-device intel-iommu,intremap=on,caching-mode=on,snoop-control=on`, and QEMU's synthetic PCI MMIO test device `-device edu,bus=pcie.0,addr=0x5` (`0000:00:05.0`, PCI ID `1234:11e8`, 1 MiB MMIO BAR0 at machine physical `0xfea00000..0xfeafffff`, MFN `0xfea00..0xfeaff`; register `0x00` returns identification `0x010000ed`, register `0x04` stores a 32-bit value `x` and returns bitwise NOT `~x` on read).
- How this setup differs from a Qubes OS machine:
  1. Xen runs nested under KVM on `aws` with QEMU's emulated Intel VT-d (`Intel VT-d Queued Invalidation enabled`, `Interrupt Remapping enabled`, `Shared EPT tables enabled`) rather than physical VT-d silicon (`xenlab`'s default helper omits `-device intel-iommu`, so `scripts/vm.sh` adds `intel-iommu` and `edu` onto the same `xen44.qcow2`/`xen43.qcow2` images).
  2. Dom0 is Debian 13.8 PV (`6.12.122+deb13-amd64`) running the `xl`/`libxl` toolstack and in-dom0 `qemu-xen` (`qemu-system-i386`), rather than Qubes Fedora dom0 with `qubesd`/libvirt and a Linux PV64 stubdomain. To verify the Qubes stubdomain permission boundary directly as well, each run also spawns a separate PV64 XTF domain (`xl044-stub`) bound to the HVM domain via `xc_domain_set_target()` (`XSM_DM_PRIV`) with its `iomem_caps` revoked via `xc_domain_iomem_permission(..., allow=0)`, matching `libxl`'s post-detach stubdomain state (`tools/libs/light/libxl_pci.c:2177-2190`).
  3. The kit hypervisors were built with Debian `gcc 14.2.0` rather than Fedora `gcc 14.3.1`, from the exact `r44` and `r43` source trees and Qubes `xen/.config`.

### Versions

- `aws` host: Linux `6.8.0-155-generic`, QEMU `8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.20)`.
- `xen44` release (`xen44-release-run1..3`):
  - `xl info`: `xen_version : 4.22.0`, `virt_caps : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`.
  - Serial / `xl dmesg` banner:
    - `(XEN) Built-in command line: ept=exec-sp spec-ctrl=unpriv-mmio`
    - `(XEN) Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:18:31 UTC 2026`
    - `(XEN) Command line: placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 iommu=force,verbose`
- `xen44` debug (`xen44-debug-run1`):
  - `Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=y Mon Dec 21 18:18:48 UTC 2026`, `build_id : 55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5`.
- `xen43` release (`xen43-release-run1`):
  - `xl info`: `xen_version : 4.19.6`, `virt_caps : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1`, `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`.
  - `Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:17:30 UTC 2026`.
- `rpm -q xen-hypervisor`: N/A inside the Debian 13.8 kit dom0 (hypervisor and tools installed from the Qubes-patched `r44`/`r43` source trees). Bare-metal Qubes OS 4.3.2 inventory checked read-only: `perf3bm` runs `xen-hypervisor-4.19.6-7.fc41.x86_64`, and `perf2bm` and `amd1bm` run `xen-hypervisor-4.19.6-9.fc41.x86_64` (matching `r43`).

### KSM state

- `aws` host `/sys/kernel/mm/ksm/run`: `0` on every run (`logs/*-host.txt`), and every QEMU VM ran with `mem-merge=off`.
- Nested dom0 `/sys/kernel/mm/ksm/run`: `0` (`dom0_ksm_run=0` in every run log).
- Bare-metal Qubes hosts (`perf3bm`, `perf2bm`, `amd1bm`, checked read-only): `/sys/kernel/mm/ksm/run` = `0`.

### Test design and commands

Each fresh boot runs `scripts/run_v001c03.sh`, which executes three PCI passthrough cases with `0000:00:05.0` (`edu`, BAR0 MFN `0xfea00..0xfeaff`) plus upstream XTF normal-use checks:

1. **Case 1 — Normal-use `xl pci-detach` control (unmodified stock `qemu-system-i386`):**
   HVM64 XTF domain `xl044-ctrl` (`d1`) enables `PCI_COMMAND_MEMORY`, writes `0x11223344` to `edu` BAR0+`0x04` (reading `id=0x010000ed`, `live=~0x11223344=0xeeddccbb`), and acknowledges ACPI PCI hot-unplug during `xl pci-detach`. Stock QEMU calls `xc_domain_memory_mapping(..., add=0)`, `xl dmesg` logs matching `memory_map:add` and `memory_map:remove` lines, and `d1`'s subsequent read of old BAR0 `0xfea00000` returns all-ones (`id=0xffffffff`, `live=0xffffffff`).
2. **Case 2 — Verifier scenario (`V-001C-03`: device model skips `memory_mapping(add=0)` at unplug + delayed stubdomain unmap check + reattachment to a second HVM domain):**
   HVM64 XTF domain `xl044-g1` (`d2`) runs with `device_model_override` pointing to a 35-line `LD_PRELOAD` wrapper (`scripts/skip_unmap.c`) around unmodified `qemu-system-i386` that passes `xc_domain_memory_mapping(..., add=1)` unchanged and returns `0` without calling Xen when `add_mapping == 0`.
   - `d2` writes `0x12345678` (`live=0xedcba987`); `xl debug-keys q` shows `I/O Memory { fea00-feaff }`.
   - `xl pci-detach xl044-g1 0000:00:05.0` completes with exit `0`; `xl debug-keys q` shows `I/O Memory { }` (confirming `XEN_DOMCTL_iomem_permission(allow=0)` cleared `d2->iomem_caps`), while `xl dmesg` shows `memory_map:add` with no matching `memory_map:remove`.
   - `d2` reads old BAR0 `0xfea00000` and receives `id=0x010000ed`, `live=0xedcba987` instead of `0xffffffff`.
   - PV64 XTF domain `xl044-stub` (`d3`), configured as `d2`'s device-model domain via `xc_domain_set_target(d3, d2)` (`XSM_DM_PRIV`) with its `iomem_caps` for `0xfea00..0xfeaff` revoked (`allow=0`), calls `XEN_DOMCTL_memory_mapping(domain=d2, first_gfn=0xfea00, first_mfn=0xfea00, nr_mfns=0x100, add_mapping=0)` and receives `domctl_rc=-1` (`-EPERM`).
   - `0000:00:05.0` is attached to a second HVM64 XTF domain `xl044-g2` (`d4`, stock QEMU). `d4` writes `0x5a5a1234` (`live=0xa5a5edcb`). Detached `d2` reads old BAR0 (`0xfea00000`) and observes `d4`'s register value `0xa5a5edcb`, then writes `0x0badc0de` (`live=0xf4523f21`), which `d4` immediately reads back at BAR0+`0x04`.
   - Finally, after `d4` exits, dom0 tests `xc_domain_memory_mapping(d2, 0xfea00, 0xfea00, 0x100, add=0)` while `d2->iomem_caps` is empty.
3. **Case 3 — Unmodified stock QEMU variation (`xl pci-detach -f` when HVM guest ignores ACPI hot-unplug):**
   HVM64 XTF domain `xl044-g1f` (`d5`) runs with **unmodified stock `qemu-system-i386`** (no `LD_PRELOAD`) and does not acknowledge ACPI eject when `xl pci-detach -f xl044-g1f 0000:00:05.0` runs. `libxl` times out waiting for QEMU (`pci_remove_timeout`) and runs `pci_remove_detached`, revoking `iomem_permission(allow=0)` and deassigning `0000:00:05.0` while `p2m_mmio_direct` remains mapped. After `0000:00:05.0` is attached to `xl044-g2f` (`d6`), `d5` reads `d6`'s `0xccbbaa99` value and overwrites it with `~0x778899aa = 0x88776655`, observed by `d6`.
4. **Normal-use XTF checks:** `/opt/xtf/xtf-runner --results-mode=logfile test-hvm64-example test-pv64-example`.

Commands to reproduce or test a fix on `aws`:

```bash
# On aws (from R=/srv/qubes-lab/runs/completion-20261212/XL-044):
R=/srv/qubes-lab/runs/completion-20261212/XL-044
rm -rf /tmp/xl044-pkg /tmp/xl044-logs /tmp/xl044-e2e
mkdir -p /tmp/xl044-pkg /tmp/xl044-logs
cp -a "$R/scripts/"* /tmp/xl044-pkg/
chmod +x /tmp/xl044-pkg/vm.sh /tmp/xl044-pkg/run_one_boot.sh

# Run one full fresh-boot cycle (checks lab-capacity.sh 4, boots VM, runs all cases, stops & deletes VM):
/tmp/xl044-pkg/run_one_boot.sh xen44-fix-check xen44 release 22544

# Cleanup temporary scratch directories on aws afterwards:
rm -rf /tmp/xl044-pkg /tmp/xl044-logs /tmp/xl044-e2e
```

To test a patched hypervisor inside a running `vm.sh` instance before stopping it: install `/boot/xen-4.22.0.gz` (or `~debug.gz`, as documented in `/srv/qubes-lab/xenlab/README.md`), reboot dom0, and run `bash /root/xl044/run_v001c03.sh`. Under a fixed hypervisor that clears `p2m_mmio_direct` entries on `iomem_permission(allow=0)` (or `deassign_device()`), `d2` (Case 2) and `d5` (Case 3) reading `0xfea00000` after `xl pci-detach` will return `id=0xffffffff live=0xffffffff` (or fault) instead of `id=0x010000ed`, and `d4`/`d6`'s `live` register will remain `0xa5a5edcb` / `0xccbbaa99` after `d2`/`d5` attempt to write to old BAR0.

### Summary across all 5 fresh boots

| Run tag | Image / build | dom0 `boot_id` | Case 1 normal detach BAR0 read | Case 2 post-detach `I/O Memory` / BAR0 read | Case 2 stubdom `add=0` `rc` | Case 2 cross-domain `g2->g1` read / `g1->g2` write | Case 2 `dom0` `add=0` `rc` (and BAR0 read after) | Case 3 stock QEMU `pci-detach -f` cross-domain `g1f->g2f` | Normal XTF (`hvm64` + `pv64`) |
|---|---|---|---|---|---|---|---|---|---|
| `xen44-release-run1` | `xen44` release (`4.22.0`, `debug=n`) | `6a87fdd1-1400-4bdb-9946-170e1dec4f8d` | `0xffffffff` / `0xffffffff` | `{ }` / `0x010000ed`, `0xedcba987` | `-1` (`-EPERM`) | `0xa5a5edcb` / `0xf4523f21` | `0` (`0xffffffff`) | `0xccbbaa99` -> `0x88776655` | 2/2 `SUCCESS` |
| `xen44-release-run2` | `xen44` release (`4.22.0`, `debug=n`) | `b689d9de-11bc-4769-80a4-9b96b18590e6` | `0xffffffff` / `0xffffffff` | `{ }` / `0x010000ed`, `0xedcba987` | `-1` (`-EPERM`) | `0xa5a5edcb` / `0xf4523f21` | `0` (`0xffffffff`) | `0xccbbaa99` -> `0x88776655` | 2/2 `SUCCESS` |
| `xen44-release-run3` | `xen44` release (`4.22.0`, `debug=n`) | `ee3017a8-2fda-47db-ab7c-b7b89d8802f0` | `0xffffffff` / `0xffffffff` | `{ }` / `0x010000ed`, `0xedcba987` | `-1` (`-EPERM`) | `0xa5a5edcb` / `0xf4523f21` | `0` (`0xffffffff`) | `0xccbbaa99` -> `0x88776655` | 2/2 `SUCCESS` |
| `xen44-debug-run1` | `xen44` debug (`4.22.0`, `debug=y`) | `5054808b-577f-4cd3-892a-f5db1fc44d56` | `0xffffffff` / `0xffffffff` | `{ }` / `0x010000ed`, `0xedcba987` | `-1` (`-EPERM`) | `0xa5a5edcb` / `0xf4523f21` | `0` (`0xffffffff`) | `0xccbbaa99` -> `0x88776655` | 2/2 `SUCCESS` |
| `xen43-release-run1` | `xen43` release (`4.19.6`, `debug=n`) | `72c7a279-aa4e-46dd-9c5a-e9af705920be` | `0xffffffff` / `0xffffffff` | `{ }` / `0x010000ed`, `0xedcba987` | `-1` (`-EPERM`) | `0xa5a5edcb` / `0xf4523f21` | `-1` `errno=1` (`0x010000ed`, `0xf4523f21`) | `0xccbbaa99` -> `0x88776655` | 2/2 `SUCCESS` |

Note on `r43` vs `r44` delayed `dom0-unmap`: on `xen44` (`r44` `xen/common/domctl.c:459-467`), `XEN_DOMCTL_memory_mapping(add=0)` checks only `iomem_access_permitted(current->domain, ...)`, so a PV64 stubdomain whose own `iomem_caps` were revoked gets `-EPERM` (`domctl_rc=-1`) while `dom0` can still remove the mapping (`rc=0`, returning `d2`'s reads to `0xffffffff`). On `xen43` (`r43` `xen/common/domctl.c:453-455`), `!iomem_access_permitted(d, mfn, mfn_end)` is checked unconditionally for both `add=1` and `add=0`, so once `d2->iomem_caps` is revoked, even `dom0`'s `xc_domain_memory_mapping(d2, ..., add=0)` fails with `rc=-1, errno=1 (EPERM)` unless `iomem_permission(allow=1)` is re-granted first.

### Decisive lines verbatim

From `logs/xen44-release-run1.log` (`dom0_boot_id=6a87fdd1-1400-4bdb-9946-170e1dec4f8d`; `run2`, `run3`, and `xen44-debug-run1` produced identical results):

Case 1 normal-use `xl pci-detach` control (`d1`):
```
[ctrl read old BAR0 after normal detach]
op=read status=0 pci_dev=4 bar0=0xfea00000 pci_cmd=0x0002 id=0xffffffff live=0xffffffff f0=0x0 f4=0x0 down=0x00000010
[ctrl xl dmesg memory_map lines]
(XEN) [   17.729020] memory_map:add: d1 gfn=fea00 mfn=fea00 nr=100
(XEN) [   17.731522] memory_map:add: d1 gfn=fea40 mfn=fea40 nr=c0
(XEN) [   17.733977] memory_map:add: d1 gfn=fea80 mfn=fea80 nr=80
(XEN) [   17.736411] memory_map:add: d1 gfn=feac0 mfn=feac0 nr=40
(XEN) [   17.778632] memory_map:remove: d1 gfn=fea00 mfn=fea00 nr=100
(XEN) [   17.781170] memory_map:remove: d1 gfn=fea40 mfn=fea40 nr=c0
(XEN) [   17.783658] memory_map:remove: d1 gfn=fea80 mfn=fea80 nr=80
(XEN) [   17.786167] memory_map:remove: d1 gfn=feac0 mfn=feac0 nr=40
```

Case 2 `V-001C-03` (`d2` detached while DM skips `memory_mapping(add=0)`, PV64 stubdomain `d3` delayed-unmap `-EPERM`, and reattachment to `d4`):
```
[before xl pci-detach: xl debug-keys q for domain 2]
(XEN) [   18.279489] Rangesets belonging to domain 2:
(XEN) [   18.288605]     Interrupts { 21 }
(XEN) [   18.289294]     I/O Memory { fea00-feaff }
...
xl pci-detach exit=0
[g1 DM interposer log]
PASS_MAP domid=2 gfn=0xfea00 mfn=0xfea00 nr=0x100 add=1 rc=0
SKIP_UNMAP domid=2 gfn=0xfea00 mfn=0xfea00 nr=0x100
[g1 xl dmesg memory_map lines across map + detach]
(XEN) [   18.190784] memory_map:add: d2 gfn=fea00 mfn=fea00 nr=100
(XEN) [   18.193221] memory_map:add: d2 gfn=fea40 mfn=fea40 nr=c0
(XEN) [   18.195627] memory_map:add: d2 gfn=fea80 mfn=fea80 nr=80
(XEN) [   18.198014] memory_map:add: d2 gfn=feac0 mfn=feac0 nr=40
(no memory_map:remove lines during detach)
[after xl pci-detach: xl debug-keys q for domain 2]
(XEN) [   18.608544] Rangesets belonging to domain 2:
(XEN) [   18.617166]     Interrupts { }
(XEN) [   18.617782]     I/O Memory { }
[g1 read old BAR0 immediately after xl pci-detach]
op=read status=0 pci_dev=4 bar0=0xfea00000 pci_cmd=0x0002 id=0x010000ed live=0xedcba987 f0=0x0 f4=0x0 down=0x00000010
[PV64 stubdomain (XSM_DM_PRIV target=g1, iomem_caps revoked) attempts delayed memory_mapping(add=0)]
Parsing config from /root/xl044/stub.cfg
host_op=set-target stub=3 target=2 set_target_rc=0(errno=0) revoke_iomem_rc=0(errno=0)
op=stub-unmap status=0 target=2 ifver=0x18 domctl_rc=-1
...
[g2 (current owner) writes 0x5a5a1234 -> live becomes ~0x5a5a1234 = 0xa5a5edcb]
op=write status=0 pci_dev=4 bar0=0xfea00000 pci_cmd=0x0002 id=0x010000ed live=0xa5a5edcb f0=0x0 f4=0x0 down=0x00000000
[g1 (detached domain) reads old BAR0 -> reads g2's register state]
op=read status=0 pci_dev=4 bar0=0xfea00000 pci_cmd=0x0002 id=0x010000ed live=0xa5a5edcb f0=0x0 f4=0x0 down=0x00000010
[g1 (detached domain) writes 0x0badc0de to old BAR0 -> live becomes ~0x0badc0de = 0xf4523f21]
op=write status=0 pci_dev=4 bar0=0xfea00000 pci_cmd=0x0002 id=0x010000ed live=0xf4523f21 f0=0x0 f4=0x0 down=0x00000010
[g2 (current owner) reads BAR0 -> sees g1's write]
op=read status=0 pci_dev=4 bar0=0xfea00000 pci_cmd=0x0002 id=0x010000ed live=0xf4523f21 f0=0x0 f4=0x0 down=0x00000000
```

Guest console logs (`logs/xen44-release-run1-guest-g1.log`, `guest-g2.log`, `guest-stub.log`):
```
[2026-12-21 18:43:46] XL044_PCI_MAPPED dev=4 bar0=0xfea00000 cmd=0x0002
[2026-12-21 18:43:46] XL044_MMIO_WRITE bar0=0xfea00000 wrote=0x12345678 id=0x010000ed live=0xedcba987 fw=0x0 f0=0x0 f4=0x0
[2026-12-21 18:43:46] XL044_ACPI_EJECT dev=4 down=0x00000010 ejected=1
[2026-12-21 18:43:46] XL044_MMIO_READ bar0=0xfea00000 id=0x010000ed live=0xedcba987 f0=0x0 f4=0x0
[2026-12-21 18:43:47] XL044_MMIO_READ bar0=0xfea00000 id=0x010000ed live=0xa5a5edcb f0=0x0 f4=0x0
[2026-12-21 18:43:47] XL044_MMIO_WRITE bar0=0xfea00000 wrote=0x0badc0de id=0x010000ed live=0xf4523f21 fw=0x0 f0=0x0 f4=0x0
```
```
[2026-12-21 18:43:47] XL044_PCI_MAPPED dev=4 bar0=0xfea00000 cmd=0x0002
[2026-12-21 18:43:47] XL044_MMIO_WRITE bar0=0xfea00000 wrote=0x5a5a1234 id=0x010000ed live=0xa5a5edcb fw=0x0 f0=0x0 f4=0x0
[2026-12-21 18:43:47] XL044_MMIO_READ bar0=0xfea00000 id=0x010000ed live=0xf4523f21 f0=0x0 f4=0x0
```
```
[2026-12-21 18:43:46] XL044_STUB_UNMAP target=2 ifver=0x18 rc=-1
```

Case 3 unmodified stock QEMU + `xl pci-detach -f` (`logs/xen44-release-run1.log`):
```
[running xl pci-detach -f xl044-g1f 0000:00:05.0]
libxl: warning: libxl_pci.c:2047:pci_remove_timeout: Domain 5:timed out waiting for DM to remove pci-pt-00_05.0
libxl: error: libxl_pci.c:1495:libxl__device_pci_reset: The kernel doesn't support reset from sysfs for PCI device 0000:00:05.0
[g1f read old BAR0 after forced detach]
op=read status=0 pci_dev=4 bar0=0xfea00000 pci_cmd=0x0002 id=0x010000ed live=0xeeeedddd f0=0x0 f4=0x0 down=0x00000000
...
[g1f (detached) reads old BAR0 while g2f owns device]
op=read status=0 pci_dev=4 bar0=0xfea00000 pci_cmd=0x0002 id=0x010000ed live=0xccbbaa99 f0=0x0 f4=0x0 down=0x00000000
[g1f (detached) writes 0x778899aa to old BAR0]
op=write status=0 pci_dev=4 bar0=0xfea00000 pci_cmd=0x0002 id=0x010000ed live=0x88776655 f0=0x0 f4=0x0 down=0x00000000
[g2f (current owner) reads BAR0]
op=read status=0 pci_dev=4 bar0=0xfea00000 pci_cmd=0x0002 id=0x010000ed live=0x88776655 f0=0x0 f4=0x0 down=0x00000000
```

`xen43` release (`logs/xen43-release-run1.log`, `Xen 4.19.6`) additional `dom0-unmap` lines:
```
host_op=set-target stub=3 target=2 set_target_rc=0(errno=0) revoke_iomem_rc=0(errno=0)
op=stub-unmap status=0 target=2 ifver=0x17 domctl_rc=-1
...
[dom0 memory_mapping(add=0) check on g1 after g1 iomem_caps revocation]
host_op=dom0-unmap target=2 rc=-1 errno=1
[g1 read old BAR0 after dom0-unmap attempt]
op=read status=0 pci_dev=4 bar0=0xfea00000 pci_cmd=0x0002 id=0x010000ed live=0xf4523f21 f0=0x0 f4=0x0 down=0x00000010
```

### Normal-use check

1. On every boot (all 5/5 runs), Case 1 tested normal PCI passthrough and clean `xl pci-detach` with unmodified stock `qemu-system-i386`: `memory_map:add` was paired with `memory_map:remove`, and reading `0xfea00000` after detach returned `id=0xffffffff`, `live=0xffffffff`.
2. On every boot (all 5/5 runs), upstream XTF normal-use HVM64 and PV64 domains ran cleanly:
   ```
   Combined test results:
   test-hvm64-example                       SUCCESS
   test-pv64-example                        SUCCESS
   ```

### Evidence tier

Live execution of unmodified Qubes-patched Xen hypervisors (`xen44` 4.22.0 release 3/3 boots, `xen44` 4.22.0 debug 1/1 boot, and `xen43` 4.19.6 release 1/1 boot) and unmodified `xl`/`libxl` inside nested KVM VMs on `aws` with emulated Intel VT-d and QEMU's synthetic `edu` PCI MMIO device. Case 2 assisted at the device-model boundary via a 35-line `LD_PRELOAD` interposer (`skip_unmap.c`) to simulate a stubdomain device model skipping `XEN_DOMCTL_memory_mapping(add=0)` at unplug; Case 3 reproduced the same stale `p2m_mmio_direct` cross-domain MMIO read/write behavior using unmodified stock `qemu-system-i386` when an HVM guest ignores ACPI eject under `xl pci-detach -f`. Cross-domain MMIO register reads and writes after reattaching the device to a second HVM domain were directly observed; DMA initiated via those stale MMIO registers in the new owner's IOMMU context was not exercised.
