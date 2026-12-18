# Page 32, round 3 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: DELETE "The Heads updater ignored your request to use Tor for the archive.". The lead must say what breaks on its own, not lean on the title.
1. Rejected: DELETE "The Tor fix is merged upstream.". The lead should say what a reader needs to do; for the Heads leak, that the fix is merged.
2. Rejected: DELETE "They are still worth fixing.". The brief asks each page to say why it is still worth fixing.
3. Rejected: DELETE "The PCI item silently leaves devices in dom0 that the user meant to keep out of it.". This is one of the two reasons the page gives for fixing the findings.
4. Accepted: REPLACE "| Threat model | Outside the QSB bar. None was shown to be triggered from a qube. |".
5. Rejected: REPLACE "| Shown by | A lab-assisted live test for the Heads leak, a dom0 reboot in a KVM virtual machine and dom0's shipped script on a synthetic...". The row says which test showed which finding. The round-2 reader asked for the dom0 reboot to be named for the PCI item, and the shorter row loses that mapping.
6. Rejected: DELETE "Its second step never received `--whonix`.". The sentence gives the cause in plain words for readers who don't open the fold.
7. Accepted: REPLACE "All Debian builds (`bookworm`, `trixie`, `forky`) list only `0001` in `debian-pkg/debian/patches/series` and leave out `0002`–`0011`.".
8. Rejected: REPLACE "validation of the `version` in the `FwupdHeads` XML". The cut turns the phrase into a stack of four nouns, which is harder to read.
9. Accepted: REPLACE "support for the `cdn.fwupd.org` and `fwupd.org` prefixes of `--url=`".
10. Accepted with a change: REPLACE "The early-boot script `qubes-pciback.sh` reads the option with dracut's single-value `getarg`.", applied as "At boot, `qubes-pciback.sh` reads the option with dracut's single-value `getarg`.". "reads the option" stays: the bug is that the script reads only one value of the option.
11. Accepted: REPLACE "Wrapping the unbind/bind loop in `( set -e ... ) || { ... die ... }` disables `set -e` throughout the subshell in POSIX sh and Bash, whic...".
12. Rejected: REPLACE "Multiple lines from the first command mean the PCI bug affects you.". The check should tell readers plainly that they are affected; "indicate the PCI bug" leaves that to them.
13. Accepted with a change: REPLACE "In a Debian update qube, `jcat` `0.2.5` together with a count of `0` from the last command means patch `0009` is missing.", applied as "In a Debian update qube, `jcat` `0.2.5` and a count of `0` from the last command mean patch `0009` is missing.". "from the last command" stays, because "a final count" doesn't say which command prints it.
14. Accepted: REPLACE "Restore your previous `updatevm` afterwards.".
15. Accepted with a change: REPLACE "The manifest counts the fwupd patch as already contacted through fwupd/fwupd#11575, which carries the Heads fix. No separate report of th...", applied as "The [submission manifest](../../docs/audit-completion-and-submission-manifest-2026-12-11.md) counts the fwupd patch as already reported through fwupd/fwupd#11575, which carries the Heads fix. It records no separate report of the Debian series or the other hardening.". The page didn't say what "the manifest" is. The sentence now links it, and "reported" stands for its "Already contacted".
16. Accepted: REPLACE "Results, proof files and commands to repeat the checks".
17. Accepted: REPLACE "Debian 12, Debian 13 and Whonix don't crash. Only a user-upgraded Debian 14 update qube crashed in container tests.".

## Reader

The reader restated the lead. Answer 5: (a) The Heads check reads the installed tool's source, so it depends on the source form. The fixed code splits the call over three lines and adds `whonix=whonix`, so the one-line `grep` matches only an unpatched tool, and the page says what any printed line means. A check by package version would need the first stable package with the fix, which the records don't name (follow-up in SUMMARY.md). (b) Failed writes: the snapshot of qubes-core-admin-linux#251 shows that the pull request changes only the option reading (`getarg` to `getargs`). This repository's patch has two more commits, one that checks every unbind and bind write and one that parses device IDs strictly. The upstream row now says so. (c) Debian 14: Qubes 4.3 ships no Debian 14 template, and the page names the missing patch `0009` and how to check for it; no fixed Debian 14 package is recorded (follow-up).

## Other changes after this round

The upstream row for the PCI item now says what the pull request covers, from the snapshot of its diff. This round was clean, so it is the last one for this page.
