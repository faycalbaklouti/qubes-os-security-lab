# usbip: four fixes in the USB/IP host and client drivers, tested before and after

All four bugs reproduced on the unpatched kernel and disappeared with the patches. KASAN catches all three memory-safety errors in the `usbip-host` server driver. The fourth hangs a USB/IP client forever in `D` state when the client detaches a device while the network to the server is down.

The series went to linux-usb on 12 December 2026 as an anonymous `[RFC PATCH 0/4]` (`<179707125195.2941208.7396187423049414477@proton.me>`). Greg Kroah-Hartman, the USB maintainer, declined it on 13 December ("Again, no, please stop.", [on lore](https://lore.kernel.org/all/2026121323-outgoing-flagstick-2f74@gregkh/)), so it is not sent again. [Advisory 39](../../advisories/02-outside-threat-model-worth-fixing/39-MEDIUM-linux-618-usbip-host-uaf-pciback-netback-v4l2loopback-and-oot.md) has the impact.

## Kernels

- Base (unpatched): `torvalds/linux` `c7e6e95444f8ce006354c276220cbcf1948d086a`, `uname -r` `7.4.0-rc6-00544-gc7e6e95444f8`.
- Patched (base + 4 patches): `fa7760d03e5fde3e0c722816a2d5e8cbc493c226`, `uname -r` `7.4.0-rc6-00548-gfa7760d03e5f`.

## Patches

| Patch | Subject | Fixes |
|---|---|---|
| 1/4 | usbip: stub_rx: do not use stub_priv after dropping the lock in unlink | `4d7b5c7f8ad4 ("Staging: USB/IP: add host driver")` |
| 2/4 | usbip: stub_rx: do not read priv->num_urbs after the last submit | `ea44d190764b ("usbip: Implement SG support to vhci-hcd and stub driver")` |
| 3/4 | usbip: stub_rx: clear the URB array on allocation failure | `ea44d190764b ("usbip: Implement SG support to vhci-hcd and stub driver")` |
| 4/4 | usbip: vhci_hcd: give back unlinked URBs that were never sent | `258c81b341c8 ("usbip: give back URBs for unsent unlink requests during cleanup")` |

The commits:

- 1/4: `00b363d3db489a15e5291b8f5026c0566266e21b`
- 2/4: `b9ca878fd3c4e5a767f00194432578db6ae6a8e8`
- 3/4: `c399cf31475661be94e04bc3ce87d7906db88376`
- 4/4: `fa7760d03e5fde3e0c722816a2d5e8cbc493c226`

## Kernel configuration

Both kernels use the same config, saved as `kernel.config`. It is `x86_64_defconfig` plus `kvm_guest.config`, with these options added:

```text
CONFIG_KASAN=y
CONFIG_KASAN_INLINE=y
CONFIG_UBSAN=y
CONFIG_SLUB_DEBUG=y
CONFIG_PREEMPT_DYNAMIC=y
CONFIG_DETECT_HUNG_TASK=y
CONFIG_DEFAULT_HUNG_TASK_TIMEOUT=10
CONFIG_FAULT_INJECTION=y
CONFIG_FAILSLAB=y
CONFIG_FAULT_INJECTION_DEBUG_FS=y
CONFIG_FAULT_INJECTION_STACKTRACE_FILTER=y
CONFIG_USB=y
CONFIG_USB_GADGET=y
CONFIG_USB_DUMMY_HCD=m
CONFIG_USB_ZERO=m
CONFIG_USB_TEST=m
CONFIG_USBIP_CORE=m
CONFIG_USBIP_HOST=m
CONFIG_USBIP_VHCI_HCD=m
```

Both kernels boot with `preempt=full`. The `usbip`, `usbipd` and `testusb` tools are built from `tools/usb/` at `c7e6e95444f8`.

## Test setup

Two x86_64 KVM guests run the tests over `virtio-net`, each with 2 vCPUs and 1024 MiB of RAM.

| Role | Address | Setup |
|---|---|---|
| Server | `10.0.2.1/24` | Loads `dummy_hcd`, `g_zero` and `usbip-host`. Runs `usbipd -D` and binds bus ID `1-1` (`0525:a4a0`, Gadget Zero). |
| Client | `10.0.2.2/24` | Loads `vhci-hcd` (and `usbtest` for `testusb`). Runs `usbip attach -r 10.0.2.1 -b 1-1`. |

The same two guests run the unpatched kernel first and then the patched kernel. `e2e_usbip_tests` is a small test program that runs on the client and drives the attached device through usbfs.

## Results

### Patch 1/4: use-after-free in the unlink path of stub_rx

When the client unlinks a URB, `stub_rx` keeps using `stub_priv` after it drops the lock. A URB completion can free `stub_priv` in that window.

Commands on the client:

```sh
# g_zero loopdefault=1 on the server
e2e_usbip_tests patch1_loopback 500 1000
# patched kernel only, g_zero loopdefault=0 on the server
e2e_usbip_tests patch1_race 2000
```

`patch1_loopback` runs 500 cycles of a bulk IN `USBDEVFS_SUBMITURB`, a 1 ms wait and a `USBDEVFS_DISCARDURB`. `patch1_race` runs 2,000 bulk IN and OUT submit and discard cycles with a random delay of 0 to 300 us, so that the unlinks race the `dummy_hcd` completions. No scheduler tuning or fault injection is used.

Unpatched server:

```text
[   25.083861] BUG: KASAN: slab-use-after-free in stub_rx_loop+0x2254/0x2fe0 [usbip_host]
Read of size 4 at addr ffff888009e03930 by task stub_rx/115
```

`stub_recv_cmd_unlink` is inlined into `stub_rx_loop` here.

Patched: all 500 loopback unlinks pass. In the race, all 2,000 URBs were submitted and reaped, and 1,999 of the 2,000 discards returned OK (`discard_ok=1999/2000`, `reaped=2000/2000`). There were 0 KASAN or UBSAN reports.

Logs: `logs/unpatched-patch1-*`, `logs/patched-patch1-*`

### Patch 2/4: use-after-free of priv->num_urbs in stub_rx

After `stub_rx` submits the last URB of a request, the URB can complete and `stub_tx` can free `priv`. `stub_rx` then still reads `priv->num_urbs`.

Commands on the server, then on the client:

```sh
# server: pin both threads to CPU 0 and raise stub_tx priority
taskset -pc 0 <stub_rx pid>
taskset -pc 0 <stub_tx pid>
chrt -f -p 10 <stub_tx pid>
# client
e2e_usbip_tests patch2_clear_halt 500
```

This sends 500 `USBDEVFS_CLEAR_HALT` control requests (`is_tweaked=1`). On the patched kernel it also ran on two CPUs with normal scheduling: `chrt -o -p 0` on `stub_tx`, `stub_rx` on CPU 0, `stub_tx` on CPU 1, then `e2e_usbip_tests patch2_clear_halt 2000`.

Unpatched server:

```text
[    9.831210] BUG: KASAN: slab-use-after-free in stub_rx_loop+0x2539/0x2fe0 [usbip_host]
```

The report is a `Read of size 4` by `stub_rx` of memory freed by `stub_tx`. Scheduler tuning makes the race easier to hit, but the `testusb` regression runs below also reproduce it without tuning:

```text
[   21.233173] BUG: KASAN: slab-use-after-free in stub_rx_loop+0x2539/0x2fe0 [usbip_host]
```

Patched: 500/500 iterations on one CPU, 2,000/2,000 iterations across two CPUs, and all 18 `testusb` runs pass, with 0 KASAN or UBSAN reports.

Logs: `logs/unpatched-patch2-*`, `logs/patched-patch2-*`, `logs/unpatched-regression-server-serial.log`

### Patch 3/4: bad cleanup after an allocation failure in stub_rx

If an allocation fails while `stub_rx` sets up a request, the URB array is left in a state that `stub_device_cleanup_urbs` can't handle. Cleanup then reads freed memory or dereferences NULL.

These allocation failures were injected with Linux `failslab`. They were not hit naturally. On the server:

```sh
echo 0  > /sys/kernel/debug/failslab/ignore-gfp-wait
echo 32 > /sys/kernel/debug/failslab/stacktrace-depth
# require-start / require-end set from /proc/kallsyms to either:
#   usb_alloc_urb         with fail-nth=1
#   stub_recv_cmd_submit  with fail-nth=2
echo <n> > /proc/$RX/task/$RX/fail-nth   # $RX = stub_rx pid
```

The client then sends one 0-length vendor control request with `e2e_usbip_tests patch3_zero_ctrl`.

Unpatched server, `usb_alloc_urb` failure:

```text
[   10.493908] BUG: KASAN: slab-use-after-free in stub_device_cleanup_urbs+0x3b3/0x570 [usbip_host]
```

This is a `Read of size 8` on the `usbip_event` workqueue.

Unpatched server, failure of the `kmalloc_objs` call that allocates `priv->urbs`:

```text
[    9.345024] Oops: general protection fault
KASAN: null-ptr-deref in range [0x0000000000000000-0x0000000000000007]
RIP: stub_device_cleanup_urbs+0x191/0x570 [usbip_host]
```

Patched: both failure paths shut the connection down cleanly through `SDEV_EVENT_ERROR_MALLOC`, with 0 KASAN reports or oopses. After resetting `failslab` and attaching again, a 64 KiB `e2e_usbip_tests loopback_verify 16` passes byte for byte.

Logs: `logs/unpatched-patch3-urb_alloc-*`, `logs/patched-patch3-urb_alloc-*`, `logs/unpatched-patch3-array_alloc-*`, `logs/patched-patch3-array_alloc-*`

### Patch 4/4: vhci_hcd hangs on detach when an unlinked URB was never sent

If the client unlinks a URB that `vhci_hcd` has queued but not yet sent, and the connection then goes down, that URB is never given back. Detach and the process that owns the URB then wait in `usb_kill_urb` forever.

No scheduler tuning or fault injection is used. Commands:

```sh
# client
echo 5 > /proc/sys/kernel/hung_task_timeout_secs
# server
ip link set eth0 down
# client
e2e_usbip_tests patch4_unsent_unlink <vhci_tx pid>
```

The test submits 8 bulk OUT URBs of 16 KiB each, until `vhci_tx` blocks in `sk_stream_wait_memory`. It then submits a 9th 16 KiB URB, which stays queued on `priv_tx`. A child process unlinks that URB with `USBDEVFS_DISCARDURB`. Finally the test writes `0` to `/sys/devices/platform/vhci_hcd.0/detach`.

Unpatched client: two tasks hang in `D` state for good.

```text
[   21.772925] INFO: task kworker/1:1:32 blocked for more than 5 seconds
[   21.773254] INFO: task e2e_usbip_tests:116 blocked for more than 5 seconds
```

`e2e_usbip_tests` is stuck in `usbdev_ioctl` -> `usb_kill_urb.part.0+0x18c/0x220`. `kworker/1:1` (`Workqueue: usb_hub_wq hub_event`) is stuck in `usb_disconnect+0xdd/0x950`.

Patched client: all 9 URBs, including the unsent unlinked one, are given back and reaped. Port 0 detaches in 22 ms (`task_stuck_in_usb_kill_urb=0`), with 0 hung-task warnings. After bringing `eth0` back up and attaching again, a 64 KiB `e2e_usbip_tests loopback_verify 16` passes byte for byte.

Logs: `logs/unpatched-patch4-*`, `logs/patched-patch4-*`

## Normal-use regression test



1. Three cycles of attach, transfer, detach and attach again, with `g_zero loopdefault=0` and `usbtest`. Each cycle runs `testusb -a` tests 1 (`-c 100`), 2 (`-c 100`), 5 (`-c 50 -g 8`), 6 (`-c 50 -g 8`), 9 (`-c 100`) and 10 (`-c 100`). That is 18 runs and 1,500 operations in total.
2. Two cycles of attach, transfer and detach with `g_zero loopdefault=1`, each running `e2e_usbip_tests loopback_verify 128`. That is 2 x 524,288 bytes (1 MiB) checked byte for byte.

| Kernel | `testusb` | `loopback_verify` | Kernel messages |
|---|---|---|---|
| Unpatched | 18/18 `rc=0` | 2/2 `rc=0` | the server hits the patch 2/4 KASAN use-after-free during `testusb` |
| Patched | 18/18 `rc=0` | 2/2 `rc=0` | 0 KASAN, UBSAN, hung-task or error messages on server and client across all 5 cycles |

Logs: `logs/unpatched-regression-*`, `logs/patched-regression-*`

## Not tested

Physical USB hardware and xHCI controllers. The tests used Gadget Zero on `dummy_hcd` inside KVM guests.

## Files

- `logs/`: the server and client serial logs and the commands of every run named above.
- `kernel.config`: the kernel configuration of both builds.
- `patches/`: the cover letter and the four patches.
- `scripts/`: `e2e_usbip_tests.c`, the guest helpers and the suite driver `run_e2e_suite.py`.
- `results.json`: the faults and the test output of each run, parsed.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
