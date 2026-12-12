# qui-devices screenshots for qubes-desktop-linux-manager#366

These are full-screen captures of the dom0 desktop on a bare-metal Qubes OS 4.3.2 machine, taken on 12 December 2026 during [Trace 66](../../66-baremetal-open-prs-live-verify-2026-12-12.txt). They show what the devices tray menu does with a USB device name that carries Pango markup, before and after [QubesOS/qubes-desktop-linux-manager#366](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366).

A throwaway backend qube published a fake USB device whose manufacturer field is `<span foreground="red" size="xx-large"><b>FAKE DOM0</b></span> &amp; "USB"`. That is what a compromised USB qube can write into its own QubesDB. The path through `qubesd`, the Admin API and `qui-devices` is the real one. The USB device itself was not real hardware.

| Screenshot | Build | What it shows |
|---|---|---|
| [`qui-devices-prefix-markup.png`](qui-devices-prefix-markup.png), [crop](qui-devices-prefix-markup-crop.png) | stock 4.3.26 | The device row renders the name as large red bold "FAKE DOM0". |
| [`qui-devices-prefix-submenu.png`](qui-devices-prefix-submenu.png), [crop](qui-devices-prefix-submenu-crop.png) | stock 4.3.26 | The submenu header is rendered the same way. |
| [`qui-devices-postfix-escaped.png`](qui-devices-postfix-escaped.png), [crop](qui-devices-postfix-escaped-crop.png) | with #366 | The row shows the literal `<span foreground="red" ...>` text. |
| [`qui-devices-postfix-submenu.png`](qui-devices-postfix-submenu.png), [crop](qui-devices-postfix-submenu-crop.png) | with #366 | The submenu header shows literal text. |
| [`qui-devices-postfix-block-listed.png`](qui-devices-postfix-block-listed.png) | with #366 | A real loop block device from the backend qube is listed, and the widget's own blue `NEW` label still renders. |
| [`qui-devices-postfix-attach-menu.png`](qui-devices-postfix-attach-menu.png) | with #366 | The attach submenu for that block device. |
| [`qui-devices-postfix-attached.png`](qui-devices-postfix-attached.png) | with #366 | After clicking the target qube, the row is bold and shows `backend:loop0 -> frontend`. |
| [`qui-devices-postfix-detach-menu.png`](qui-devices-postfix-detach-menu.png) | with #366 | The "Detach from ..." menu. Detaching from it removed `xvdi` from the frontend qube. |

The qube names in the images (`bmf5usb`, `bmf5cli`, `bmf5net`, `bmf5wan`) are throwaway test qubes that were deleted after the run. The `dom0:loop1` and `dom0:nvme0n1` entries are the machine's own devices and were not touched.

Each PNG was opened and checked by eye. None is blank: the full screens have 2,283 to 3,093 distinct colours and at most 0.3% near-black pixels. About 190 pure-red pixels are always present from the red tray and qube icons. The stock captures have 1,055 and 1,933, and the patched ones 186 to 194.

The files carry no text, EXIF or time metadata chunks, only `IHDR`, `sBIT`, `IDAT` and `IEND`. Check them from this directory with:

```sh
sha256sum -c SHA256SUMS.txt
```
