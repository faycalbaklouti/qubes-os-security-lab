# Lane IF8 Triage (audio, GuiVM/sys-gui, Windows, kernel/Xen)

Checked open unassigned `QubesOS/qubes-issues` tickets (excluding self-authored and issues covered by open PRs).

| Issue | Area | Decision | Reason |
|---|---|---|---|
| #10960 | C: audio | **selected (Fix 1)** | Reproduces 100% live on Qubes 4.3.2 (`if8`). `systemctl restart lightdm.service` kills `pacat-simple-vchan` with `SIGTERM` leaving stale `/var/run/qubes/pacat.<xid>`; new `qvm-start-daemon` checks bare `os.path.exists()` and logs `AUDIO process exists. Skipping.`, breaking audio for all running VMs until VM restart (also linked to #11069). Clean minimal `flock` fix in `qubes-core-admin-client`. |
| #10313 | C: core, C: audio | **selected (Fix 2)** | Reproduces 100% live on Qubes 4.3.2 (`if8`). `EventsDispatcher` updates `_power_state_cache` and clears `devices` cache on `POWER_EVENTS` (`domain-start`, `domain-shutdown`, etc.), but never invalidates runtime Xen properties (`xid`, `stubdom_xid`, `stubdom_uuid`, `start_time`) in `_properties_cache`. With least-privilege `sys-audio` `admin.Events` policy (no `property-reset:*`), `xid` stays cached at `-1` for non-disposables; `stubdom_uuid` has no `property-reset` event at all and stays stale even in dom0. Clean minimal fix in `qubes-core-admin-client`. |
| #10534 | C: core, C: audio | skip (covered) | Part 1 (`CheckWithTemplate+gui` on audio-only `on_domain_spawn`) is already fixed by our open PR `QubesOS/qubes-core-admin-client#544`; part 2 (`property.GetAll` notify) was addressed by `QubesOS/qubes-core-admin#830` (`d11195fe`). |
| #9426 | C: audio | obsolete (fixed) | Fixed by `qubes-gui-daemon` commit `9cb77923` (`pulse: connect recording stream only when recording is allowed`, Fixes #9999). |
| #11171 | C: gui-domain | obsolete (fixed) | Already fixed on `qubes-core-admin` `main` via PR #910 (`6bad56a370`, `gui: use QubesVMInUseError for GuiVM dependencies`). |
| #11277 | C: gui-domain | being worked on | `@fepitre` commented on 2026-11-26 that he has already fixed the remaining items locally in his unprivileged GUIVM work and asked contributors to hold off. |
| #11151 | C: gui-domain | doable (deferred) | Confirmed live on `if8` (`qubes-gui-runuser.c` `augment_pam_env_with_systemd_env` prefers systemd env over PAM and imports stale `SESSION_MANAGER`/`XDG_SEAT`/`XDG_VTNR`/`DISPLAY`); deferred in favor of #10960 and #10313 (2-fix cap) and to avoid colliding with `@fepitre`'s active `sys-gui` work (#11277). |
| #9383 | C: audio | skip (not reproduced yet) | Rapid `parec` start/stop across sample rates in `fedora-44-xfce` (`pipewire-1.6.12`, `pipewire-qubes-4.3.21`) logged expected `Underrun` lines but did not trigger `Overflow calculating amount of data there is room for????`; would need Audacity + mic source to reproduce. |
| #9816 | C: Debian/Ubuntu, C: audio | skip (intermittent) | Reporter notes intermittent behavior on Debian 13 / 4.3 without a deterministic reproducer. |
| #10063 | C: audio | skip (timing/hw) | Audio stuttering under load / Bluetooth hardware latency; timing-sensitive and not a single deterministic bug. |
| #9728 | C: audio | skip (non-deterministic) | Reporter notes "almost a rarity" on 4.3; no reliable reproducer. |
| #10349 | C: audio | skip (openQA OOM) | OpenQA `TC_20_AudioVM_Pulse_whonix-workstation-18` qrexec-daemon timeout, suspected memory pressure. |
| #9722 | C: audio | skip (hardware/SOF) | Hardware SOF/HDA audio driver issue (`hardware support`, `eol-4.2-candidate`). |
| #9324 | C: audio | skip (4.2 EOL) | `affects-4.2`, `eol-4.2-candidate`, no 4.3 confirmation. |
| #8590 | C: audio | skip (4.2 EOL) | `affects-4.2`, `eol-4.2-candidate`, upstream PipeWire 0.3.81 regression. |
| #8896 | C: audio | skip (4.2 EOL) | `affects-4.2`, `eol-4.2-candidate`, resolved for user by enabling `pipewire-pulse.service`. |
| #10025 | C: gui-domain | skip (4.2 EOL) | `affects-4.2`, `eol-4.2-candidate`, overlaps `@fepitre`'s `sys-gui` policy work. |
| #9309 | C: gui-domain | skip (4.2 EOL) | `affects-4.2`, `eol-4.2-candidate`, `sys-gui-vnc` clipboard. |
| #9560 | C: gui-domain | skip (4.2 EOL) | `affects-4.2`, `eol-4.2-candidate`, `sys-gui-gpu`. |
| #7106 | C: gui-domain | skip (design/wontfix) | `S: question`, `eol-4.2-candidate`, `@ben-grande` noted it should not be changed by blocking global prefs. |
| #10075 | C: gui-domain | skip (menu/fepitre) | `sys-gui` app menu filtering; overlaps `@fepitre`'s active `sys-gui` fixes (#11277). |
| #11039 | C: boot | skip (open PRs) | Already has open PRs `QubesOS/qubes-vmm-xen#223` and `QubesOS/qubes-vmm-xen-unified#2`. |
| #9759 | C: kernel | skip (feature/design) | Multi-component 4k storage + in-vm kernel initramfs conversion feature work. |
| #6829 | C: Xen | skip (upstream Xen) | `waiting for upstream`; `@marmarek` confirmed Xen/libxl upstream issue for stubdom NIC hotplug. |
| #10497 | C: Xen | skip (upstream Xen) | Upstream Xen 4.19 EFI PE header alignment / W+X `.init` section (`qubes-vmm-xen` packaging boundary). |
| #10969 | C: kernel | skip (no panic found) | `@ben-grande` reviewed guest console log on 2026-09-11 and saw normal shutdown, not a kernel panic. |
| #8197 | C: windows-tools | skip (unreproduced) | `@ben-grande` noted QWT install from Qube Manager works once `qubes-windows-tools` dom0 package is installed; awaiting reporter retry. |
| #9811 | C: windows-tools | skip (Windows HVM) | Per-user WiX SendTo shortcut; requires fresh Win11 HVM + WiX toolchain; audio fixes #10960 and #10313 have higher certainty and full live 4.3.2 verification. |
| #10554 | C: windows-tools | skip (Windows HVM) | Needs Win10/11 HVM + QWT build to diagnose StartApp lifetime; deferred under 2-fix cap. |
| #9198 | C: windows-tools | skip (design/policy) | Policy/design change for `nogui:` across core-qrexec and Windows agent. |
| #9181 | C: doc, C: windows-tools | skip (doc only) | Man page wording tweak only; lower user impact than #10960 and #10313. |
