# Page 32, round 2 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Accepted: REPLACE "The Heads firmware updater downloaded its archive without Tor even when you asked for Tor, and a PCI device named in one of several repea...".
1. Rejected: DELETE "The Tor fix is merged upstream.". The lead should say what a reader needs to do; for the Heads leak, that the fix is merged.
2. Accepted: REPLACE "If you list devices to hide in more than one `rd.qubes.hide_pci=` option, merge them into one comma-separated option, as [the workaround]...".
3. Accepted: DELETE "The PCI item needs the boot option to be repeated.".
4. Rejected: DELETE "They are still worth fixing.". The brief asks each page to say why it is still worth fixing.
5. Accepted: REPLACE "The Heads leak breaks an anonymity choice the user made, and maintainers labelled its issue `privacy` and `P: major`.".
6. Rejected: DELETE "The PCI item silently leaves devices in dom0 that the user meant to keep out of it.". This is one of the two reasons the page gives for fixing the findings.
7. Accepted: DELETE "LVFS currently offers no Heads releases.".
8. Accepted: REPLACE "Live tests in Qubes VMs and in Debian 12 and 13 containers against live LVFS showed that Debian 12 and 13 and Whonix (`jcat` `0.2.3`) do ...".
9. Accepted: REPLACE "The VMs were `debian-13-xfce` with `2.0.16-3+deb13u1` and `sys-whonix` with `2.0.16-2+deb13u1` ([Trace 36](../../traces/36-live-fwupd-who...".
10. Accepted: REPLACE "In container tests, only a user-upgraded Debian 14 update qube (`forky`, `2.0.16-3+deb14u1` from the Qubes `forky` apt suite, `jcat` `0.2...".
11. Accepted: REPLACE "a check that the update qube name is a valid Qubes name".
12. Accepted: REPLACE "If the kernel command line has `rd.qubes.hide_pci=00:14.0 rd.qubes.hide_pci=02:00.0` as separate options, instead of `rd.qubes.hide_pci=0...".
13. Accepted: REPLACE "That device stays bound to dom0's own kernel driver instead of being hidden in `pciback`, which breaks its isolation from dom0.".
14. Accepted: REPLACE "With the non-default `--name` option, the receiver of `qubes-input-proxy` frees a string it never allocated, an invalid `free()` under ASan.".
15. Accepted: REPLACE "Two helper scripts also filtered uevents in a locale-dependent way.".
16. Accepted: REPLACE "More than one line from the first command means the PCI item affects you.".
17. Accepted: REPLACE "For the PCI item, if several `rd.qubes.hide_pci=` lines appear:".
18. Accepted: REPLACE "The tested packages and sources were".
19. Accepted: REPLACE "They also included `qubes-core-dom0-linux-4.3.26-1.fc41` and `qubes-input-proxy-1.0.47-1.fc41`.".
20. Accepted: REPLACE "Parts [2] and [3] of Trace 37 were an inline prototype that the final patch superseded.".
21. Accepted: REPLACE "The check covered the fwupd and jcat, `qubes-pciback.sh` and input-proxy code among others, with standalone harnesses and static analysis.".
22. Accepted: REPLACE "All 24 shell scripts have `0` `eval` calls.".
23. Accepted: REPLACE "To re-run them from a clone of this repository:".
24. Accepted: REPLACE "Correction: Debian 12, Debian 13 and Whonix don't crash.".
25. Accepted: REPLACE "Finding IDs and the hostile reviews (links)".

## Reader

The reader restated the lead. Answer 5: (a) the status row now names the dom0 reboot as evidence for the PCI item, matching the Fix section. (b) The Heads check: the fixed code splits the call over three lines and adds `whonix=whonix` (checked in `qubes-fwupd-main.patch`), so the `grep` for the one-line form matches only an unpatched tool; the interpretation sentence now says that any printed line means the leak is still there. (c) The upstream row said the remaining fwupd changes have "no user or security impact", which came from the manifest row of a different patch file. It now says what the manifest records for this patch: covered as already contacted through fwupd/fwupd#11575, with no separate report of the Debian series or the other hardening. (d) Which stable package first shipped the Heads fix, and whether the PCI patch reports failed bindings, are not in the records; follow-ups in SUMMARY.md.

## Other changes after this round

The three corrections under answer 5. Round 3 reviews the result.
