# EXP-U26-01 proof: commands, versions, logs

Lane dir: `/srv/qubes-lab/runs/completion-20261212/EXP-U26/` on aws. Every log records the host or lab dom0 `boot_id`.

## Environments

| Run | Where | Hypervisor | KSM |
|---|---|---|---|
| stock, nested | private Qubes OS 4.3.2 lab `u26` on aws3 (overlay of `/srv/e2e/base/base-20261212.qcow2`), lab dom0 boot_id `e1974344-ca98-404d-860a-e8b51f203b1c` | shipped `xen-hypervisor-4.19.6-7.fc41`, `/boot/xen-4.19.6.gz` sha256 `03dbf51f24df1985713a7d6512d1fe0ea58e15eddf806c044202ba97537530e9` | on at L0 |
| patched, nested | same lab after reboot, boot_id `ae1388ea-4e92-452d-ad67-7f71832fcae5` | 4.19.6 + 80 Qubes patches, Qubes `config` with `# CONFIG_XENOPROF is not set`, built on aws3 (gcc 13.3, `debug=n`), sha256 `367b783ab07d1ac7222a39d06db8f94ef47cb45d37051a33d5e27fca8da8425f` | on at L0 |
| stock, bare metal | perf3bm dom0 (Xeon E-2386G), boot_id `ef0697c8-6fe4-404b-a5cb-a2e10a927de9` | shipped `xen-hypervisor-4.19.6-7.fc41` | off in dom0 |

## Test programs (`src/`)

- `expu26-pvprobe/main.c` (XTF, PV64): unprivileged PV domU that calls each gate from `reachable-hypercalls.md` with harmless arguments and checks the return code. Command line `target=N mode=dm` means dom0 made it the device model of domain N; `mode=nodm` means it was not.
- `expu26-hvmmsr/main.c` (XTF, HVM64, run as PVH so no device model is needed): `rdmsr_safe` of `IA32_PERFEVTSEL0/3/4..8`, `IA32_PMC0/4`.
- `expu26-settarget.c`: static privcmd helper in dom0 that issues `XEN_DOMCTL_set_target` (interface version `0x17`, from Xen 4.19.6 `public/domctl.h:24`).
- `HASHES.txt`: sha256 of the binaries.

## Commands (`scripts/`)

| Step | Script | Log |
|---|---|---|
| boot the private lab | `labboot.sh` | `logs/00-labboot.log` |
| PV probe: no target, not-my-target, my-target (paused PVH target) | `runpv2.sh` | `logs/13-pvprobe-final/run.log` (earlier runs `11-`, `12-` kept: wrong expectations for `platform_op`/`sysctl` and for a HAP page-table owner, corrected in the probe) |
| HVM MSR probe, nested (oprofile not initialised) | `runmsr.sh` | `logs/14-hvmmsr-nested/run.log` |
| PV probe and MSR probe on bare metal | inline `ssh perf3bm 'bash -s'` | `logs/15-perf3bm-baremetal.log` |
| XTF regression set, stock | `reg.sh stock` + `regress-dom0.sh`, list `regress-list.txt` | `logs/17-regress-stock/run.log` |
| build `CONFIG_XENOPROF=n` | `bld2.sh` | aws lane dir `logs/16-build-noxenoprof.log` |
| install it and reboot the lab | `reboot.sh` | `logs/18-reboot-noxenoprof.log` |
| XTF regression set, patched | `reg.sh patched` | `logs/17-regress-patched/run.log` |
| XSA-296 with 2 vCPUs and `debug-regs`, stock, bare metal | inline | `logs/19-perf3bm-xsa296-debugregs.log` |
| patch | `mkpatch.sh` | `../patch/0001-config-disable-xenoprof.patch` |

## Key lines

Bare metal, stock (`logs/15-perf3bm-baremetal.log`):

```
INFO xenoprof init: rc=0 num_events=8 is_primary=0 cpu_type='i386/arch_perfmon'
INFO xenoprof get_buffer: rc=0 nbuf=1 bufsize=304 buf_gmaddr=0x71a6cb000
MSR 0x189 IA32_PERFEVTSEL3  read-ok val=0x0
MSR 0x18a IA32_PERFEVTSEL4  read-ok val=0x0
MSR 0x18d IA32_PERFEVTSEL7  read-ok val=0x0
MSR 0x18e IA32_PERFEVTSEL8  #GP val=0x0
```

Nested lab, stock, oprofile not initialised (`logs/14-hvmmsr-nested/run.log`):

```
(XEN) xenoprof: Initialization failed. Intel processor family 6 model 173 is not supported
MSR 0x18a IA32_PERFEVTSEL4  #GP val=0x0
```

Nested lab, patched (`logs/17-regress-patched/run.log`):

```
INFO xenoprof init: rc=-38 num_events=0 is_primary=0 cpu_type=''
INFO xenoprof_op not in the hypercall table (CONFIG_XENOPROF=n)
qrexec-ok uname=6.18.64-1.qubes.fc41.x86_64      (sys-usb, HVM with stubdomain sys-usb-dm)
qrexec-ok uname=6.18.64-1.qubes.fc41.x86_64      (sys-net, HVM with stubdomain sys-net-dm)
```

## Cleanup

The private lab `u26` (QEMU on aws3, `/srv/e2e/u26`) was destroyed after the runs; the XTF domains were destroyed after each test (`leftover ... domains: 0` in every log); the test binaries on perf3bm were removed. No dom0 file on perf3bm was changed.
