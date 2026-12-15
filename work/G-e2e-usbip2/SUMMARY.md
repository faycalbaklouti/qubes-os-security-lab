# SUMMARY: usbip 4-patch series, end-to-end run

All 4 patches are READY. Each one reproduced on the unpatched kernel and passed on the patched kernel in a live 2-VM KVM test, and the normal-use regression run is clean. No mail was sent.

Run directory: `/srv/qubes-lab/runs/completion-20261212/G-e2e-usbip2/`

## Kernels

| Build | Commit | `uname -r` |
|---|---|---|
| Base | `c7e6e95444f8ce006354c276220cbcf1948d086a` | `7.4.0-rc6-00544-gc7e6e95444f8` |
| Patched top | `fa7760d03e5fde3e0c722816a2d5e8cbc493c226` | `7.4.0-rc6-00548-gfa7760d03e5f` |

Config: `/srv/qubes-lab/runs/completion-20261212/G-e2e-usbip2/proof/kernel.config` (`x86_64_defconfig` + `kvm_guest.config` + KASAN inline, UBSAN, SLUB_DEBUG, PREEMPT_DYNAMIC booted `preempt=full`, hung task timeout 10, FAILSLAB with debugfs and stacktrace filter, dummy_hcd, g_zero, usbtest, usbip modules). Tools `usbip`, `usbipd`, `testusb` built from `tools/usb/` at `c7e6e95444f8`.

Topology: two 2-vCPU, 1024 MiB x86_64 KVM guests on `virtio-net`. Server `10.0.2.1/24` runs `dummy_hcd`, `g_zero`, `usbip-host`, `usbipd -D`, bound `1-1` (`0525:a4a0`). Client `10.0.2.2/24` runs `vhci-hcd` and `usbtest`, attached with `usbip attach -r 10.0.2.1 -b 1-1`.

## Per-patch verdicts

| Patch | Commit | Tracker | Verdict | Evidence tier |
|---|---|---|---|---|
| 1/4 stub_rx: do not use stub_priv after dropping the lock in unlink | `00b363d3db48` | `S3-01-K1` | READY | Live 2-VM pre-fix KASAN UAF, post-fix pass. Unassisted (no tuning, no fault injection). |
| 2/4 stub_rx: do not read priv->num_urbs after the last submit | `b9ca878fd3c4` | `p2/0002` | READY | Live 2-VM pre-fix KASAN UAF, post-fix pass. Main repro is scheduler-assisted (CPU pinning, `chrt -f 10` on `stub_tx`). Also reproduced unassisted during plain `testusb` in the regression run. |
| 3/4 stub_rx: clear the URB array on allocation failure | `c399cf314756` | `p2/0004` | READY | Live 2-VM pre-fix KASAN UAF and null-ptr-deref oops, post-fix clean shutdown. Fault-injection-assisted: allocation failures were injected with Linux `failslab`, not hit naturally. |
| 4/4 vhci_hcd: give back unlinked URBs that were never sent | `fa7760d03e5f` | `p2/0005` | READY | Live 2-VM pre-fix permanent `D`-state hang, post-fix detach in 22 ms. Unassisted (server `eth0` down only). |

Fixes tags: 1/4 `4d7b5c7f8ad4 ("Staging: USB/IP: add host driver")`. 2/4 and 3/4 `ea44d190764b ("usbip: Implement SG support to vhci-hcd and stub driver")`. 4/4 `258c81b341c8 ("usbip: give back URBs for unsent unlink requests during cleanup")`.

## Results and logs

All log paths are relative to `/srv/qubes-lab/runs/completion-20261212/G-e2e-usbip2/`.

### 1/4 (`S3-01-K1`)

Commands: `e2e_usbip_tests patch1_loopback 500 1000` on `g_zero loopdefault=1`. Patched only: `e2e_usbip_tests patch1_race 2000` on `g_zero loopdefault=0`.

Unpatched: `[   25.083861] BUG: KASAN: slab-use-after-free in stub_rx_loop+0x2254/0x2fe0 [usbip_host]`, `Read of size 4 at addr ffff888009e03930 by task stub_rx/115`.

Patched: 500/500 loopback unlinks and 2,000/2,000 racing unlinks (`discard_ok=1999/2000`, `reaped=2000/2000`), 0 KASAN/UBSAN.

Logs: `/srv/qubes-lab/runs/completion-20261212/G-e2e-usbip2/proof/logs/unpatched-patch1-*`, `/srv/qubes-lab/runs/completion-20261212/G-e2e-usbip2/proof/logs/patched-patch1-*`

### 2/4 (`p2/0002`)

Commands: `stub_rx` and `stub_tx` pinned to CPU 0 with `taskset -pc 0`, `chrt -f -p 10` on `stub_tx`, then `e2e_usbip_tests patch2_clear_halt 500`. Patched only: `chrt -o -p 0`, `stub_rx` on CPU 0, `stub_tx` on CPU 1, `e2e_usbip_tests patch2_clear_halt 2000`.

Unpatched: `[    9.831210] BUG: KASAN: slab-use-after-free in stub_rx_loop+0x2539/0x2fe0 [usbip_host]`, read of size 4 by `stub_rx`, freed by `stub_tx`. Unassisted repro in regression run: `[   21.233173]`, same site.

Patched: 500/500 preempted, 2,000/2,000 SMP, 18/18 `testusb`, 0 KASAN/UBSAN.

Logs: `/srv/qubes-lab/runs/completion-20261212/G-e2e-usbip2/proof/logs/unpatched-patch2-*`, `/srv/qubes-lab/runs/completion-20261212/G-e2e-usbip2/proof/logs/patched-patch2-*`, `/srv/qubes-lab/runs/completion-20261212/G-e2e-usbip2/proof/logs/unpatched-regression-server-serial.log`

### 3/4 (`p2/0004`)

Commands: `failslab` with `ignore-gfp-wait=0`, `stacktrace-depth=32`, `require-start`/`require-end` from `/proc/kallsyms` on `usb_alloc_urb` (`fail-nth=1`) or `stub_recv_cmd_submit` (`fail-nth=2`) via `/proc/$RX/task/$RX/fail-nth`. Client sends `e2e_usbip_tests patch3_zero_ctrl`.

Unpatched, `usb_alloc_urb` failure: `[   10.493908] BUG: KASAN: slab-use-after-free in stub_device_cleanup_urbs+0x3b3/0x570 [usbip_host]` (read of size 8, `usbip_event` workqueue).

Unpatched, `kmalloc_objs` (`priv->urbs`) failure: `[    9.345024] Oops: general protection fault`, `KASAN: null-ptr-deref in range [0x0000000000000000-0x0000000000000007]`, `RIP: stub_device_cleanup_urbs+0x191/0x570 [usbip_host]`.

Patched: both paths shut down via `SDEV_EVENT_ERROR_MALLOC`, 0 KASAN/oops. After `failslab` reset and re-attach, 64 KiB `loopback_verify 16` passes byte for byte.

Logs: `/srv/qubes-lab/runs/completion-20261212/G-e2e-usbip2/proof/logs/unpatched-patch3-urb_alloc-*`, `/srv/qubes-lab/runs/completion-20261212/G-e2e-usbip2/proof/logs/patched-patch3-urb_alloc-*`, `/srv/qubes-lab/runs/completion-20261212/G-e2e-usbip2/proof/logs/unpatched-patch3-array_alloc-*`, `/srv/qubes-lab/runs/completion-20261212/G-e2e-usbip2/proof/logs/patched-patch3-array_alloc-*`

### 4/4 (`p2/0005`)

Commands: client `hung_task_timeout_secs=5`, server `ip link set eth0 down`, client `e2e_usbip_tests patch4_unsent_unlink <vhci_tx_pid>` (8 x 16 KiB bulk OUT until `vhci_tx` blocks in `sk_stream_wait_memory`, 9th 16 KiB URB left on `priv_tx`, unlinked with `USBDEVFS_DISCARDURB` from a child, then `0` written to `/sys/devices/platform/vhci_hcd.0/detach`).

Unpatched: `e2e_usbip_tests` stuck in `usbdev_ioctl` -> `usb_kill_urb.part.0+0x18c/0x220`, `kworker/1:1` (`usb_hub_wq hub_event`) stuck in `usb_disconnect+0xdd/0x950`, both `D` forever. `[   21.772925] INFO: task kworker/1:1:32 blocked for more than 5 seconds`, `[   21.773254] INFO: task e2e_usbip_tests:116 blocked for more than 5 seconds`.

Patched: 9/9 URBs given back and reaped, port 0 detached in 22 ms (`task_stuck_in_usb_kill_urb=0`), 0 hung-task warnings. After `eth0` up and re-attach, 64 KiB `loopback_verify 16` passes byte for byte.

Logs: `/srv/qubes-lab/runs/completion-20261212/G-e2e-usbip2/proof/logs/unpatched-patch4-*`, `/srv/qubes-lab/runs/completion-20261212/G-e2e-usbip2/proof/logs/patched-patch4-*`

## Normal-use regression

3 attach/transfer/detach/re-attach cycles with `g_zero loopdefault=0` running `testusb -a` tests 1 (`-c 100`), 2 (`-c 100`), 5 (`-c 50 -g 8`), 6 (`-c 50 -g 8`), 9 (`-c 100`), 10 (`-c 100`): 18 runs, 1,500 operations. Then 2 cycles with `g_zero loopdefault=1` running `e2e_usbip_tests loopback_verify 128` (2 x 524,288 bytes, 1 MiB verified).

| Kernel | `testusb` | `loopback_verify` | dmesg |
|---|---|---|---|
| Unpatched | 18/18 `rc=0` | 2/2 `rc=0` | Server hits the 2/4 KASAN UAF |
| Patched | 18/18 `rc=0` | 2/2 `rc=0` | 0 KASAN/UBSAN/hung-task/error on both guests, all 5 cycles |

Logs: `/srv/qubes-lab/runs/completion-20261212/G-e2e-usbip2/proof/logs/unpatched-regression-*`, `/srv/qubes-lab/runs/completion-20261212/G-e2e-usbip2/proof/logs/patched-regression-*`

## Mechanical checks

| Check | Result | File |
|---|---|---|
| `scripts/checkpatch.pl --strict --no-signoff` | 0 errors, 0 warnings, 0 checks on all 4 patches | `/srv/qubes-lab/runs/completion-20261212/G-e2e-usbip2/kits/usbip/checkpatch.log` |
| `W=1 KCFLAGS=-Werror` build of `drivers/usb/usbip/stub_rx.o` and `drivers/usb/usbip/vhci_hcd.o` | Clean at base and at all 4 commits | |
| `git am` onto `c7e6e95444f8` | Clean | `/srv/qubes-lab/runs/completion-20261212/G-e2e-usbip2/kits/usbip/git-am.log` |
| Stacking with the mailed `usbip v2` series | Applies cleanly in either order | `/srv/qubes-lab/runs/completion-20261212/G-e2e-usbip2/kits/usbip/stacking-with-v2.log` |

## Untested scope and status

Physical USB hardware and a physical xHCI controller were not tested. The device is Gadget Zero on `dummy_hcd` inside KVM guests.

No mail was sent. `proof/README.md` has no internal tracker IDs and can be published as is.
