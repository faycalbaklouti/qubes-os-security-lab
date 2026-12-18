# Lazy FPU switching between qubes on a real AMD Zen 5 CPU

On a bare-metal AMD Ryzen 7 9700X (Zen 5) with Qubes OS 4.3.2 and Xen 4.19.6-9, Xen switches FPU state lazily by default. A qube that used no vector registers then saw the AVX state that the qube before it on the same CPU had left loaded, and it decoded a 64-bit test pattern from it. With `spec-ctrl=eager-fpu=1` on the Xen command line, none of its reads showed that state. Three boots with the default and two with the option gave the same picture.

The [nested re-check](../QubesOS__qubes-issues__11369-recheck/xen-4.19.6-9-nested/README.md) had shown the same with an AMD identity spoofed on Intel silicon. This run used real AMD hardware, real PVH and HVM qubes, and the probes of both earlier records. The probes read only the bits that say whether AVX state is in use, never register contents. So the result is an activity signal between qubes that share a CPU, as [advisory 77](../../advisories/02-outside-threat-model-worth-fixing/77-LOW-xen-r43-lazy-fpu-avx-activity-between-qubes.md) describes.

## Results

### Real qubes, with the probes of the 16 December re-check

A receiver qube and a sender qube are both pinned to physical CPU 4. The receiver reads `XGETBV` with ECX=1 in a loop without vector instructions. The sender runs AVX2 integer adds or OpenSSL SHA-512 for a 1. For a 0 it sleeps or runs a scalar loop. A covert run sends a 16-bit preamble and the 64-bit payload `0x9E3779B97F4A7C15`. A passive run has 20 windows of 200 ms, half of them busy.

| Run | Qube type | Lazy, the default (boot `c7005865`) | Eager, `spec-ctrl=eager-fpu=1` (boot `1eae1072`) |
|---|---|---|---|
| covert, 20 bit/s, sender sleeps for a 0 | PVH | 64 of 64 bits | no read showed AVX state in use (0 of 562,473,912) |
| covert, 50 bit/s, sleeps | PVH | 62 of 64 | 0 of 372,134,399 |
| covert, 100 bit/s, sleeps | PVH | 52 of 64 | 0 of 304,612,373 |
| covert, 200 bit/s, sleeps | PVH | 17 of 64 | 0 of 233,667,937 |
| covert, sender stays runnable: 20, 50 and 100 bit/s, and 200 bit/s twice | PVH | 64, 64, 64, 63 and 60 of 64 | 0 in each of the five runs |
| passive, AVX2 bursts | PVH | 20 of 20 windows, no false positive | 0 of 496,389,592 |
| passive, OpenSSL SHA-512 bursts | PVH | 20 of 20 windows, no false positive | 0 of 495,609,501 |
| covert, 20 bit/s, sleeps | HVM | 63 of 64 | 0 of 561,032,382 |
| covert, 50 bit/s, runnable | HVM | 64 of 64 | 0 of 345,363,461 |
| passive, AVX2 bursts | HVM | 20 of 20 windows, no false positive | 0 of 496,393,919 |
| passive, OpenSSL SHA-512 bursts | HVM | 20 of 20 windows, no false positive | 0 of 496,780,876 |

The seven PVH runs of `xin_set.sh` ran again on two more boots with the default and on a second boot with the option:

| Run (PVH) | Lazy, boot `f8bc13c0` | Lazy, boot `7fec2931` | Eager, boot `906edb3a` |
|---|---|---|---|
| covert, 20 bit/s, sleeps | 64 of 64 | 64 of 64 | 0 of 561,628,366 |
| covert, 50 bit/s, sleeps | 62 of 64 | 62 of 64 | 0 of 371,982,104 |
| covert, 100 bit/s, sleeps | 58 of 64 | 58 of 64 | 0 of 303,554,933 |
| covert, 200 bit/s, sleeps | 17 of 64 | 20 of 64 | 0 of 232,407,542 |
| covert, 20 bit/s, runnable | 64 of 64 | 64 of 64 | 0 of 495,137,214 |
| passive, AVX2 | 20 of 20, no false positive | 20 of 20, no false positive | 0 of 495,914,701 |
| passive, SHA-512 | 20 of 20, no false positive | 20 of 20, no false positive | 0 of 495,205,606 |

Every lazy run has reads with AVX state in use, and [results.md](results.md) lists their counts per run. A sender that sleeps gives the CPU back only while it sleeps. At 200 bit/s its slots are 5 ms, so the receiver often gets no read in a slot. Those runs decode only 17 or 20 of 64 bits, no better than guessing. The sender that stays runnable decodes 60 and 63 of 64 at that rate. The [re-check](../QubesOS__qubes-issues__11369-recheck/README.md) saw the same on its Intel Xeon.

The qubes have XCR0 `0x2e7`, which includes PKRU state (bit 9). The signal shows anyway, as the re-check's reading of `xstate.c` predicts.

### Raw test domains, with the probe of the 17 December nested run

Two domains from `xl create` share physical CPU 6 and boot the Qubes VM kernel with the nested record's test initramfs. The sender alternates 1 s of AVX2 and 1 s of scalar work for 20 s. The receiver counts its reads with AVX state in use in 200 windows of 100 ms.

| Domain type | Lazy (boot `c7005865`) | Eager, `spec-ctrl=eager-fpu=1` (boot `1eae1072`) |
|---|---|---|
| PVH | 528,076,980 of 1,113,776,320 reads (47.4%), 110 of 200 windows, 19 of 19 one-second slots match the sender | 0 of 1,110,870,720 reads, 0 of 200 windows |
| PV | 533,086,551 of 1,124,933,376 reads (47.4%), 110 of 200 windows, 19 of 19 slots | 0 of 1,129,290,496 reads, 0 of 200 windows |

With no signal, the slot score is 10 of 20, which a receiver that always reads "off" gets by construction. The nested run with a spoofed Zen 2 identity had 47.1% for PV with lazy switching and 0 with `eager-fpu=1`. PVH didn't run there, because the spoofed identity had no SVM.

From the boot logs and the PV runs:

```text
lazy   (XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB VERW IBPB-entry
lazy   (XEN)   Support for PV VMs: VERW
eager  (XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU VERW IBPB-entry
eager  (XEN)   Support for PV VMs: EAGER_FPU VERW
lazy   PROBE_RX_TOTAL reads=1124933376 avx_inuse_reads=533086551 windows=200 windows_ge1pct=110
eager  PROBE_RX_TOTAL reads=1129290496 avx_inuse_reads=0 windows=200 windows_ge1pct=0
```

## Setup

| Part | Details |
|---|---|
| Host | a rented bare-metal server with an AMD Ryzen 7 9700X, family 0x1a model 0x44 stepping 0, microcode `0x0b40403b` from `amd-ucode-firmware-20261124`. Xen runs with `smt=off`, so 8 CPUs |
| Qubes OS | 4.3.2 from the official ISO, dom0 updated from `current` and `security-testing` on 17 December 2026 |
| Xen | `xen-hypervisor-4.19.6-9.fc41`, build-id `893686539984cf2275dd415f89754cb2c87dede0`, with the Qubes OS default command line (`smt=off ucode=scan`, built in `ept=exec-sp spec-ctrl=unpriv-mmio`) and a serial console. The eager boots added only `spec-ctrl=eager-fpu=1`, as a one-time GRUB entry |
| dom0 and VM kernel | `6.18.66-2.qubes.fc41` |
| Qubes | two throwaway qubes from `fedora-44-xfce` (updated from `security-testing`), each with 1 vCPU, 800 MiB and no net qube |
| KSM | KSM, which merges identical memory pages and could add a side channel of its own, was off in dom0 on every boot (`/sys/kernel/mm/ksm/run` was 0) |
| Other load | none besides dom0 and the two test qubes, or the two raw domains |

| Boot | Xen option | boot_id |
|---|---|---|
| lazy | none | `c7005865-6c32-4b5a-98f1-3b6940a6eca7` |
| eager | `spec-ctrl=eager-fpu=1` | `1eae1072-7fc0-4785-804e-4432ec2bd13b` |
| lazy | none | `f8bc13c0-12d5-43bc-93db-9deede44d493` |
| lazy | none, after the host reset itself (see the [USB qube record](../QubesOS__qubes-issues__amd-zen5-xhci-usb-qube/README.md)) | `7fec2931-e651-448c-bda7-bcfb985ae35b` |
| eager | `spec-ctrl=eager-fpu=1` | `906edb3a-c51c-49d9-82bd-4c6122346434` |

## Notes on the runs

- The first HVM run at 20 bit/s on the first lazy boot is excluded. The first command to the newly started HVM sender took 9.7 s. So the sender started after the receiver's 8 s window had ended, and the receiver saw nothing. Its logs are in [excluded/](excluded/). The HVM script now runs `true` in both qubes before the first run, and the HVM rows above come from the rerun on the same boot.
- The raw-domain script of the nested record used `cpus = "1"`. With `smt=off` only the even CPUs are online on this host, so this run used `cpus = "6"`.
- The probes were built with gcc 13.3 and the flags of the earlier records. The capture loops of `xin_rx` and of the raw receiver have no vector instruction in their disassembly. [SHA256SUMS](src/SHA256SUMS) lists the binaries.

## Not tested

- Register contents. The probes read only whether AVX state is in use.
- Other AMD generations on bare metal, and Intel CPUs outside family 6.
- Qubes that aren't pinned to one CPU, or a system under other load.

## Reproduce

The scripts in [src/](src/) expect to live in one directory in dom0, shown as `<lab>` in them, with the probes built as in the earlier records:

```sh
bash setup_qubes.sh
bash xin_set.sh L0; bash xin_fast.sh L0; bash xin_hvm.sh L0b
python3 decode.py --lines $(ls logs/L0-*.meta logs/L0b-*.meta | sed 's/\.meta$//')
bash probe-test.sh L0-raw "pvh pv"
python3 score_windows.py out/L0-raw/rx-pvh.console out/L0-raw/rx-pv.console
```

Then boot once with `spec-ctrl=eager-fpu=1` added to the Xen command line (`oneshot.sh set E1 "spec-ctrl=eager-fpu=1"` and a reboot), and run the same under the label E1.

## Independent check

The check on 18 December 2026 totalled all reads from the raw receiver logs. In 34 lazy runs, including raw domains, 2,739,147,436 of 15,431,609,147 reads showed AVX state in use. In the 24 eager runs, none of 11,152,328,511 did. Those totals match the per-run counts in [results.md](results.md). It also found two errors, both fixed. [results.md](results.md) didn't mark the excluded HVM run. The `decode.py` command above passed names ending in `.meta`, which the script adds itself.

## Files

- [results.md](results.md): every run with its decoded bits and read counts.
- [logs/](logs/): the output of the receiver and the sender of each run, and the state of the boot, Xen and the qubes when it started.
- [raw-domains/](raw-domains/): the consoles, configurations and Xen logs of the raw-domain runs.
- [src/](src/): the scripts and probe sources as run, and the binary hashes.
- [host-changes.txt](host-changes.txt): every change made to the host for this work, with the boot_id of each boot.

The test qubes and lab paths had other names on the host. The logs show role names, such as receiver-qube and sender-qube, and `<lab>` instead. Public IP addresses, MAC-derived addresses and the audit records of the lab's SSH sessions were removed from the logs.

Models used: the test setup, all runs, the scripts and this text by Claude Opus 5.5, the independent check by Gemini 4 Neon, and the fixes after that check by Claude Opus 5.5.

Written with AI assistance: Claude Opus 5.5 ran the tests on the host and wrote this page, and every number above is in the logs of this folder.
