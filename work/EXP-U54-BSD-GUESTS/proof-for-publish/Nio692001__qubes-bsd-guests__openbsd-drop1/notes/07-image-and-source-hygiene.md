# OpenBSD template, drop 1: small differences between the published source and the image, and leftovers

Kind: bug, low. None of these is a security issue. Kept as a tracker note.

Read from the shipped image without booting it (package `qubes-template-openbsd-8-8.0.1-1`, source commit 2394eb61).

## The published source is not exactly what the image holds, in three files

40 of 40 files of the agent package and all pinned upstream files are byte-identical between the source tree and the
image. Three scripts of the base layer differ:

| Source file | In the image | Difference |
|---|---|---|
| `openbsd/agent/base/qubes-setup-network` | `/usr/local/sbin/qubes-setup-network` | source uses `/root/qa/bin/qubesdb-read`, the image `/usr/local/bin/qubesdb-read`; one comment |
| `openbsd/agent/base/qubesdb.py` | `/usr/local/lib/qubes-agent/qubesdb.py` | source `B = '/root/qa/bin/'`, image `B = '/usr/local/bin/'` |
| `openbsd/agent/base/qubes-xnb-net` | `/usr/local/sbin/qubes-xnb-net` | two comment lines |

`/root/qa/bin` does not exist in the image, so the published `qubes-setup-network` would configure no network if
someone built from it. The image has the working copy; the tree has an older one.

## Leftovers in the image

- Two more kernels beside the one that boots: `/bsd.xen.prev` (built 1 Dec; the kernel package keeps the previous
  kernel under that name when it replaces `/bsd.xen`) and `/bsd.xen.t13` (built 26 Nov, mode 0755, owned by no
  package). `/etc/boot.conf` boots `/bsd.xen`. They add 67 MB and are older builds without the later fixes.
- `/usr/local/libexec/qubes/qrexec-fork-server` (231 KB) is in the image although the package notes say it is no
  longer shipped; no package's file list names it and nothing starts it.
- `/etc/myname` is `obsd-img5b` (a build name). The agent overwrites it from qubesdb at boot, so it shows only in
  early boot messages and in the first lines of `/var/log/daemon`.
- The name of a lab-only qrexec service is still readable in the directory block of `/etc/qubes-rpc` as a deleted
  entry (no content, no inode). The recipe removed the service itself and zero-filled the free space.
- `/var/mail/root` holds OpenBSD's welcome mail (harmless).

Not found: any SSH host key, any authorized key, any password hash, any signify key that is not OpenBSD's, any
history file.

## Statically linked helpers

`qubes-img-rgba`, `qubes-set-monitor-layout` and `qgui-xwin` in `/usr/local/libexec/qubes` are static binaries
(2.1, 1.7 and 1.4 MB). The symbol table of `qubes-img-rgba` shows zlib (`inflate`, `deflate`), libpng 1.6.59
(`png_read_info`), libXpm (`XpmReadFileToXpmImage`) and the X client libraries (`XOpenDisplay`, `xcb_connect`);
`qubes-set-monitor-layout` has the X client libraries and Xrandr; `qgui-xwin` is stripped. OpenBSD's base patches
cannot update these copies; they change only with a new GUI agent package. See the note on the missing base
errata.

## Feature request that reports failure

At boot `qubes-readvertise` logs `qvm-features-request: 'qrexec-client-vm dom0 qubes.FeaturesRequest' failed` and
"qubes.PostInstall failed (rc 1): not committed", yet dom0 shows the requested features afterwards. Seen on the
template's first boots in the lab; not looked into.

## Evidence

`logs/02-image-inspect.log`, `logs/12-live-template.log`. Tier: image, plus live for the last item.
