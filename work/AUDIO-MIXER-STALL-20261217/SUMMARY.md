# AUDIO-MIXER-STALL-20261217 summary

STATUS: blocked. The stall didn't reproduce, so there is no fix, no PR and no issue to queue. The emulated-HDA run the orchestrator asked for is done, but it can't settle the question, because QEMU's emulated codec has no power states. Only the user's diagnostic on their HDA Intel PCH machine (`USER-NOTE.md`) can show which part fails.

## The result in plain words

The user's qube audio goes silent after a pause and comes back when they open the audio mixer in dom0; their card is an Intel HDA (HDA Intel PCH Analog Stereo). Two labs tried to reproduce it, and in both the sound came back after every pause:

- Attempt 3: bare-metal Qubes OS 4.3.2 (perf2bm, KSM off) with a loopback sound card, 18 runs with gaps from 0.3 s to 5 minutes.
- This attempt: a throwaway nested Qubes OS 4.3.2 VM on the main lab host with QEMU's emulated Intel HDA card, driven by the real `snd_hda_intel` driver, 2 runs with gaps of 20 and 60 s.

The Qubes parts of the path, pacat-simple-vchan in dom0 and the PipeWire module in the qube, did the cork, drain and uncork steps correctly every time, and the card resumed. So the cause is still not pinned, and nothing points at qubes-gui-daemon or qubes-gui-agent-linux. The part that neither lab could test is what a real HDA codec (and a PCH controller) does when it powers down. That stays the most likely place, for three reasons:

- Opening pavucontrol is the only action that opens both the card's playback and capture sides at once. On the emulated card it also powered the codec up (any open PCM does that in the driver).
- WirePlumber closes the card 5 s after the last sound, and the dom0 kernel then powers the codec down about a second later (`power_save=1` by default). Intel PCH controllers from Haswell on can also power down the controller, which the emulated ICH9 controller can't.
- The earlier Qubes reports of "audio stops until the mixer is open" (qubes-issues#8040, #8194) were closed against #7634, a dom0 kernel problem.

This is an inference from what the mixer changes, not an observed failure.

## Emulated Intel HDA run (18 Dec, 01:14 to 01:39 UTC)

Where: a throwaway nested VM on the main lab host (`ssh aws`; KVM, QEMU 8.2.2, 8 vCPU, 16 GiB; KSM off on the host, `ksm_run=0`, and in dom0). Its disk was a copy-on-write overlay over the amd1bm R4.3.2 install image, which stayed read-only (its mtime is unchanged, `logs/lab-hda/teardown.log`). QEMU emulated an ICH9 HDA controller with the `hda-duplex` codec. The `none` audio backend gave the codec a working input side, HMP `wavcapture` wrote its output to a WAV file on the host, and `wavmeter.py` measured it every 0.25 s. QEMU's `hda_audio_running` trace logged when the codec's output stream ran. dom0 had kernel 6.18.51-1.qubes.fc41, Xen 4.19.5-2, pipewire 1.2.8, wireplumber 0.5.11, qubes-audio-daemon and qubes-gui-daemon 4.3.18 (the R4.3.2 ISO versions, older than perf2bm's updated 4.3.20 and 6.18.66). The qube came from the ISO's fedora-44-xfce template: pipewire 1.6.8, wireplumber 0.5.14, pipewire-qubes 4.3.21.

Codec power states (resume note, item 2): the emulated codec never leaves D0. QEMU 8.2.2 advertises no power states for the audio function (`AC_PAR_POWER_STATE = 0`, hda-codec-common.h line 276) and answers `SET_POWER_STATE` and `GET_POWER_STATE` with 0 (hda-codec.c lines 653-658). The driver's runtime PM still ran: 1.36 s after the playback PCM closed it sent the AFG `SET_POWER_STATE D3`, then polled `GET_POWER_STATE` 250 times, and every answer was `0x00000000`, setting D0 and actual D0 (`logs/lab-hda/dom0/logs/power-check/`). `/proc/asound/card0/codec#0` shows `Power states:` empty and `Power: setting=D0, actual=D0`. The controller's runtime PM stayed `on`, because the driver gives ICH-class controllers none (kernel v6.18 `sound/hda/controllers/intel.c` line 253; PCH from Haswell on has it, line 267). So this run can't reproduce a power-state fault, and its clean result proves nothing about the user's card.

The user's case (item 3), run anyway because it exercises the HDA driver path that the loopback card skipped:

| Run | Gap | First sound | Second sound |
|---|---|---|---|
| h1-idle20 | 20 s | 23 of 25 windows | 24 of 25 windows |
| h2-idle60 | 60 s | 24 of 26 windows | 24 of 26 windows |

Across each gap the qube's stream corked, the card closed about 5 s after the sound, and the codec runtime-suspended about a second later and stayed suspended. On the second sound pacat-simple-vchan logged `Stream uncork`, the card opened, the codec powered up, and sound reached the WAV within 0.6 s of the play command.

What each action does from the idle state, on the HDA driver (`logs/lab-hda/dom0/logs/h3-wake/wake.txt`):

| Action | Playback PCM | Capture PCM | Codec |
|---|---|---|---|
| `pactl list`, `pactl subscribe`, `pactl suspend-sink 0` | closed | closed | suspended |
| Sink monitor capture (`pw-record`) | running | closed | powers up |
| `arecord -D pipewire` (user note step 2) | closed | running | powers up |
| `amixer -c 0 set Master toggle`, twice (step 3) | closed | closed | suspended |
| pavucontrol, Playback or Output Devices tab | running | running | powers up |

Workarounds (`logs/lab-hda/dom0/logs/workaround/workaround.txt`), 15 s after a sound: with the WirePlumber rule the playback PCM stayed open and the codec powered; without it both were closed and suspended. With `power_save=0` the codec stayed powered with the PCM closed, and it suspended again once `power_save` was back to 1. All four sounds reached the card (101 sound windows for four 6 s tones).

The user note's diagnostic (item 3): steps 1, 2 and 3 run as written on a stock R4.3.2 dom0 (`pipewire-alsa` is installed, `Front_Center.wav` exists, the card's `Master` control exists). But its state-saving block read `/proc/asound/card*/codec#*`, which powers the codec up on any HDA card: kernel v6.18 `print_codec_info()` takes a power reference (`sound/hda/common/proc.c` line 784) before it prints the AFG state, so it also always printed D0. In the lab that block took the codec from suspended to active, and a corrected block that reads `/sys/.../power/runtime_status` left it suspended (`logs/lab-hda/dom0/logs/diag-check/states.log`). `USER-NOTE.md` now uses the corrected block and says not to read the codec files first.

## What changed in USER-NOTE.md

The state-saving block reads the codec's and the controller's runtime-PM state from sysfs instead of the codec's proc file, with one sentence on why. The workaround check prints `state: RUNNING` or `closed` (the old `grep state` printed nothing for a closed device). The `power_save=0` line says what the emulated card showed. The intro mentions the emulated run. The workaround itself and steps 1 to 3 are unchanged.

## Workaround for the user

`USER-NOTE.md` has it with exact commands, the undo, and the diagnostic for the next time it happens. The workaround is a WirePlumber drop-in in dom0 that keeps the card from suspending (`session.suspend-timeout-seconds = 0` for `alsa_output.*` nodes). On both labs, 15 s after a sound the card's playback device stayed open with the rule and was closed without it, and sound after a 30 s pause still played with it. A second option, `snd_hda_intel` `power_save=0`, kept the emulated codec powered. Whether either cures the user's case is unknown until it runs on their card.

## Results of attempt 3 (loopback card)

| Run | Gap | Second sound, windows with sound |
|---|---|---|
| s4-gap0.3, gap1, gap3, gap6 (paplay, Fedora) | 0.3, 1, 3, 6 s | 17/17, 16/17, 16/17, 16/17 |
| s2-idle20, s3-idle60, s8-idle300 (paplay, Fedora) | 20, 60, 300 s | 24/25 each |
| g1-pause2, pause10, pause60 (GStreamer stream paused and resumed) | 2, 10, 60 s | 20/20 each |
| s9-deb-idle20, s10-deb-idle60 (Debian 13) | 20, 60 s | 24/25 each |
| s11-ab-idle20, s12-da-idle60 (second sound from another qube) | 20, 60 s | 24/26, 24/25 |
| n1-null-idle20 (null sink, passive capture) | 20 s | 25/25 |
| p1-qvm-pause (qube paused during playback) | 20 s | 32/32 |
| s13b-nosuspend-idle30, s14b-undo-idle20 (rule on, rule off) | 30, 20 s | 23/25, 24/25 |
| m1-mixer-healthy (pavucontrol opened during playback) | none | 33/33 while open |

Excluded and kept in the logs: s1-idle20 (meter stopped by a format mismatch), s13 and s14 (the meter held the loopback device during a WirePlumber restart; rerun as s13b and s14b).

## Duplicate check

No issue or PR covers this (`logs/dup-check.log`): not ours (gui-daemon#198 and #200, core-admin-client#544, qubes-issues#11368 are other audio bugs), not qubes-issues (closest #8194, #8040, #7634, #10616), not the gui-daemon or gui-agent-linux PRs, and no PipeWire or WirePlumber report of this symptom. Wider user reports, with the limits of that search, are in `logs/user-reports.md`.

## What was not done, and why

- Fix, tests, package build, end-to-end proof, shape review, council, PR text, issue text, queue items: not done. The failure never reproduced, and the claim bar and the user's own rule for this lane ("a fix that works is the goal, not a theory") need one. A Qubes-side default such as disabling suspend in dom0 would trade dom0 power and wakeups for an unproven theory.
- A power-state fault on HDA hardware: not testable without the user's card, because QEMU's codec ignores power states and its ICH9 controller has no runtime PM.

## Follow-ups for other lanes (lab infrastructure, not public)

- The amd1bm install image (`/srv/qubes-lab/runs/amd1bm/install/vm/qubes-bm.raw`) sets dom0's hostname to `amd1bm`. qvm-start-daemon then fails at login with `KeyError: 'amd1bm'`, so qubes get no GUI or audio daemon. It also skipped initial setup, so `default_kernel` is unset and `qvm-template install` crashes qubesd at post-install (`AttributeError: property 'default_kernel' have no default`). If the amd1bm bare-metal host runs this image, both apply there; the fixes are `hostnamectl set-hostname dom0` plus a re-login, and `qubes-prefs default_kernel <version>`. I changed both only in my throwaway overlay.
- QEMU's `wav` audio backend has no input side; `none` plus HMP `wavcapture` records the output and keeps the codec's input working.

## Lab hygiene

This attempt: the nested VM ran from 01:14:19 to about 01:39 UTC on the main lab host. Its test qube was removed, the VM was powered off, and its directory (overlay, firmware variables, the 27.7 MB WAV, the throwaway SSH key and the two downloaded tool RPMs) was deleted; port 22617 is free. The base image was never written. No other host was touched, and no package was installed outside the overlay. The WAV's checksum is in `logs/lab-hda/hda-out.wav.sha256`.

Attempt 3 (perf2bm, boot_id e9a577f1-113b-43c8-89f9-a1968ce39ff8): lock taken 2026-12-17 23:58 UTC, released 2026-12-18 00:54 UTC; test qubes removed, snd-aloop unloaded, WirePlumber drop-in gone, `rpm -V` clean for the audio packages, no package swapped; SWAP.log has START, NOTE and END lines.

## Proof for publish

`proof-for-publish/QubesOS__qubes-issues__audio-silent-after-idle/`: README (written by Claude Opus 5.5), the raw logs and scripts of both labs (`logs/`, `scripts/`, `logs-hda/`, `scripts-hda/`). It records a negative result, so publishing it is the judge's call; nothing links to it yet. The published copies have the lab host's name, its private-IP hostname and the base image path replaced; the nested dom0's serial log is left out because it names the lab image. No file name matches the tracker's `.gitignore` (checked with `git check-ignore`; the `.log` hits are `!` re-include rules).

## Style-check answers

- `USER-NOTE.md` (`--kind comment`): 0 failures. WARN headings: kept, because the note is a how-to for the user with three parts, not a GitHub comment. A semicolon warning in the disclosure line was fixed.
- Proof README (`--kind issue`, checked without `--title` as in attempt 3, because its heading is not an issue title): 0 failures. WARN models-line: the per-step model list is on the proof page, and this README is that page. Four possessive warnings and one semicolon warning were fixed.

## Models record

| Step | Model |
|---|---|
| Duplicate and user-report search (attempts 1 and 3) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, max reasoning) |
| Loopback lab harness, all runs and teardown (attempt 3) | Claude Opus 5.5 |
| Emulated-HDA lab: boot, harness, runs, trace decoding, teardown (this attempt) | Claude Opus 5.5 |
| Source reading (pacat-simple-vchan, the qube PipeWire module, pipewire-pulse 1.2.8, QEMU 8.2.2 hda-codec, kernel v6.18 HDA proc and controller code) and the analysis | Claude Opus 5.5 |
| USER-NOTE.md, proof README, dup-check.log, user-reports.md, this summary | Claude Opus 5.5 |
| Review by another model family | none: no code or text is submitted |

Every attempt ran on Claude Opus 5.5 (Fable 5.2 was unavailable at start each time, `family.note`); the transcripts show no refusal fallback.

## Files in this lane dir

`USER-NOTE.md`, `NOTES.md`, `logs/dup-check.log`, `logs/user-reports.md`, `logs/search/`, `logs/lab/` (loopback runs), `logs/lab-hda/` (emulated-HDA runs), `scripts/`, `scripts/hda/`, `proof-for-publish/QubesOS__qubes-issues__audio-silent-after-idle/`, `STATUS`.
