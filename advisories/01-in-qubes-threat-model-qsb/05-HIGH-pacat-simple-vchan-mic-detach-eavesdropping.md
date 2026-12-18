# A qube can keep capturing microphone audio after you detach the microphone

A compromised qube can keep receiving audio that dom0 records after you detach the microphone from it. The qube only has to control how fast it reads its audio channel. If it reads slowly, audio can keep arriving. If it stops reading, dom0 keeps recording into a buffer, and the qube can receive that audio once you attach the microphone again. Until you attach it again, `qvm-device mic list` and the Devices Widget show the microphone as detached. The precondition is that you attached the microphone to that qube at least once since it started. Live runs on bare-metal Qubes OS 4.3.2 showed that dom0 kept recording after the detach.

In the first series, almost all of the 5 seconds of test audio played after the detach reached the qube, in 2 of 2 runs. In the second series, dom0 kept recording for about 8 seconds after the detach in 6 of 6 runs. Audio played after the detach reached the qube in 1 of those 6 runs.

## What to do

No official update contains the fix yet. A proposed fix is the open pull request [`qubes-gui-daemon#198`][pr198]. Until an updated `qubes-audio-daemon` package with that change is installed in dom0, and in any template used for `sys-audio`, take two precautions.

First, with audio in dom0, which is the default, check that the capture has stopped after you detach the microphone from an untrusted qube. `qubesdb-read -d dom0 /audio-input/<qube>` must print `0`. If it still prints `1`, restart that qube's audio daemon in dom0, or shut down the qube. After the restart, the key prints `0` or no longer exists. The same restart gives a clean reset right after a call:

```sh
pkill -f "pacat-simple-vchan.* <qube>$"
qvm-start-daemon <qube>
qubesdb-read -d dom0 "/audio-input/<qube>"   # expect 0 or non-existent
```

Second, keep the hardware microphone muted at the dom0 mixer whenever you are not actively speaking. Use Volume Control or `wpctl set-mute @DEFAULT_AUDIO_SOURCE@ 1`.

With a separate audio qube such as `sys-audio`, the audio daemon runs in that qube and uses that qube's own QubesDB. If the sound card is assigned to that qube, its mixer is there as well. The commands above don't apply as written, and neither precaution was tested in that setup.

### Am I affected?

Run this read-only check in dom0 after you detach the microphone from any running qube. It prints two QubesDB keys for every running qube. It covers the default setup, with audio in dom0, and was not tested with a separate audio qube:

```sh
rpm -q qubes-audio-daemon
for vm in $(qvm-ls --running --raw-list); do
  [ "$vm" = "dom0" ] && continue
  cfg=$(qubesdb-read -d dom0 "/audio-input-config/$vm" 2>/dev/null || echo "-")
  act=$(qubesdb-read -d dom0 "/audio-input/$vm" 2>/dev/null || echo "-")
  echo "$vm: config=$cfg active_stream=$act"
done
```

The detach writes the setting `/audio-input-config/<vm>`. The audio daemon reports the real state in `/audio-input/<vm>`. If the setting is `0` while the state stays `1`, the audio daemon has not closed the capture stream of that qube.

No advisory in this repository is an official Qubes Security Bulletin.

| At a glance | Details |
|---|---|
| Affected | `qubes-audio-daemon` `4.3.20-1.fc41`. That is the `qubes-gui-daemon` tag `v4.3.20` (`0542143e1b` / `78791e5eec`). `main` at `4d8c2519ec` has an identical `pulse/pacat-simple-vchan.c`. |
| Default configuration | Affected by default. `qvm_start_daemon.py` starts `/usr/bin/pacat-simple-vchan -l <xid> <vmname>` in blocking vchan mode, without `-n`. |
| Upstream status, checked 18 December 2026 | [`qubes-issues#11368`][issue] is open. The PGP-signed pull request [`qubes-gui-daemon#198`][pr198] is open. Since 16 December 2026 it carries a revised commit, head `cddf08544b6a`. On 14 December 2026 DemiMarie [commented][pr198c]: "pacat-simple-vchan certainly should not block." |
| Fix | The revised pull request and two earlier patches in this repository, all described under "The fix". No official update contains any of them yet. |
| Rating in this repository | HIGH. A qube eavesdrops on the microphone after its access was revoked, across a device boundary that dom0 enforces. The rating is conditional on the user having attached the microphone to that qube at least once during its uptime. |

## Why a detach in dom0 does not stop the capture

When you detach the microphone with the Devices Widget or with `qvm-device mic detach <qube> dom0:mic`, dom0 only writes `/audio-input-config/<qube> = 0` in QubesDB. It relies on the `pacat-simple-vchan` process of that qube to notice the change and close its PipeWire capture stream. That process is the sole enforcement point when `audiovm` is dom0, and also when audio runs in a dedicated `sys-audio` qube.

The code path runs through two files: `qubes/devices.py:352-388` in qubes-core-admin and `qubesguidaemon/mic.py:102-199` in qubes-gui-daemon.

1. `MicDeviceExtension.on_device_pre_detach_mic()` writes `/audio-input-config/<vm> = 0` in QubesDB. Nothing in `mic.py`, `qui-devices` or PipeWire mutes, corks or kills the capture stream from outside. The extension does not wait for the status key `/audio-input/<vm>` to turn `0`.
2. `on_device_list_attached_mic()` at `mic.py:103-121` reads the setting, not the status key. For an audio qube other than dom0 it reads `self.attached_vms`. So `qvm-device mic list` and the Devices Widget show the microphone as detached as soon as the detach runs, even if `pacat-simple-vchan` is still recording.

`pacat-simple-vchan` writes recorded audio over a blocking Xen vchan, and it serves events of `pipewire-pulse` ahead of its QubesDB watch socket. A compromised qube can use that in two ways.

### A slow reader starves the detach handler

Test modes: `slow_reader` and `throttle`.

`pa_glib_mainloop` prepends every newly registered `pa_io_event` to the head of its event list. That list is `g->io_events`, and one ready I/O event is dispatched per iteration. `setup_control()` registers `u->control_socket_event` before it connects to the PipeWire pulse server. So the socket of `pipewire-pulse` always sits ahead of the QubesDB watch.

Real-time speed (`1.0x`) is 176,400 B/s. If the qube reads port 4714 slower than that, `send_rec_data()` blocks in `libvchan_write()`. On each return, `pipewire-pulse` already has another audio chunk ready. `control_socket_callback()` does not run, so live audio keeps streaming into the qube after the detach.

### A reader that stalls before the detach blocks `pacat-simple-vchan`

Test modes: `zero_read_wedge` and `stall_reattach`.

If the qube stops reading port 4714 (0 B/s) before the user detaches the microphone, `pacat-simple-vchan` sits blocked inside `libxenvchan_write()`. A `poll()` check would not help, even at the top of `send_rec_data()`. It cannot run until the qube drains the vchan ring. Meanwhile `rec_stream` stays `RUNNING` in PipeWire in dom0. Its buffer has `maxlength = 4,194,304` B, which is about 23.8 seconds of room audio at 44.1 kHz stereo.

The user may later re-attach the microphone for another call, and the qube may resume reading. `control_socket_callback()` then sees `/audio-input-config/<vm> == "1" == u->rec_allowed`. It delivers the buffered audio from the detached interval.

## What was shown, and what was not

| Claim | State of the evidence |
|---|---|
| The stock package delivers audio that was played after the detach | Shown live on bare metal: in 2 of 2 runs of the first series ([Trace 57][trace57]) and in 1 of 6 runs of the second ([proof notes][proof198]). |
| The status key stays `1` after the detach | Shown live. In the first series it never changed, over a 51 s drain and a 7.5 s window. In the second series it changed after 7.6 to 8.0 s, in all 6 runs. |
| The patched builds stop the capture at the detach | Shown live: 0 B of post-detach audio in 4 runs of the first series and in 4 runs of the second. The status key was `0` after 78.1 to 83.7 ms in the first series and after 2 to 30 ms in the second. |
| The revised pull request stops it too | Shown live on bare metal in the [record of the revision][proof198r]: no audio played after the detach reached the qube, and the stream was disconnected within 30 ms of the detach. |
| An analog hardware microphone | Not tested. The bare-metal host used the PipeWire `Dummy Output` (`auto_null.monitor`) instead, and dom0 played marker audio into it. |
| A separate audio qube (`audiovm != dom0`) | Not tested live on bare metal. `qvm-start-daemon` inside `sys-audio` runs the same `pacat-simple-vchan` binary in blocking mode. The [audio qube policy audit][audioaudit] has the details. |
| Legacy PulseAudio in dom0 | Not tested. All runs used PipeWire. |

The two series used different reader patterns. The proof notes of the second series say that the delayed detach is repeatable. They also say that whether audio played after the detach reaches the qube depends on how much PipeWire buffers while `pacat-simple-vchan` is blocked.

## Evidence

### First series on bare metal: Trace 57

| Tested on | Version |
|---|---|
| Environment | Qubes OS 4.3.2 on bare metal. The trace does not record whether KSM was on. |
| Xen | `xen-hypervisor-4.19.6-7.fc41` |
| Audio daemon | `qubes-audio-daemon-4.3.20-1.fc41` |
| PipeWire | `pipewire-pulseaudio-1.2.8-1.fc41` |
| Test qube | `test-vm`, an offline app qube on `fedora-44-xfce` with kernel `6.18.64-1.qubes.fc41.x86_64` |

The test qube spoke raw `libvchan-xen.so.1` on ports 4713 and 4714. The runs used the real `qubesdb-daemon` in dom0 and the real `qvm-device mic attach/detach`. The recorded source was `auto_null.monitor`, the monitor of the PipeWire `Dummy Output` in dom0. All six runs followed the same steps:

1. Attach `dom0:mic`.
2. Inject 3.0 s of `0x11` PCM, which is 529,200 B, into `Dummy Output`.
3. Run `qvm-device mic detach test-vm dom0:mic`.
4. Wait 2.0 full seconds.
5. Inject 5.0 s of `0x5A` PCM, which is 882,000 B. This is the audio played after the detach.

| Binary | Start of its SHA-256 |
|---|---|
| Stock `4.3.20-1.fc41` | `bda798ca6b...` |
| Minimal fix, the first version of the pull request (`01-...diff`) | `53143bfbb9...` |
| Full fix (`02-...diff`) | `ecabbd547a...` |

In the mode `slow_reader` the qube read `2048 B / 55 ms`. In the mode `stall_reattach` it read 0 B/s from 1 s before the detach, and the microphone was re-attached after 7.5 s. The tables call them "slow" and "stall".

| Binary, mode | `0x5A` audio that reached the qube | Status key back to `0` |
|---|---|---|
| Stock, slow | 881,856 B (5.00 s) | Never. It stayed `1` across the full 51 s drain. |
| Stock, stall | 881,852 B (5.00 s) | Never. It stayed `1` across the full 7.5 s detached window. |
| Minimal fix, slow | 0 B (0.00 s) | 80.6 ms after the detach command started |
| Minimal fix, stall | 0 B (0.00 s) | 78.1 ms after it started |
| Full fix, slow | 0 B (0.00 s) | 83.7 ms after it started |
| Full fix, stall | 0 B (0.00 s) | 79.8 ms after it started |

The status key is `/audio-input/test-vm`. In all six runs the setting `/audio-input-config/test-vm` was `0` after the detach. `qvm-device mic ls` showed the microphone as detached.

<details>
<summary>Audio played before the detach (0x11) that reached the qube, per run</summary>

| Binary, mode | `0x11` bytes delivered |
|---|---|
| Stock, slow | 529,080 (3.00 s) |
| Stock, stall | 529,082 (3.00 s) |
| Minimal fix, slow | 117,344 (0.67 s) |
| Minimal fix, stall | 326,572 (1.85 s) |
| Full fix, slow | 115,628 (0.66 s) |
| Full fix, stall | 326,572 (1.85 s) |

</details>

In both patched `stall_reattach` runs, the microphone was re-attached after the detached `0x5A` interval. That created a fresh record stream. The stream delivered 703,440 to 705,488 B of new `0x0000` silence and 0 B from the detached window.

After the test, the read-only bind mount was unmounted and `test-vm` was removed. `/usr/bin/pacat-simple-vchan` matched the stock `bda798ca6b...`. `rpm -V qubes-audio-daemon qubes-gui-daemon` exited `0` with 0 bytes of output.

The full trace is [`57-baremetal-pacat-simple-vchan-mic-detach-eavesdropping-pre-and-post.txt`](../../traces/57-baremetal-pacat-simple-vchan-mic-detach-eavesdropping-pre-and-post.txt).

### Second series on bare metal: packages built for the first version of the pull request

The [proof notes][proof198] of the first version of the pull request compare the official 4.3.20 packages with packages built from it, version `4.3.20-1.gd43p198`. They were tested on bare-metal Qubes OS 4.3.2 with Xen 4.19.6 and `pipewire-pulseaudio-1.2.8-1.fc41`. KSM is off in that dom0.

A test program replaced the audio agent in a throwaway qube. It read the record vchan slowly, at 64 B per 100 ms, or not at all for 14 s, and then fast. The test played 3 s of `0x11` audio in dom0 with the microphone attached. It then detached the microphone and played 5 s of `0x5A` audio.

| Measured | Official 4.3.20 | 4.3.20 with the pull request |
|---|---|---|
| Status key back to `0` after the detach, slow reader | 7618, 7927, 7693 ms | 2, 14 ms |
| The same, reader stalled completely | 7971, 7945, 7940 ms | 30, 17 ms |
| `0x5A` audio that reached the qube | 881,852 bytes in 1 of 6 runs, with the slow reader. 0 in the other 5. | 0 in 4 runs |
| `0x11` audio still delivered after the detach, slow reader | 371,552 and 431,766 bytes | 128 bytes |

A regression run used the packages built from the pull request and the qube's real PipeWire agent. `parecord` in the qube recorded 524,288 bytes while dom0 played the `0x11` pattern. Of those bytes, 265,952 carried the pattern. `paplay` played 3 s. `pacat-simple-vchan` logged the detach and kept running.

### Container and sanitizer tests

Unmodified and patched builds were also tested in a Fedora 41 container with live PipeWire. They were built with `-Wall -Wextra -Werror -fsanitize=address,undefined`.

| Tested on | Version or value |
|---|---|
| Builds | `v4.3.20` and `main` (`4d8c2519ec`), each unmodified and patched |
| Compilers | GCC 14.3.1 and Clang 19.1.7 on Fedora 41, GCC 16.2.1 on Fedora 44/45 |
| Audio stack | live `pipewire` `1.2.8-1.fc41` with `pipewire-pulse`, and `wireplumber` `0.5.11-1.fc41` |
| Test signal | a 30-bit PCM frame counter at 44,100 Hz S16LE stereo |
| Record vchan ring | 8,192 bytes |

Four scenarios:

| Scenario | Name in the tests, and what the reader in the qube does |
|---|---|
| Normal | `normal`: reads at `1.0x` speed. |
| Throttle | `throttle`: stall `t=3..15s`, detach `t=5s`, `0.5x` read `t=15..35s`. |
| Wedge | `zero_read_wedge`: `0 B/s` from `t=3s`, detach `t=5..15s`. |
| Stall | `stall_reattach`: `0 B/s` at `t=3s`, detach `t=5s`, 12 s speech, reattach `t=17s`, drain. |

The next two tables compare stock `v4.3.20` with that version plus the minimal patch `01`, the first version of the pull request.

Latencies: time to handle the detach and time to `/audio-input/<vm>=0`.

| Scenario | Stock | With the minimal patch |
|---|---|---|
| Normal | 0.0001 s; 0.0011 s | 0.0001 s; 0.0009 s |
| Throttle | never; never | 0.0002 s; 0.0012 s |
| Wedge | never; never | 0.0002 s; 0.0011 s |
| Stall | never; never | 0.0003 s; 0.0009 s |

Each cell shows whether PipeWire was capturing 3 s after detach and how many unauthorized frames arrived after detach.

| Scenario | Stock | With the minimal patch |
|---|---|---|
| Normal | `False`; 0 (0.00 s) | `False`; 0 (0.00 s) |
| Throttle | `True`; 348,083 (7.89 s) | `False`; 0 (0.00 s) |
| Wedge | `True`; 0 while wedged, PipeWire mic stays live | `False`; 0 (0.00 s), and it ends the stream at once |
| Stall | `True`; 503,125 (11.41 s from the detached interval) | `False`; 0 (0.00 s) |

The full patch also fixes availability and memory-safety problems. These are the results on `pipewire-pulse` 1.2.8. "Stock" is `v4.3.20` again, and "patched" adds [`02-qubes-gui-daemon-pacat-all-fixes.diff`][patch02].

- `cmd_flood` sends 2,000,000 `UNCORK` commands on port 4714 and measures RSS without ASan. Stock: 5,648 -> 1,099,368 kB (+1.07 GiB, 560.0 B/cmd). Patched: 5,636 -> 5,696 kB (+60 kB, 0.03 B/cmd).
- `cmd_flood_alt` sends 2,000,000 `START/STOP/CORK/UNCORK` commands. Stock timed out at 90 s with `rc=124`. Patched: 5,580 -> 5,684 kB (+104 kB, 0.05 B/cmd).
- `rapid_attach_detach` runs under ASan + UBSan. Stock ends in `SIGABRT` from `pa_stream_disconnect(NULL)`. Patched passes with `rc=0` and 0 leaks, and the minimal patch `01` fixes this too.
- The full suite of 10 scenarios runs under ASan + UBSan + LSan with 31 connections. Stock: 1 `SIGABRT` + `pa_operation` leaks. Patched: 10/10 pass, 0 ASan/UBSan errors, 0 bytes leaked.

## The fix

### The pull request, revised on 16 December 2026

[`qubes-gui-daemon#198`][pr198] now has one commit, "pulse: wait for record vchan space in the main loop". It replaces the first version of the pull request, the minimal fix below. `pacat-simple-vchan` now waits for space in the record vchan in its main loop, not inside a vchan write, so it still sees a detach while the qube doesn't read. Meanwhile the recorded audio stays queued in the recording stream, up to the `maxlength` of that stream.

The [record of the revision][proof198r] tested it on bare-metal Qubes OS 4.3.2, with RPMs built from `main`, from the revision and from `main` again. It also lists the checks of normal use and what the runs didn't cover. With the revision no audio played after the detach reached the qube, and the stream was disconnected within 30 ms of the detach. On `main` a qube that read slowly got all 5 seconds of audio played after the detach.

### The minimal fix, the first version of the pull request

[`01-qubes-gui-daemon-pacat-mic-detach.diff`][patch01] was the change of [`qubes-gui-daemon#198`][pr198] until 16 December 2026. It does this:

- It switches the vchans `play_ctrl` and `rec_ctrl` to non-blocking mode. The call for that is `libvchan_client_init_async_finish(..., false)`.
- It tracks partial record writes in `rec_buffer_offset` and no longer blocks the GLib main loop. The offset survives across `WRITE_NOTIFY` / `G_IO_OUT` wakeups.
- It keeps unwritten audio queued in `pa_stream`, up to 512 KiB in the default `-b` mode. So normal playback and capture do not drop samples as `-n` did in [qubes-issues#8887][i8887].
- It polls `check_control_socket()` across callbacks.
- It treats `-ENOENT` from QubesDB as `0`, which fails closed.
- It refreshes `new_rec_allowed = u->rec_allowed` in `connect_disconnect_rec_stream_locked()`. That closes a crash race between asynchronous attach and detach.
- It corks, flushes, clears the read callback and disconnects `rec_stream` immediately on detach. It drops any unsent pre-detach fragment.

### The full fix

[`02-qubes-gui-daemon-pacat-all-fixes.diff`][patch02] contains the minimal fix and adds more:

- cork and QubesDB request coalescing in `vchan_rec_callback()`
- `pa_operation_unref()` cleanup
- stale-stream guards in `playback_stream_drain_cb()` and `stream_drain_complete()`
- reconnect event cleanup
- `pidfile_path` cleanup

The full fix also stops the RSS growth of +1.07 GiB under a command flood on port 4714, and it ignores drain callbacks of stale streams.

## References

- Live runs of the first series: [Trace 57][trace57]
- Live runs of the second series: [proof notes of the first version of the pull request][proof198]
- Live runs of the revised pull request: [record of the revision][proof198r]
- Minimal patch: [`01-qubes-gui-daemon-pacat-mic-detach.diff`][patch01]
- Full patch: [`02-qubes-gui-daemon-pacat-all-fixes.diff`][patch02]
- Audio qube configuration: [`docs/community-forum-audio-qube-policy-audit.md`][audioaudit]

[issue]: https://github.com/QubesOS/qubes-issues/issues/11368
[pr198]: https://github.com/QubesOS/qubes-gui-daemon/pull/198
[i8887]: https://github.com/QubesOS/qubes-issues/issues/8887
[pr198c]: https://github.com/QubesOS/qubes-gui-daemon/pull/198#issuecomment-7706639237
[trace57]: ../../traces/57-baremetal-pacat-simple-vchan-mic-detach-eavesdropping-pre-and-post.txt
[proof198]: ../../proofs/QubesOS__qubes-gui-daemon__198/README.md
[proof198r]: ../../proofs/QubesOS__qubes-gui-daemon__198-revision/README.md
[patch01]: ../../patches/verified/baremetal-and-community-20261211/01-qubes-gui-daemon-pacat-mic-detach.diff
[patch02]: ../../patches/verified/baremetal-and-community-20261211/02-qubes-gui-daemon-pacat-all-fixes.diff
[audioaudit]: ../../docs/community-forum-audio-qube-policy-audit.md

Models used: text by Claude Fable 5.2, with edits by Claude Opus 5.5. The [proof notes][proof198] of the second series name the models that ran its tests, wrote the notes and reviewed them. This repository does not record which models found the issue, ran the first series and wrote the first patch. The [record of the revision][proof198r] names the models that wrote and tested the revised commit. GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed the text.
