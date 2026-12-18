# Qube audio silent after idle until the dom0 mixer opens: not reproduced without the user's HDA card

A user reports that on Qubes OS 4.3 with an Intel HD Audio card (HDA Intel PCH Analog Stereo), qube audio sometimes stays silent after a pause until they open the audio mixer in dom0. This page records two attempts to reproduce it without that hardware, and neither did. The sound came back after every pause: in 18 runs with a loopback sound card, and in 2 runs with an emulated Intel HD Audio card. The emulated codec has no power states of its own, so neither setup could show a fault in the card's power saving. That part is still the most likely place for the fault.

## Setup with a loopback card

The runs used a bare-metal Qubes OS 4.3.2 machine with an Intel Xeon E-2386G, Xen 4.19.6 and dom0 kernel 6.18.66-2.qubes.fc41. KSM was off in dom0, so memory merging played no part in the timing. The dom0 packages were stock: pipewire 1.2.8, wireplumber 0.5.11, qubes-audio-daemon 4.3.20 and pavucontrol 6.1. Exact versions are in `logs/environment.txt`.

The machine has no sound card, so dom0 got the ALSA loopback driver (`snd-aloop`) as its card. PipeWire used it like any ALSA card, including suspending it after 5 seconds of silence. A meter outside PipeWire (`scripts/meter.py`) read what reached the other end of the loopback, in quarter-second windows. The test qubes came from the Fedora 44 template with PipeWire 1.6.12 and the Debian 13 template with PipeWire 1.4.2. Both had pipewire-qubes 4.3.21 and no network.

## Results with the loopback card

Each run played a sound, waited, then played again. The table counts the quarter-second windows in which the second sound reached the card. A missing window is the first or last one of a sound.

| Pattern | Runs and gaps | Second sound |
|---|---|---|
| New sound after silence, Fedora qube | 7: 0.3, 1, 3, 6, 20, 60 and 300 s | all played, lowest 16 of 17 windows |
| One open stream paused and resumed, as a browser does | 3: 2, 10 and 60 s | 20 of 20 each |
| Debian 13 qube | 2: 20 and 60 s | 24 of 25 each |
| Two qubes taking turns | 2: 20 and 60 s | 24 of 26, 24 of 25 |
| PipeWire null sink instead of the ALSA card | 1: 20 s | 25 of 25 |
| Qube paused with `qvm-pause` for 20 s during playback | 1 | 32 of 32 |
| With the no-suspend rule below, then without it | 2: 30 and 20 s | 23 of 25, 24 of 25 |

Across the 5-minute pause the states were as expected (`logs/s8-idle300/`). The qube's stream stayed corked and the sink was suspended within 30 seconds. On the next sound, pacat-simple-vchan logged `Stream uncork` and `Stream started`, and the sink resumed.

Each action below started from the idle state, with the stream corked and the card suspended (`logs/w2-wake/wake.txt`).

| Action | Card playback | Card input |
|---|---|---|
| `pactl list` or `pactl subscribe` | stays suspended | stays suspended |
| Recording the playback side's monitor | runs | stays suspended |
| Recording from the card's input | stays suspended | runs |
| `pactl suspend-sink 0` | stays suspended | stays suspended |
| pavucontrol, Playback or Output Devices tab | runs | runs, and drives the graph |

So the mixer is the only one of these that starts both halves of the card at once. The same shows in [qubes-issues#8194](https://github.com/QubesOS/qubes-issues/issues/8194): opening the mixer there printed `Stream device alsa_input... resumed`. Opening pavucontrol during playback didn't interrupt the sound (33 of 33 windows, `logs/m1-mixer-healthy/`).

## Emulated Intel HD Audio card

This run used a throwaway virtual Qubes OS 4.3.2 machine in KVM, with QEMU 8.2.2's Intel HD Audio controller (ICH9) and its `hda-duplex` codec. dom0 drove it with the same driver as real hardware, `snd_hda_intel` and the generic codec driver, on kernel 6.18.51 with the default `power_save=1`. The dom0 audio packages were the R4.3.2 release versions: pipewire 1.2.8, wireplumber 0.5.11 and qubes-audio-daemon 4.3.18. The test qube came from the Fedora 44 template with PipeWire 1.6.8 and pipewire-qubes 4.3.21. KSM was off on the host and in dom0 (`logs-hda/dom0/logs/environment-hda.txt`).

QEMU wrote the codec output to a WAV file on the host (HMP `wavcapture`), and `scripts-hda/wavmeter.py` read it in quarter-second windows. A QEMU trace event (`hda_audio_running`) logged when the codec's output stream started and stopped.

The emulated codec has no power states. QEMU advertises none for its audio function and answers every power-state command with 0, which reads as set to D0 and actually in D0 ([hda-codec.c](https://gitlab.com/qemu-project/qemu/-/blob/v8.2.2/hw/audio/hda-codec.c#L653-658)). The driver still ran its power saving. About 1.4 seconds after the card closed, it sent the codec to D3 and read the state back 250 times, and every answer was D0 (`logs-hda/dom0/logs/power-check/trace-idle.decoded.txt`). So this run covers everything up to the codec, but not what a real codec does when it powers down.

| Run | Gap | Second sound, windows with sound |
|---|---|---|
| `h1-idle20` | 20 s | 24 of 25 |
| `h2-idle60` | 60 s | 24 of 26 |

In both runs the qube's stream corked when the sound ended, and the card closed about 5 seconds later. The driver then powered the codec down, and it stayed down for the rest of the gap. On the next sound, pacat-simple-vchan logged `Stream uncork` and the card opened again. The sound reached the WAV file within 0.6 seconds of the play command (`logs-hda/h1-idle20/`, `logs-hda/h2-idle60/`).

Each action below started from the idle state, with the card closed and the codec powered down (`logs-hda/dom0/logs/h3-wake/wake.txt`).

| Action | Card playback | Card input | Codec |
|---|---|---|---|
| `pactl list`, `pactl subscribe` or `pactl suspend-sink 0` | closed | closed | stays down |
| Recording the playback side's monitor | runs | closed | powers up |
| `arecord -D pipewire` | closed | runs | powers up |
| `amixer -c 0 set Master toggle`, twice | closed | closed | stays down |
| pavucontrol, Playback or Output Devices tab | runs | runs | powers up |

Reading the codec file in `/proc/asound` powers the codec up on any HDA card, because the kernel takes a power reference before it prints the codec state ([proc.c](https://github.com/torvalds/linux/blob/v6.18/sound/hda/common/proc.c#L784)). Here the codec went from suspended to active when that file was read (`logs-hda/dom0/logs/power-check/procread.log`). The user's diagnostic first read that file to save the state, so it now reads the runtime power state from sysfs instead, which leaves the codec alone (`logs-hda/dom0/logs/diag-check/states.log`).

## Workarounds checked

This WirePlumber rule, in `~/.config/wireplumber/wireplumber.conf.d/51-no-suspend.conf` in dom0, keeps the card from suspending:

```
monitor.alsa.rules = [
  {
    matches = [ { node.name = "~alsa_output.*" } ]
    actions = { update-props = { session.suspend-timeout-seconds = 0 } }
  }
]
```

With the rule, 15 seconds after a sound the card's playback device was still open, on both setups, and the emulated codec stayed powered. Without it, the device was closed (`logs/workaround.txt`, `logs-hda/dom0/logs/workaround/workaround.txt`). Sound after a 30-second pause still played with the rule.

The second workaround turns off the HDA driver's power saving with `power_save=0`. On the emulated card the codec then stayed powered after the card closed, and it powered down again once `power_save` was back to 1. Whether either workaround cures the user's case is unknown until it runs on their hardware.

## Not covered

The user's own codec and its power states weren't tested, because the emulated codec never leaves D0. The controller's own power saving wasn't tested either. The emulated ICH9 controller gets none from the driver, while Intel PCH controllers from Haswell on do ([intel.c](https://github.com/torvalds/linux/blob/v6.18/sound/hda/controllers/intel.c#L253-L268)). The emulated run used the R4.3.2 release packages, which are a little older than the updated ones on the bare-metal machine.

Three loopback runs are excluded, and their logs are kept. In `s1-idle20` the meter stopped before the first sound because its capture format didn't match PipeWire's. In `s13-nosuspend-idle30` and `s14-undo-idle20` the meter held the loopback device while WirePlumber restarted. WirePlumber then didn't recreate the card, and every stream fell back to the dummy output. The repeated runs `s13b` and `s14b` stopped the meter around each restart.

The virtual machine was a copy-on-write overlay over an R4.3.2 install image that had skipped initial setup. Two settings were changed in the overlay before the runs. The dom0 hostname was set back to `dom0`, which qvm-start-daemon needs to start the audio daemon of a qube, and `default_kernel` was set, which installing a template needs. dom0 has no `pw-dump` or `pactl`, so the state sampler used copies unpacked from Fedora 41's pipewire-utils and pulseaudio-utils without installing them. The lab's host names and paths are replaced in the published copies.

## Files

For the loopback card, `logs/run.log` lists every run in order. Each run has its own folder under `logs/`, with the meter windows, the daemon's messages, the node and stream states at each step, and one state line per second. The scripts are in `scripts/`, and `logs/environment.txt` names each test qube's template.

For the emulated card, each run has a folder under `logs-hda/` with the meter windows, the QEMU codec trace, the messages of the audio daemon and the states. The codec check, the wake probe, the workaround check and the diagnostic check are under `logs-hda/dom0/logs/`, and the scripts are in `scripts-hda/`. The WAV file itself isn't kept. Its checksum is in `logs-hda/hda-out.wav.sha256`.

Models used: Claude Opus 5.5 ran both labs, wrote the scripts and the analysis, and wrote this page. Nothing here is submitted, so no model of another family reviewed it.

Written with AI assistance: an AI agent ran every test and wrote this page, and no person checked the results by hand.
