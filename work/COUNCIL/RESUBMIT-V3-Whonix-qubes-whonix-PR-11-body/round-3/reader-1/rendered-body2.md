At boot, an unprivileged Whonix-Workstation user can make root rewrite matching IP addresses in a root-owned file. A FIFO in place of either config file hangs the service and prevents boot from finishing.

`replace-ips` opens the XChat and HexChat configs as root with plain `open()`. It follows symlinks to any file and blocks on FIFOs.

Under `/home/`, `replace-ips` now opens files without blocking or following a final symlink. It accepts only regular files with the same owner as the home directory and checks both conditions before truncation. Any other file is skipped with the existing "failed to open" error. Other paths open as before.

 Symlinked config files are now skipped. A symlinked parent directory still works when the file belongs to the home directory's owner.

[collapsed: Testing and verification]

[collapsed: master]

[collapsed: this branch]

[collapsed: this branch with the fix reverted]

[collapsed: normal use on this branch]

[collapsed: edge cases in a Debian trixie container]

Fixes #10

Written with AI assistance: an AI model found the bug, wrote the patch and this text, and ran the container and live Qubes OS tests, without manual verification.
