# FACTS: Kicksecure/systemcheck#8

Readers: Patrick Schleizer and Aaron Rainbolt, who know systemcheck, privleap and user-sysmaint-split.
Kind: `[bug:low]` (hardening; no isolation boundary break claimed or shown). Do not call it a
security vulnerability.

## Symptom

`etc/sudoers.d/systemcheck` still has five `NOPASSWD` rules for `user` that systemcheck no longer
calls:

- `/usr/bin/journalctl --boot --no-pager`
- `/usr/bin/journalctl --boot --no-pager --priority=0..4`
- `/usr/sbin/apparmor-info --boot`
- `/usr/bin/dmesg ""` (its comment says "required for check_kernel_messages"; that check,
  `check_kernel_messages.bsh`, was removed in commit aa6594e7)
- `/usr/sbin/anondate` (any arguments)

Where `user` can run sudo, these rules let `user` read the full boot journal as root without a
password, skipping privleap's log-checker, and run `anondate` as root with any arguments.

## Who is affected and when

Only systems where `user` can execute sudo. On a default Qubes-Whonix 18 install
`user-sysmaint-split` sets `/usr/bin/sudo` to `4750 root:sysmaint`, so `user` can't run sudo at all
and these rules have no effect (exit 126 on both builds in the test).

## Cause

systemcheck moved these reads to privleap. `usr/lib/privleap/conf.d/systemcheck.conf` gives the raw
journal actions (`read-journalctl-logs-this-boot`, `read-journalctl-kernel-logs-this-boot`) and
`read-apparmor-info` only to the `systemcheck` account, and `user` reaches them through the
`log-checker-*` wrapper actions. `anondate` runs through `anondate-*` actions with fixed arguments.
The sudo rules were left behind.

## The change

Deletes those five rules (and the `check_kernel_messages` comment above the `dmesg` rule). One file,
7 lines removed, nothing added. It keeps every other rule, including `onion-time-pre-script` and
`fuser`, which the helper-scripts sudo fallback still uses, and the `whonix-firewall` and
`systemctl status` rules.

## Why this design

Smallest change: only the rules with no caller that also give more than privleap gives `user`. The
other rules either still have callers or expose nothing beyond what privleap already gives `user`;
cleaning them up is the maintainers' call and not part of this fix.

## Verification (goes in the bold Testing and verification spoiler, not in visible text)

- Where: Qubes OS 4.3.2 in a nested KVM lab, a `whonix-workstation-18` qube (Debian 13.5, sudo
  `1.9.16p2-3+deb13u2`, privleap `3:7.2-1`). systemcheck `3:53.4-1` .deb packages built from master
  `53be64f2` and from this branch (the build was of the earlier head `e56b3410`, which has the same
  git tree `bac8eb6d`; the installed sudoers file SHA-256 `4bf3ef85...` equals this branch's file).
- Test ran as `user` with `/usr/bin/sudo` temporarily set to `4755` (restored after).
- Before (master): `journalctl --boot --no-pager` and `--priority=0..4` ran as root, exit 0.
  `apparmor-info --boot` and `anondate --has-consensus` ran as root and then exited 1 and 4 on their
  own (anondate: no Tor consensus in that qube).
- After (this branch): all four give `sudo: a password is required`. `systemctl --no-pager --no-block
  status whonix-firewall`, a kept rule, still runs (exit 0).
- `dmesg`: the test called `dmesg ""`, which the no-argument rule doesn't match, so sudo asked for a
  password on both builds. `sudo -l -U user` lists the `dmesg` rule on master and not on this branch.
- `visudo -c` parses every file in `/etc/sudoers.d` on both builds.
- Normal use: with this branch, `systemcheck --cli` ran to the end as `user` on a Whonix-Workstation
  and a Whonix-Gateway qube through privleap, with no sudo password prompt. It exited 1 on both
  because the test qubes had failed units and helper-scripts was installed without `uuid-runtime`.
  There is no `systemcheck --cli` run on master to compare.
- dist-ai `systemcheck-tests` (what the repository's CI runs), in debian:trixie-slim: the same 125
  failing test names on master and on this branch, so the change adds no failure. These failures are
  already on master (dist-ai's `ai` line is ahead of systemcheck master). The suite doesn't test the
  five removed rules.
- KSM was on at the outer KVM host; these are functional checks only.
- Proof page: PROOF_URL (README with all results and the logs).

Decisive lines for the plain fold (verbatim from the logs):

```text
# master 53be64f2
CMD: sudo -n /usr/bin/journalctl --boot --no-pager -> rc=0 | first_line: Dec 13 00:28:01 host kernel: Linux version 6.18.64-1.qubes.fc41.x86_64 ...
CMD: sudo -n /usr/bin/journalctl --boot --no-pager --priority=0..4 -> rc=0 | first_line: Dec 13 00:28:01 host kernel: ACPI: No IOAPIC entries present
CMD: sudo -n /usr/sbin/anondate --has-consensus -> rc=4 | first_line: /usr/sbin/anondate: ERROR: Cannot read consensus file: '/var/lib/tor/cached-microdesc-consensus'
# this branch
CMD: sudo -n /usr/bin/journalctl --boot --no-pager -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/bin/journalctl --boot --no-pager --priority=0..4 -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/sbin/anondate --has-consensus -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/bin/systemctl --no-pager --no-block status whonix-firewall -> rc=0 | first_line: ● whonix-firewall.service - Whonix firewall loader
```

## Limits

- `dmesg` rule removal shown by `sudo -l`, not by a live call.
- No `systemcheck --cli` run on master.
- The end-to-end run is from 13 Dec on the earlier head with the same tree; not repeated.

## References

- Fixes #7.
- The repository's PR template has a "Mandatory Checklist" (legal agreements) and an "Optional
  Checklist"; keep them, filled in honestly: legal agreements [x]; tested it locally [x];
  documentation [ ] (none needed); new code and tests [ ] (no test added; the tests live in
  org-ai-assisted/dist-ai).
