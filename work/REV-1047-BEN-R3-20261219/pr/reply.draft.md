The four PCI commits are one now, "ext/pci: cache PCI devices and their attachments", with you as co-author. The other commits and the final tree are unchanged. The description has a new table with "creating cache" and "with cache" columns for 8, 10, 20 and 30 running qubes. The extra qubes are standalone HVMs without an OS.

Only the PCI listing has a cache, and its first run after a restart is 60-130 ms slower than later ones. The rest is the running qubes: on main `qvm-block ls` goes from 2.0 s at 8 qubes to 7.6 s at 30, on this branch from 0.37 s to 0.89 s.

Both issues come from listing the USB storage devices of sys-usb, so `Fixes QubesOS/qubes-issues#10569` and `Fixes QubesOS/qubes-issues#9902` are in "ext/block: look attachments up once per device listing". One caveat on #9902: at 30 running qubes, `qvm-block attach` of a sys-usb device takes 0.7 s instead of 2.6 s. But the longest concurrent `qvm-ls` call during attach and detach was about 3.2 s on both builds, so part of the freeze may remain. I didn't test `qvm-usb attach`, because the USB proxy listed no devices in the lab. Do you still want #9902 closed by this PR?

Written with AI assistance (squash, commit messages and measurements by Claude Opus 5.5, reply drafted by Claude Fable 5.1, reviewed by GPT 6.3 Astra).
