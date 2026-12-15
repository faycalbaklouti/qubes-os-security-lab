# EXP-U31-03: Bumping R4.3 `xen-hvm-stubdom-linux` Past `v6.6.64` Without Adding `xen_privcmd.unrestricted` to `CONFIG_CMDLINE` Breaks Every HVM Boot

## Summary

Upstream `linux-6.6.y` backported the `XSA-482` `privcmd` restriction (`1879319d79f8` / upstream `1dacf6b371be`, `xen/privcmd: restrict privcmd ioctls by default`) in `v6.6.64`, gating foreign-memory mapping and device-model `privcmd` ioctls behind the module parameter `xen_privcmd.unrestricted=1` (default `false`).

On `QubesOS/qubes-vmm-xen-stubdom-linux` `release4.3` (`45b6b8687b08`), `linux/config/05-base` line 85–86 sets:
```kconfig
CONFIG_CMDLINE_BOOL=y
CONFIG_CMDLINE="clocksource=tsc"
```
Dom0's libvirt template (`/usr/share/qubes/templates/libvirt/xen.xml`) passes `xen_privcmd.unrestricted` only in the HVM *guest's* `<cmdline>` (`-append` to QEMU), **not** to the PV stubdomain kernel's own Xen `cmdline` (`Command line:` in `/var/log/xen/console/guest-<vm>-dm.log` is empty). Consequently, a naive `LINUX_VERSION` bump on `release4.3` from `6.6.44` to `6.6.164` (`4.3.4-1.u31k66164nc`) boots the stubdomain kernel with `xen_privcmd.unrestricted=0` and **breaks every HVM qube startup** when QEMU invokes restricted `privcmd` hypercalls (`main` added `xen_privcmd.unrestricted` in commit `97e801b`, which was never backported to `release4.3`).

## Live A/B Proof and Full Regression Matrix

1. **Without `xen_privcmd.unrestricted` (`4.3.4-1.u31k66164nc.fc41`, `CONFIG_CMDLINE="clocksource=tsc"`)**:
   - Tested in `u31` (`poc/topology-lab-k66164nc-emu.log`, `poc/k66164nc-emu-dm-console.log`): QEMU inside `e2e-exp-u31-emu-dm` fails device-model initialization immediately because `/dev/xen/privcmd` denies unrestricted hypercalls.
2. **With `CONFIG_CMDLINE="clocksource=tsc xen_privcmd.unrestricted"` (`4.3.4-1.u31k66164.fc41`, `Linux 6.6.164`)**:
   - Verified end-to-end on **both** private nested lab `u31` (`evidence/logs/regression-u31-k66164.log`) and **bare-metal `perf3bm`** (`KSM=0`, under `/root/e2e/LOCK`, `evidence/logs/perf3bm-confirmation.log`):
     - **HVM without PV drivers (`e2e-exp-u31-emu`)**: Boots cleanly via `qemu-stubdom-linux-kernel`, obtains DHCP lease from stubdomain `udhcpd` in 3 s on bare metal (22 s nested), `0%` ping packet loss, `CVE-2026-99805` mitigated (`depth >= 9` dropped).
     - **HVM with PV drivers (`e2e-exp-u31-hvm`)**: Boots cleanly via `qemu-stubdom-linux-full-kernel`, cleanly unplugs emulated `nic0` (`DEVICE_DELETED` -> `/etc/qemu-ifdown` detaches stubdomain `vif`), `0%` ping packet loss over guest PV `eth0` (`0.189 ms` RTT on `perf3bm`).
     - **Audio passthrough (`ich6` -> QEMU -> stubdomain PulseAudio `module-vchan-sink` -> Xen vchan `4713`/`4714` -> `audiovm`)**: 2.5 s 440 Hz sine wave (`amp=20000`) streamed bit-exact on both `u31` (`peak=19999`, `rms=14141.7`, `est_freq_hz=440.0`) and bare-metal `perf3bm` (`peak=19999`, `rms=14141.7`, `est_freq_hz=440.0`, `ctrl_cmds=['0x00010001']`).
     - **USB passthrough (`qvm-usb attach` -> `qubes.USBAttach` -> stubdomain `usb-import` + `vhci_hcd` -> `mdev` `qusb.sh` -> QEMU `xhci.0` -> guest)**: Attached `1d6b:0104` mass-storage gadget read `EXP-U31-USB-PASSTHROUGH-OK` and detached cleanly on both `u31` and `perf3bm`.
     - **Default HVM system qubes (`sys-net` and `sys-usb`, `virt_mode=hvm`)**: Both started cleanly and executed `qvm-run` commands under `6.6.164-xen-stubdom` with zero kernel `Oops`/`BUG`/`WARNING`.
