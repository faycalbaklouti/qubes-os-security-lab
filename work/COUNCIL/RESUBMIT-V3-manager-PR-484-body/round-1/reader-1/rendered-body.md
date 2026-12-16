"Copy to global clipboard" in Log Viewer leaves a previously copied qube image on the clipboard. The next paste into a qube delivers the image instead of the log text. Log Viewer writes only qubes-clipboard.bin and .source. qubes-guid reads the type from .metadata, which still describes the image. This requires qubes-gui-daemon and qubes-gui-agent from main (GUI protocol 1.9). The released 4.3 GUI packages support only text.

Log Viewer can copy up to 1 MiB. With QubesOS/qubes-gui-agent-linux#278, a qube's GUI agent exits on receiving more than 256000 bytes of text.

- Warn and refuse copies over 256000 UTF-8 bytes before taking the clipboard lock, as in QubesOS/qubes-desktop-linux-manager#361.
- Write .metadata for dom0 text in qubes-guid's format, empty the image file, and write .source last. Record an empty copy as cleared, as qubes-guid does. Use CLOCK_MONOTONIC in milliseconds to match Xorg event times so qubes-guid can order later copies and pastes.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Related: QubesOS/qubes-desktop-linux-manager#361, QubesOS/qubes-gui-agent-linux#278.

Written with AI assistance: AI models found the bug, wrote the fix, tests and text and tested it in CI and on a Qubes OS 4.3.2 machine, without manual checks.
