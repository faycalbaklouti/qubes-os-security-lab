In a Linux qube, the dummyqbs driver backs every non-empty pixmap with grant pages shared with the GUI domain. Most pixmaps never leave the qube, for example glyphs, scratch pixmaps and client pixmaps. GTK3 can create a temporary pixmap for each repaint, so Xorg keeps allocating, granting and revoking pages that nobody maps.

The GUI daemon only maps window pixmaps, and Composite allocates those with `CREATE_PIXMAP_USAGE_BACKING_PIXMAP`. This change creates every other pixmap with plain `fbCreatePixmap()`, the same way empty pixmaps were already created. Window pixmaps keep their grant pages, so the GUI daemon sees no difference.

I measured a GTK3 window repainting 30 times per second. With this change, the qube's Xorg used about a third less CPU time on Fedora 44 and about half on Debian 13. The gain depends on how many temporary pixmaps an application creates, and I only measured this load.

<details><summary><strong>Testing and verification</strong></summary>

I tested on bare-metal Qubes OS 4.3.2 in throwaway AppVMs on fedora-44-xfce and debian-13-xfce. I built packages from base 2ff799a and from this branch the way they ship, and alternated between the two builds. I counted the qube's Xorg CPU ticks over 20 s of the repaint, and both builds drew about 602 frames. On Fedora, base took 63, 63 and 41 ticks and the branch took 38, 38 and 30. On Debian, base took 66 and 42 and the branch took 26. With both builds, an xterm, a GTK window, an RGBA window, a tray icon and an override-redirect popup all showed in dom0, and resize, hide and show worked. The Xorg log had no "can't dump window" or "Failed to allocate" lines. I did not test openQA, Qubes 4.4, glamor in the qube or the Wayland agent. Proof: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

```
######## arm 1: gamain
  qubes-gui-agent-4.4.2-1.gamain.fc44.x86_64
  GTK repaint, 20 s: frames 602 xorg_ticks 63
######## arm 2: ga280v3
  qubes-gui-agent-4.4.2-1.ga280v3.fc44.x86_64
  GTK repaint, 20 s: frames 602 xorg_ticks 38
```

```
  windows of e2e-rv3ga-fedora on dom0: RV3-ANIM RV3-ARGB RV3-POPUP RV3-TRAY RV3-XTERM
  override-redirect windows over 20x20: 200x120+60+60
  Xorg log /home/user/.local/share/xorg/Xorg.0.log (this run, dummyqbs loaded): 0 lines with "can't dump window" or "Failed to allocate"
```

</details>

Written with AI assistance: an AI agent found the problem, Claude Opus 5.5 wrote the patch and this text and ran the tests on bare-metal Qubes OS 4.3.2, GPT 6.3 Astra reviewed the plan, patch and text, and none of it was checked by hand.
