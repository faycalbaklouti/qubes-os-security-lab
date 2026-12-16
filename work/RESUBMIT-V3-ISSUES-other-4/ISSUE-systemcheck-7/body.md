Where account `user` can run sudo, the leftover NOPASSWD rules in etc/sudoers.d/systemcheck let it read the full boot journal as root, bypassing privleap's log checker. systemcheck now uses privleap actions. In usr/lib/privleap/conf.d/systemcheck.conf, only `systemcheck` gets the full log actions; `user` gets the log-checker wrapper. The sudoers file also lets `user` run `/usr/sbin/anondate` as root with any arguments, without a password.

Five rules are affected: `journalctl --boot --no-pager`, `journalctl --boot --no-pager --priority=0..4`, `apparmor-info --boot`, `dmesg ""` and `/usr/sbin/anondate`: https://github.com/Kicksecure/systemcheck/blob/53be64f2657bc055d1c730dafa3f8c9b56f6536e/etc/sudoers.d/systemcheck#L24-L42

On a default Qubes-Whonix 18 install, user-sysmaint-split sets /usr/bin/sudo to mode 4750 root:sysmaint, so `user` can't run sudo at all and the rules have no effect.

As `user` with access to sudo (I set /usr/bin/sudo to mode 4755 for the test):

```
sudo -n /usr/bin/journalctl --boot --no-pager | head -1
```

Expected: `sudo: a password is required`.
Actual: the first line of the boot journal, run as root, exit 0.

Seen on systemcheck 3:53.4-1 built from master 53be64f2, in a Whonix-Workstation 18 qube on Qubes OS 4.3.2. I verified four commands. My dmesg call didn't match its rule, so dmesg remains unverified.

<details><summary>Decisive lines from the test</summary>

```
CMD: sudo -n /usr/bin/journalctl --boot --no-pager --priority=0..4 -> rc=0 | first_line: Dec 13 00:28:01 host kernel: ACPI: No IOAPIC entries present
CMD: sudo -n /usr/sbin/apparmor-info --boot -> rc=1 | first_line: AVC apparmor="ALLOWED" operation="exec" class="file" profile="/usr/libexec/whonix-firewall/**" name="/usr/bin/safe-rm" comm="firewall-restar" requested_mask="x" denied_mask="x"
CMD: sudo -n /usr/sbin/anondate --has-consensus -> rc=4 | first_line: /usr/sbin/anondate: ERROR: Cannot read consensus file: '/var/lib/tor/cached-microdesc-consensus'
```

apparmor-info and anondate ran as root and then exited non-zero on their own (exit 1 after printing audit lines, exit 4 without a Tor consensus).

</details>

#8 proposes a fix: it removes these five rules and keeps the others.

Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/Kicksecure__systemcheck__issue-7-v3/README.md

Written with AI assistance: AI models found the bug, ran the tests and wrote this text; nobody re-ran the steps by hand.
