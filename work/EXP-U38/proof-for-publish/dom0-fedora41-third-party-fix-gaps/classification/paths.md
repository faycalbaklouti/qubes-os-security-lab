# Paths that carry qube-controlled data into dom0 user space

Each path names the trigger, the code it runs through, what the qube controls, and how this lane knows (shown in a lane, or by reading code). Kernel, Xen and the stubdomain are covered by an earlier audit lane and are not repeated here.

| ID | Path | Setup | Trigger | Qube controls | Basis |
|---|---|---|---|---|---|
| P01 | Window contents | default | automatic | pixel values only; geometry checked by qubes-guid | shown in an earlier audit lane (qubes-guid with the shipped shmoverride.so under Xvfb, 12.9M fuzz executions); X server internals by reading |
| P02 | Window titles and class names | default | automatic | printable ASCII | by reading qubes-gui-daemon xside.c:3432-3490 (4d8c2519) |
| P02u | Window titles with UTF-8 enabled | opt-in (allow_utf8_titles = true in guid.conf) | automatic | any Unicode scalar value: complex scripts, bidi controls, combining marks | by reading xside.c:3347-3449 |
| P03 | Window icons | default | automatic | pixel values only | an earlier audit lane covered-clean section 2; by reading |
| P04 | Application menu entries and icons | default | automatic (menu sync) and when the menu is shown | ASCII allow-list text; pixel values in dom0-written PNG files | an earlier audit lane covered-clean section 2 |
| P05 | Desktop notifications | default | automatic | Latin, CJK and Hangul text; no complex scripts, bidi controls, combining marks or markup (unicode-allowlist-table.c, qubes-linux-utils a760ba7) | an earlier audit lane covered-clean section 2; allow-list checked here |
| P06 | Audio playback | default (audio in dom0, no sys-audio) | automatic | PCM sample values only | an earlier audit lane covered-clean section 3 |
| P07 | qrexec, QubesDB and Admin API inputs | default | automatic | strings already validated by Qubes code | tcb docs (dom0-bom-remaining-tcb.md); by reading |
| P08 | Device descriptions | default (sys-usb; block devices from any qube) | when the device menu or an attach prompt is shown | printable ASCII that is parsed as Pango markup | tracker advisory 61 item 9 (chain test from raw QubesDB to the GTK label); this lane: Pango CVE-2026-147323 upstream test in the container |
| P09 | dom0 updates | default | when dom0 updates | unauthenticated RPM bytes until the signature check | an earlier audit lane and an earlier audit lane (librpm 4.20.1 and rpm-sequoia 1.7.0 ASan/UBSan harness) |
| P10 | Qubes Template Manager (qvm-template-gui) | default | user opens the Template Manager and selects a template | any HTML that a compromised UpdateVM writes | shown live in the the KVM host nested dom0 (benign PDF and SVG through the real qvm-template and the installed Template class); upstream QtSvg regression inputs in a container with dom0 builds |
| P11 | Backup restore | default | user restores a backup stored in a qube | unauthenticated chunk bytes reach scrypt and openssl dgst only | by reading restore.py:1212-1262, 1540-1590 (qubes-core-admin-client 1b6f690); advisory 36 for the rich text |
| P12 | Input devices from sys-usb | default when USB input devices sit in sys-usb | automatic | input events; printable-ASCII device name | by reading input-proxy-receiver.c:139-160, 254-263 (v1.0.47) |
| P13 | Qube disk contents seen by the dom0 block layer | default on some storage layouts | automatic | raw disk bytes | an earlier audit lane (finding an earlier audit lane: lvm2 scans qube disks on file-reflink/Btrfs installs without system.devices) |
| P14 | Firmware updates (qubes-fwupdmgr) | opt-in (user runs qubes-fwupdmgr) | user action | unauthenticated .jcat/.p7b reach only the CMS verifier | an earlier audit lane |
| P15 | Viewing qube-influenced logs | default | user opens a log | text with escape characters replaced or shown escaped | by reading; Qubes lists log viewers as "somewhat trusted" |
| P16 | Converting a file stored in dom0 (qvm-convert-pdf / qvm-convert-img in dom0) | opt-in, rare | user action | pixel values | by reading qubespdfconverter/client.py |
| P17 | Copying a file from dom0 to a qube (qvm-copy-to-vm outside a terminal) | default | user action, error case only | printable ASCII parsed as Pango markup ('<', '>', '&' and ' survive) | by reading qfile-dom0-agent.c:20-72 (qubes-core-admin-linux 27643ac) and pack.c:55-111 (qubes-linux-utils a760ba7); already tracker audit/tcb/historical-qsb-gap-components.md Finding 03 |

## Chains

**P01**: qube window pixels (shared-memory grants) -> qubes-guid (checks sizes and offsets) -> Xorg (MIT-SHM, Composite, Damage) -> pixman; with GPU acceleration also mesa (glamor) and libdrm

**P02**: MSG_WMNAME / MSG_WMCLASS -> qubes-guid sanitize_string_from_vm (printable ASCII, [qube] prefix) -> X properties -> xfwm4 title bar and window switcher, xfce4-panel task list (libwnck3), xfdesktop window list -> GTK, Pango, HarfBuzz, FriBidi, cairo, FreeType

**P02u**: as P02, but xside.c validate_utf8_char() only checks that the UTF-8 is well formed; there is no display-safe allow-list

**P03**: qubes.WindowIconUpdater -> icon-receiver (raw RGBA, at most 2048x2048, exact length) -> numpy tint -> xcffib/libxcb _NET_WM_ICON -> xfwm4, libwnck3, xfce4-panel -> cairo, pixman, gdk-pixbuf scaling (no image decoder)

**P04**: qubes.SyncAppMenus text (Qubes ASCII allow-list) -> dom0 .desktop files -> GLib GKeyFile/GDesktopAppInfo, qubes-app-menu (GTK), garcon (xfce4-appfinder); icons: qubes.GetImageRGBA raw RGBA -> gm convert rgba:- (GraphicsMagick RGBA reader, PNG writer) -> gdk-pixbuf PNG loader (libpng)

**P05**: qubes.Notifications -> qubes-notification-proxy (display-safe code points only, markup escaped, 500 x 1000 cap, images dropped) -> libdbus / dbus-broker -> xfce4-notifyd (GVariant decode, markup subset) -> GTK label -> Pango, HarfBuzz, FriBidi, cairo, FreeType

**P06**: qube PCM over vchan -> pacat-simple-vchan (fixed S16LE, 44.1 kHz, 2 channels) -> libpulse -> pipewire-pulse / PipeWire (format conversion, resampling, mixing) -> alsa-lib -> sound card

**P07**: service names and arguments, QubesDB writes, feature requests -> qrexec-daemon and qubesdb-daemon (Qubes C), qubesd and qrexec-policy-daemon (CPython) -> glibc string functions, CPython str/bytes/re/asyncio, systemd-journald (log text)

**P08**: backend qube QubesDB -> qubesd device extensions (USB: printable ASCII) -> qui-devices tray and qubes-device-agent: Gtk.Label.set_markup() without escaping (qubes-issues#11384, fix PR qubes-desktop-linux-manager#366, both open) -> GMarkup and the Pango markup parser and layout; numeric character references give any Unicode

**P09**: UpdateVM -> qubes.ReceiveUpdates -> qfile-dom0-unpacker -> rpmcanon (Rust) and rpmkeys/librpm with rpm-sequoia (sequoia-openpgp, nettle) signature check; after that createrepo_c, libsolv, librepo, dnf5 and rpm payload decompression see only signed content

**P10**: UpdateVM qubes.TemplateSearch output (ASCII, at most 1 MiB, escape characters filtered; summary, url and description unchecked) -> qvm-template -> JSON -> qvm-template-gui QLabel.setText(Template.description), rich text -> Qt HTML and CSS parser, text layout (HarfBuzz, ICU; any Unicode through &#...; references) and <img src="data:..."> -> QImage format auto-detection: PNG (libpng), JPEG (libjpeg-turbo), GIF, ICO/CUR, BMP, PBM/PGM/PPM, XBM, XPM, SVG (QtSvg), PDF (QtPdf, PDFium)

**P11**: qubes.Restore stream -> qfile-dom0-unpacker -> scrypt dec per chunk (v4, MAC checked before the chunk is used) or openssl dgst -hmac (v3) -> only then decryption, decompression (gzip or header-selected filter), tar and lxml/libxml2; the restore window shows backup-qube text as Qt rich text (tracker advisory 36)

**P12**: sys-usb -> qubes-input-proxy-receiver (event types and codes checked; device name cut to printable ASCII and prefixed with the qube name) -> uinput -> systemd-udevd rules and hwdb -> libinput (libevdev, mtdev, name-matched quirks) -> xorg-x11-drv-libinput -> Xorg

**P13**: qube-written volumes -> udev and blkid, lvm2 device scanning, udisks2

**P14**: UpdateVM downloads -> dom0 jcat signature check (OpenSSL CMS) -> fwupd, gcab, libxmlb parse after verification

**P15**: guest console logs (xenconsoled --replace-escape), journal, /var/log/qubes -> Qubes Manager log viewer (QTextBrowser.setPlainText), less, journalctl, xfce4-terminal (VTE)

**P16**: disposable returns RGBA pages -> dom0 client: Pillow frombytes, GraphicsMagick convert, optional OCR (tesseract, leptonica)

**P17**: receiving qube reports an error with a "last file" name -> qubes-linux-utils pack.c sanitize_remote_filename() (keeps printable ASCII except ") -> qfile-dom0-agent display_error() -> zenity --warning --text (Pango markup; zenity 4 uses GTK4/libadwaita)

