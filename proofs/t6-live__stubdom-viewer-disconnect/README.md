# Stubdomain GUI: killing the emulated-display viewer during redraws (live, bare metal)

Not reproduced: the stock R4.3 stubdomain survived every viewer kill, so the fix was not sent. On a real Qubes OS 4.3.2 host, 10 viewer kills (5 SIGTERM, 5 SIGKILL) during continuous text-console redraws left the qube and its stubdomain running every time. That held for the shipped stubdomain, for a rebuilt stock stubdomain and for the patched one.

Each time, the stubdomain logged `qubes_gui: viewer disconnected, waiting for new connection`, and a new viewer attached (`got xorg conf, creating window`). No `EOF` or `Error while vchan` line appeared in any run.

## The claim

The unsent patch [`full-tcb/17`](../../patches/verified/full-tcb-20261210/17-qubes-gui-agent-xen-hvm-stubdom-viewer-disconnect.diff) rests on a claim from the [not-sent accounting, section 3-C](../../docs/not-sent-accounting-2026-12-12.md#3-c-qubes-stubdomain-repositories). The claim: with an HVM qube's emulated display in use, killing the `qubes-guid` of the stubdomain while the guest redraws makes the stubdomain QEMU hit `handle_vchan_error()` -> `exit(0)` in `write_data()`. Then `<qube>-dm` exits and the qube dies. Patched, the qube keeps running and a new viewer attaches.

The race in the source is real (`libvchan_buffer_space()` can report space after the peer closed), but in practice the stubdomain processes the disconnect event before the next display refresh. No way to hit it was found in 30 trials.

## Builds compared

| Run | Survived | Reattached |
|---|---|---|
| shipped | 10 of 10 | 10 of 10 |
| stock-rebuilt | 10 of 10 | 10 of 10 |
| gui17 | 10 of 10 | 10 of 10 |

The `bin/qemu` of each run:

- shipped: from `xen-hvm-stubdom-linux-4.3.4-1.fc41`.
- stock-rebuilt: QEMU 9.0.2 + 21 v4.3.4 patches + gui-agent `397b35c`.
- gui17: stock-rebuilt + `17-r43-adapted.diff` (full-tcb/17 rebased onto `397b35c`).

The rootfs was swapped per run with a bind mount over `/usr/libexec/xen/boot/qemu-stubdom-linux-rootfs` (removed afterwards, `rpm -V xen-hvm-stubdom-linux` clean). Only `bin/qemu` differs from the shipped rootfs.

## Environment

Bare-metal Qubes OS 4.3.2, with KSM (Linux memory page merging) off in dom0: `xen-4.19.6-7.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-gui-daemon-4.3.20-1.fc41`, `xen-hvm-stubdom-linux-4.3.4-1.fc41`. Throwaway HVM AppVM on `fedora-44-xfce` (1000 MB, no network, `gui-emulated=1`). The guest runs `while :; do cat /proc/interrupts /proc/meminfo; done > /dev/tty1` on the VGA text console (`(S) VGA+`, `tty1` active), so the emulated display changes continuously.

The viewer is started with the same `qubes-guid -N <qube> ... -d <stubdom> -t <qube>` command line `qvm-start-daemon` uses for a stubdomain. `qvm-start-daemon` itself skips here because the dom0 hostname isn't `dom0`.

## Files

- `gui-<run>.log`: every trial, with the viewer pid, the signal, `xl list`, the stubdomain console lines, the guest uptime and the reattach.
- `gui-<run>.stubdom-qubes_gui-lines.log`: the `qubes_gui` lines of the stubdomain console. The full console holds a machine id and stays out.
- `t6l-gui.sh`, `gui-wrap.sh`, `17-r43-adapted.diff`.

## Not covered

A guest in VGA graphics mode (for example Windows without QWT) redrawing large areas, and a GuiVM restart instead of a killed viewer.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
