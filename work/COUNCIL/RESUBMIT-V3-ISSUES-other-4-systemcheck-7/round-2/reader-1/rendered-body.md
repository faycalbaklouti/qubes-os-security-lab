Where account `user` can run sudo, the leftover NOPASSWD rules in etc/sudoers.d/systemcheck let it read the full boot journal as root, bypassing privleap's log checker. systemcheck now uses privleap actions. In usr/lib/privleap/conf.d/systemcheck.conf, only `systemcheck` gets the full log actions; `user` gets the log-checker wrapper.  The same file also lets `user` run `/usr/sbin/anondate` as root with any arguments, without a password.

Five rules are affected: `journalctl --boot --no-pager`, `journalctl --boot --no-pager --priority=0..4`, `apparmor-info --boot`, `dmesg ""` and `/usr/sbin/anondate`: https://github.com/Kicksecure/systemcheck/blob/53be64f2657bc055d1c730dafa3f8c9b56f6536e/etc/sudoers.d/systemcheck#L24-L42

 On a default Qubes-Whonix 18 install, user-sysmaint-split sets /usr/bin/sudo to mode 4750 root:sysmaint, so `user` can't run sudo at all and the rules have no effect.

As `user` with access to sudo (I set /usr/bin/sudo to mode 4755 for the test):

```
sudo -n /usr/bin/journalctl --boot --no-pager | head -1
```

Expected: `sudo: a password is required`.
Actual: the first line of the boot journal, run as root, exit 0.

Seen on systemcheck 3:53.4-1 built from master 53be64f2, in a Whonix-Workstation 18 qube on Qubes OS 4.3.2. I verified four commands. My dmesg call didn't match its rule, so dmesg remains unverified.

[collapsed: Decisive lines from the test]

#8 proposes a fix: it removes these five rules and keeps the others.

Full logs: PROOF_URL

Written with AI assistance: AI models found the bug, ran the tests and wrote this text; nobody re-ran the steps by hand.
