# Backlight runtime directory and three small functional bugs in desktop-config-dist [bug:low]

None of these reaches outside a qube, and none is a security issue in Qubes OS. The backlight helper's runtime directory is world-writable without the sticky bit, but in a Qubes qube the root helper stops before it reads anything there. The other three bugs are in code that doesn't run in Qubes qubes.

## Backlight runtime directory

`usr/lib/tmpfiles.d/desktop-config-dist.conf` creates `/run/backlight-tool-dist` with mode 0777 and no sticky bit. The kernel's symlink protection only covers sticky world-writable directories, so any local account can put a symlink at `bl_pct`. The user-side agent then writes the brightness value through it, and the root helper reads it.

In both Whonix 18 qubes (desktop-config-dist 3:17.9-1, the same line as upstream 3:19.2-1) the directory is `drwxrwxrwx root:root` and `/sys/class/backlight` is empty. So the root helper exits with "No backlight driver found!" before it opens the file, because it looks for a driver first. The user-side write can only put a number from 1 to 100 into a file the user can already write. On a laptop that runs Kicksecure directly, the root helper does read the file through the link. But it only prints the file's value when that value is a number.

<details><summary>In both qubes: directory mode, backlight drivers, and what the root helper does</summary>

```
drwxrwxrwx 777 root:root /run/backlight-tool-dist
drwxr-xr-x  2 root root 0 Dec 17 04:11 .      (/sys/class/backlight: no entries)
user-sysmaint-split 3:12.5-1
$ leaprun backlight-tool-dist-handler-get
/usr/bin/backlight-tool-dist-handler: ERROR: No backlight driver found!
```

</details>

## Three functional bugs on upstream f56c393e

`start-lxqt-session` is meant to notice a broken pcmanfm-qt profile and remove it before the session starts, but its check never matches. Lines 92 and 102 use a fixed-string grep with line anchors around the expected line, and fixed-string mode treats the anchors as literal characters. So the self-repair for the black desktop never runs. The script only starts from the greetd login, which Qubes qubes don't use.

The backlight GUI imports PyQt5, while `debian/control` depends only on `python3-pyqt6`. On a system without PyQt5 the GUI fails to start.

livecheck decodes octal escapes in mount paths with a pattern that takes every digit after the backslash. A path with `\040` followed by a digit decodes wrongly, and an escape followed by 8 or 9 stays undecoded. Its error for an unknown argument also names the first argument rather than the wrong one. livecheck's user service doesn't start in Qubes qubes, because it has `ConditionPathExists=!/usr/share/qubes/marker-vm`.

<details><summary>livecheck decoding loop on three paths</summary>

```
'/mnt/usb\\0401' -> '/mnt/usbā'      (expected '/mnt/usb 1')
'/mnt/my\\040disk' -> '/mnt/my disk'  (correct)
'/mnt/a\\0409' -> '/mnt/a\\0409'      (expected '/mnt/a 9')
```

</details>

## Not covered

I didn't rerun the kernel symlink check on a laptop with a real backlight driver, and I didn't start the greetd session or the backlight GUI. The livecheck output above comes from its decoding loop run on its own.

Models used: finding by Gemini 4 Neon, verification and this page by Claude Opus 5.5.

Written with AI assistance: AI models found these bugs, checked them in source and in Whonix 18 qubes and wrote this page, and nothing was checked by hand.
