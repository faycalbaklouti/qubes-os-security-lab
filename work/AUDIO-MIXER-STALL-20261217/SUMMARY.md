# AUDIO-MIXER-STALL-20261217 summary

STATUS: blocked. The stall did not reproduce, so there is no fix, no PR and no issue to queue. It needs the user's own machine (diagnostic in `USER-NOTE.md`) or an emulated-HDA lab, and aws3, aws4 and e2e1 have not answered SSH since my first check at 00:21 UTC.

## The result in plain words

The user's qube audio goes silent after a pause and comes back when they open the audio mixer in dom0; their card is an Intel HDA (HDA Intel PCH Analog Stereo). I tried to reproduce it on bare-metal Qubes OS 4.3.2 (perf2bm, KSM off) with stock dom0 packages and a loopback sound card, because no lab host has HD Audio hardware. In 18 runs the sound came back after every pause: gaps from 0.3 s to 5 minutes, new clients and a browser-style paused stream, Fedora 44 and Debian 13 qubes, two qubes taking turns, a PipeWire null sink instead of the ALSA card, and a qube paused with `qvm-pause`. The Qubes parts of the path, pacat-simple-vchan in dom0 and the PipeWire module in the qube, did the cork, drain and uncork steps correctly every time, and the card resumed from suspend for the next sound.

So the cause is not pinned. The evidence points at the part the lab couldn't test, the HDA card in dom0:

- Opening pavucontrol is the only action that starts both the card's playback side and its input side at once, and the input side then drives the graph. A plain monitor capture starts only the playback side, `pactl list` and `pactl subscribe` start nothing, and `pactl suspend-sink 0` does nothing to a sink WirePlumber suspended (`w2-wake/wake.txt`). On HDA hardware the input side also wakes the codec, which fits "opening the mixer fixes it".
- The dom0 kernel builds with `CONFIG_SND_HDA_POWER_SAVE_DEFAULT=1` and dom0 overrides nothing, so the codec powers down about a second after PipeWire suspends the idle sink (5 s).
- The earlier Qubes reports of "audio stops until the mixer is open" (qubes-issues#8040, #8194) were closed against #7634, a dom0 kernel problem ("an issue like this with 5.17.x-6.1.1 kernels", marmarek), and #8194's log shows the mixer waking the card's input device, as in the lab.

This is an inference from what the mixer changes, not an observed failure. Nothing here shows a bug in qubes-gui-daemon or qubes-gui-agent-linux.

## Workaround for the user

`USER-NOTE.md` has it with exact commands, the undo, and a short diagnostic for the next time it happens. The workaround is a WirePlumber drop-in in dom0 that keeps the card from suspending (`session.suspend-timeout-seconds = 0` for `alsa_output.*` nodes). In the lab, 15 s after a sound the card's playback device stayed open and `RUNNING` with the rule and was `closed` without it, and sound after a 30 s pause still played with it (`workaround.txt`, `s13b`, `s14b`). Whether it cures the user's case is unknown until it runs on their HDA card. A second option, `snd_hda_intel` `power_save=0`, is in the note marked untested.

The diagnostic tells which part fails: whether a dom0 sound plays while the qube is silent, whether starting the card's input brings it back, and whether toggling the card's Master control does. Each answer points at a different owner (table in the note), and only with one of those answers is a code fix possible.

## Results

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

A missing window is the first or last quarter second of a sound. Excluded and kept in the logs: s1-idle20 (meter stopped by a format mismatch), s13 and s14 (the meter held the loopback device during a WirePlumber restart, so no card came back and all streams went to the dummy output; rerun as s13b and s14b with the meter stopped).

## Duplicate check

No issue or PR covers this (`logs/dup-check.log`): not ours (gui-daemon#198 and #200, core-admin-client#544, qubes-issues#11368 are other audio bugs), not qubes-issues (closest #8194, #8040, #7634, #10616), not the gui-daemon or gui-agent-linux PRs, and no PipeWire or WirePlumber report of this symptom. No newer package fixes it that I could find. Wider user reports, with the limits of the search (Reddit blocked, no web search engine), are in `logs/user-reports.md`.

## What was not done, and why

- Fix, tests, package build, end-to-end proof, shape review, council, PR text, issue text, queue items: not done. The user's rule for this lane is "a fix that works is the goal, not a theory", and the claim bar needs a reproduced failure. A Qubes-side default such as disabling suspend in dom0 would trade dom0 power and wakeups for an unproven theory.
- Emulated-HDA test (resume note 3b): not done. The lab host has no Qubes disk image and its `/srv/e2e/scripts` is empty; aws3, aws4 and e2e1 time out on SSH, and so do the standing nested labs behind them. A persistent monitor re-checks every 10 minutes. When a host answers, the plan is a throwaway nested Qubes OS 4.3.2 VM with `-device ich9-intel-hda -device hda-duplex,audiodev=snd0 -audiodev wav,...` and the same harness, measuring the WAV output and the codec power state across the pause. It can only test the generic HDA driver path, not the user's Realtek-type codec.
- Root cause: narrowed to the dom0 sound card path, not pinned.

## Lab hygiene

perf2bm (boot_id e9a577f1-113b-43c8-89f9-a1968ce39ff8): lock taken 2026-12-17 23:58 UTC by attempt 1, released 2026-12-18 00:54 UTC. The test qubes e2e-audio-a, -b and -d are removed, snd-aloop is unloaded, and the WirePlumber drop-in is gone together with the `~/.config/wireplumber` directory I created. `rpm -V` is clean for qubes-audio-daemon, qubes-gui-daemon, pipewire, pipewire-pulseaudio, wireplumber and pavucontrol; no package was swapped. dom0 is back on its dummy output as before. SWAP.log has START, NOTE and END lines. One harness bug showed at release: the `sleep` that flock started kept the lock after the flock process was killed, so I stopped it by PID after checking its file descriptor; `scripts/teardown.sh` now stops it too.

## Proof for publish

`proof-for-publish/QubesOS__qubes-issues__audio-silent-after-idle/`: README (written by Claude Opus 5.5), raw logs of every run and the scripts. It records a negative result, so publishing it is the judge's call; nothing links to it yet. No file name matches the tracker's `.gitignore` (checked with `git check-ignore`).

## Style-check answers

- `USER-NOTE.md` (`--kind comment`): 0 failures. WARN headings: kept, because the note is a how-to for the user with three parts, not a GitHub comment.
- Proof README (`--kind issue`): 0 failures. WARN models-line: the per-step model list is on the proof page, and this README is that page.

## Models record

| Step | Model |
|---|---|
| Duplicate and user-report search, attempt 1 and this attempt | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, max reasoning) |
| Lab harness (meter, scenarios, probes), all runs and teardown | Claude Opus 5.5 |
| Source reading of pacat-simple-vchan, the qube PipeWire module and pipewire-pulse 1.2.8, and the analysis | Claude Opus 5.5 |
| USER-NOTE.md, proof README, dup-check.log, user-reports.md, this summary | Claude Opus 5.5 |
| Review by another model family | none: no code or text is submitted |

All three attempts ran on Claude Opus 5.5 (Fable 5.2 was unavailable at start each time, `family.note`); the transcripts show no refusal fallback.

## Files in this lane dir

`USER-NOTE.md`, `NOTES.md`, `logs/dup-check.log`, `logs/user-reports.md`, `logs/search/` (raw search output), `logs/lab/` (copy of the raw lab logs), `scripts/`, `proof-for-publish/QubesOS__qubes-issues__audio-silent-after-idle/`, `STATUS`.
