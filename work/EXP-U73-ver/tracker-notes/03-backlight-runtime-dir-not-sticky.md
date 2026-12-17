# The backlight helper's runtime directory is world-writable without the sticky bit [bug:low]

Any local account on a Kicksecure or Whonix system can replace the backlight helper's brightness file with a symlink. desktop-config-dist creates `/run/backlight-tool-dist` with mode 0777 and no sticky bit, and the kernel's symlink protection only covers sticky world-writable directories. The user-side agent writes through that link, and the root helper reads through it.

In a Qubes OS qube this goes nowhere. The qube has no backlight driver, so the root helper stops before it opens the file. The user-side write can only put a number from 1 to 100 into a file the user can already write. On a laptop that runs Kicksecure directly, the root helper reads the file through the link but only prints its value when that value is a number. So it's a hardening bug, not a security issue in Qubes OS. A sticky (1777) or per-user directory would close it.

Both Whonix 18 qubes showed the 0777 directory and an empty backlight class. The root helper answered "No backlight driver found!". The proof folder `desktop-config-dist-checks` has the output.

Written with AI assistance: Gemini 4 Neon found it, Claude Opus 5.5 checked it in Whonix 18 qubes and wrote this note, and nothing was checked by hand.
