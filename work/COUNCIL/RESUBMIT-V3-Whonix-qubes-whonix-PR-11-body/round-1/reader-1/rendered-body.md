On Whonix-Workstation, `replace-ips` runs as root at every boot. It rewrites IP addresses in `~/.xchat2/xchat.conf` and `~/.config/hexchat/hexchat.conf`. If `user` replaces one of them with a symlink to a root-owned file, root rewrites that file when it contains one of the addresses being replaced. A FIFO at either path blocks `replace-ips`. The service stays in `activating`. This matters mostly with user-sysmaint-split, where `user` is not root.

Under `/home/`, `replace-ips` now opens files without following a final symlink or blocking. Before truncating, it checks that the file is regular and has the same owner as the home directory. If the check fails, the existing "failed to open" error path skips the file. 

A config file that is itself a symlink is now skipped with the existing error message. A symlinked parent directory still works when it leads to the user's own file.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes #10

Written with AI assistance: an AI model found the bug, rewrote the patch and this text, and ran the container and live Qubes OS tests; nothing was checked by hand.
