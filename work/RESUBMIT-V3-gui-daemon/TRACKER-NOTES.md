# Tracker notes from RESUBMIT-V3-gui-daemon (16 Dec 2026)

Things noticed while reworking QubesOS/qubes-gui-daemon#190 and #198 that are not part of either PR. Non-security, found by our own testing, no user report: tracker only, no PR or issue.

## qubes-guid's send-buffer error dialogs never appear in dom0

When `qubes-guid` gives up on a qube because its send buffer is full, it ends without any message on the screen. The two calls in `gui-common/double-buffer.c` that should show a dialog first (`Suspiciously large buffer, terminating...` and `Out of buffer space (AppVM refuses to read data?), terminating...`) run `/usr/bin/xmessage`, and dom0 doesn't have it.

How to see it, on Qubes OS 4.3.2 dom0 (checked on 16 Dec on a 4.3.2 test system):

```
$ ls /usr/bin/xmessage
ls: cannot access '/usr/bin/xmessage': No such file or directory
$ rpm -q xmessage xorg-x11-apps
package xmessage is not installed
package xorg-x11-apps is not installed
```

`rpm -q --requires qubes-gui-daemon` names neither package. After a paste that overflows the buffer on `main`, the qube's `qubes-guid` log ends with:

```
double_buffer_append: req_size=16384000
sh: line 1: /usr/bin/xmessage: No such file or directory
```

Effect: the qube's windows just disappear. Same on `main` and with #190; #190 makes the overflow rare for pastes but doesn't touch the dialog. A fix would show the message with what `qubes-guid` already uses for desktop alerts (`show_error_message()` in `gui-daemon/xside.c`), or make the package require `xmessage`; which one is the maintainers' call. Written by Claude Opus 5.5.
