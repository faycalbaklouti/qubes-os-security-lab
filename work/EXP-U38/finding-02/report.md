# finding-02: dom0 Pango 1.56.3 turns the known device-name markup bug into a crash (duplicate, no new action)

**Duplicate of** QubesOS/qubes-issues#11384 (qui-devices: USB device names are rendered as Pango markup without escaping) and its fix QubesOS/qubes-desktop-linux-manager#366 (open, ours), and of tracker `audit/tcb/historical-qsb-gap-components.md` Finding 03 (file-copy error text in zenity, fix: `--no-markup`). Nothing was cloned, edited or queued for it.

## What this lane adds

dom0 has Pango 1.56.3 (Fedora 41, never updated). Pango 1.58.3 (4 Dec 2026) fixed CVE-2026-147323: a stack buffer overflow in `pango_analysis_collect_features()` when a text run has many font features plus a `letter_spacing` attribute. Markup can express that with one span of about 266 characters:

```
<span font_features="kern=1,liga=1,clig=1,dlig=1,hlig=1,smcp=1,pcap=1,c2sc=1,c2pc=1,unic=1,cpsp=1,case=1,calt=1,swsh=1,hist=1,salt=1,nalt=1,ruby=1,ss01=1,ss02=1,ss03=1,ss04=1,ss05=1,ss06=1,ss07=1,ss08=1,ss09=1,ss10=1,ss11=1,ss12=1" letter_spacing="1024">Hello</span>
```

Both open markup bugs pass such text to Pango: device names (all printable ASCII allowed by `qubesusbproxy/core3ext.py:128`) in the qui-devices tray and the attach prompt, and the receiving qube's "last file" name in the dom0 file-copy error dialog (`sanitize_remote_filename()` drops `"` but GMarkup also accepts single-quoted attributes).

## Evidence (container with dom0's pango-1.56.3-1.fc41 and gtk3-3.24.43-2.fc41)

```
===== pango-902        (upstream regression test from pango commit 25f693e3, unchanged)
exit=134
pango 1.56.3
*** stack smashing detected ***: terminated

===== gtk-cve-2026-147323   (the span above in Gtk.Label.set_markup(), as qui-devices does)
exit=134
pango 1.56.3 gtk 3 24 43
*** stack smashing detected ***: terminated
```

The overflow writes fixed tag values, and the stack protector stops the process, so the shown impact is a crash of the GTK program (tray widget, attach prompt or error dialog). The other Pango fix in 1.58.3, CVE-2026-147322, did not trigger with its upstream test (#901) on 1.56.3, and markup does not produce the out-of-range attribute it needs.

Not tested live: no device with such a name was attached in a lab. Both fixes that escape the markup also close this crash, so there is no separate action.
