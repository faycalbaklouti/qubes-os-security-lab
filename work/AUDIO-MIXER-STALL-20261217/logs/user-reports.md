# User reports of audio stopping until a mixer is opened

Searched 2026-12-17/18 for: no sound after idle until pavucontrol, alsamixer or the volume applet is
opened; HDA Intel PCH; power_save; suspend-on-idle. Sources that answered: the Qubes forum search API,
GitHub's issue search (anonymous, quota nearly used up), the PipeWire and WirePlumber GitLab APIs and
Fedora Bugzilla's REST API. Reddit refuses requests from the lab hosts ("Blocked"), and DuckDuckGo and
Bing returned nothing usable, so Reddit r/Qubes and the Arch forums and wiki are not covered.

No report found describes exactly the user's case (R4.3, PipeWire in dom0, silence after idle that the
dom0 mixer clears). The reports below share parts of it.

| Report | Release, hardware, versions | What happens | What helped |
|---|---|---|---|
| [qubes-issues#8194](https://github.com/QubesOS/qubes-issues/issues/8194) (2023-05) | R4.2, HP EliteBook 1030 (12th gen Intel), Intel SOF `snd_soc_skl_hda_dsp`, PulseAudio in dom0 | Qube audio badly distorted unless the audio mixer is open; a few seconds after closing it the sound breaks again. pacat logs "Stream device alsa_input... resumed" when the mixer opens | Keeping the mixer open. Closed as a duplicate of #7634 |
| [qubes-issues#8040](https://github.com/QubesOS/qubes-issues/issues/8040) (2023-02) | R4.1.1, AMD ThinkPad, PulseAudio, dom0 kernel 6.0.12 | Output and input "randomly" stop, seemingly after new streams (pausing or opening a YouTube video); pavucontrol meters move but nothing is heard | Rarely: changing the port or profile in pavucontrol, restarting PulseAudio; usually a reboot. marmarek: "There was an issue like this with 5.17.x-6.1.1 kernels"; closed as a duplicate of #7634 |
| [Forum: Sound not working after R4.1.1 update](https://forum.qubes-os.org/t/sound-not-working-after-r4-1-1-update/12673) (2022-07) | R4.1.1, Dell Inspiron 5593, Dell Latitude 5420, dom0 kernel 5.17/5.18, PulseAudio | Sound cuts off after a while; one user: "always after an absence from the computer"; the dom0 mixer still shows the streams | Booting the older 5.15 or 5.16 dom0 kernel |
| [qubes-issues#10616](https://github.com/QubesOS/qubes-issues/issues/10616) (2026-01) | R4.3, NovaCustom V54 (certified) | Stutter in all or some qubes; S3 sleep fixes it for an hour or more | Fixed by a dom0 update (labels C: power management, r4.3-host-stable) |
| [Forum: Audio Issues Qubes OS 4.2: Stuttering/Jerkiness](https://forum.qubes-os.org/t/audio-issues-qubes-os-4-2-stuttering-jerkiness/43102) (2026-08) | R4.2, Debian 13 qubes | Stutter; suspending and resuming dom0 fixes it | Points to #10616 |
| [Forum: ThinkPad P51, microphone disabled in BIOS](https://forum.qubes-os.org/t/solved-lenovo-thinkpad-p51-disabling-microphone-in-bios-causes-severe-linux-audio-problems-qubes-os-ubuntu-20-04-24-04/43752) (2026-10) | R4.3.1, Intel PCH, Realtek ALC298, PipeWire 1.2.8, WirePlumber 0.5.11 in dom0 | WirePlumber at 97-99% of a core in dom0, qubes show only a dummy output | Enabling the microphone in the BIOS |
| [pipewire#5437](https://gitlab.freedesktop.org/pipewire/pipewire/-/issues/5437) (2026-08) | Ubuntu 26.04, PipeWire 1.6.2, Intel AVS/SOF HDMI | ALSA sink stuck in an underrun recovery loop, silence for 18 hours | Restarting PipeWire |
| [pipewire#5466](https://gitlab.freedesktop.org/pipewire/pipewire/-/issues/5466) (2026-09) | Arch, PipeWire 1.6.8, Intel SOF, Realtek ALC245 with CS35L41 amplifiers | Speaker sink never leaves SUSPENDED, playback hangs | None yet |
| [wireplumber#1018](https://gitlab.freedesktop.org/pipewire/wireplumber/-/issues/1018) (2026-09) | Arch, WirePlumber 0.5.17, Intel SOF | Pulse clients stuck unable to resume playback after hibernate | Restarting the PipeWire services; downgrading WirePlumber |

What these suggest: on Qubes, the earlier "stops until the mixer is open" reports were traced to the
dom0 kernel's sound path under Xen (#7634), not to Qubes' audio daemons. #8194's log shows the same
thing the lab shows here: opening the mixer resumes the card's capture device.
