# EXP-U38 covered-clean: what was checked and held up

Scope: third-party (non-Qubes) packages in a Qubes OS 4.3.2 dom0 (Fedora 41 base), against qube-controlled data. Versions: `inventory/`. Paths: `classification/paths.md`. Every CVE row with its evidence: `cve/cve-table.tsv`.

## Paths whose third-party code only gets simple, checked data

| Path | Why the unfixed CVEs there do not apply |
|---|---|
| P01 window contents | qubes-guid checks geometry and forwards pixels; it sends a fixed set of X requests (EXP-U22). All 21 X.Org CVEs fixed in 21.1.24-21.1.26 need a malicious X client (Xv, XTest, XRes, XKB, GLX, Present, XInput, XFIXES barriers, RandR, Sync, fonts) or a malicious monitor (EDID). Mesa and libX11 rows need a malicious X server or WebGPU. |
| P02 window titles | printable ASCII only by default (`xside.c:3432-3449`). |
| P03 window icons | raw RGBA at most 2048x2048; numpy, xcffib, cairo and pixman only copy and scale pixels; no image decoder runs (EXP-U5). |
| P04 app menus | ASCII allow-list for names; icons are raw RGBA written to PNG by `gm convert rgba:-` (raw reader and PNG writer only). The 34 GraphicsMagick rows are in other coders; gdk-pixbuf rows are in GIF, JPEG, ICO and ICNS loaders. The synced .desktop files carry no Keywords key, so the GKeyFile empty-list bug (CVE-2026-58014) is not reached (`qubesappmenus/receive.py:233-273`). |
| P05 notifications | the proxy keeps only display-safe code points (`unicode-allowlist-table.c`, qubes-linux-utils a760ba7): Latin, CJK and Hangul are allowed; Arabic, Hebrew, Indic, Thai, Myanmar, combining marks, bidi controls and emoji are not, so HarfBuzz complex shapers, FriBidi RTL, libthai and graphite2 are not driven from notifications. Markup is escaped; xfce4-notifyd keeps only b, i, u, a and img alt. GLib GDBus/GVariant rows need a malicious bus peer or non-normal serialized data that dom0 programs never produce. |
| P06 audio | the qube sends PCM samples only (fixed S16LE, 44.1 kHz, 2 channels). PipeWire CVE-2026-14330 needs PulseAudio protocol messages, which come from dom0's pacat-simple-vchan; the other PipeWire and alsa-lib rows need RAOP, Flatpak, or crafted ALSA configuration or topology files. |
| P07 qrexec, QubesDB, Admin API | Qubes code checks the strings first. None of the 75 CPython rows is in a module used on qube data (re, json on dom0-made JSON, asyncio streams, str/bytes). None of the 41 glibc rows is in a function used on qube data (DNS, iconv legacy charsets, wordexp/glob, setuid ld.so, environment of local users). |
| P09 dom0 updates | rpm CVE-2026-103242 and CVE-2026-95520 need unsigned crafted headers or payloads, which dom0 only parses after rpmcanon and rpmkeys accepted a trusted signature (EXP-U1). rpm-sequoia statically contains sequoia-openpgp 1.22.0 (strings in librpm_sequoia.so.1), so CVE-2023-53160 and CVE-2024-58261 are fixed; the other sequoia rows are in decryption, ASCII armor or need an attacker-chosen public key. |
| P11 backup restore | each chunk is authenticated before use: v4 runs `scrypt dec` to a file and drops the output unless scrypt exits 0; v3 checks the HMAC first (`restore.py:1212-1262`, `1540-1590`, qubes-core-admin-client 1b6f690). tar, gzip and lxml/libxml2 only see authenticated data. |
| P12 input from sys-usb | the forwarded device name is cut to printable ASCII and prefixed with the qube name; no uinput phys is set, and libinput-device-group prints nothing without phys, so CVE-2026-50292 is not reachable (`libinput-device-group.c:177-193`, 1.27.1). The libinput Lua CVEs need Lua plugins, added in 1.30. |
| P13 block devices | blkid, udisks2, mdadm and btrfs never probe qube volumes (EXP-U2 covered-clean section 1). lvm2 is the exception covered by EXP-U2-02. |
| qvm-template CLI | qrexec calls run with filter_esc=True, so escape characters from the UpdateVM never reach the terminal (VTE). |

## Template Manager path: what is not affected

- Qt Markdown importer (CVE-2025-3512): QLabel AutoText never selects Markdown, and qubes-manager has no Markdown use.
- QXmlStreamReader::readElementText recursion (CVE-2026-78253): Qt SVG 6.8.3 parses with readNext() only (`qsvghandler.cpp:4654`).
- QDom, Qt Network, CBOR, Qt Quick and QTextCodec rows: not on the path.
- libpng: Qt 6.8.3 reads PNG with the low-level API and getters only (`qpnghandler.cpp:211-611`); the simplified-API, png_set_quantize, ARM/NEON and getter-to-setter rows do not apply.
- PDFium XFA and JavaScript bugs (CVE-2026-10002, 11303, 11305, 11306, 11307, 14108, 18012, 121166, 130976, 147868, 147964) and its libtiff copy (CVE-2026-6306): Fedora's qt6-qtpdf does not compile XFA or V8 (Qt feature `pdf-v8` is AUTODETECT FALSE, `pdf-xfa` depends on it, the F41 spec enables neither, and libQt6Pdf.so.6.8.3 is 5.1 MB without V8 strings). CVE-2026-17875: the changed code is not in the Qt 6.8.3 PDFium snapshot.
- ICNS (CVE-2025-5683): the plugin is in qt6-qtimageformats, which dom0 does not have.

## Text stack bugs that need what qubes cannot supply

HarfBuzz CVE-2024-56732 (hb-cairo API unused) and CVE-2026-22693 (malloc failure); graphite2 CVE-2026-50593 (needs a crafted Graphite font; dom0 fonts are dom0 files); cairo rows (font load failure, scan converter with attacker geometry, Poppler assertion); Pango CVE-2026-147322 (needs out-of-range attribute ranges, which markup does not produce; upstream test #901 ran clean under valgrind on 1.56.3).

## Fixed in the installed builds

1185 of the 1799 CVE rows for class a and b packages are fixed in the installed build (CVE in the RPM changelog, or fixed upstream in a release not newer than the installed one). Debian patch versions that only fix an older release were checked against upstream ranges; three Qt rows that looked fixed that way are counted as not fixed.

## Opt-in or rare paths (class b) checked

UTF-8 window titles (P02u) allow any Unicode, so complex shaping is reachable there, but no unfixed shaping CVE was found that a benign dom0 font can trigger. The firmware path (P14, EXP-U3) reaches OpenSSL PKCS#7 verification, with three unfixed rows listed as reachable in an opt-in setup. dom0-side file conversion (P16) only passes raw pixels to Pillow, GraphicsMagick and tesseract; all their rows are in decoders, filters or model files.
