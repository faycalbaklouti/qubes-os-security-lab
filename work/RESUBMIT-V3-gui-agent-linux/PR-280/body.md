In a Linux qube, the dummyqbs driver backs every non-empty pixmap with grant pages shared with the GUI domain. Most pixmaps never leave the qube. GTK3 can create a temporary pixmap for each repaint, so Xorg keeps allocating, granting and revoking pages that nobody maps.

The GUI daemon only maps window pixmaps, and Composite allocates those with `CREATE_PIXMAP_USAGE_BACKING_PIXMAP`. Use `fbCreatePixmap()` for all other pixmaps, as for empty ones.

For a GTK3 window repainting 30 times per second, the qube's Xorg used about a third less CPU time on Fedora 44 and about half on Debian 13. Savings depend on how many temporary pixmaps the application creates.

<details><summary><strong>Testing and verification</strong></summary>

On bare-metal Qubes OS 4.3.2, I alternated packages built as shipped from 2ff799a and this branch in throwaway fedora-44-xfce and debian-13-xfce AppVMs. I measured Xorg CPU ticks only for the GTK3 repaint; both builds drew about 602 frames in 20 s. Both builds displayed an xterm, a GTK window, an RGBA window, a tray icon and an override-redirect popup in dom0; resize, hide and show worked. The Xorg log had no "can't dump window" or "Failed to allocate" lines. I did not test openQA, Qubes 4.4, glamor in the qube or the Wayland agent. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/435cd10acdfd23fade390c2e570a630d4c7ec322/proofs/QubesOS__qubes-gui-agent-linux__280-v3/README.md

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
  override-redirect windows over 20x20: 200x120+60+60
  Xorg log /home/user/.local/share/xorg/Xorg.0.log (this run, dummyqbs loaded): 0 lines with "can't dump window" or "Failed to allocate"
```

</details>

Written with AI assistance: AI agents found the problem, wrote the patch and this text and ran the tests, and nothing was checked by hand (models for each step on the proof page).
