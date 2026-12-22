# XL-052 lab results: X44-0005-04

## X44-0005-04 (`xen/arch/x86/domctl.c:302`, `r44`)

LAB X44-0005-04: reproduced

On unmodified `xen44 release` (`r44`, Xen `4.22.0`, `build_id=1732212c769a56f201d9028c8c9b09debda9d5bd`), `XEN_DOMCTL_gsi_permission` (`cmd=88`, `interface_version=0x18`) executes `flags` validation (`domctl.c:299`) and `gsi_2_irq(gsi)` (`domctl.c:302`) before `xsm_irq_permission(XSM_PRIV, d, irq, flags)` (`domctl.c:309`). Both predicted effects reproduced 3/3 runs from an unprivileged PVH guest (and identically from HVM64 and PV64 guests) on both `domain = own_domid` and `domain = 0`:

1. **Default single-IO-APIC boot (`IOAPIC[0]: GSI 0-23`, no GSI gap):** An unprivileged PVH guest calling `XEN_DOMCTL_gsi_permission` with `flags = 0` on its own domid received `-22 (-EINVAL)` for `gsi = 0` and `gsi = 2` (matching the ACPI MADT `INT_SRC_OVR` routing `IRQ 0 -> GSI 2`), `-1 (-EPERM)` for the 22 positive-IRQ GSIs (`1` and `3..23`), and `-34 (-ERANGE)` for `gsi >= 24` (`> highest_gsi() = 23`), plus `-22 (-EINVAL)` for invalid `flags = 2` vs `-1 (-EPERM)` for a non-existent `domain = 9999`. Because there is no GSI gap below `highest_gsi()`, `xl dmesg` gained `0` `Unable to locate IOAPIC for GSI` lines across all runs (`0 -> 0`).
2. **Gapped multi-IO-APIC boot (`IOAPIC[0]: GSI 0-23`, gap `24..31`, `IOAPIC[1]: GSI 32-32`) under release-default log levels (no `loglvl=` or `guest_loglvl=`):** On the exact same unmodified `xen44 release` binary with a GRUB-loaded MADT adding `IOAPIC[1]` at `gsi_base=32`, an unprivileged PVH guest reconstructed the full two-IO-APIC map (`gsi = 0, 2 -> -EINVAL`, `1, 3..23 -> -EPERM`, gap `24..31 -> -EINVAL`, `32 -> -EPERM`, `33..35 -> -ERANGE`). Each call into the `24..31` gap emitted one host-level `KERN_ERR` line `(XEN) [...] ERROR: Unable to locate IOAPIC for GSI <N>` with zero rate limiting: `34` new lines per run (`8` sweep calls + `25` rapid calls on `gsi = 24` + `1` call targeting `dom = 0`), `170` guest-triggered lines across 5 runs in ~3.6 s (well inside `printk_ratelimit()`'s 10-message / 5 s window) with `0` messages suppressed, wrapping Xen's 16,384-byte `xl dmesg` ring buffer and pushing out early boot lines.

`r43` (`Xen 4.19.6-9`) does not have `XEN_DOMCTL_gsi_permission` (`grep -rn gsi_permission /srv/lanes/xenwave/trees/r43/xen/` returns 0 matches) and runs `xsm_domctl()` before arch sub-ops (`r43/xen/common/domctl.c:568`), so no `r43` VM test was needed.

No fix was written. The throwaway `xenlab` VM `XL-052-r44` was stopped and its overlay disk deleted (`logs/cleanup.log`).

### Where it ran

1. Agent host: `qubes-lab-aws2` (`boot_id=e8ad5338-df7d-4ce8-b79d-67546ebeb636`), read-only inspection of `/srv/lanes/xenwave/trees/r44` and `/srv/lanes/xenwave/trees/r43` and authoring of test sources.
2. Lab host (`aws`): `xenlab` (`boot_id=843bd23c-1911-4b25-977e-80b053fa9928`, Linux `6.8.0-155-generic`), running one throwaway `xenlab` VM `XL-052-r44` (`xen44 release`, `mem_merge=off`) across two boots of the same unmodified hypervisor binary:
   - **Boot 1 (default `xenlab`):** inner dom0 `boot_id=78c5250f-b45c-41e4-a74b-be79bf2876e5` (`logs/default/`). Single QEMU `q35` IO-APIC (`GSI 0-23`), default `xenlab` command line (`loglvl=all guest_loglvl=all`).
   - **Boot 2 (GRUB MADT gap + release-default log levels):** inner dom0 `boot_id=0afb4cbb-34c7-427f-bad7-2e9629197861` (`logs/gap/`). Unmodified `xen44 release` binary booted via `/boot/grub/custom.cfg` using GRUB2's `acpi --exclude=APIC /boot/madt_gap.aml` to append one `IOAPIC` entry (`id=1`, `address=0xfec01000`, `gsi_base=32`) to the host MADT, and omitting `loglvl=` and `guest_loglvl=` so Xen uses its compiled-in `NDEBUG` thresholds (`XENLOG_LOWER_THRESHOLD=3` un-rate-limited host `ERR/WARNING/INFO`; `XENLOG_GUEST_LOWER_THRESHOLD=0` rate-limited guest `ERR/WARNING`, matching Qubes OS's release command line checked read-only on `perf3bm`).
3. Kit differences vs a Qubes OS machine relevant to this lead:
   - `xenlab` runs Xen `4.22.0` (`r44`) nested under KVM with a Debian 13.8 PV dom0 (`gcc 14.2.0-19`) and `xl` rather than Fedora 41 RPMs (`gcc 14.3.1`) and `libvirt`/`qubesd`, and uses XTF PVH/HVM64/PV64 guests rather than full Linux AppVMs/stubdoms. The hypervisor `do_domctl()` / `arch_do_domctl()` / `gsi_2_irq()` / `mp_find_ioapic()` paths and `CONFIG_XSM=n` dummy policy are identical to Qubes OS `r44`.
   - QEMU `q35` in `xenlab` exposes only one IO-APIC (`GSI 0-23`, no gap), so Boot 2 uses GRUB2's `acpi` table loader to supply a second MADT IO-APIC entry (`gsi_base=32`) for the GSI-gap console-logging check while keeping the Xen hypervisor binary unmodified.

### Versions

- `xenlab` image: `xen44` (`release`), `image_sha512=78fc8a0fd36dd1abaf5d5319fa665cb21c7ac60141dcaaa7d0ea496e3f26d6d667fa7968b35e0361836481f7e69e9388bdd389bd11ac7c4a7921d5bab0e159f3` (`logs/default/xenlab_info.txt`)
- Source tree: `/srv/lanes/xenwave/trees/r44` (`RELEASE-4.22.0` commit `d45d5687f1` + `qubes-vmm-xen` `main` `9b0525df4bcc`, 64 patches, `CONFIG_XSM` not set)
- `xl info` (`logs/default/versions_and_ioapic.log` and `logs/gap/versions_and_ioapic.log`):
  - `xen_version : 4.22.0`
  - `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`
  - `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`
  - `virt_caps : pv hvm hap gnttab-v1`
  - `xen_caps : xen-3.0-x86_64 hvm-3.0-x86_32 hvm-3.0-x86_32p hvm-3.0-x86_64`
  - Boot 1 `xen_commandline`: `placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`
  - Boot 2 `xen_commandline`: `placeholder console=com1 com1=115200,8n1 console_timestamps=boot noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`
- Dom0 kernel: `Linux xen44 6.12.122+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15) x86_64 GNU/Linux`
- Bare-metal Qubes OS 4.3.2 reference check (read-only): `perf3bm` runs `xen_version : 4.19.6` (`xen_commandline` omits `loglvl=` and `guest_loglvl=`), `IOAPIC[0]: GSI 0-119`.

### KSM state

- Outer lab host `xenlab` (`aws`): `/sys/kernel/mm/ksm/run` = `0` (`ksm_run=0`, `mem_merge=off` in `logs/default/xenlab_info.txt`).
- Nested dom0 `XL-052-r44` Boot 1: `/sys/kernel/mm/ksm/run` = `0` (`logs/default/versions_and_ioapic.log`).
- Nested dom0 `XL-052-r44` Boot 2: `/sys/kernel/mm/ksm/run` = `0` (`logs/gap/versions_and_ioapic.log`).
- Agent host `qubes-lab-aws2` (no hypervisor tests ran here): `/sys/kernel/mm/ksm/run` = `1`.

### Commands

#### Commands run in this lane

```sh
# On aws (capacity check, VM start, copy and build XTF test)
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
xenlab start XL-052-r44 xen44 release
xenlab copy XL-052-r44 /srv/qubes-lab/runs/completion-20261212/XL-052/scripts/x44-0005-04 /opt/xtf/tests/
xenlab ssh XL-052-r44 "make -C /opt/xtf -j4"

# Boot 1: normal-use checks + 3x PVH + HVM64 + PV64 on default single-IO-APIC xen44 release
xenlab copy XL-052-r44 /srv/qubes-lab/runs/completion-20261212/XL-052/scripts/dom0_normal_check.c /root/
xenlab copy XL-052-r44 /srv/qubes-lab/runs/completion-20261212/XL-052/scripts/test-pvh-x44-0005-04.cfg /root/
xenlab copy XL-052-r44 /srv/qubes-lab/runs/completion-20261212/XL-052/scripts/run_default_suite.sh /root/
xenlab ssh XL-052-r44 bash /root/run_default_suite.sh

# Boot 2: add GRUB MADT GSI gap (IOAPIC[1] at gsi_base=32) + release-default loglvl, reboot, re-run suite
xenlab copy XL-052-r44 /srv/qubes-lab/runs/completion-20261212/XL-052/scripts/make_madt_gap.py /root/
xenlab copy XL-052-r44 /srv/qubes-lab/runs/completion-20261212/XL-052/scripts/setup_madt_gap_grub.sh /root/
xenlab copy XL-052-r44 /srv/qubes-lab/runs/completion-20261212/XL-052/scripts/run_gap_suite.sh /root/
xenlab ssh XL-052-r44 bash /root/setup_madt_gap_grub.sh
BOOT_TIMEOUT=120 xenlab reboot XL-052-r44
xenlab ssh XL-052-r44 bash /root/run_gap_suite.sh

# Cleanup
xenlab stop XL-052-r44
xenlab list --running
```

#### Exact commands for a fix lane to verify a patch

```sh
# 1. Start a fresh xen44 release VM on aws and install the patched Xen 4.22.0 release build (see /srv/qubes-lab/xenlab/README.md)
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
xenlab start FIX-X44-0005-04 xen44 release
# (apply patch in /usr/src/xen-4.22.0, rebuild xen-build/release, copy xen.gz & symbols, xenlab reboot FIX-X44-0005-04 release)

# 2. Copy and build the XL-052 test suite
S=/srv/qubes-lab/runs/completion-20261212/XL-052/scripts
xenlab copy FIX-X44-0005-04 "$S/x44-0005-04" /opt/xtf/tests/
xenlab copy FIX-X44-0005-04 "$S/dom0_normal_check.c" /root/
xenlab copy FIX-X44-0005-04 "$S/test-pvh-x44-0005-04.cfg" /root/
xenlab copy FIX-X44-0005-04 "$S/run_default_suite.sh" /root/
xenlab ssh FIX-X44-0005-04 "make -C /opt/xtf -j4 && bash /root/run_default_suite.sh"
# Expected post-fix on Boot 1:
#   - normal_use.log: test-hvm64-example/test-pv64-example/test-pvh-example SUCCESS; dom0 gsi_permission(gsi=16/1, flags=0) rc=0, gsi=0/2 rc=-22, gsi=24 rc=-34
#   - pvh_run1..3.log, hvm64_run.log, pv64_run.log: summary(0..35): eperm=36 einval=0 erange=0 other=0 -> Test result: SUCCESS
#   - control gsi_perm(dom=own, gsi=1, flags=2) should also return -EPERM if flags validation is moved after XSM (or check intended order)

# 3. Verify GSI-gap console logging stays 0 on the patched release hypervisor
xenlab copy FIX-X44-0005-04 "$S/make_madt_gap.py" /root/
xenlab copy FIX-X44-0005-04 "$S/setup_madt_gap_grub.sh" /root/
xenlab copy FIX-X44-0005-04 "$S/run_gap_suite.sh" /root/
xenlab ssh FIX-X44-0005-04 bash /root/setup_madt_gap_grub.sh
BOOT_TIMEOUT=120 xenlab reboot FIX-X44-0005-04
xenlab ssh FIX-X44-0005-04 bash /root/run_gap_suite.sh
# Expected post-fix on Boot 2:
#   - pvh_gap_run1..3.log, hvm64_gap_run.log, pv64_gap_run.log: summary(0..35): eperm=36 einval=0 erange=0 other=0 -> Test result: SUCCESS
#   - burst25: einval=0 erange=0 eperm=25
#   - xl dmesg Unable_to_locate_IOAPIC delta=0 on every guest run

# 4. Stop VM
xenlab stop FIX-X44-0005-04
```

### Decisive lines verbatim

#### Boot 1: default `xen44 release` (single IO-APIC, no GSI gap)

From `logs/default/versions_and_ioapic.log`:

```text
(XEN) [000000020552f28a] ACPI: IOAPIC (id[0x00] address[0xfec00000] gsi_base[0])
(XEN) [000000020582ef28] IOAPIC[0]: apic_id 0, version 17, address 0xfec00000, GSI 0-23
(XEN) [0000000205b66a14] ACPI: INT_SRC_OVR (bus 0 bus_irq 0 global_irq 2 dfl dfl)
(XEN) [0000000207eadf5a] IRQ limits: 24 GSI, 808 MSI/MSI-X
```

From `logs/default/pvh_run1.log` (identical results in `pvh_run2.log` `dom=7`, `pvh_run3.log` `dom=8`, `hvm64_run.log` `dom=9`, and `pv64_run.log` `dom=10`):

```text
=== PVH run 1 (before Unable_to_locate_IOAPIC=0) ===
Parsing config from /root/test-pvh-x44-0005-04.cfg
--- Xen Test Framework ---
Environment: HVM 64bit (Long mode 4 levels)
X44-0005-04: XEN_DOMCTL_gsi_permission pre-XSM GSI lookup
own_domid=6 (from_xenstore=1)
control getvcpuinfo(dom=6): rc=-1 (-EPERM)
control getvcpuinfo(dom=0): rc=-1 (-EPERM)
control gsi_perm(dom=DOMID_SELF, gsi=1, flags=0): rc=-1 (-EPERM)
control gsi_perm(dom=9999, gsi=1, flags=0): rc=-1 (-EPERM)
control gsi_perm(dom=6, gsi=1, flags=2): rc=-22 (-EINVAL)
control gsi_perm(dom=6, gsi=1, flags=1): rc=-1 (-EPERM)
sweep dom=6 flags=0 gsi=0..35:
  gsi= 0 rc=-22 (-EINVAL)
  gsi= 1 rc=-1 (-EPERM)
  gsi= 2 rc=-22 (-EINVAL)
  gsi= 3 rc=-1 (-EPERM)
...
  gsi=23 rc=-1 (-EPERM)
  gsi=24 rc=-34 (-ERANGE)
...
  gsi=35 rc=-34 (-ERANGE)
burst25 dom=6 gsi=24 flags=0: einval=0 erange=25 eperm=0
dom0_check dom=0 flags=0:
  dom=0 gsi= 0 rc=-22 (-EINVAL)
  dom=0 gsi= 1 rc=-1 (-EPERM)
  dom=0 gsi= 2 rc=-22 (-EINVAL)
  dom=0 gsi=16 rc=-1 (-EPERM)
  dom=0 gsi=23 rc=-1 (-EPERM)
  dom=0 gsi=24 rc=-34 (-ERANGE)
  dom=0 gsi=32 rc=-34 (-ERANGE)
summary(0..35): eperm=22 einval=2 erange=12 other=0
Fail: XEN_DOMCTL_gsi_permission returned non-EPERM (2 -EINVAL, 12 -ERANGE, 0 other vs 22 -EPERM)
Test result: FAILURE
=== PVH run 1 (after Unable_to_locate_IOAPIC=0) ===
```

#### Boot 2: unmodified `xen44 release` with GSI gap `24..31` and release-default log levels

From `logs/gap/versions_and_ioapic.log`:

```text
(XEN) [00000001ee500bcf] Command line: placeholder console=com1 com1=115200,8n1 console_timestamps=boot noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
(XEN) [00000001fb4a734f] ACPI: IOAPIC (id[0x00] address[0xfec00000] gsi_base[0])
(XEN) [00000001fb7aacd5] IOAPIC[0]: apic_id 0, version 17, address 0xfec00000, GSI 0-23
(XEN) [00000001fbae5d0d] ACPI: IOAPIC (id[0x01] address[0xfec01000] gsi_base[32])
(XEN) [00000001fbdf4f5d] IOAPIC[1]: apic_id 1, version 0, address 0xfec01000, GSI 32-32
(XEN) [00000001fd8b20e3] IRQ limits: 33 GSI, 799 MSI/MSI-X
(XEN) [    0.188139] Enabling APIC mode.  Using 2 I/O APICs
```

From `logs/gap/pvh_gap_run1.log` (identical per-run counts `delta=34 suppressed=0` in `pvh_gap_run2.log` `35->69`, `pvh_gap_run3.log` `69->103`, `hvm64_gap_run.log` `103->137`, and `pv64_gap_run.log` `137->171`):

```text
=== PVH gap run 1 (before Unable_to_locate_IOAPIC=1 suppressed=0) ===
Parsing config from /root/test-pvh-x44-0005-04.cfg
--- Xen Test Framework ---
Environment: HVM 64bit (Long mode 4 levels)
X44-0005-04: XEN_DOMCTL_gsi_permission pre-XSM GSI lookup
own_domid=5 (from_xenstore=1)
...
sweep dom=5 flags=0 gsi=0..35:
  gsi= 0 rc=-22 (-EINVAL)
  gsi= 1 rc=-1 (-EPERM)
  gsi= 2 rc=-22 (-EINVAL)
  gsi= 3 rc=-1 (-EPERM)
...
  gsi=23 rc=-1 (-EPERM)
  gsi=24 rc=-22 (-EINVAL)
  gsi=25 rc=-22 (-EINVAL)
  gsi=26 rc=-22 (-EINVAL)
  gsi=27 rc=-22 (-EINVAL)
  gsi=28 rc=-22 (-EINVAL)
  gsi=29 rc=-22 (-EINVAL)
  gsi=30 rc=-22 (-EINVAL)
  gsi=31 rc=-22 (-EINVAL)
  gsi=32 rc=-1 (-EPERM)
  gsi=33 rc=-34 (-ERANGE)
  gsi=34 rc=-34 (-ERANGE)
  gsi=35 rc=-34 (-ERANGE)
burst25 dom=5 gsi=24 flags=0: einval=25 erange=0 eperm=0
dom0_check dom=0 flags=0:
  dom=0 gsi= 0 rc=-22 (-EINVAL)
  dom=0 gsi= 1 rc=-1 (-EPERM)
  dom=0 gsi= 2 rc=-22 (-EINVAL)
  dom=0 gsi=16 rc=-1 (-EPERM)
  dom=0 gsi=23 rc=-1 (-EPERM)
  dom=0 gsi=24 rc=-22 (-EINVAL)
  dom=0 gsi=32 rc=-1 (-EPERM)
summary(0..35): eperm=23 einval=10 erange=3 other=0
Fail: XEN_DOMCTL_gsi_permission returned non-EPERM (10 -EINVAL, 3 -ERANGE, 0 other vs 23 -EPERM)
Test result: FAILURE
=== PVH gap run 1 (after Unable_to_locate_IOAPIC=35 delta=34 suppressed=0) ===
```

From `logs/gap/xl_dmesg_full.log` (16,384 bytes; 171 `ERROR: Unable to locate IOAPIC for GSI` lines — 1 from dom0 normal-use check at `59.507528` plus 170 from the 5 unprivileged guest runs between `60.762595` and `64.367952`; `0` `messages suppressed` lines; early boot lines wrapped out of the 16 KB ring buffer so line 1 starts mid-line at `tion information`):

```text
tion information
(XEN) [00000001fd63ac27] SMP: Allowing 4 CPUs (0 hotplug CPUs)
...
(XEN) [   60.762595] ERROR: Unable to locate IOAPIC for GSI 24
(XEN) [   60.764560] ERROR: Unable to locate IOAPIC for GSI 25
(XEN) [   60.769785] ERROR: Unable to locate IOAPIC for GSI 26
(XEN) [   60.774467] ERROR: Unable to locate IOAPIC for GSI 27
(XEN) [   60.776820] ERROR: Unable to locate IOAPIC for GSI 28
(XEN) [   60.777905] ERROR: Unable to locate IOAPIC for GSI 29
(XEN) [   60.779155] ERROR: Unable to locate IOAPIC for GSI 30
(XEN) [   60.780176] ERROR: Unable to locate IOAPIC for GSI 31
(XEN) [   60.781371] ERROR: Unable to locate IOAPIC for GSI 24
(XEN) [   60.782366] ERROR: Unable to locate IOAPIC for GSI 24
...
(XEN) [   64.366571] ERROR: Unable to locate IOAPIC for GSI 24
(XEN) [   64.367952] ERROR: Unable to locate IOAPIC for GSI 24
```

### Normal-use check

Passed on both Boot 1 (`logs/default/normal_use.log`) and Boot 2 (`logs/gap/normal_use.log`):

- Stock XTF domains `test-hvm64-example`, `test-pv64-example`, and PVH `test-pvh-example` all returned `Test result: SUCCESS` (`rc=0`).
- Guest control `XEN_DOMCTL_getvcpuinfo` on both `own_domid` and `dom=0` returned `-1 (-EPERM)`, confirming normal common `xsm_domctl(XSM_PRIV)` enforcement on this setup.
- Privileged dom0 `XEN_DOMCTL_gsi_permission` via `/dev/xen/privcmd` (`scripts/dom0_normal_check.c`) on a paused scratch PVH domain succeeded on routed GSIs and returned expected errors on unmapped/out-of-range GSIs and invalid flags:
  - Boot 1 (`dom=5`): `gsi=16 flags=0 -> 0 (OK)`, `gsi=1 flags=0 -> 0 (OK)`, `gsi=0 -> -22`, `gsi=2 -> -22`, `gsi=24 -> -34 (Numerical result out of range)`, `gsi=16 flags=2 -> -22`.
  - Boot 2 (`dom=4`): `gsi=16 flags=0 -> 0 (OK)`, `gsi=1 flags=0 -> 0 (OK)`, `gsi=0 -> -22`, `gsi=2 -> -22`, `gsi=24 -> -22 (Invalid argument)`, `gsi=16 flags=2 -> -22`.

### Evidence tier

- **Boot 1 (default `xen44 release`):** Live pre-fix observation on an unmodified nested `xen44 release` hypervisor (`r44`, Xen `4.22.0`). Demonstrates 3/3 in PVH (plus HVM64 and PV64) the IO-APIC GSI layout / ACPI ISO / `highest_gsi()` / domid-existence oracle (`-EPERM` vs `-EINVAL` vs `-ERANGE`) and confirms `0` console log lines on a host without a GSI gap.
- **Boot 2 (gapped MADT + release-default log levels):** Live pre-fix observation on the exact same unmodified `xen44 release` hypervisor binary, with a lab-supplied ACPI MADT (`GRUB acpi --exclude=APIC /boot/madt_gap.aml`) adding a second IO-APIC at `gsi_base=32` to emulate a multi-IO-APIC host with a GSI gap (`24..31`). Demonstrates 3/3 in PVH (plus HVM64 and PV64) both multi-IO-APIC topology reconstruction and un-rate-limited host `KERN_ERR` console logging (`34` lines/run, `170` guest lines in ~3.6 s, `0` suppressed, wrapping the 16 KB `xl dmesg` ring buffer).
- No fix was written or tested in this lane; post-fix verification belongs to a separate Claude fix lane.
