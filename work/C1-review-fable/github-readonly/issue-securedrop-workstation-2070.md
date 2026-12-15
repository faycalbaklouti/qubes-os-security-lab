[low priority] copy_pub_key_to_usb rejects USB drive labels containing spaces and logs unmount error on success

Functional bug in `copy_pub_key_to_usb` (`b7f8edbd`, no security impact claimed):

`copy_pub_key_to_usb` calls `shlex.quote()` on the mount path *before* checking `.startswith("/media/")`. When a USB drive label contains a space, `shlex.quote` wraps the string in single quotes (`'/media/user/My Drive'`), causing `.startswith("/media/")` to return `False` and reject valid drives. On success, it also logs the "Failed to unmount drive" error message.

Tested patch (preserves `sudo` for root-owned USB filesystems, passes `ruff` and unit tests):
- [26-securedrop-workstation-usb-folder-v2.diff](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f3f90a5/patches/verified/ecosystem-xenstored-20261211/26-securedrop-workstation-usb-folder-v2.diff)

Written with AI assistance.


### legoktm 2026-12-11T20:45:05Z
Thanks @faycalbaklouti, do you mind opening a PR with your proposed patch?