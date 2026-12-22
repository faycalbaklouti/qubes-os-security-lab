# XL-054 lab results: X44-0103-01

## X44-0103-01 (`xen/common/event_channel.c:1688` in `r44`, `:1613` in `r43`)

LAB X44-0103-01: not-reproduced

### Summary of findings

`evtchn_destroy()` (`xen/common/event_channel.c:1658-1691` in `r44`, `:1583-1616` in `r43`) calls `evtchn_fifo_destroy(d)` without holding `d->event_lock`, while `evtchn_reset()` (`:1281-1335` in `r44`, `:1205-1258` in `r43`) calls `evtchn_fifo_destroy(d)` under `write_lock(&d->event_lock)` without checking `d->is_dying`.

In live testing on both `xen44 debug` (Xen `4.22.0` with Qubes `main` patches) and `xen43 debug` (Xen `4.19.6` with Qubes `release4.3` rel 9 patches), the hypervisor-side permission and pause preconditions held as predicted, **but the overlap did not reproduce under the Qubes / `libxl` toolstack across 22 traced teardown trials (11 per Xen tree) because `libxl__domain_destroy()` always synchronously pauses the stub domain before pausing or destroying the HVM guest.** This directly resolves the decisive toolstack question in `R/XV-011B/VERIFY.md` ("If libxl always pauses it first, the overlap can't happen with the Qubes toolstack and the lead becomes a code-note"):

1. **Hypervisor preconditions confirmed live (`02-preconditions.txt` on both `xen44` and `xen43` debug):**
   - An unlinked PV64 XTF domain calling `EVTCHNOP_reset` targeting a running 2-vCPU HVM64 FIFO guest (2 control blocks, 128 expanded event-array pages) received `rc = -1` (`-EPERM` from `xsm_evtchn_reset(XSM_TARGET)`).
   - After linking the PV64 domain to the HVM64 guest with `xc_domain_set_target(stub, target)` (`XSM_DM_PRIV`), `EVTCHNOP_reset` returned `rc = -22` (`-EINVAL`) while the guest was unpaused (`d->controller_pause_count == 0`).
   - Once the HVM64 guest was paused (`xl pause`, setting `d->controller_pause_count == 1`), the target-linked PV64 stub domain's `EVTCHNOP_reset` returned `rc = 0`, confirming it reaches `evtchn_reset()` -> `evtchn_fifo_destroy(d)` under Qubes defaults (`CONFIG_XSM=n`, `CONFIG_EVTCHN_FIFO=y`).
2. **`libxl` toolstack teardown always pauses the stub domain first (22/22 traced trials across `xen44` debug and `xen43` debug):**
   - **Variation A (explicit `xl -vvv destroy <target>`, 5 trials on `xen44` debug + 5 on `xen43` debug):** With the HVM64 guest on FIFO event channels (2 vCPUs, 128 array pages) and its target-linked PV64 stub domain (`/local/domain/<hvm>/image/device-model-domid` = `<stub>`, `/local/domain/<stub>/target` = `<hvm>`) looping `EVTCHNOP_reset(target)` continuously (~700,000-800,000 hypercalls per trial), `LD_PRELOAD` tracing of `xc_domain_pause` and `xc_domain_destroy` showed `libxl__domain_destroy()` synchronously paused the stub domain first (`paused=1, running=0`) in 10/10 trials, 2.64-4.59 ms before calling `xc_domain_pause(target)` and 6.06-7.99 ms before the forked destroyer child called `xc_domain_destroy(target)`. At `xc_domain_destroy(target)` entry, the stub domain was always `paused=1, running=0` (or already dying). The stub domain recorded `ok=0` and `esrch=0` (every hypercall returned `-22`) in all 10 trials, and `xl dmesg` showed zero Xen assertions, warnings, or panics.
   - **Variation B (pre-paused target via `xl pause <target>`, then `xl -vvv destroy <target>`, 3 trials on `xen44` debug + 3 on `xen43` debug):** While `target` was paused before `xl destroy`, the looping stub domain's `EVTCHNOP_reset` switched cleanly from `-22` to `0` (`ok=1..678178`) under `write_lock(&d->event_lock)`, tearing down `d->evtchn_fifo` before destruction started. When `xl destroy` then ran, `libxl__domain_destroy()` still paused the stub domain first (`paused=1, running=0`) 3.05-4.90 ms before `xc_domain_pause(target)` and 6.66-10.93 ms before `xc_domain_destroy(target)`. `xl dmesg` remained clean in all 6 trials.
   - **Variation C (guest-initiated poweroff via `SCHEDOP_shutdown(SHUTDOWN_poweroff)` -> `xl` automatic `libxl_domain_destroy()`, 3 trials on `xen44` debug + 3 on `xen43` debug):** Traced `xl create -F` automatically invoked `libxl_domain_destroy()` on guest shutdown (`xl_vmcontrol.c:511`) and paused the stub domain first (`paused=1, running=0`) 3.03-3.45 ms before `xc_domain_pause(target)` and 6.94-8.39 ms before `xc_domain_destroy(target)`. The stub domain recorded `ok=0` and `esrch=0` in all 6 trials; `xl dmesg` remained clean.
3. **Code and bare-metal Qubes OS 4.3.2 toolstack verification (why the stub domain is paused synchronously before `evtchn_destroy()` runs):**
   - `tools/libs/light/libxl_domain.c:1139-1159`: `libxl__domain_destroy()` calls `libxl__destroy_domid(egc, &dds->stubdom)` before `libxl__destroy_domid(egc, &dds->domain)` (and `libxl_create.c:2388-2392` uses the same function with `stubdom.soft_reset = false` for soft reset; `libxl_dm.c:2173-2198` writes `image/device-model-domid` before `xc_domain_set_target()`).
   - `tools/libs/light/libxl_domain.c:1245-1278` and `libxl_device.c:804-829`: for a PV (or PVH) stub domain with no PCI devices, `libxl__multidev_prepared()` invokes `destroy_domid_pci_done()` synchronously, which runs `xc_domain_pause(CTX->xch, stubdomid)` synchronously before `libxl__destroy_domid(&dds->stubdom)` returns and before `libxl__destroy_domid(&dds->domain)` begins.
   - For a PV stub domain with passed-through PCI devices (not executable inside nested `xenlab` due to absent IOMMU; verified by source inspection of `r44`/`r43`): `do_pci_remove()` (`libxl_pci.c:1896-1909`) skips the async QMP branch because `type != LIBXL_DOMAIN_TYPE_HVM`, runs `pci_remove_detached()` synchronously with `force = true` (`libxl_pci.c:2079, 2195` unconditionally resets `rc = 0` on x86 PV dom0 where `libxl__arch_local_domain_has_pirq_notion()` is `true` at `libxl_x86.c:900-914`), and `pci_remove_done()` (`libxl_pci.c:2216`) ignores the return value of `libxl__device_pci_remove_xenstore()`. Moreover, `/local/domain/0/backend/pci/<stubdom>/0` is owned by dom0 with permissions `(n0, r<stubdom>)` (`libxl_pci.c:111-119`).
   - Read-only verification on bare-metal Qubes OS 4.3.2 (`perf3bm`): `libvirt_driver_libxl.so` (`libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64`) imports `libxl_domain_destroy` and no `xc_*` symbols, and `/local/domain/264/image/device-model-domid` on a live HVM qube has XenStore permissions `(n0,r264)` (dom0-owned, read-only to the guest, unwritable by guest or stubdom).
4. **Scope caveat:** No synthetic toolstack-bypassing race harness (calling `xc_domain_destroy(target)` directly while leaving the stub domain unpaused) was run. The unlocked `evtchn_fifo_destroy(d)` call in `evtchn_destroy()` and missing `d->is_dying` check in `evtchn_reset()` remain a genuine hypervisor-level locking bug (upstream defense-in-depth code-note for non-`libxl` toolstacks or hypothetical error paths that skip `xc_domain_pause(stubdom)`), but cannot be triggered through the Qubes / `libxl` toolstack.

No fix was written. Both throwaway `xenlab` VMs (`XL-054-r44` and `XL-054-r43`) were stopped and their overlays deleted.

### Where it ran

1. Nested KVM lab host (`hostname=xenlab`, `boot_id=843bd23c-1911-4b25-977e-80b053fa9928`) running two throwaway `xenlab` debug VMs:
   - `XL-054-r44` (`image=xen44`, `build=debug`, `image_sha512=78fc8a0fd36dd1abaf5d5319fa665cb21c7ac60141dcaaa7d0ea496e3f26d6d667fa7968b35e0361836481f7e69e9388bdd389bd11ac7c4a7921d5bab0e159f3`, dom0 `hostname=xen44`, `boot_id=d8cbabbc-3951-466f-9f5f-0f51ff0f4ee9`).
   - `XL-054-r43` (`image=xen43`, `build=debug`, `image_sha512=6cc2b0cfaabb7ea9cc74bddde5440e81f9f60d24d671984ce773722687f448a477429def91ddf524d2cd0f7807da4fc6f18e4d322248d2cd8e06e29305c907bd`, dom0 `hostname=xen43`, `boot_id=bd16dded-0e89-44ec-a745-5acc8f45592c`).
   - Kit differences relevant to this test: nested Xen (no IOMMU, so PCI-passthrough stubdom teardown was verified by code inspection rather than live device assignment); dom0 runs Debian 13 with `xl`/`libxl` from the Qubes-patched trees rather than Qubes `libvirt`/`qubesd` (which were checked read-only on `perf3bm`).
2. Bare-metal Qubes OS 4.3.2 read-only inspection (`hostname=perf3bm`, `boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`, read-only `rpm -q`, `nm -D`, and `xenstore-ls -p` only; no domains modified or created).

### Versions

- **`XL-054-r44` (`xen44` debug, `logs/xen44-debug/00-versions.txt`):**
  - `xen_version : 4.22.0` (`RELEASE-4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`, 64 patches, debug build with assertions enabled; `build_id : 55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5`)
  - `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `nr_cpus : 4`, `total_memory : 8191`
  - `xen_commandline : placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`
  - dom0 kernel: `Linux xen44 6.12.122+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15) x86_64`
  - `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`
- **`XL-054-r43` (`xen43` debug, `logs/xen43-debug/00-versions.txt`):**
  - `xen_version : 4.19.6` (`RELEASE-4.19.6` + `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9, 84 patches, debug build with assertions enabled; `build_id : 5ad638fc94337b900b63772a1e8d43bb559474b1`)
  - `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `nr_cpus : 4`, `total_memory : 8191`
  - dom0 kernel: `Linux xen43 6.12.122+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15) x86_64`
  - `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`
- **`perf3bm` (read-only Qubes OS 4.3.2 check, `logs/perf3bm-toolstack-check.txt`):**
  - `xen-hypervisor-4.19.6-7.fc41.x86_64`
  - `xen-libs-4.19.6-7.fc41.x86_64`
  - `libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64`
  - `qubes-core-dom0-4.3.53-1.fc41.noarch`

### KSM state

- Nested KVM lab host `xenlab` (`aws`): `/sys/kernel/mm/ksm/run = 0` (`mem_merge=off` in QEMU command line for both kit VMs).
- `XL-054-r44` dom0 (`xen44`): `/sys/kernel/mm/ksm/run = 0`.
- `XL-054-r43` dom0 (`xen43`): `/sys/kernel/mm/ksm/run = 0`.
- Bare-metal Qubes OS 4.3.2 `perf3bm`: `/sys/kernel/mm/ksm/run = 0`.

### Commands

Run on `aws` (`xenlab`) using the test sources saved in `scripts/`:

```bash
xenlab start XL-054-r44 xen44 debug
xenlab start XL-054-r43 xen43 debug

S=/srv/qubes-lab/runs/completion-20261212/XL-054/scripts
for vm in XL-054-r44 XL-054-r43; do
  xenlab ssh "$vm" "mkdir -p /root/xl054" < /dev/null
  xenlab copy "$vm" "$S/xl054-target" /opt/xtf/tests/
  xenlab copy "$vm" "$S/xl054-stub" /opt/xtf/tests/
  xenlab copy "$vm" "$S/dom0/set_target.c" /root/xl054/set_target.c
  xenlab copy "$vm" "$S/dom0/trace_libxl.c" /root/xl054/trace_libxl.c
  xenlab copy "$vm" "$S/dom0/run_toolstack_obs.sh" /root/xl054/run_toolstack_obs.sh
  xenlab ssh "$vm" "
    make -C /opt/xtf -j4 &&
    gcc -O2 -Wall -Wextra -Werror /root/xl054/set_target.c -o /root/xl054/set_target -lxenctrl &&
    gcc -O2 -Wall -Wextra -Werror -shared -fPIC /root/xl054/trace_libxl.c -o /root/xl054/libtrace_libxl.so -lxenctrl -ldl &&
    chmod +x /root/xl054/run_toolstack_obs.sh &&
    /root/xl054/run_toolstack_obs.sh
  " < /dev/null
  xenlab dmesg "$vm"
  xenlab stop "$vm"
done
```

### Decisive lines verbatim

#### 1. Hypervisor preconditions (`logs/xen44-debug/02-preconditions.txt` and `logs/xen43-debug/02-preconditions.txt`)

`xen44` debug (`Xen 4.22.0`):
```text
Target ready: domid=55
--- 2a: Unlinked PV64 calling EVTCHNOP_reset on HVM target (expect -1 / -EPERM) ---
[2026-12-22 05:49:19] XL054_STUB_SINGLE domid=56 target=55 rc=-1
--- 2b: Target-linked PV64 stubdom calling EVTCHNOP_reset on UNPAUSED HVM target (expect -22 / -EINVAL) ---
xc_domain_set_target(57 -> 55) = 0
[2026-12-22 05:49:19] XL054_STUB_SINGLE domid=57 target=55 rc=-22
--- 2c: Target-linked PV64 stubdom calling EVTCHNOP_reset on PAUSED HVM target (expect 0) ---
xc_domain_set_target(58 -> 55) = 0
[2026-12-22 05:49:19] XL054_STUB_SINGLE domid=58 target=55 rc=0
```

`xen43` debug (`Xen 4.19.6`):
```text
Target ready: domid=28
--- 2a: Unlinked PV64 calling EVTCHNOP_reset on HVM target (expect -1 / -EPERM) ---
[2026-12-22 05:49:18] XL054_STUB_SINGLE domid=29 target=28 rc=-1
--- 2b: Target-linked PV64 stubdom calling EVTCHNOP_reset on UNPAUSED HVM target (expect -22 / -EINVAL) ---
xc_domain_set_target(30 -> 28) = 0
[2026-12-22 05:49:18] XL054_STUB_SINGLE domid=30 target=28 rc=-22
--- 2c: Target-linked PV64 stubdom calling EVTCHNOP_reset on PAUSED HVM target (expect 0) ---
xc_domain_set_target(31 -> 28) = 0
[2026-12-22 05:49:18] XL054_STUB_SINGLE domid=31 target=28 rc=0
```

#### 2. Variation A: Explicit `xl -vvv destroy` with looping stubdom (`logs/xen44-debug/03-trace-trial1.txt` and `logs/xen43-debug/03-trace-trial1.txt`)

`xen44` debug Trial 1 (target domid 59, stub domid 60; representative of 5/5 trials):
```text
ts_ns=4958760185269 pid=5646 fn=xc_domain_pause phase=BEFORE domid=60 rc=0 | dom(60): exists flags=0xffff0020(dying=0,paused=0,running=1,shutdown=0) nr_vcpus=1 | target(59): exists flags=0xffff0122(dying=0,paused=0,running=1,shutdown=0) nr_vcpus=2 | stub(60): exists flags=0xffff0020(dying=0,paused=0,running=1,shutdown=0) nr_vcpus=1
ts_ns=4958760251820 pid=5646 fn=xc_domain_pause phase=AFTER domid=60 rc=0 | dom(60): exists flags=0xffff0008(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=1 | target(59): exists flags=0xffff0122(dying=0,paused=0,running=1,shutdown=0) nr_vcpus=2 | stub(60): exists flags=0xffff0008(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=1
ts_ns=4958763251042 pid=5646 fn=xc_domain_pause phase=BEFORE domid=59 rc=0 | dom(59): exists flags=0xffff0122(dying=0,paused=0,running=1,shutdown=0) nr_vcpus=2 | target(59): exists flags=0xffff0122(dying=0,paused=0,running=1,shutdown=0) nr_vcpus=2 | stub(60): exists flags=0xffff0008(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=1
ts_ns=4958763294896 pid=5646 fn=xc_domain_pause phase=AFTER domid=59 rc=0 | dom(59): exists flags=0xffff010a(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=2 | target(59): exists flags=0xffff010a(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=2 | stub(60): exists flags=0xffff0008(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=1
ts_ns=4958763662049 pid=5648 fn=xc_domain_destroy phase=BEFORE domid=60 rc=0 | dom(60): exists flags=0xffff0008(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=1 | target(59): exists flags=0xffff010a(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=2 | stub(60): exists flags=0xffff0008(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=1
ts_ns=4958766610088 pid=5649 fn=xc_domain_destroy phase=BEFORE domid=59 rc=0 | dom(59): exists flags=0xffff010a(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=2 | target(59): exists flags=0xffff010a(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=2 | stub(60): exists flags=0xffff0008(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=1
ts_ns=4958767273169 pid=5648 fn=xc_domain_destroy phase=AFTER domid=60 rc=0 | dom(60): exists flags=0xffff0009(dying=1,paused=1,running=0,shutdown=0) nr_vcpus=1 | target(59): exists flags=0xffff010a(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=2 | stub(60): exists flags=0xffff0009(dying=1,paused=1,running=0,shutdown=0) nr_vcpus=1
ts_ns=4958773682430 pid=5649 fn=xc_domain_destroy phase=AFTER domid=59 rc=0 | dom(59): exists flags=0xffff010b(dying=1,paused=1,running=0,shutdown=0) nr_vcpus=2 | target(59): exists flags=0xffff010b(dying=1,paused=1,running=0,shutdown=0) nr_vcpus=2 | stub(60): gone(errno=3)
```

Stubdom console in `xen44` debug Trial 1 (`logs/xen44-debug/03-toolstack-trial1.txt`):
```text
[2026-12-22 05:49:20] XL054_STUB_LOOP_START domid=60 target=59
[2026-12-22 05:49:20] XL054_STUB_RC_CHANGE iter=1 rc=-22 (ok=0 einval=1 ebusy=0 eagain=0 eperm=0 esrch=0 other=0)
[2026-12-22 05:49:20] XL054_STUB_HEARTBEAT iter=700000 last_rc=-22 (ok=0 einval=700000 esrch=0)
```

`xen43` debug Trial 1 (target domid 32, stub domid 33; representative of 5/5 trials):
```text
ts_ns=145662746832 pid=3064 fn=xc_domain_pause phase=BEFORE domid=33 rc=0 | dom(33): exists flags=0xffff0020(dying=0,paused=0,running=1,shutdown=0) nr_vcpus=1 | target(32): exists flags=0xffff0122(dying=0,paused=0,running=1,shutdown=0) nr_vcpus=2 | stub(33): exists flags=0xffff0020(dying=0,paused=0,running=1,shutdown=0) nr_vcpus=1
ts_ns=145662810195 pid=3064 fn=xc_domain_pause phase=AFTER domid=33 rc=0 | dom(33): exists flags=0xffff0008(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=1 | target(32): exists flags=0xffff0122(dying=0,paused=0,running=1,shutdown=0) nr_vcpus=2 | stub(33): exists flags=0xffff0008(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=1
ts_ns=145667397863 pid=3064 fn=xc_domain_pause phase=BEFORE domid=32 rc=0 | dom(32): exists flags=0xffff0122(dying=0,paused=0,running=1,shutdown=0) nr_vcpus=2 | target(32): exists flags=0xffff0122(dying=0,paused=0,running=1,shutdown=0) nr_vcpus=2 | stub(33): exists flags=0xffff0008(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=1
ts_ns=145670797469 pid=3067 fn=xc_domain_destroy phase=BEFORE domid=32 rc=0 | dom(32): exists flags=0xffff010a(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=2 | target(32): exists flags=0xffff010a(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=2 | stub(33): exists flags=0xffff0008(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=1
```

#### 3. Variation B (pre-paused target -> `xl -vvv destroy`) and Variation C (guest self-poweroff -> `xl` automatic destroy)

Variation B `xen44` debug Trial 1 (`logs/xen44-debug/04-prepaused-trace-trial1.txt` and `04-prepaused-trial1.txt`, target 69, stub 70):
```text
ts_ns=4962648345604 pid=5959 fn=xc_domain_pause phase=BEFORE domid=70 rc=0 | dom(70): exists flags=0xffff0020(dying=0,paused=0,running=1,shutdown=0) nr_vcpus=1 | target(69): exists flags=0xffff010a(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=2 | stub(70): exists flags=0xffff0020(dying=0,paused=0,running=1,shutdown=0) nr_vcpus=1
ts_ns=4962648401501 pid=5959 fn=xc_domain_pause phase=AFTER domid=70 rc=0 | dom(70): exists flags=0xffff0008(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=1 | target(69): exists flags=0xffff010a(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=2 | stub(70): exists flags=0xffff0008(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=1
ts_ns=4962655141808 pid=5962 fn=xc_domain_destroy phase=BEFORE domid=69 rc=0 | dom(69): exists flags=0xffff010a(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=2 | target(69): exists flags=0xffff010a(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=2 | stub(70): exists flags=0xffff0008(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=1
[2026-12-22 05:49:24] XL054_STUB_HEARTBEAT iter=700000 last_rc=0 (ok=678178 einval=21822 esrch=0)
```

Variation C `xen44` debug Trial 1 (`logs/xen44-debug/05-poweroff-trace-trial1.txt` and `05-poweroff-trial1.txt`, target 75, stub 76):
```text
ts_ns=4965051625319 pid=6094 fn=xc_domain_pause phase=BEFORE domid=76 rc=0 | dom(76): exists flags=0xffff0020(dying=0,paused=0,running=1,shutdown=0) nr_vcpus=1 | target(0): n/a | stub(0): n/a
ts_ns=4965051673777 pid=6094 fn=xc_domain_pause phase=AFTER domid=76 rc=0 | dom(76): exists flags=0xffff0008(dying=0,paused=1,running=0,shutdown=0) nr_vcpus=1 | target(0): n/a | stub(0): n/a
ts_ns=4965054883369 pid=6094 fn=xc_domain_pause phase=BEFORE domid=75 rc=0 | dom(75): exists flags=0x106(dying=0,paused=0,running=0,shutdown=1) nr_vcpus=2 | target(0): n/a | stub(0): n/a
ts_ns=4965059006746 pid=6152 fn=xc_domain_destroy phase=BEFORE domid=75 rc=0 | dom(75): exists flags=0x10e(dying=0,paused=1,running=0,shutdown=1) nr_vcpus=2 | target(0): n/a | stub(0): n/a
[2026-12-22 05:49:26] XL054_STUB_HEARTBEAT iter=700000 last_rc=-22 (ok=0 einval=700000 esrch=0)
[2026-12-22 05:49:26] XL054_TARGET_SELF_POWEROFF domid=75
```

Across all 22 trials (`11` on `xen44` debug, `11` on `xen43` debug), `stub_paused -> target_pause` ranged from `2.64 ms` to `4.90 ms`, `stub_paused -> target_destroy` ranged from `6.06 ms` to `10.93 ms`, and `xenlab dmesg` contained zero assertions, BUGs, panics, or fault messages.

#### 4. Bare-metal Qubes OS 4.3.2 read-only toolstack check (`logs/perf3bm-toolstack-check.txt`)

```text
xen-hypervisor-4.19.6-7.fc41.x86_64
xen-libs-4.19.6-7.fc41.x86_64
libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
=== libvirt_driver_libxl.so domain destroy/pause imports ===
                 U <email>
                 U <email>
                 U <email>
                 U <email>
                 U <email>
                 U <email>
=== XenStore /local/domain/<hvm>/image permissions on running HVM qube ===
hvm_domid=264 stubdom_domid=265
device-model-domid = "265" . . . . . . . . . . . . . . . . .  (n0,r264)
```

### Normal-use check

On both `XL-054-r44` (`xen44` debug, `logs/xen44-debug/01-normal-baseline.txt`) and `XL-054-r43` (`xen43` debug, `logs/xen43-debug/01-normal-baseline.txt`), stock XTF domains (`test-hvm64-example`, `test-pv64-example`) and our HVM64 FIFO target domain in `normal` mode (2 vCPU FIFO control blocks via `EVTCHNOP_init_control`, 128 event-array pages via `EVTCHNOP_expand_array`, followed by `EVTCHNOP_alloc_unbound`, `EVTCHNOP_status`, `EVTCHNOP_close`, and clean exit) all succeeded with zero Xen console errors:

```text
Combined test results:
test-hvm64-example                       SUCCESS
test-pv64-example                        SUCCESS
[2026-12-22 05:49:19] XL054_TARGET_NORMAL_OK vcpus=2 array_pages=128 port=6
[2026-12-22 05:49:19] Test result: SUCCESS
```

### Evidence tier

- **Live nested Xen debug execution (`xen44` debug + `xen43` debug, KSM off):** live verification of hypervisor `XSM_TARGET` + `controller_pause_count` preconditions, live `LD_PRELOAD` tracing of `libxl_domain_destroy()` across 22 trials (explicit `xl destroy`, pre-paused `xl pause` + `xl destroy`, and guest-initiated poweroff -> `xl` automatic destroy), and live normal-use XTF FIFO baseline.
- **Read-only bare-metal Qubes OS 4.3.2 verification (`perf3bm`, KSM off):** dynamic symbol inspection of `libvirt_driver_libxl.so` and XenStore permissions on a running HVM qube (`image/device-model-domid` = `(n0,r264)`).
- **Static source audit (`r44` and `r43` trees):** PV stubdom PCI-removal teardown path (`libxl_pci.c:111-119, 1896-1909, 2079, 2126-2132, 2195, 2216`; `libxl_x86.c:900-914`), since nested `xenlab` has no IOMMU for live PCI passthrough.
