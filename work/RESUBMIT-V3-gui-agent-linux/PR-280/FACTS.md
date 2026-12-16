# FACTS: QubesOS/qubes-gui-agent-linux#280 (title: xf86-video-dummy: share grant pages only for window pixmaps [perf:mid])

Kind: perf, priority mid. No security claim.

## Symptom (visible)
- In a Linux qube, the qube's Xorg spends CPU time on Xen grant pages for pixmaps that never
  leave the qube. This is visible when an application repaints often, for example a GTK3 window
  that redraws an image area 30 times per second: the qube's Xorg used about a third less CPU time
  on Fedora 44 (mean of three arms: 35 instead of 56 ticks per 20 s) and about half on Debian 13
  (26 instead of 54) for the same number of repaints with this change (numbers in the testing fold).
- Who: every Linux qube using the qubes-gui-agent X session (dummyqbs driver), whenever
  applications repaint (GTK3 apps, terminals).

## Cause (visible)
- `qubes_create_pixmap()` in the dummyqbs driver backs every non-empty pixmap with grant pages
  shared with the GUI domain, so every temporary pixmap is allocated, granted and revoked again.
- The GUI daemon only maps the backing pixmap of a redirected window. It gets the grant
  references from `dump_window_grant_refs()` in xf86-input-mfndev, and Composite allocates that
  pixmap with `CREATE_PIXMAP_USAGE_BACKING_PIXMAP`. Glyphs, scratch pixmaps and client pixmaps
  don't need grants. GTK3 can allocate such a temporary pixmap for each repaint.

## The change (visible)
- The existing early return to `fbCreatePixmap()` for empty pixmaps now also covers every pixmap
  that isn't a Composite backing pixmap. Window pixmaps keep their grant pages, so the GUI
  daemon sees no difference. 7 lines added, 1 removed, in one function.
- Why this design (only if a maintainer asks): it is decided where the pixmap is created, with
  the hint the X server already passes; no change to the input driver or the protocol. A lazy
  scheme (share pages on first dump) would move allocation into the input driver and add a copy
  and a failure path at dump time.

## Verification (testing fold only)
- Where: bare-metal Qubes OS 4.3.2, dom0 qubes-gui-daemon 4.3.20, KSM off. Throwaway AppVMs on
  fedora-44-xfce (Xorg 21.1.26) and debian-13-xfce (xserver-xorg-core 21.1.16). Packages built
  from base 2ff799a and from this branch the way they ship (rpmbuild of the spec, dpkg-buildpackage),
  installed in the qube; base and branch arms interleaved.
- Before/after: qube Xorg CPU ticks (10 ms) over the same 20 s of a 30 fps GTK3 repaint, with the
  program counting its own frames (about 602 in every arm):
  Fedora base 63, 63, 41; branch 38, 38, 30. Debian base 66, 42; branch 26.
- Regression check, every arm, both builds: a normal window (xterm), a GTK window, an RGBA-visual
  window, a tray icon and an override-redirect popup all show on dom0; resize, hide and show of the
  GTK window work; the repainting window keeps changing on screen; the qube's Xorg log has no
  "can't dump window" or "Failed to allocate" line.
- Untested: openQA, Qubes 4.4, glamor (GPU) in the qube, Wayland agent, other templates. The
  Debian packages were left unconfigured by dpkg because the build container had a newer
  libxengnttab1 than the template; the files were installed and Xorg loaded the built driver in
  every arm.
- Proof link: PROOF_URL

## Decisive lines (trace folds)
Fedora, from the run log (one base and one branch arm):
```
######## arm 1: gamain
  qubes-gui-agent-4.4.2-1.gamain.fc44.x86_64
  GTK repaint, 20 s: frames 602 xorg_ticks 63
######## arm 2: ga280v3
  qubes-gui-agent-4.4.2-1.ga280v3.fc44.x86_64
  GTK repaint, 20 s: frames 602 xorg_ticks 38
```
Regression check, same for every arm:
```
  windows of e2e-rv3ga-fedora on dom0: RV3-ANIM RV3-ARGB RV3-POPUP RV3-TRAY RV3-XTERM
  override-redirect windows over 20x20: 200x120+60+60
  Xorg log /home/user/.local/share/xorg/Xorg.0.log (this run, dummyqbs loaded): 0 lines with "can't dump window" or "Failed to allocate"
```

## Limits
- The gain depends on how many temporary pixmaps the applications create; only the GTK3 repaint
  load was measured.

## References
- No issue. Related: none required.
