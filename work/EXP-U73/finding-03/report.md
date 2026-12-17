# Non-sticky world-writable /run/backlight-tool-dist bypasses symlink protection

The backlight helper package creates a world-writable runtime directory without the sticky bit, which disables kernel symlink protection inside that directory. That misconfiguration is an intra-VM hardening bug with no cross-qube boundary. In `Kicksecure/desktop-config-dist` (upstream 3:19.2-1 and shipped 3:17.9-1 in both Whonix 18 templates), both the unprivileged agent and the privileged handler follow symlinks at `/run/backlight-tool-dist/bl_pct`.

## Mechanism

1. `usr/lib/tmpfiles.d/desktop-config-dist.conf` creates `/run/backlight-tool-dist` with mode 0777 and applies mode 0666 to files inside it.
2. Linux `fs.protected_symlinks=1` only restricts following another user's symlinks inside sticky world-writable (1777) directories. Without the sticky bit, any local account can plant or replace `/run/backlight-tool-dist/bl_pct` as a symlink.
3. `usr/bin/backlight-tool-dist-agent` redirects brightness values directly into `/run/backlight-tool-dist/bl_pct`. Another local account can point that symlink at any file writable by `user` or `sysmaint` so a brightness change or login restore overwrites it with an integer from 1 to 100.
4. The `privleap` policy allows `user` to run `/usr/bin/backlight-tool-dist-handler` as root. That handler reads the runtime file through `read_integer_file` and `stcat`, which follow symlinks and print out-of-range integer contents to stderr. In Qubes VMs `/sys/class/backlight` is empty so the handler exits before reading, while bare-metal Kicksecure laptops with a backlight driver expose that path.

## Verification

- Live on shipped `whonix-gateway-18` (version 3:17.9-1): `/run/backlight-tool-dist` exists with mode 0777 and no sticky bit.
- Live on Linux with `fs.protected_symlinks=1`: root followed a symlink created by `nobody` in a 0777 root-owned directory and overwrote the target file, whereas an identical 1777 sticky directory rejected the open with `PermissionError`.

Written with AI assistance: an AI model audited the repository, ran the Linux symlink check, and drafted this internal note with no manual checks yet.
