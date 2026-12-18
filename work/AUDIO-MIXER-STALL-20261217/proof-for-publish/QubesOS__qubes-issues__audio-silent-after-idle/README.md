# Qube audio silent after idle until the dom0 mixer opens: not reproduced without HDA hardware

A user reports that on Qubes OS 4.3 with an Intel HD Audio card (HDA Intel PCH Analog Stereo), qube audio sometimes stays silent after a pause until they open the audio mixer in dom0. This page records an attempt to reproduce it on a machine without that hardware. It didn't reproduce: in 18 runs the sound came back after every pause. The results point away from Qubes' audio daemons and toward the sound card path in dom0.

## Setup

The runs used a bare-metal Qubes OS 4.3.2 machine with an Intel Xeon E-2386G, Xen 4.19.6 and dom0 kernel 6.18.66-2.qubes.fc41. KSM was off in dom0, so memory merging played no part in the timing. The dom0 packages were stock: pipewire 1.2.8, wireplumber 0.5.11, qubes-audio-daemon 4.3.20 and pavucontrol 6.1. Exact versions are in `logs/environment.txt`.

The machine has no sound card, so dom0 got the ALSA loopback driver (`snd-aloop`) as its card. PipeWire used it like any ALSA card, including suspending it after 5 seconds of silence. A meter outside PipeWire (`scripts/meter.py`) read what reached the other end of the loopback, in quarter-second windows. The test qubes came from the Fedora 44 template with PipeWire 1.6.12 and the Debian 13 template with PipeWire 1.4.2. Both had pipewire-qubes 4.3.21 and no network.

## Results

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

## What opening the mixer does

Each action below started from the idle state, with the stream corked and the card suspended (`logs/w2-wake/wake.txt`).

| Action | Card playback | Card input |
|---|---|---|
| `pactl list` or `pactl subscribe` | stays suspended | stays suspended |
| Recording the playback side's monitor | runs | stays suspended |
| Recording from the card's input | stays suspended | runs |
| `pactl suspend-sink 0` | stays suspended | stays suspended |
| pavucontrol, Playback or Output Devices tab | runs | runs, and drives the graph |

So the mixer is the only one of these that starts both halves of the card at once. On an HDA card that probably also wakes the codec through its input side. The same shows in [qubes-issues#8194](https://github.com/QubesOS/qubes-issues/issues/8194): opening the mixer there printed `Stream device alsa_input... resumed`. Opening pavucontrol during playback didn't interrupt the sound (33 of 33 windows, `logs/m1-mixer-healthy/`).

## Workaround checked

This WirePlumber rule, in `~/.config/wireplumber/wireplumber.conf.d/51-no-suspend.conf` in dom0, keeps the card from suspending:

```
monitor.alsa.rules = [
  {
    matches = [ { node.name = "~alsa_output.*" } ]
    actions = { update-props = { session.suspend-timeout-seconds = 0 } }
  }
]
```

With the rule, 15 seconds after a sound the card's playback device was still open and running. Without it, the device was closed (`logs/workaround.txt`). Sound after a 30-second pause still played with the rule. Whether it cures the user's case is unknown until it runs on their hardware.

## Not covered

No Intel HDA hardware was available. So the HDA driver, the codec and its power saving were not exercised, and the dom0 kernel enables that power saving by default (`CONFIG_SND_HDA_POWER_SAVE_DEFAULT=1`). An emulated-HDA test in a nested Qubes OS VM was planned, but the hosts for it didn't answer.

Three runs are excluded, and their logs are kept. In `s1-idle20` the meter stopped before the first sound because its capture format didn't match PipeWire's. In `s13-nosuspend-idle30` and `s14-undo-idle20` the meter held the loopback device while WirePlumber restarted. WirePlumber then didn't recreate the card, and every stream fell back to the dummy output. The repeated runs `s13b` and `s14b` stopped the meter around each restart.

## Files

The file `logs/run.log` lists every run in order. Each run has its own folder under `logs/`, with the meter windows, the daemon's messages, the node and stream states at each step, and one state line per second. The scripts that ran are in `scripts/`, and `logs/environment.txt` names each test qube's template.

Models used: Claude Opus 5.5 ran the lab, wrote the scripts and the analysis, and wrote this page. Nothing here is submitted, so no model of another family reviewed it.

Written with AI assistance: an AI agent ran every test and wrote this page, and no person checked the results by hand.
