# Tracker note (not for submission): replace-ips empties a non-UTF-8 file it tries to rewrite

In `replace_ip()` (Whonix/qubes-whonix `usr/lib/qubes-whonix/replace-ips`, master `f4176a73`) the read uses `errors="surrogateescape"` but the write uses `encoding="utf-8"` without it. If a file in the list contains invalid UTF-8 and an IP to replace, `open(filename, "w")` truncates it, then `write()` raises `UnicodeEncodeError`, which is not an `IOError`, so the script stops with a traceback and the file is left empty. This affects the system files in the list as well as the home files.

How to see it: in a Debian container, run the edge-case harness of proof Whonix__qubes-whonix__11-v3 with a non-UTF-8 user-owned `~/.xchat2/xchat.conf` containing `10.152.152.11`; the file ends up 0 bytes (the issue #10 container run showed this for a root file: `len=0 rc=3`, `UnicodeEncodeError`).

Fix idea: add `errors="surrogateescape"` to the write `open()` so bytes round-trip. Not tested end to end, not prepared as a PR: non-security finding (user decision of 14 Dec), no user report.
