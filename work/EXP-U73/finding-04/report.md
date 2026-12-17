# Functional bugs in desktop-config-dist session reset, PyQt6 port, and livecheck

The desktop configuration package has three functional defects on its upstream head (commit `f56c393e`, version 3:19.2-1). None crosses a Qubes trust boundary.

## Verified defects

1. Dead config-reset check in `usr/libexec/desktop-config-dist/start-lxqt-session` (lines 92 and 102): the script runs `grep --fixed-strings` with caret and dollar anchors. Because fixed-string mode treats those anchors as literal characters, the check never matches a real config line (`BgColor=#000000` returns exit code 1, while `--line-regexp` without anchors returns 0). Non-Qubes Wayland sessions are the only callers.
2. GUI import mismatch in `backlight_tool_dist.py` (line 18): `debian/control` depends on `python3-pyqt6` after dropping PyQt5, yet the module still imports PyQt5. Shipped Whonix 18 still installs version 3:17.9-1 with PyQt5.
3. Three small bugs in `livecheck.py`: line 898 matches arbitrary-length digit runs after a backslash instead of fixed three-digit octal escapes, turning `/mnt/usb\0401` into `/mnt/usb \x01`. Lines 976 to 980 insert mount paths unescaped into Qt RichText HTML, and line 1221 prints `sys.argv[1]` instead of the offending argument. On Qubes, `livecheck.service` stays disabled because `/usr/share/qubes/marker-vm` exists.

Written with AI assistance: an AI model audited the repository, reproduced the regex and grep defects, and drafted this internal note with no manual checks yet.
