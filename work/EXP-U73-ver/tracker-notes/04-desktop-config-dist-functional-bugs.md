# Three small functional bugs in desktop-config-dist [bug:low]

None of these runs in a Qubes OS qube, and none is a security issue. They are on upstream commit f56c393e.

- The session start script is meant to remove a broken pcmanfm-qt profile that turns the desktop black, but its check never matches. It uses a fixed-string grep with line anchors, and fixed-string mode treats the anchors as literal characters. The script only starts from the greetd login.
- The backlight GUI imports PyQt5, while the package depends only on PyQt6, so it fails to start where PyQt5 isn't installed.
- livecheck decodes octal escapes in mount paths with a pattern that takes every digit after the backslash. So an escaped space followed by a digit turns into a wrong character: `/mnt/usb\0401` becomes `/mnt/usbā`. Its error for an unknown argument also names the first argument rather than the wrong one. Its user service doesn't start in Qubes qubes.

The proof folder `desktop-config-dist-checks` has the source lines and the decoding output.

Written with AI assistance: Gemini 4 Neon found these, Claude Opus 5.5 checked them in source and wrote this note, and nothing was checked by hand.
