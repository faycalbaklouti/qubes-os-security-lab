# FACTS for Kicksecure/systemcheck#7 (rewrite of our own issue body)

New title: user can read the full boot journal through leftover sudoers rules [bug:low]

- Symptom: where account `user` can run sudo, leftover NOPASSWD rules in etc/sudoers.d/systemcheck let it read the full boot journal without going through privleap's log checker. It can also run `/usr/sbin/anondate` as root with any arguments, without a password.
- Who: only where `user` can run sudo. On a default Qubes-Whonix 18 install, user-sysmaint-split sets /usr/bin/sudo to mode 4750 root:sysmaint, so `user` can't run sudo at all and the rules have no effect (exit 126).
- Background: systemcheck now runs these commands through privleap actions. usr/lib/privleap/conf.d/systemcheck.conf allows the full log actions only to account `systemcheck` ("to avoid exposing unhashed kernel addresses to less privileged users"); `user` gets the log-checker wrapper.
- The five rules: `journalctl --boot --no-pager`, `journalctl --boot --no-pager --priority=0..4`, `apparmor-info --boot`, `dmesg ""` and `/usr/sbin/anondate` (any arguments). Cause permalink: https://github.com/Kicksecure/systemcheck/blob/53be64f2657bc055d1c730dafa3f8c9b56f6536e/etc/sudoers.d/systemcheck#L24-L42
- Steps (as `user`, on a system where `user` can run sudo; the test set /usr/bin/sudo to mode 4755): `sudo -n /usr/bin/journalctl --boot --no-pager | head -1`
- Expected: `sudo: a password is required`.
- Actual: the boot journal, run as root, exit 0.
- Seen on systemcheck 3:53.4-1 built from master 53be64f2, in a Whonix-Workstation 18 qube on Qubes OS 4.3.2. Four of the five commands were run; the dmesg call in the test didn't match its rule, so dmesg was not shown.
- Fold, verbatim lines (base build):
```
CMD: sudo -n /usr/bin/journalctl --boot --no-pager --priority=0..4 -> rc=0 | first_line: Dec 13 00:28:01 host kernel: ACPI: No IOAPIC entries present
CMD: sudo -n /usr/sbin/apparmor-info --boot -> rc=1 | first_line: AVC apparmor="ALLOWED" operation="exec" class="file" profile="/usr/libexec/whonix-firewall/**" name="/usr/bin/safe-rm" comm="firewall-restar" requested_mask="x" denied_mask="x"
CMD: sudo -n /usr/sbin/anondate --has-consensus -> rc=4 | first_line: /usr/sbin/anondate: ERROR: Cannot read consensus file: '/var/lib/tor/cached-microdesc-consensus'
```
  One line under the fold's code block: apparmor-info and anondate ran as root and then exited non-zero on their own (exit 1 after printing audit lines, exit 4 without a Tor consensus).
- Proposed fix: #8 (open), which removes these five rules and keeps the others. Say "#8 proposes a fix"; the PR has the details.
- Full logs: PROOF_URL
- Disclosure facts: AI models found the bug, ran the tests and wrote this text; nobody re-ran the steps by hand.

Format rules for this text:
- Kicksecure has no issue template: plain paragraphs, no headings. Steps as a short numbered list or one code block. Expected and Actual one line each.
- Exactly one plain <details><summary>...</summary> fold (non-bold summary) with the decisive lines below; no "Testing and verification" spoiler (that is for PRs).
- The proof link is written literally as PROOF_URL (the publisher replaces it). Use it once, e.g. "Full logs: PROOF_URL".
- No security claim of any kind (this is a bug, tagged [bug:low]).
- Last line, exactly one sentence: Written with AI assistance: <what the AI did and what was checked by hand>.
- Name the issue's pull request as "#N" (same repository).
