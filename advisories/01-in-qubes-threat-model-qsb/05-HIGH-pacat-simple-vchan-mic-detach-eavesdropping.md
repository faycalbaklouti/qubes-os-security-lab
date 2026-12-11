# Compromised qube can keep capturing live microphone audio after `qvm-device mic detach` (`qubes-audio-daemon` 4.3.20 and `main`)

When you detach the microphone from a qube using the desktop Devices tray widget or `qvm-device mic detach <qube> dom0:mic`, `dom0` only writes `/audio-input-config/<qube> = 0` in QubesDB and relies on that qube's `pacat-simple-vchan` process to read its QubesDB watch and close its PipeWire capture stream. Because `pacat-simple-vchan` writes recorded audio over a blocking Xen vchan and serves `pipewire-pulse` events ahead of its QubesDB watch socket, a compromised qube that had the microphone attached can keep capturing live room audio after detach while `qvm-device mic list` and the desktop tray report the microphone detached.

| | |
|---|---|
| **Severity** | **HIGH** (post-revocation microphone eavesdropping across a `dom0`-enforced device boundary, conditional on the user having attached the microphone to that qube at least once during its uptime) |
| **Upstream issue & PR** | [`QubesOS/qubes-issues#11368`](https://github.com/QubesOS/qubes-issues/issues/11368), PGP-signed PR [`QubesOS/qubes-gui-daemon#198`](https://github.com/QubesOS/qubes-gui-daemon/pull/198) (head `be749abed847`) |
| **Affected packages** | `qubes-audio-daemon` `4.3.20-1.fc41` (`qubes-gui-daemon` tag `v4.3.20` `0542143e1b` / `78791e5eec` and `main` `4d8c2519ec`; `pulse/pacat-simple-vchan.c` is identical on both) |
| **Default configuration** | Affected by default (`qvm_start_daemon.py` starts `/usr/bin/pacat-simple-vchan -l <xid> <vmname>` in blocking vchan mode, without `-n`) |
| **How it was proven** | Live bare-metal Qubes OS 4.3.2 (`xen-hypervisor-4.19.6-7.fc41`, `qubes-audio-daemon-4.3.20-1.fc41`, `pipewire-pulseaudio-1.2.8-1.fc41`, [`Trace 57`](../../traces/57-baremetal-pacat-simple-vchan-mic-detach-eavesdropping-pre-and-post.txt)): unpatched `4.3.20-1.fc41` (`bda798ca6b...`) delivered `881,856 B` (`5.00 s` of `5.00 s` injected `0x5A` post-detach PCM) in `slow_reader` and `881,852 B` (`5.00 s`) in `stall_reattach` while `qvm-device mic ls` showed detached; patched standalone PR `#198` binary (`53143bfbb9...`) and combined binary (`ecabbd547a...`) both delivered `0 B` (`0.00 s`) post-detach `0x5A` PCM and closed `/audio-input/test-vm` in `78.1..83.7 ms`. Also verified in a Fedora 41 `pipewire` `1.2.8-1.fc41` container under ASan/UBSan/LSan (`10/10` scenarios clean). |
| **Verified patches** | Minimal fix (PR [`#198`](https://github.com/QubesOS/qubes-gui-daemon/pull/198)): [`01-qubes-gui-daemon-pacat-mic-detach.diff`](../../patches/verified/baremetal-and-community-20261211/01-qubes-gui-daemon-pacat-mic-detach.diff); full fix (also closing port-`4714` command-flood `+1.07 GiB` RSS growth and stale-stream drain callbacks): [`02-qubes-gui-daemon-pacat-all-fixes.diff`](../../patches/verified/baremetal-and-community-20261211/02-qubes-gui-daemon-pacat-all-fixes.diff) |

## Why `dom0` detach does not stop capture

Tracing `qvm-device mic detach <vm> dom0:mic` across `qubes-core-admin` (`qubes/devices.py:352-388`) and `qubes-gui-daemon` (`qubesguidaemon/mic.py:102-199`) shows that `pacat-simple-vchan` is the sole enforcement point when `audiovm` is `dom0` (or when audio runs in a dedicated `sys-audio` qube):

1. `MicDeviceExtension.on_device_pre_detach_mic()` writes `/audio-input-config/<vm> = 0` in QubesDB. Nothing in `mic.py`, `qui-devices`, or PipeWire mutes, corks, or kills `pacat-simple-vchan`'s capture stream externally, and `mic.py` does not wait for the status key `/audio-input/<vm>` to turn `0`.
2. `on_device_list_attached_mic()` (`mic.py:103-121`) reads `/audio-input-config/<vm>` (or `self.attached_vms` for a non-`dom0` AudioVM), not `/audio-input/<vm>`. As soon as detach runs, `qvm-device mic list` and the tray icon show the microphone detached even if `pacat-simple-vchan` is still recording.

A compromised qube can defeat `pacat-simple-vchan`'s QubesDB watch in two ways:

### 1. Slow-reader event-loop starvation (`slow_reader` / `throttle`)

`pa_glib_mainloop` prepends every newly registered `pa_io_event` to the head of `g->io_events` and dispatches one ready I/O event per iteration. Because `setup_control()` registers `u->control_socket_event` before connecting to `pipewire-pulse`, the `pipewire-pulse` socket always sits ahead of the QubesDB watch. If the qube reads port `4714` slower than `1.0x` real-time speed (`176,400` B/s), `send_rec_data()` blocks in `libvchan_write()`, and on each return `pipewire-pulse` already has another audio chunk ready. `control_socket_callback()` does not run, so live audio keeps streaming into the qube after detach.

### 2. Zero-read stall before detach (`zero_read_wedge` and `stall_reattach`)

If the qube stops reading port `4714` (`0` B/s) before the user detaches the microphone, `pacat-simple-vchan` sits blocked inside `libxenvchan_write()`. Even a `poll()` check placed at the top of `send_rec_data()` cannot run until the guest drains the vchan ring. Meanwhile `rec_stream` stays `RUNNING` in `dom0` PipeWire (`maxlength = 4,194,304` B, ~23.8 seconds of room audio at 44.1 kHz stereo). If the user later re-attaches the microphone for another call and the qube resumes reading, `control_socket_callback()` sees `/audio-input-config/<vm> == "1" == u->rec_allowed` and delivers the buffered audio from the detached interval.

## Bare-metal Qubes OS 4.3.2 (`Xen 4.19.6`) live verification ([`Trace 57`](../../traces/57-baremetal-pacat-simple-vchan-mic-detach-eavesdropping-pre-and-post.txt))

All six live runs executed on bare-metal Qubes OS 4.3.2 (`xen-hypervisor-4.19.6-7.fc41`, `qubes-audio-daemon-4.3.20-1.fc41`, `pipewire-pulseaudio-1.2.8-1.fc41`) with an offline `fedora-44-xfce` AppVM `test-vm` (`6.18.64-1.qubes.fc41.x86_64`) speaking raw `libvchan-xen.so.1` on ports `4713` and `4714`. Each run attached `dom0:mic`, injected `3.0 s` (`529,200 B`) of `0x11` PCM into `dom0` PipeWire `Dummy Output` (`auto_null.monitor`), ran `qvm-device mic detach test-vm dom0:mic`, waited `2.0` full seconds, and then injected `5.0 s` (`882,000 B`) of `0x5A` post-detach PCM:

| Binary tested (`SHA-256`) | Guest mode | Pre-detach `0x11` bytes | Post-detach `0x5A` bytes | `/audio-input-config/test-vm` after detach | `/audio-input/test-vm` after detach | `/audio-input/test-vm` `1 -> 0` latency |
|---|---|---:|---:|---|---|---|
| Stock `4.3.20-1.fc41` (`bda798ca6b...`) | `slow_reader` (`2048 B / 55 ms`) | `529,080` (`3.00 s`) | `881,856` (`5.00 s`) | `0` (`qvm-device mic ls`: detached) | `1` | Never (stayed `1` across full `51 s` drain) |
| Stock `4.3.20-1.fc41` (`bda798ca6b...`) | `stall_reattach` (`0 B/s` `1 s` pre-detach, re-attach after `7.5 s`) | `529,082` (`3.00 s`) | `881,852` (`5.00 s`) | `0` (`qvm-device mic ls`: detached) | `1` | Never (stayed `1` across full `7.5 s` detached window) |
| Minimal PR [`#198`](https://github.com/QubesOS/qubes-gui-daemon/pull/198) (`01-...diff`, `53143bfbb9...`) | `slow_reader` | `117,344` (`0.67 s`) | `0` (`0.00 s`) | `0` (`qvm-device mic ls`: detached) | `0` | `80.6 ms` from `qvm-device mic detach` start |
| Minimal PR [`#198`](https://github.com/QubesOS/qubes-gui-daemon/pull/198) (`01-...diff`, `53143bfbb9...`) | `stall_reattach` | `326,572` (`1.85 s`) | `0` (`0.00 s`) | `0` (`qvm-device mic ls`: detached) | `0` | `78.1 ms` from `qvm-device mic detach` start |
| Full fix (`02-...diff`, `ecabbd547a...`) | `slow_reader` | `115,628` (`0.66 s`) | `0` (`0.00 s`) | `0` (`qvm-device mic ls`: detached) | `0` | `83.7 ms` from `qvm-device mic detach` start |
| Full fix (`02-...diff`, `ecabbd547a...`) | `stall_reattach` | `326,572` (`1.85 s`) | `0` (`0.00 s`) | `0` (`qvm-device mic ls`: detached) | `0` | `79.8 ms` from `qvm-device mic detach` start |

In both patched `stall_reattach` runs, re-attaching `dom0:mic` after the detached `0x5A` interval created a fresh record stream and delivered `703,440..705,488 B` of new `0x0000` silence with `0 B` from the detached window. After testing, the read-only bind mount was unmounted, `test-vm` was removed, `/usr/bin/pacat-simple-vchan` matched stock `bda798ca6b...`, and `rpm -V qubes-audio-daemon qubes-gui-daemon` exited `0` with `0` bytes of output.

## Fedora 41 PipeWire 1.2.8 container & sanitizer verification

Unmodified and patched `v4.3.20` / `main` (`4d8c2519ec`) builds were also verified under `-Wall -Wextra -Werror -fsanitize=address,undefined` across Fedora 41 (GCC 14.3.1, Clang 19.1.7) and Fedora 44/45 (GCC 16.2.1) against live `pipewire` `1.2.8-1.fc41`, `pipewire-pulse`, and `wireplumber` `0.5.11-1.fc41` with a 30-bit PCM frame-counter signal at 44,100 Hz S16LE stereo (`8,192`-byte record vchan ring):

| Scenario | Build tested | Detach handled latency | `/audio-input/<vm>=0` latency | PipeWire capture active 3 s after detach | Unauthorized post-detach frames delivered |
|---|---|---|---|---|---|
| `normal` (`1.0x` reader) | Stock `v4.3.20` | `0.0001 s` | `0.0011 s` | `False` | `0` (`0.00 s`) |
| `normal` (`1.0x` reader) | `v4.3.20` + PR `#198` (`01`) | `0.0001 s` | `0.0009 s` | `False` | `0` (`0.00 s`) |
| `throttle` (stall `t=3..15s`, detach `t=5s`, `0.5x` read `t=15..35s`) | Stock `v4.3.20` | never | never | `True` | `348,083` (`7.89 s`) |
| `throttle` (stall `t=3..15s`, detach `t=5s`, `0.5x` read `t=15..35s`) | `v4.3.20` + PR `#198` (`01`) | `0.0002 s` | `0.0012 s` | `False` | `0` (`0.00 s`) |
| `zero_read_wedge` (`0 B/s` from `t=3s`, detach `t=5..15s`) | Stock `v4.3.20` | never | never | `True` | `0` while wedged, PipeWire mic stays live |
| `zero_read_wedge` (`0 B/s` from `t=3s`, detach `t=5..15s`) | `v4.3.20` + PR `#198` (`01`) | `0.0002 s` | `0.0011 s` | `False` | `0` (`0.00 s`), disconnects immediately |
| `stall_reattach` (`0 B/s` at `t=3s`, detach `t=5s`, 12 s speech, reattach `t=17s`, drain) | Stock `v4.3.20` | never | never | `True` | `503,125` (`11.41 s` from detached interval) |
| `stall_reattach` (`0 B/s` at `t=3s`, detach `t=5s`, 12 s speech, reattach `t=17s`, drain) | `v4.3.20` + PR `#198` (`01`) | `0.0003 s` | `0.0009 s` | `False` | `0` (`0.00 s`) |

Companion availability and memory-safety results on `pipewire-pulse` `1.2.8` (included in [`02-qubes-gui-daemon-pacat-all-fixes.diff`](../../patches/verified/baremetal-and-community-20261211/02-qubes-gui-daemon-pacat-all-fixes.diff)):

| Test | Stock `v4.3.20` | `v4.3.20` + `02-qubes-gui-daemon-pacat-all-fixes.diff` |
|---|---|---|
| `cmd_flood` (2,000,000 `UNCORK` commands on port `4714`, non-ASan RSS) | `5,648 -> 1,099,368 kB` (`+1.07 GiB`, `560.0 B/cmd`) | `5,636 -> 5,696 kB` (`+60 kB`, `0.03 B/cmd`) |
| `cmd_flood_alt` (2,000,000 `START/STOP/CORK/UNCORK` commands) | timed out at `90 s` (`rc=124`) | `5,580 -> 5,684 kB` (`+104 kB`, `0.05 B/cmd`) |
| `rapid_attach_detach` (ASan + UBSan) | `SIGABRT` (`pa_stream_disconnect(NULL)`) | pass (`rc=0`, `0` leaks; also fixed in `01`) |
| Full 10-scenario ASan + UBSan + LSan suite (31 connections) | 1 `SIGABRT` + `pa_operation` leaks | `10/10` pass, `0` ASan/UBSan errors, `0` bytes leaked |

## How the patch fixes it

[`01-qubes-gui-daemon-pacat-mic-detach.diff`](../../patches/verified/baremetal-and-community-20261211/01-qubes-gui-daemon-pacat-mic-detach.diff) (submitted upstream as [`QubesOS/qubes-gui-daemon#198`](https://github.com/QubesOS/qubes-gui-daemon/pull/198)) switches both `play_ctrl` and `rec_ctrl` vchans to non-blocking mode (`libvchan_client_init_async_finish(..., false)`), tracks partial record writes via `rec_buffer_offset` across `WRITE_NOTIFY` / `G_IO_OUT` wakeups without blocking the GLib main loop (keeping unwritten audio queued in `pa_stream` up to 512 KiB in default `-b` mode so normal playback/capture does not drop samples as `-n` did in `#8887`), polls `check_control_socket()` across callbacks, treats QubesDB `-ENOENT` as `0` (fail-closed), refreshes `new_rec_allowed = u->rec_allowed` in `connect_disconnect_rec_stream_locked()` to close the async attach/detach crash race, and corks, flushes, clears the read callback, and disconnects `rec_stream` immediately on detach while dropping any unsent pre-detach fragment.

[`02-qubes-gui-daemon-pacat-all-fixes.diff`](../../patches/verified/baremetal-and-community-20261211/02-qubes-gui-daemon-pacat-all-fixes.diff) adds cork/QubesDB request coalescing in `vchan_rec_callback()`, `pa_operation_unref()` cleanup, stale-stream guards in `playback_stream_drain_cb()` and `stream_drain_complete()`, reconnect event cleanup, and `pidfile_path` cleanup.

## Am I affected?

Run this read-only check in `dom0` (or inside your AudioVM if you use `sys-audio`) after detaching the microphone from any running qube. If `/audio-input-config/<vm>` is `0` while `/audio-input/<vm>` stays `1`, that qube's `pacat-simple-vchan` has not closed its capture stream:

```sh
rpm -q qubes-audio-daemon
for vm in $(qvm-ls --running --raw-list); do
  [ "$vm" = "dom0" ] && continue
  cfg=$(qubesdb-read -d dom0 "/audio-input-config/$vm" 2>/dev/null || echo "-")
  act=$(qubesdb-read -d dom0 "/audio-input/$vm" 2>/dev/null || echo "-")
  echo "$vm: config=$cfg active_stream=$act"
done
```

## Immediate workaround

Until an updated `qubes-audio-daemon` package carrying [`qubes-gui-daemon#198`](https://github.com/QubesOS/qubes-gui-daemon/pull/198) is installed in `dom0` (and in any template used for `sys-audio`):

1. After detaching the microphone from an untrusted qube, verify `qubesdb-read -d dom0 /audio-input/<qube>` prints `0`. If it still prints `1` (or whenever you want a clean reset right after a call), restart that qube's audio daemon in `dom0` (or shut down the qube):

```sh
pkill -f "pacat-simple-vchan.* <qube>$"
qvm-start-daemon <qube>
qubesdb-read -d dom0 "/audio-input/<qube>"   # expect 0 or non-existent
```

2. Keep the hardware microphone muted at the `dom0` mixer (`Volume Control` or `wpctl set-mute @DEFAULT_AUDIO_SOURCE@ 1`) whenever you are not actively speaking.

## What was and was not tested

- Tested on real bare-metal Qubes OS 4.3.2 hardware (`xen-hypervisor-4.19.6-7.fc41`, `qubes-audio-daemon-4.3.20-1.fc41`, `pipewire-pulseaudio-1.2.8-1.fc41`) over Xen `libvchan-xen.so.1` with `dom0` `qubesdb-daemon` and `qvm-device mic attach/detach` ([`Trace 57`](../../traces/57-baremetal-pacat-simple-vchan-mic-detach-eavesdropping-pre-and-post.txt)), plus ASan/UBSan/LSan and multi-compiler `-Wall -Wextra -Werror` builds on Fedora 41, 44, and 45 against live `pipewire` `1.2.8-1.fc41`.
- Caveats: because the bare-metal host uses PipeWire `Dummy Output` (`auto_null.monitor`) rather than an analog hardware microphone, PCM markers (`0x11` pre-detach, `0x5A` post-detach) were injected into `Dummy Output` in `dom0`. A separate AudioVM (`audiovm != dom0`) was not tested live on bare metal, though `qvm-start-daemon` inside `sys-audio` runs the same `pacat-simple-vchan` binary in blocking mode (see [`docs/community-forum-audio-qube-policy-audit.md`](../../docs/community-forum-audio-qube-policy-audit.md)).
