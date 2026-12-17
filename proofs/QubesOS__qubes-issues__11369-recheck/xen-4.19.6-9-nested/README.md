# Lazy FPU re-check on Xen 4.19.6-9 in a nested Qubes OS 4.3.2 dom0

With an AMD Zen 2 identity spoofed under KVM, R4.3 Xen 4.19.6-9 switches FPU state lazily by default. A test domain that never uses vector registers then saw AVX state in use in 1,060,130,105 of 2,249,179,456 `XGETBV(1)` reads (47.1%), left there by the domain that ran before it on the same CPU. With `spec-ctrl=eager-fpu=1`, none of 2,217,105,984 reads showed it. On the Intel host CPU, where Xen switches eagerly by default, no read showed it until lazy switching was forced.

Spoofing the AMD identity on Intel silicon under KVM shows how the shipped Xen build selects FPU mode and its effect, not how AMD hardware behaves. A separate check on a real AMD EPYC (Zen 4) found the `XGETBV(1)` behaviour that the signal relies on. The bare-metal [re-check of 16 December](../README.md) used an Intel Xeon with lazy switching forced.

## Results

| Run | CPU identity | Xen option | FPU switching (`xl dmesg`) | Domains | Reads showing the other domain's AVX state | 100 ms windows with at least 1% such reads |
|---|---|---|---|---|---|---|
| [intel-stock](out/intel-stock/meta.txt) | Intel host CPU, family 6 model 0xAD | none | eager | PVH | 0 of 441,747,264 | 0 of 200 |
| same | | | | PV | 0 of 2,241,365,952 | 0 of 200 |
| [intel-lazy](out/intel-lazy/meta.txt) | Intel host CPU | `spec-ctrl=eager-fpu=0` | lazy | PVH | 182,110,837 of 461,217,472 (39.5%) | 108 of 200 |
| same | | | | PV | 1,041,456,516 of 2,224,235,008 (46.8%) | 109 of 200 |
| [zen2-stock](out/zen2-stock/meta.txt) | AMD Zen 2, spoofed, family 23 model 49 | none | lazy | PV | 1,060,130,105 of 2,249,179,456 (47.1%) | 109 of 200 |
| [zen2-eager](out/zen2-eager/meta.txt) | AMD Zen 2, spoofed | `spec-ctrl=eager-fpu=1` | eager | PV | 0 of 2,217,105,984 | 0 of 200 |

The sender runs AVX half the time, so about half the windows show the signal. In all three runs with a signal, it matched the sender's pattern in 19 of 19 one-second slots ([scores](rx-pattern-scores.txt)). [score_windows.py](score_windows.py) reproduces all six lines from the console logs. The runs without it match 10 of 20 slots, which a receiver that always reads "off" gets by construction. For Intel stock PVH, the console kept 140 of 200 window values, but the receiver's total covers all 200.

From the AMD runs' `meta.txt`:

```text
zen2-stock  (XEN)   Support for PV VMs: MSR_SPEC_CTRL IBPB-entry
zen2-stock  PROBE_RX_TOTAL reads=2249179456 avx_inuse_reads=1060130105 windows=200 windows_ge1pct=109
zen2-eager  (XEN)   Support for PV VMs: MSR_SPEC_CTRL EAGER_FPU IBPB-entry
zen2-eager  PROBE_RX_TOTAL reads=2217105984 avx_inuse_reads=0 windows=200 windows_ge1pct=0
```

The real AMD check ran on an AMD EPYC Genoa (Zen 4, family 0x19 model 0x11), in a cloud VM outside Xen. In 3 of 3 rounds, `XGETBV(1)` reported AVX state not in use after `vzeroupper` and in use after a write to a YMM register ([output](amd-zen4-xinuse/xinuse-amd-zen4.txt)). The program is [xinuse.c](amd-zen4-xinuse/xinuse.c). KSM, which merges identical memory pages, was on in that VM ([state](amd-zen4-xinuse/ksm-state.txt)). Merged memory pages don't change what one process reads from its own registers.

## How the test works

Two throwaway domains share one physical CPU of the nested dom0 (`cpus = "1"` in [probe-test.sh](lab/probe-test.sh)). Each boots the Qubes VM kernel 6.18.51-1 with a static init program built from [lab/guest/](lab/guest/).

- The sender (`tx`) alternates 1 s of AVX2 adds and 1 s of scalar adds, with `vzeroupper` after the AVX2 phase.
- The receiver (`rx`) reads `XGETBV` with ECX=1 in a loop for 20 s and counts the reads with bit 2 set, AVX state in use, in 200 windows of 100 ms. Its loop has no vector instruction ([build-guest.sh](lab/build-guest.sh) counts them in the disassembly).

The eager runs show the receiver's own AVX state is never in use. So a read with bit 2 set shows register state of the other domain that Xen left loaded at the switch. The probe reads only these bits, never register contents.

## Setup

| Part | Details |
|---|---|
| Outer host | KVM host with an Intel family 6 model 0xAD CPU, boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88` ([boots.log](boots.log)). KSM, which merges identical memory pages, was off (`ksm_run=0`), and QEMU ran with `mem-merge=off` |
| Nested dom0 | Qubes OS R4.3.2 from the official ISO (sha256 `13bc750b...`), installed unattended ([install.txt][inst]). Upgraded from Xen 4.19.5-2 to the six signed 4.19.6-9 packages after `rpm -K` reported `digests signatures OK` ([rpm-upgrade.txt][rpm], [packages][pkgs]). `smt=off`, no memory page merging (KSM off), 4 CPUs |
| Xen | 4.19.6, build-id `893686539984cf2275dd415f89754cb2c87dede0`, the build the [boot tests][boots] used; command line the Qubes OS default plus a serial console, and at most one `spec-ctrl=` option, set in `/etc/default/grub` |
| CPU identities | `host` for Intel; `host,vendor=AuthenticAMD,family=23,model=49` for Zen 2 ([boot-lab.sh](lab/boot-lab.sh)). With the AMD identity there is no SVM, so Xen offers only PV guests (`virt_caps: pv`) |
| Runs | 17 Dec 2026 18:11 to 18:27 UTC; dom0 boot_ids `8388a73c` (intel-stock), `9c2e55ec` (intel-lazy), `7b0acd83` (zen2-stock), `45eefb4e` (zen2-eager), full values in each `meta.txt` |

With the AMD identity, the VM kernel panics at boot reading an AMD chipset register that doesn't exist on the Intel machine underneath ([first attempt](out/zen2-stock-guest-panic-s5-reset-mmio/)). The AMD runs therefore boot the test domains with `initcall_blacklist=print_s5_reset_status_mmio`. That is an artifact of the spoofing, unrelated to the FPU.

The [first Intel stock attempt](out/intel-stock-INVALID-harness-arg-bug/) was excluded: its `/init` parsed the kernel arguments into one shared buffer, so both domains ran as senders (`role=3`). The `/init` in `lab/guest/` is the fixed one.

The ISO has no `openssh-server`, so the lab reached dom0 through a small root command runner on a virtio-serial port ([lab-agent.py](lab/lab-agent.py)). The runner was installed offline, with the Qubes first-run screen masked ([offline-fix3.sh](lab/offline-fix3.sh)).

## Reproduce

On a Qubes OS 4.3.2 dom0 with `xen-hypervisor-4.19.6-9`:

```sh
# build the test initramfs, as lab/build-guest.sh did (any Linux with gcc, static glibc and cpio)
cd lab/guest
gcc -O2 -Wall -Wextra -Werror -mgeneral-regs-only -c rxloop.c -o rxloop.o
gcc -O2 -Wall -Wextra -Werror -c txloop.c -o txloop.o
gcc -O2 -Wall -Wextra -Werror -static -o init init.c rxloop.o txloop.o
mkdir -p root/dev root/proc && cp init root/init
(cd root && find . | cpio -o -H newc --quiet | gzip -9 > ../probe-initrd.cpio.gz)

# in dom0: copy probe-initrd.cpio.gz, lab/probe-test.sh and score_windows.py into /root/probe, then
bash /root/probe/probe-test.sh stock            # PVH and PV domains
grep PROBE_RX_TOTAL /root/probe/out/stock/meta.txt
python3 /root/probe/score_windows.py /root/probe/out/stock/rx-*.console
```

Then add one of the two options, `spec-ctrl=eager-fpu=0` or `spec-ctrl=eager-fpu=1`, to the Xen command line, reboot and run it again under another label. On a CPU where Xen switches lazily by default, such as an AMD one, the stock boot is already the lazy case.

## Other files

- [recount-of-recheck-results.txt](recount-of-recheck-results.txt): the published results of the 16 December bare-metal re-check counted again: no read with AVX state in use in 7,954,615,477 reads with eager switching, and the clock channel runs per HWP setting.
- [xen-serial-decisive-lines.txt](xen-serial-decisive-lines.txt) and [xen-serial-all-boots.txt](xen-serial-all-boots.txt): the serial output of Xen for every nested boot. The first two boots ran the Xen 4.19.5 of the ISO.
- `out/<run>/`: for each run, the consoles of both domains, the Xen log, the domain configurations as created, and where each vCPU ran.
- [score_windows.py](score_windows.py): the scoring of the per-window values, with the method given at the top of `rx-pattern-scores.txt`.

## Not tested

- Real AMD hardware under Xen.
- HVM domains with the AMD identity.
- Domains that aren't pinned to one CPU, on a system with other load.
- Register contents, and the cost of eager switching on a CPU that switches lazily by default.

Only these names were replaced in the logs and scripts:

- host names and lab paths, with the lab itself shown as `lab`,
- the marker of the probe, shown as `PROBE`, and its files and test domains, shown as `probe`,
- the throwaway lab password, shown as `LABPASSWORD`.

[inst]: install.txt
[rpm]: rpm-upgrade.txt
[pkgs]: dom0-packages-and-grub.txt
[boots]: ../../QubesOS__qubes-vmm-xen__4.19.6-9-spec-ctrl/README.md

Models used: the lab, the test runs and the AMD check by Claude Opus 5.5, this text and the scoring script by Claude Opus 5.5, reviewed by GPT 6.3 Astra.

Written with AI assistance.
