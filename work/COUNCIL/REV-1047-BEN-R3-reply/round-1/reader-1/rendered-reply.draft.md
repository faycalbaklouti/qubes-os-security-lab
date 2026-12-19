The four PCI commits are one now, "ext/pci: cache PCI devices and their attachments", with you as co-author. Other commits and the final tree are unchanged. The new table in the description has "creating cache" and "with cache" columns for 8, 10, 20 and 30 running qubes. The extra qubes are standalone HVMs without an OS.

Only the PCI listing uses a cache. Its first run after a restart takes 60-130 ms longer. From 8 to 30 running qubes, `qvm-block ls` goes from 2.0 s to 7.6 s on main and 0.37 s to 0.89 s on this branch.

Both issues come from listing sys-usb's USB storage devices, so `Fixes QubesOS/qubes-issues#10569` and `Fixes QubesOS/qubes-issues#9902` are in "ext/block: look attachments up once per device listing". For #9902, at 30 running qubes, `qvm-block attach` of a sys-usb device takes 0.7 s instead of 2.6 s. But during attach and detach, the longest `qvm-ls` call took about 3.2 s on both builds, so part of the freeze may remain. I didn't test `qvm-usb attach`, because the USB proxy listed no devices in the lab. Should this PR still close #9902?

Written with AI assistance (squash, commit messages and measurements by Claude Opus 5.5, reply drafted by Claude Fable 5.1, reviewed by GPT 6.3 Astra).
