# Page 32, round 1 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: DELETE "The Heads firmware updater downloaded its archive without Tor even when you asked for Tor, and a PCI device named in one of several repea...". The lead must say what breaks on its own, not lean on the title.
1. Accepted: DELETE "The page also covers smaller fwupd and input-proxy bugs.".
2. Rejected: DELETE "They are still worth fixing.". The brief asks each page to say why it is still worth fixing.
3. Rejected: DELETE "The PCI item silently leaves devices in dom0 that the user meant to keep out of it.". This is one of the two reasons the page gives for fixing the findings.
4. Accepted: REPLACE "Heads updates over Tor fetched the archive over the clearnet".
5. Accepted: REPLACE "Today's production LVFS feeds publish no Heads releases, so no user downloads such an archive from LVFS now.".
6. Accepted: REPLACE "Debian builds of the VM package carry only one of eleven patches".
7. Accepted: REPLACE "Only a Debian 14 update qube that a user upgraded (`forky`, `2.0.16-3+deb14u1` from the Qubes `forky` apt suite, with `jcat` `0.2.5`) cra...".
8. Accepted: REPLACE "The same patch also adds smaller hardening:".
9. Accepted: REPLACE "The script also runs its unbind and bind loop in a way that disables `set -e`, so a failed write on any device but the last is silently i...".
10. Accepted: REPLACE "The input proxy frees a string it doesn't own, and its fuzzer missed most options".
11. Accepted: DELETE "It is bounded to defence in depth because today's production LVFS stable and testing feeds contain zero `heads.*` entries.".
12. Accepted: REPLACE "A missing `optind = 0` before `getopt_long()` left the internal `getopt` state unreset in OSS-Fuzz (`input-proxy-receiver_fuzzer.c`).".
13. Accepted: REPLACE "The second command prints the Heads download call: without `whonix=whonix` in it, the installed tool still has the Heads leak.".
14. Accepted: REPLACE "For the Heads leak, if you use custom `--url=` Heads metadata over Tor before the fix is installed:".
15. Accepted: REPLACE "Set `qubes-prefs updatevm sys-whonix` for the duration of the `qubes-fwupdmgr` run, and check that `qubes-prefs updatevm` prints `sys-who...".
16. Accepted: DELETE "The evidence comes in two tiers.".
17. Accepted: DELETE "The round-2 hostile patch review passed all 5 patch series.".
18. Accepted: REPLACE "A separate check asked whether untrusted input from another qube could take over an instruction pointer (`RIP`) in these components, or r...".
19. Accepted: REPLACE "What the two proofs found, the proof files and the commands to re-run them".
20. Accepted: REPLACE "The scope of the Debian item was corrected: Debian 12 and 13 and Whonix don't crash, and only a Debian 14 update qube that a user upgrade...".

## Reader

The reader restated the lead. Answer 5: (a) the final PCI patch did run on a real dom0 boot: on 12 December 2026 a Qubes OS 4.3.2 dom0 in a KVM virtual machine rebooted with two `rd.qubes.hide_pci=` options, and with pull request #251 the first device went to `pciback` instead of `ahci`. The Fix section now says so and links the proof. (b) "No qube can trigger any of these" was stronger than the records; the page now says none was shown to be triggered from a qube. (c) The package version with the Heads fix is not in the records; the page cites the issue's stable labels instead.

## Other changes after this round

The boot result and the softened verdict under answer 5. Round 2 reviews the result.
