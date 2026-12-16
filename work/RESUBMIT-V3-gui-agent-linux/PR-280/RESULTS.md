# PR 280 rework: results on tree b69eff53fb9752158ed0819590fcd364be78fa32 (commit fc714cd9)

Bare-metal Qubes OS 4.3.2 (perf2bm), dom0 qubes-gui-daemon 4.3.20, Xen 4.19.6, KSM off.
Throwaway AppVMs on fedora-44-xfce (Xorg 21.1.26) and debian-13-xfce (xserver-xorg-core 21.1.16),
packages built as shipped (rpmbuild of rpm_spec/gui-agent.spec.in, dpkg-buildpackage), installed
into the qube's root, arms interleaved. Qube Xorg utime+stime ticks (10 ms) over the same 20 s
of a 30 fps GTK3 repaint of a 480x320 area; frames counted by the program itself.

| template | build | ticks per 20 s (frames) |
|---|---|---|
| Fedora 44 | base 2ff799a | 63 (602), 63 (602), 41 (603) |
| Fedora 44 | branch fc714cd | 38 (602), 38 (602), 30 (602) |
| Debian 13 | base 2ff799a | 66 (602), 42 (602) |
| Debian 13 | branch fc714cd | 26 (603) |

Every arm, both builds: normal (xterm), GTK, RGBA-visual GTK, tray icon and override-redirect
popup windows visible on dom0; GTK window resize to 640x400, hide and show work; 68-78% of the
repainting window differs between two full-screen shots 2 s apart; 0 "can't dump window" or
"Failed to allocate" lines in the qube's current Xorg log.
Stub harness of the old head (595931b, not shipped): exit 2 on base, 0 on branch, 2 with the
branch reverted.
