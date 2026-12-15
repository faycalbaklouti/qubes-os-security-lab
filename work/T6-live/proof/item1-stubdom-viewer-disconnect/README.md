# Stubdomain GUI: killing the emulated-display viewer during redraws (live, bare metal)

**Result: not reproduced. The stock R4.3 stubdomain survived every viewer kill. Not sent.**

The claim (`full-tcb/17`, T6 accounting 3-C): with an HVM qube's emulated display in use, killing the stubdomain's `qubes-guid` while the guest redraws makes the stubdomain QEMU hit `handle_vchan_error()` -> `exit(0)` in `write_data()`, so `<qube>-dm` exits and the qube dies. Patched, the qube keeps running and a new viewer attaches.

On a real Qubes OS 4.3.2 host, 10 viewer kills (5 SIGTERM, 5 SIGKILL) during continuous text-console redraws left the qube and its stubdomain running every time, with the shipped stubdomain, with a rebuilt stock stubdomain and with the patched one. Each time the stubdomain logged `qubes_gui: viewer disconnected, waiting for new connection`, and a new viewer attached (`got xorg conf, creating window`). No `EOF` or `Error while vchan` line appeared in any run.

The race in the source is real (`libvchan_buffer_space()` can report space after the peer closed), but the stubdomain processes the disconnect event before the next display refresh in practice. We did not find a way to hit it in 30 trials.

## Environment

Bare-metal Qubes OS 4.3.2 (KSM off in dom0): `xen-4.19.6-7.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-gui-daemon-4.3.20-1.fc41`, `xen-hvm-stubdom-linux-4.3.4-1.fc41`. Throwaway HVM AppVM on `fedora-44-xfce` (1000 MB, no network, `gui-emulated=1`). The guest runs `while :; do cat /proc/interrupts /proc/meminfo; done > /dev/tty1` on the VGA text console (`(S) VGA+`, `tty1` active), so the emulated display changes continuously.

The viewer is started with the same `qubes-guid -N <qube> ... -d <stubdom> -t <qube>` command line `qvm-start-daemon` uses for a stubdomain. `qvm-start-daemon` itself skips here because the dom0 hostname isn't `dom0`.

## Builds compared

Swapped per run with a bind mount over `/usr/libexec/xen/boot/qemu-stubdom-linux-rootfs` (removed afterwards, `rpm -V xen-hvm-stubdom-linux` clean). Only `bin/qemu` differs from the shipped rootfs.

| Run | `bin/qemu` | Kills | Qube survived | New viewer attached |
|---|---|---|---|---|
| shipped | `xen-hvm-stubdom-linux-4.3.4-1.fc41` | 10 | 10 | 10 |
| stock-rebuilt | QEMU 9.0.2 + 21 v4.3.4 patches + gui-agent `397b35c` | 10 | 10 | 10 |
| gui17 | stock-rebuilt + `17-r43-adapted.diff` (full-tcb/17 rebased onto `397b35c`) | 10 | 10 | 10 |

## Files

`gui-<run>.log` (every trial: viewer pid, signal, `xl list`, stubdomain console lines, guest uptime, reattach), `gui-<run>.stubdom-qubes_gui-lines.log` (the `qubes_gui` lines of the stubdomain console; the full console holds a machine id and stays out), `t6l-gui.sh`, `gui-wrap.sh`, `17-r43-adapted.diff`.

Not covered: a guest in VGA graphics mode (for example Windows without QWT) redrawing large areas, and a GuiVM restart instead of a killed viewer. The claim stays unproven; `full-tcb/17` stays unsent.
