# XL-027N Lab Verification Report

skills loaded: clear-human-communication, qubes-description-quality 2026-12-22T17:10Z.

Leads tested (from `R/XV-023/VERIFY.md`, `R/XV-023/VARIANTS.md`, and `R/XF44-{0216,0218,0219,0220}/FINDINGS.md`): `X44-0216-01`, `X44-0218-01`, `X44-0218-02`, and `X44-0219-03`. All four are `libxl` userspace lifecycle defects in `tools/libs/light/` (`libxl_create.c`, `libxl_device.c`, `libxl_disk.c`). This lane wrote no fix and queued no public submission.

## Shared environments, versions, and KSM state

1. **Nested KVM lab host (`aws`):** `hostname=xenlab`, `boot_id=843bd23c-1911-4b25-977e-80b053fa9928`, `/sys/kernel/mm/ksm/run=0` (`mem_merge=off` on every `xenlab` VM).
2. **`XL-027N-r44` (`xenlab` `xen44 release`, stopped and overlay deleted):**
   - `hostname=xen44`, `boot_id=6f56c812-69eb-47c8-8454-e6c4d7fc6351`, `/sys/kernel/mm/ksm/run=0` (`logs/r44-run-info.txt`, `logs/XL-027N-r44-env.txt`).
   - `image_sha512=78fc8a0fd36dd1abaf5d5319fa665cb21c7ac60141dcaaa7d0ea496e3f26d6d667fa7968b35e0361836481f7e69e9388bdd389bd11ac7c4a7921d5bab0e159f3`.
   - `xl info`: `xen_version : 4.22.0`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `nr_cpus : 4`, `total_memory : 8191`, `cpu_mhz : 2999.954`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`.
   - `dom0` OS/kernel: Debian 13.8, `Linux xen44 6.12.122+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15) x86_64`; `/usr/lib/libxenlight.so.4.22.0` (built from `r44`, not stripped); `valgrind-3.24.0`; `rpm -q xen-hypervisor`: N/A (installed via `make install-tools`).
3. **`XL-027N-r43` (`xenlab` `xen43 release`, stopped and overlay deleted):**
   - `hostname=xen43`, `boot_id=63fde481-520c-4532-9610-8b7fd967c82a`, `/sys/kernel/mm/ksm/run=0` (`logs/r43-run-info.txt`, `logs/XL-027N-r43-env.txt`).
   - `image_sha512=6cc2b0cfaabb7ea9cc74bddde5440e81f9f60d24d671984ce773722687f448a477429def91ddf524d2cd0f7807da4fc6f18e4d322248d2cd8e06e29305c907bd`.
   - `xl info`: `xen_version : 4.19.6`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `nr_cpus : 4`, `total_memory : 8191`, `cpu_mhz : 2999.954`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`.
   - `dom0` OS/kernel: Debian 13.8, `Linux xen43 6.12.122+deb13-amd64`; `/usr/lib/libxenlight.so.4.19.0` (built from `r43`, not stripped); `valgrind-3.24.0`; `rpm -q xen-hypervisor`: N/A.
4. **Bare-metal Qubes OS 4.3.2 (`perf2bm`, used under `/root/e2e/LOCK` with throwaway AppVMs only, no dom0 package swaps, cleaned up and lock released):**
   - `hostname=dom0`, `boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8`, `/sys/kernel/mm/ksm/run=0` (`logs/perf2bm-0218.log`, `logs/perf2bm-fedora-0218.log`).
   - `rpm -q`: `xen-hypervisor-4.19.6-9.fc41.x86_64`, `xen-libs-4.19.6-9.fc41.x86_64`, `xen-runtime-4.19.6-9.fc41.x86_64`, `libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`.
   - `xl info`: `xen_version : 4.19.6`, `virt_caps : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share vmtrace gnttab-v1`, `cc_compiler : gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)`, `build_id : 893686539984cf2275dd415f89754cb2c87dede0`.
   - Templates inspected: `debian-13-xfce` (`xen-utils-common 4.20.3+127-gc42374a105-0+deb13u1`, `/usr/lib/xen-4.20/bin/xl devd`, `qubes-core-agent-networking 4.3.47-1+deb13u1`) and `fedora-44-xfce` (`xen-libs-4.21.2-6.fc44.x86_64`, `xen-runtime-4.21.2-6.fc44.x86_64`, `qubes-core-agent-networking-4.3.48-1.fc44.noarch`).
5. **Kit differences vs Qubes OS:** `xenlab` runs Xen nested under KVM with Debian 13.8 dom0 (`gcc 14.2.0`) and `xl`/`libxl` without `libvirtd`/`qubesd` or Qubes's `linux-stubdom` image. For `X44-0216-01`, our C harness calls the same `libxl_domain_soft_reset(ctx, &d_config, domid, NULL, NULL)` API that `libvirt` (`src/libxl/libxl_domain.c:582`) calls, with fd 0 set to `/dev/null` and a real PV64 guest wired via `image/device-model-domid` so Qubes patch `0610` runs unmodified. For `X44-0218-01` and `X44-0218-02`, we ran a real PV64 Linux 6.12 driver domain (`driver_domain=1`) with real `xen-netback`, `xl devd`, and a real PV64 Linux client with `xen-netfront` on both `r44` and `r43`, plus real Qubes 4.3.2 throwaway NetVM + AppVM runs on `perf2bm`. For `X44-0219-03`, a real PV64 Linux 6.12 guest serves as `stubdomid` with a real `xen-blkback` PHY CD-ROM (`xvdd`, devid `51760`) and a local Unix-socket QMP responder stands in for the stubdomain's QMP endpoint at `/var/run/xen/qmp-libxl-<domid>`.

---

## X44-0216-01 (`tools/libs/light/libxl_create.c:2264`)

LAB X44-0216-01: reproduced

### Summary of observations
`do_domain_soft_reset()` zero-allocates `srs` via `GCNEW(srs)` without calling `libxl__domain_build_state_init(&dcs->build_state)`, leaving `build_state.dm_monitor_fd == 0`. When an HVM guest paired with a PV64 stubdomain requests `SCHEDOP_shutdown(SHUTDOWN_soft_reset=5)`, Qubes patch `0610` suspends the stubdomain instead of saving `/var/lib/xen/qemu-save.<domid>`, so `domain_soft_reset_cb()` fails `rename()` with `ENOENT` and calls `domcreate_complete()` -> `libxl__domain_build_state_dispose()`, which executes `close(0)`.

- **`r44` (`XL-027N-r44`, Xen `4.22.0`) — 3/3 runs reproduced:**
  - Before soft reset 1: `/proc/self/fd/0 -> /dev/null`.
  - Soft reset 1 (`domid=12`, `16`, `20` across runs 1-3): `rename("/var/lib/xen/qemu-save.<domid>", "/var/lib/xen/qemu-resume.<domid>") = -1 ENOENT`, `domain_soft_reset_cb` logs `failed to rename dm save file.`, `libxl` executes `close(0) = 0`, and `/proc/self/fd/0` disappears (`ERR errno=2 (No such file or directory)`).
  - The daemon then opens `/tmp/xl027n-victim.log` and Linux assigns it `fd=0` (`write(0, "before-reset2\n") = 14`).
  - Soft reset 2 (`domid=14`, `18`, `22`): `domain_soft_reset_cb` fails `rename()` and calls `close(0) = 0` again, closing `/tmp/xl027n-victim.log` out from under the daemon. The next `write(victim_fd=0, "after-reset2\n")` fails with `-1 (errno=9: Bad file descriptor)`. Opening `/tmp/xl027n-reused.log` then gets `fd=0`, and a write through the stale `victim_fd` handle silently lands in `/tmp/xl027n-reused.log`.
- **`r43` (`XL-027N-r43`, Xen `4.19.6`) — 3/3 runs reproduced:** Identical `rename() = -1 ENOENT`, `close(0) = 0`, `victim_fd = 0`, `write(victim_fd, msg2) -> -1 (errno=9: Bad file descriptor)`, and cross-file write into `/tmp/xl027n-reused.log` across all 3 runs (`domids 2/4, 6/8, 10/12`).
- **Normal-use check (both `r44` and `r43`):** An HVM XTF guest without a stubdomain (standard dom0 `qemu-xen`, which creates `/var/lib/xen/qemu-save.<domid>`) issued `SCHEDOP_shutdown(SHUTDOWN_soft_reset=5)`. `libxl_domain_soft_reset()` returned `rc=0`, `rename()` returned `0`, `/proc/self/fd/0` stayed `/dev/null`, and `strace` recorded `0` calls to `close(0)`.

### Where it ran, versions, and KSM state
- `XL-027N-r44` (`xen44 release`, Xen `4.22.0`, `boot_id=6f56c812-69eb-47c8-8454-e6c4d7fc6351`, `dom0_ksm=0`, host `ksm=0`, `mem_merge=off`): `logs/x44-0216-01-r44.log`, `logs/x44-0216-01-r44/`.
- `XL-027N-r43` (`xen43 release`, Xen `4.19.6`, `boot_id=63fde481-520c-4532-9610-8b7fd967c82a`, `dom0_ksm=0`, host `ksm=0`, `mem_merge=off`): `logs/x44-0216-01-r43.log`, `logs/x44-0216-01-r43/`.

### Commands (and commands to verify a fix)
```sh
xenlab start XL-027N-r44 xen44 release
xenlab copy XL-027N-r44 scripts/xtf_xl027n_sr /opt/xtf/tests/
xenlab ssh XL-027N-r44 'rm -rf /opt/xtf/tests/xl027n-sr && mv /opt/xtf/tests/xtf_xl027n_sr /opt/xtf/tests/xl027n-sr' < /dev/null
xenlab copy XL-027N-r44 scripts/xl027n_soft_reset.c /root/xl027n_soft_reset.c
xenlab copy XL-027N-r44 scripts/run_x44_0216_01.sh /root/run_x44_0216_01.sh
xenlab ssh XL-027N-r44 'bash /root/run_x44_0216_01.sh r44' < /dev/null
```
To test a fix: apply the patch to `/usr/src/xen-4.22.0/tools/libs/light/libxl_create.c` (or `/usr/src/xen-4.19.6`), rebuild and install `tools/libs/light`, and re-run `bash /root/run_x44_0216_01.sh r44`. With the fix, `[after-reset1] /proc/self/fd/0` stays `/dev/null`, `victim_fd` is not `0`, `strace` has zero `close(0)` after `rename() = -1 ENOENT`, and `write(victim_fd, msg2)` returns `13 (errno=0)`.

### Decisive lines verbatim
From `logs/x44-0216-01-r44/repro-run1-stdout.log`, `repro-run1-stderr.log`, and `repro-run1-strace.log`:
```text
[before-reset1] /proc/self/fd/0 -> /dev/null
event: domid=12 DOMAIN_SHUTDOWN reason=5 (SOFT_RESET=5)
calling libxl_domain_soft_reset(ctx, &d_config, domid=12, NULL, NULL)
libxl_domain_soft_reset(domid=12) returned rc=-3
[after-reset1] /proc/self/fd/0 -> ERR errno=2 (No such file or directory)
opened victim_path=/tmp/xl027n-victim.log -> fd=0
[after-open-victim] /proc/self/fd/0 -> /tmp/xl027n-victim.log
write(victim_fd=0, msg1) -> 14 (errno=0)
event: domid=14 DOMAIN_SHUTDOWN reason=5 (SOFT_RESET=5)
calling libxl_domain_soft_reset(ctx, &d_config, domid=14, NULL, NULL)
libxl_domain_soft_reset(domid=14) returned rc=-3
[after-reset2] /proc/self/fd/0 -> ERR errno=2 (No such file or directory)
write(victim_fd=0, msg2) -> -1 (errno=9: Bad file descriptor)
opened hijack_path=/tmp/xl027n-reused.log -> fd=0
[after-open-reused] /proc/self/fd/0 -> /tmp/xl027n-reused.log
write(stale victim_fd=0, msg3) -> 28 (errno=0)
```
```text
libxl: debug: libxl_dom_suspend.c:88:libxl__domain_suspend_init: Domain 12:Need to suspend stubdomain too
libxl: debug: libxl_dom_suspend.c:173:libxl__domain_suspend_device_model: Domain 12:Suspending stubdomain (domid 13)
libxl: error: libxl_create.c:2255:domain_soft_reset_cb: Domain 12:failed to rename dm save file.
```
```text
rename("/var/lib/xen/qemu-save.12", "/var/lib/xen/qemu-resume.12") = -1 ENOENT (No such file or directory)
...
close(0)                                = 0
...
openat(AT_FDCWD, "/var/lib/xen/userdata-l.12.4b969709-9365-4df7-9805-1c0cbb2f39f6.domain-userdata-lock", O_RDWR|O_CREAT, 0666) = 0
...
close(0)                                = 0
...
openat(AT_FDCWD, "/tmp/xl027n-victim.log", O_RDWR|O_CREAT|O_TRUNC, 0600) = 0
```
Normal-use check (`logs/x44-0216-01-r44/normal-stdout.log`, `normal-strace.log`):
```text
[normal-before] /proc/self/fd/0 -> /dev/null
event: domid=11 DOMAIN_SHUTDOWN reason=5 (SOFT_RESET=5)
calling libxl_domain_soft_reset(ctx, &d_config, domid=11, NULL, NULL)
libxl_domain_soft_reset(domid=11) returned rc=0
[normal-after] /proc/self/fd/0 -> /dev/null
openat(AT_FDCWD, "/var/lib/xen/qemu-save.11", O_WRONLY|O_CREAT, 0600) = 19
rename("/var/lib/xen/qemu-save.11", "/var/lib/xen/qemu-resume.11") = 0
(strace close(0) count: 0)
```

### Evidence tier
Live pre-fix observation on real nested Xen `4.22.0` (`r44`) and `4.19.6` (`r43`) using shipped `libxenlight.so` and real HVM XTF + PV64 stubdomain guests (C harness standing in for `libvirtd`'s `libxl_domain_soft_reset` call; real `virtxend` on shared bare-metal dom0 was not intentionally disrupted).

---

## X44-0218-01 (`tools/libs/light/libxl_device.c:1837`)

LAB X44-0218-01: reproduced

### Summary of observations
`backend_watch_callback()` allocates a nested `ao` (`libxl__nested_ao_create()`) for every XenStore watch event under `/local/domain/<driver_domid>/backend` and leaves `free_ao = false` whenever the device already exists and is not both `XenbusStateClosed` (6) and `online == 0`. When an unprivileged networked client writes its own `/local/domain/<client>/device/vif/0/state` in a loop (`5 -> 6 -> 1 -> 4`), Linux `xen-netback` in the driver domain repeatedly updates `/local/domain/<drv>/backend/vif/<client>/0/state` while `online` stays `1`, leaking one `libxl__ao` and its `gc` allocations on every event.

- **`r44` (`XL-027N-r44`, Xen `4.22.0`, real PV64 Linux 6.12 driver domain + client) — 3/3 runs reproduced:**
  - Run 1: `VmRSS` `4572 -> 4620 -> 4676 -> 4740 -> 4804 kB` (`+232 kB` over 381 backend watch events = ~623 B/event; `VmData 576 -> 708 kB`); stayed `4804 kB` after 3 s idle and `4804 kB` after client shutdown.
  - Run 2: `VmRSS` `4468 -> 4528 -> 4588 -> 4656 -> 4728 kB` (`+260 kB` over 429 events = ~620 B/event); stayed `4728 kB` after idle and `4788 kB` after client shutdown.
  - Run 3: `VmRSS` `4524 -> 4584 -> 4636 -> 4696 -> 4756 kB` (`+232 kB` over 384 events = ~619 B/event); stayed `4756 kB` after idle and `4756 kB` after client shutdown.
- **`r43` (`XL-027N-r43`, Xen `4.19.6`, real PV64 Linux 6.12 driver domain + client) — 3/3 runs reproduced:**
  - Run 1: `4528 -> 4584 -> 4640 -> 4688 -> 4760 kB` (`+232 kB` over 381 events), stayed `4760 kB` after idle and shutdown.
  - Run 2: `4396 -> 4456 -> 4520 -> 4580 -> 4640 kB` (`+244 kB` over 399 events), stayed `4640 kB` after idle and shutdown.
  - Run 3: `4296 -> 4356 -> 4412 -> 4472 -> 4540 kB` (`+244 kB` over 402 events), stayed `4540 kB` after idle and `4664 kB` after shutdown.
- **Bare-metal Qubes OS 4.3.2 (`perf2bm`, real `xendriverdomain.service` `/usr/lib/xen-4.20/bin/xl devd` inside throwaway `debian-13-xfce` NetVM `xl027n-net` + AppVM `xl027n-cli`) — reproduced:**
  - `online=1` throughout; 1,000 frontend state rounds (`5 -> 6 -> 1 -> 4`, 1 ms pacing) ran in `5.55 s` (`1.38 + 1.39 + 1.36 + 1.42 s`), generating `2,166` backend `state` watch events.
  - `VmRSS` grew linearly: `2552 -> 2892 -> 3236 -> 3600 -> 3940 kB` (`+1,388 kB` VmRSS and `+1,204 kB` VmData in `5.55 s` = **`~250 kB/s`**, **`~656 B/event`**).
  - After 3 s idle: `VmRSS 3940 kB`, `VmData 1720 kB`. After `qvm-shutdown --wait xl027n-cli`: `VmRSS 3960 kB`, `VmData 1720 kB` (did not drop).
- **Normal-use check:** On `r44`/`r43`, the PV64 client attached its VIF to the driver domain cleanly (`backend_state=4`, `frontend_state=4`, `vif*.0 state UP`). On `perf2bm`, `ping -c 2` from `xl027n-cli` (`10.137.0.12`) to `xl027n-net` (`10.137.0.3`) succeeded (`2 packets transmitted, 2 received, 0% packet loss`).

### Where it ran, versions, and KSM state
- `XL-027N-r44` (`xen44 release`, Xen `4.22.0`, `dom0_ksm=0`, driver-domain `ksm=0`, host `ksm=0`, `mem_merge=off`): `logs/x44-0218-r44.log`, `logs/x44-0218-r44/rss-0218-01-run{1,2,3}.txt`, `logs/x44-0218-r44/watch-0218-01-run{1,2,3}.log`.
- `XL-027N-r43` (`xen43 release`, Xen `4.19.6`, `dom0_ksm=0`, driver-domain `ksm=0`, host `ksm=0`, `mem_merge=off`): `logs/x44-0218-r43.log`, `logs/x44-0218-r43/rss-0218-01-run{1,2,3}.txt`.
- Bare-metal Qubes OS 4.3.2 `perf2bm` (`boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8`, `ksm=0`, `xen-hypervisor-4.19.6-9.fc41`, NetVM `xen-utils-common 4.20.3+127-gc42374a105-0+deb13u1`): `logs/perf2bm-0218.log`.

### Commands (and commands to verify a fix)
Nested `xenlab` (`r44` or `r43`):
```sh
xenlab start XL-027N-r44 xen44 release
xenlab ssh XL-027N-r44 'apt-get -qq update && DEBIAN_FRONTEND=noninteractive apt-get -qq install -y valgrind' < /dev/null
xenlab copy XL-027N-r44 scripts/build_pv_rootfs.sh /root/build_pv_rootfs.sh
xenlab copy XL-027N-r44 scripts/run_x44_0218.sh /root/run_x44_0218.sh
xenlab ssh XL-027N-r44 'bash /root/build_pv_rootfs.sh && bash /root/run_x44_0218.sh r44' < /dev/null
```
Real Qubes OS 4.3.2 (`perf2bm`, under `/root/e2e/LOCK`):
```sh
bash /tmp/run_perf2bm_0218.sh
```
To test a fix: apply the patch to `tools/libs/light/libxl_device.c` (`backend_watch_callback`), rebuild and install `libxenlight` into the driver domain (rebuilding `/root/pvguest.img`), and re-run `run_x44_0218.sh`. With the fix, `VmRSS` and `VmData` remain flat across all 4 steps and `devd -vvv` logs a matching `libxl__ao__destroy` for every `libxl__nested_ao_create`.

### Decisive lines verbatim
From `logs/perf2bm-0218.log` (real Qubes OS 4.3.2 `debian-13-xfce` NetVM `xl devd`, `ksm=0`):
```text
started xl027n-net (domid=1046) and xl027n-cli (domid=1047 ip=10.137.0.12)
root         607       1  0 17:00 ?        00:00:00 /usr/lib/xen-4.20/bin/xl devd
2 packets transmitted, 2 received, 0% packet loss, time 1036ms
baseline pid=607 online=1 state=4 VmRSS:	    2552 kB VmData:	     516 kB
after_step_1 rounds=250 watch_events=534 online=1 state=4 VmRSS:	    2892 kB VmData:	     780 kB
after_step_2 rounds=500 watch_events=1073 online=1 state=4 VmRSS:	    3236 kB VmData:	    1052 kB
after_step_3 rounds=750 watch_events=1645 online=1 state=4 VmRSS:	    3600 kB VmData:	    1388 kB
after_step_4 rounds=1000 watch_events=2166 online=1 state=4 VmRSS:	    3940 kB VmData:	    1720 kB
after_idle_3s watch_events=2166 VmRSS:	    3940 kB VmData:	    1720 kB
after_client_shutdown pid=607 VmRSS:	    3960 kB VmData:	    1720 kB
```
From `logs/x44-0218-r44/rss-0218-01-run1.txt` (`r44`, Xen `4.22.0`) and `logs/x44-0218-r44/devd-0218-02-run1.log` (showing leaked `nested ao` creations without destroys):
```text
baseline online=1 state=4 VmRSS:	    4572 kB VmData:	     576 kB
after_step_1 (rounds=250) watch_events=86 online=1 state=4 VmRSS:	    4620 kB VmData:	     576 kB
after_step_2 (rounds=500) watch_events=176 online=1 state=4 VmRSS:	    4676 kB VmData:	     576 kB
after_step_3 (rounds=750) watch_events=277 online=1 state=4 VmRSS:	    4740 kB VmData:	     576 kB
after_step_4 (rounds=1000) watch_events=381 online=1 state=4 VmRSS:	    4804 kB VmData:	     708 kB
after_idle_3s watch_events=381 VmRSS:	    4804 kB VmData:	     708 kB
after_client_shutdown VmRSS:	    4804 kB VmData:	     708 kB
```
```text
libxl: debug: libxl_event.c:750:watchfd_callback: watch w=0x1fff000978 wpath=/local/domain/57/backend token=3/0: event epath=/local/domain/57/backend/vif/58/0/state
libxl: debug: libxl_event.c:2446:libxl__nested_ao_create: ao 0x4e2e770: nested ao, parent 0x4e20c70
libxl: debug: libxl_event.c:750:watchfd_callback: watch w=0x1fff000978 wpath=/local/domain/57/backend token=3/0: event epath=/local/domain/57/backend/vif/58/0/state
libxl: debug: libxl_event.c:2446:libxl__nested_ao_create: ao 0x4e2ef10: nested ao, parent 0x4e20c70
libxl: debug: libxl_event.c:750:watchfd_callback: watch w=0x1fff000978 wpath=/local/domain/57/backend token=3/0: event epath=/local/domain/57/backend/vif/58/0/online
libxl: debug: libxl_event.c:2446:libxl__nested_ao_create: ao 0x4e2f6b0: nested ao, parent 0x4e20c70
```

### Evidence tier
Live end-to-end pre-fix reproduction on real bare-metal Qubes OS 4.3.2 (`perf2bm`, KSM=0) with an unprivileged AppVM driving `xendriverdomain.service`, plus 3/3 live driver-domain reproductions on both `r44` (`4.22.0`) and `r43` (`4.19.6`) in nested `xenlab` VMs (KSM=0).

---

## X44-0218-02 (`tools/libs/light/libxl_device.c:1752,1836`)

LAB X44-0218-02: reproduced

### Summary of observations
In a non-dom0 driver domain running `xl devd` linked against Qubes-patched `libxenlight` (`r44` patch `0605` / `r43` patch `0606`), `libxl__initiate_device_generic_remove()` calls `libxl__live_device_backend_path()`, which tries to read dom0-only `/libxl/<domid>/device/none/0/backend`, gets `Permission denied`, returns `NULL`, tries to read `(null)/state` (`Invalid argument`), and exits synchronously through `device_hotplug_done()` -> `device_complete()` -> `libxl__nested_ao_free()` (`libxl__ao__destroy()`), freeing the 144-byte `struct libxl__ao` and its `gc`. `remove_device()` (`libxl_device.c:1752`) and `backend_watch_callback()` -> `check_and_maybe_remove_guest()` (`libxl_device.c:1836`, `1640-1643`) then allocate on and read/write that freed `gc`.

- **`r44` (`XL-027N-r44`, Xen `4.22.0`, Valgrind on `xl -vvv devd -F` in PV64 driver domain) — 3/3 runs reproduced:**
  - Normal-use check (before detach): `vif58.0`, `vif59.0`, `vif60.0` reached `state UP` (`backend_state=4`, `frontend_state=4`) with **`0` Valgrind `Invalid` errors** in all 3 runs (`logs/x44-0218-r44/normal-check-0218-02.txt`).
  - On `xl network-detach xl027n-cli 0`: all 3 runs logged `xenstore read failed: '/libxl/<domid>/device/none/0/backend': Permission denied`, `unable to read device state from path (null)/state`, `device_complete: device ... remove failed`, `ao ... destroy`, and then `remove_device` and `check_and_maybe_remove_guest` on the freed `ao`.
  - Valgrind reported **both `Invalid read` and `Invalid write`** on the freed 144-byte `libxl__ao` (alloc'd in `libxl__nested_ao_create`, free'd in `libxl__initiate_device_generic_remove`) at BOTH predicted sites:
    1. `libxl__xs_get_dompath` / `libxl__ptr_add` inside `remove_device` (inlined in `backend_watch_callback`, `libxl_device.c:1752`, offsets `64`, `72`, `80` in the freed 144-byte block);
    2. `libxl__ptr_add` <- `libxl__vsprintf` <- `libxl__sprintf` <- `check_and_maybe_remove_guest` and `libxl__xs_rm_checked` <- `check_and_maybe_remove_guest` (`libxl_device.c:1640-1643`, called from `backend_watch_callback:1836`).
  - Dom0 simultaneously logged `libxl_device.c:1419:device_destroy_be_watch_cb: Domain <id>:timed out while waiting for /local/domain/57/backend/vif/<id>/0 to be removed` on every detach (confirming the `V-023-01` driver-domain removal failure).
- **`r43` (`XL-027N-r43`, Xen `4.19.6`, Valgrind on `xl -vvv devd -F`) — 3/3 runs reproduced:** Identical `0` Valgrind errors before detach, identical `(null)/state` failure, identical Valgrind `Invalid read` and `Invalid write` on the freed 144-byte `libxl__ao` in `libxl__xs_get_dompath` / `libxl__ptr_add` (`remove_device`) and `check_and_maybe_remove_guest`, and identical 10 s dom0 timeout.
- **Uninstrumented stock `xl devd` (10 attach/destroy cycles on both `r44` and `r43`):** Stock `xl devd` survived all 10 cycles under glibc malloc without crashing (`stock_devd_after_10_cycles=alive`, `VmRSS 4472 kB` on `r44`, `4404 kB` on `r43`), while hitting the `(null)/state` error and causing dom0's 10 s timeout on every cycle.
- **Important Qubes OS 4.3.2 template check (`perf2bm`, `logs/perf2bm-0218.log` and `logs/perf2bm-fedora-0218.log`):** Both `debian-13-xfce` (`xen-utils-common 4.20.3+127-gc42374a105-0+deb13u1`) and `fedora-44-xfce` (`xen-libs-4.21.2-6.fc44.x86_64`) NetVM templates ship upstream distro `xen-libs`, NOT Qubes's dom0 `qubes-vmm-xen` `xen-libs` package with patch `0605`/`0606`. Consequently, in those stock Qubes 4.3.2 templates, normal client shutdown did NOT log `(null)/state` (only `xenstore rm failed: 'libxl/<id>': Permission denied` from `check_and_maybe_remove_guest`) and `nft set ip qubes downstream` was cleared cleanly. The patch `0605`/`0606` synchronous trigger applies when a driver domain runs Qubes-patched `libxenlight` (`r44`/`r43`), while upstream distro `xl devd` still carries the `X44-0218-02` UAF on any synchronous removal failure (such as the `!state` TOCTOU race).

### Where it ran, versions, and KSM state
- `XL-027N-r44` (`xen44 release`, Xen `4.22.0`, `dom0_ksm=0`, driver-domain `ksm=0`, host `ksm=0`, `mem_merge=off`): `logs/x44-0218-r44.log`, `logs/x44-0218-r44/{vg-0218-02-run{1,2,3}.log,devd-0218-02-run{1,2,3}.log,normal-check-0218-02.txt,stock-cycles-summary.txt}`.
- `XL-027N-r43` (`xen43 release`, Xen `4.19.6`, `dom0_ksm=0`, driver-domain `ksm=0`, host `ksm=0`, `mem_merge=off`): `logs/x44-0218-r43.log`, `logs/x44-0218-r43/`.
- Bare-metal Qubes OS 4.3.2 `perf2bm` (`boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8`, `ksm=0`): `logs/perf2bm-0218.log`, `logs/perf2bm-fedora-0218.log`.

### Commands (and commands to verify a fix)
Same `xenlab` setup and runner as `X44-0218-01` (`bash /root/run_x44_0218.sh r44` / `r43`, Part A and Part A2).
To test a fix: apply the patch to `tools/libs/light/libxl_device.c`, rebuild and install `libxenlight` into `/root/pvguest.img`, and re-run Part A of `run_x44_0218.sh`. With the fix, Valgrind reports zero `Invalid read` / `Invalid write` errors on client detach/shutdown.

### Decisive lines verbatim
From `logs/x44-0218-r44/devd-0218-02-run1.log`:
```text
libxl: debug: libxl_event.c:2446:libxl__nested_ao_create: ao 0x4e2fec0: nested ao, parent 0x4e20c70
libxl: error: libxl_xshelp.c:218:libxl__xs_read_checked: xenstore read failed: `/libxl/58/device/none/0/backend': Permission denied
libxl: error: libxl_xshelp.c:218:libxl__xs_read_checked: xenstore read failed: `(null)/state': Invalid argument
libxl: error: libxl_device.c:1103:libxl__initiate_device_generic_remove: Domain 58:unable to read device state from path (null)/state
libxl: debug: libxl_device.c:1548:device_complete: device /local/domain/57/backend/vif/58/0 remove failed
libxl: debug: libxl_event.c:2036:libxl__ao__destroy: ao 0x4e2fec0: destroy
libxl: debug: libxl_device.c:1752:remove_device: Domain 58:Removed device /local/domain/57/backend/vif/58/0 from the list of active devices
libxl: debug: libxl_device.c:1640:check_and_maybe_remove_guest: Domain 58:Removed domain from the list of active guests
```
From `logs/x44-0218-r44/vg-0218-02-run1.log` (both UAF sites — `remove_device` and `check_and_maybe_remove_guest`):
```text
==271== Invalid write of size 8
==271==    at 0x48C8E42: libxl__ptr_add (in /usr/lib/libxenlight.so.4.22.0)
==271==    by 0x48C3119: libxl__xs_get_dompath (in /usr/lib/libxenlight.so.4.22.0)
==271==    by 0x48C7316: backend_watch_callback (in /usr/lib/libxenlight.so.4.22.0)
==271==    by 0x48D99F9: watchfd_callback (in /usr/lib/libxenlight.so.4.22.0)
...
==271==  Address 0x4e2ff08 is 72 bytes inside a block of size 144 free'd
==271==    at 0x484787F: free (vg_replace_malloc.c:989)
==271==    by 0x48C6815: libxl__initiate_device_generic_remove (in /usr/lib/libxenlight.so.4.22.0)
==271==    by 0x48C72DC: backend_watch_callback (in /usr/lib/libxenlight.so.4.22.0)
...
==271==  Block was alloc'd at
==271==    at 0x484BBA3: calloc (vg_replace_malloc.c:1675)
==271==    by 0x48C8F26: libxl__zalloc (in /usr/lib/libxenlight.so.4.22.0)
==271==    by 0x48DC383: libxl__nested_ao_create (in /usr/lib/libxenlight.so.4.22.0)
==271==    by 0x48C6FDF: backend_watch_callback (in /usr/lib/libxenlight.so.4.22.0)
```
```text
==271== Invalid read of size 8
==271==    at 0x48C8DDF: libxl__ptr_add (in /usr/lib/libxenlight.so.4.22.0)
==271==    by 0x48C921A: libxl__vsprintf (in /usr/lib/libxenlight.so.4.22.0)
==271==    by 0x48C92F6: libxl__sprintf (in /usr/lib/libxenlight.so.4.22.0)
==271==    by 0x48C404A: check_and_maybe_remove_guest.part.0 (in /usr/lib/libxenlight.so.4.22.0)
==271==    by 0x48C768A: backend_watch_callback (in /usr/lib/libxenlight.so.4.22.0)
==271==  Address 0x4e2ff08 is 72 bytes inside a block of size 144 free'd
...
==271== Invalid read of size 8
==271==    at 0x48C34AA: libxl__xs_rm_checked (in /usr/lib/libxenlight.so.4.22.0)
==271==    by 0x48C4057: check_and_maybe_remove_guest.part.0 (in /usr/lib/libxenlight.so.4.22.0)
==271==    by 0x48C768A: backend_watch_callback (in /usr/lib/libxenlight.so.4.22.0)
==271==  Address 0x4e2ff10 is 80 bytes inside a block of size 144 free'd
```

### Evidence tier
Live pre-fix Valgrind Memcheck reproduction on real nested Xen `4.22.0` (`r44`) and `4.19.6` (`r43`) PV64 driver domains running shipped unstripped `xl devd` / `libxenlight.so`, plus bare-metal Qubes OS 4.3.2 template package verification on `perf2bm`.

---

## X44-0219-03 (`tools/libs/light/libxl_disk.c:1197,1611`, duplicate `X44-0220-01`)

LAB X44-0219-03: reproduced

### Summary of observations
On `r44` (Xen `4.22.0`), `libxl_cdrom_insert()` allocates `cis` (embedding `cis->aodev`) on `ao->gc`, arms a 40 s `cis->time` timer, and starts an asynchronous PV disk remove on `cis->aodev` inside `cdrom_insert_stubdom_ejected()` without pausing `cis->time` or disposing `cis->qmp`. When the stubdomain holds its PV CD-ROM frontend open (`state=4`, so dom0's `xen-blkback` stays at `XenbusStateClosing=5`) and either (b) closes its QMP channel right after answering `remove-fd`, or (a) delays `remove-fd` so `cis->time` expires at 40 s while `cis->aodev` is active, `cdrom_insert_done()` completes and destroys `ao` (freeing the 1,752-byte `cis` struct) while `cis->aodev.backend_ds` still has live timer and watch entries linked in `CTX->etimes` and `CTX->watch_slots[]`.

- **Normal-use check (`r44`, ASan-instrumented `libxenlight.so.4.22.0`):** With the stubdomain answering QMP normally (`query-version` -> `eject` -> `query-fdsets` -> `remove-fd` -> PV remove+add -> `query-fdsets` -> `blockdev-change-medium`) and allowing its PV CD-ROM to detach and re-attach, `libxl_cdrom_insert()` returned `rc=0`, `pump_osevent_loop()` (`libxl_osevent_beforepoll`/`afterpoll`) ran for 3 s, and `libxl_ctx_free()` exited `0` with zero ASan errors.
- **Variant (b) — QMP disconnect right after `remove-fd` (`r44`, no timing needed):**
  - **3/3 ASan runs (`exit=1`):** `qmp_ev_fd_callback` logged `received POLLHUP|POLLERR from QMP socket` and `Error happened with the QMP connection to QEMU`, `libxl_cdrom_insert()` returned `rc=-26` freeing `cis` (`1752` bytes), and the very first `libxl_osevent_beforepoll()` call triggered **`ERROR: AddressSanitizer: heap-use-after-free`** (`READ of size 8` at offset `152` inside freed `cis` in `beforepoll_internal`, `libxl_event.c:1306`).
  - **3/3 stock uninstrumented `/lib/libxenlight.so.4.22.0` runs (`exit=139`, `SIGSEGV`):** Crashed with `Segmentation fault` inside `pump_osevent_loop()` (`libxl_osevent_beforepoll`/`afterpoll`) without ever reaching `libxl_ctx_free()`. (In the earlier pass without `beforepoll`, 3/3 stock runs aborted at `libxl.c:158: libxl_ctx_free: Assertion '!libxl__watch_slot_contents(gc, i)' failed`, `exit=134`.)
- **Variant (a) — 40 s `cis->time` timeout (`r44`):**
  - **3/3 ASan runs (`exit=1`):** QMP delayed `remove-fd` reply by 37 s; `cdrom_insert_stubdom_ejected()` started `cis->aodev` remove; at 40 s `cdrom_insert_timout()` logged `cdrom insertion timed out` and returned `rc=-9` freeing `cis`; the next `libxl_osevent_beforepoll()` call immediately triggered **`ERROR: AddressSanitizer: heap-use-after-free`** in `beforepoll_internal` (`libxl_event.c:1306`).
  - **Stock uninstrumented run (`exit=139`, `SIGSEGV`):** Crashed with `Segmentation fault` inside `pump_osevent_loop()`. (In the earlier pass without `beforepoll`, aborted at `libxl.c:158: libxl_ctx_free: Assertion '!libxl__watch_slot_contents(gc, i)' failed`, `exit=134`.)
- **`r43` (`XL-027N-r43`, Xen `4.19.6`) parity check:** `libxl_cdrom_insert()` rejected the stubdomain immediately with `libxl_disk.c:897:libxl_cdrom_insert: Domain 34:cdrom-insert doesn't work for stub domains` (`rc=-6`) and exited cleanly, confirming `X44-0219-03` is `r44` (Xen 4.20+/4.22) only.

### Where it ran, versions, and KSM state
- `XL-027N-r44` (`xen44 release`, Xen `4.22.0`, `boot_id=6f56c812-69eb-47c8-8454-e6c4d7fc6351`, `dom0_ksm=0`, host `ksm=0`, `mem_merge=off`): `logs/x44-0219-03-r44-osevent.log`, `logs/x44-0219-03-r44-osevent/` (and earlier `libxl_ctx_free` assertion pass in `logs/x44-0219-03-r44.log`, `logs/x44-0219-03-r44/`).
- `XL-027N-r43` (`xen43 release`, Xen `4.19.6`, `boot_id=63fde481-520c-4532-9610-8b7fd967c82a`, `dom0_ksm=0`, host `ksm=0`, `mem_merge=off`): `logs/x44-0219-03-r43.log`, `logs/x44-0219-03-r43/`.

### Commands (and commands to verify a fix)
```sh
xenlab start XL-027N-r44 xen44 release
xenlab copy XL-027N-r44 scripts/xtf_xl027n_sr /opt/xtf/tests/
xenlab ssh XL-027N-r44 'rm -rf /opt/xtf/tests/xl027n-sr && mv /opt/xtf/tests/xtf_xl027n_sr /opt/xtf/tests/xl027n-sr && make -C /opt/xtf -j4' < /dev/null
xenlab copy XL-027N-r44 scripts/build_pv_rootfs.sh /root/build_pv_rootfs.sh
xenlab copy XL-027N-r44 scripts/qmp_stubdom.py /root/qmp_stubdom.py
xenlab copy XL-027N-r44 scripts/xl027n_cdrom_uaf.c /root/xl027n_cdrom_uaf.c
xenlab copy XL-027N-r44 scripts/run_x44_0219_03.sh /root/run_x44_0219_03.sh
xenlab ssh XL-027N-r44 'bash /root/build_pv_rootfs.sh && bash /root/run_x44_0219_03.sh r44' < /dev/null
```
To test a fix: apply the patch to `/usr/src/xen-4.22.0/tools/libs/light/libxl_disk.c`, delete `/root/libxl-asan` so `run_x44_0219_03.sh` rebuilds ASan `libxenlight.so.4.22` (and install the patched stock `libxenlight.so.4.22`), and re-run `bash /root/run_x44_0219_03.sh r44`. With the fix, both normal-use and Variant (a)/(b) runs exit `0` with zero ASan UAFs, zero `SIGSEGV`, and zero `libxl_ctx_free` watch-slot assertion aborts.

### Decisive lines verbatim
Variant (b) ASan Run 1 (`logs/x44-0219-03-r44-osevent/asan-qmp-run1-stderr.log`):
```text
libxl: debug: libxl_event.c:812:libxl__ev_xswatch_register: watch w=0x51c000000158 wpath=/local/domain/0/backend/vbd/130/51760/state token=3/0: register slotnum=3
libxl: debug: libxl_event.c:1054:devstate_callback: backend /local/domain/0/backend/vbd/130/51760/state wanted state 6 still waiting state 5
libxl: error: libxl_qmp.c:1454:qmp_ev_fd_callback: Domain 129:received POLLHUP|POLLERR from QMP socket
libxl: error: libxl_qmp.c:1491:qmp_ev_fd_callback: Domain 129:Error happened with the QMP connection to QEMU
libxl: debug: libxl_event.c:2067:libxl__ao_complete: ao 0x50d000000040: complete, rc=-26
libxl: debug: libxl_event.c:2036:libxl__ao__destroy: ao 0x50d000000040: destroy
==26665==ERROR: AddressSanitizer: heap-use-after-free on address 0x51c000000118 at pc 0x7f894e93622a bp 0x7ffcbcd570d0 sp 0x7ffcbcd570c8
READ of size 8 at 0x51c000000118 thread T0
    #0 0x7f894e936229 in beforepoll_internal /usr/src/xen-4.22.0/tools/libs/light/libxl_event.c:1306
    #1 0x7f894e93e163 in libxl_osevent_beforepoll /usr/src/xen-4.22.0/tools/libs/light/libxl_event.c:1328
    #2 0x556041b29cd3 in pump_osevent_loop /root/xl027n_cdrom_uaf.c:34
...
0x51c000000118 is located 152 bytes inside of 1752-byte region [0x51c000000080,0x51c000000758)
freed by thread T0 here:
    #0 0x7f894ecf38f8 in free ../../../../src/libsanitizer/asan/asan_malloc_linux.cpp:52
    #1 0x7f894e909ecb in libxl__free_all /usr/src/xen-4.22.0/tools/libs/light/libxl_internal.c:86
    #2 0x7f894e936843 in libxl__ao__destroy /usr/src/xen-4.22.0/tools/libs/light/libxl_event.c:2039
    #6 0x7f894e9406f2 in libxl__ao_inprogress /usr/src/xen-4.22.0/tools/libs/light/libxl_event.c:2235
    #7 0x7f894e9699c6 in libxl_cdrom_insert /usr/src/xen-4.22.0/tools/libs/light/libxl_disk.c:1042
previously allocated by thread T0 here:
    #0 0x7f894ecf4610 in calloc ../../../../src/libsanitizer/asan/asan_malloc_linux.cpp:77
    #1 0x7f894e90aadf in libxl__zalloc /usr/src/xen-4.22.0/tools/libs/light/libxl_internal.c:104
    #2 0x7f894e969639 in libxl_cdrom_insert /usr/src/xen-4.22.0/tools/libs/light/libxl_disk.c:968
SUMMARY: AddressSanitizer: heap-use-after-free /usr/src/xen-4.22.0/tools/libs/light/libxl_event.c:1306 in beforepoll_internal
```
Variant (b) Stock Run 1 and Variant (a) Stock Run 1 (`logs/x44-0219-03-r44-osevent.log`):
```text
--- Variant (b) Stock Uninstrumented Run 1 ---
setup_pair(stock-qmp-run1): hvm=135 stub=136 vbd_state=4
Run 1 stock exit=139 (134=SIGABRT, 139=SIGSEGV)
calling libxl_cdrom_insert(domid=135, vdev=xvdd, pdev=/dev/loop2)
libxl_cdrom_insert returned rc=-26
pumping libxl_osevent_beforepoll/afterpoll for 12 s (simulating virtxend)
libxl: error: libxl_qmp.c:1491:qmp_ev_fd_callback: Domain 135:Error happened with the QMP connection to QEMU
libxl: debug: libxl_event.c:2036:libxl__ao__destroy: ao 0x55d92bf2c250: destroy
```
```text
--- Variant (a) Stock Uninstrumented Run 1 ---
setup_pair(stock-t40-run1): hvm=147 stub=148 vbd_state=4
Stock t40 exit=139 (134=SIGABRT, 139=SIGSEGV)
calling libxl_cdrom_insert(domid=147, vdev=xvdd, pdev=/dev/loop2)
libxl_cdrom_insert returned rc=-9
pumping libxl_osevent_beforepoll/afterpoll for 12 s (simulating virtxend)
libxl: error: libxl_disk.c:1607:cdrom_insert_timout: Domain 147:cdrom insertion timed out
libxl: debug: libxl_event.c:2036:libxl__ao__destroy: ao 0x5564f4b5a250: destroy
```
Normal-use check (`logs/x44-0219-03-r44-osevent.log`) and `r43` parity (`logs/x44-0219-03-r43.log`):
```text
setup_pair(normal): hvm=127 stub=128 vbd_state=4
normal exit=0
calling libxl_cdrom_insert(domid=127, vdev=xvdd, pdev=/dev/loop2)
libxl_cdrom_insert returned rc=0
pumping libxl_osevent_beforepoll/afterpoll for 3 s (simulating virtxend)
exiting cleanly
```
```text
setup_pair(r43-check): hvm=34 stub=35 vbd_state=4
calling libxl_cdrom_insert(domid=34, vdev=xvdd, pdev=/dev/loop2)
libxl_cdrom_insert returned rc=-6
libxl: error: libxl_disk.c:897:libxl_cdrom_insert: Domain 34:cdrom-insert doesn't work for stub domains
```

### Evidence tier
Live pre-fix reproduction on real nested Xen `4.22.0` (`r44`, KSM=0) with both shipped uninstrumented `/lib/libxenlight.so.4.22.0` (`SIGSEGV` during `libxl_osevent_beforepoll`/`afterpoll`, and `libxl_ctx_free` assertion abort without `beforepoll`) and source-identical ASan-compiled `libxenlight.so.4.22` (`heap-use-after-free` in `beforepoll_internal`), using a real HVM guest + real PV64 Linux stubdomain with real `xen-blkback` CD-ROM and a local Unix-socket QMP stand-in; `r43` rejection verified live on Xen `4.19.6`.
