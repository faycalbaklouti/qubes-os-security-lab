Where the user account can run sudo, four leftover passwordless rules from systemcheck let it read the raw boot journal, kernel log and AppArmor log as root. A fifth lets it run anondate as root with any arguments. These are the rules in [`etc/sudoers.d/systemcheck`](https://github.com/Kicksecure/systemcheck/blob/53be64f2657bc055d1c730dafa3f8c9b56f6536e/etc/sudoers.d/systemcheck):

- `dmesg ""`
- `apparmor-info --boot`
- `journalctl --boot --no-pager`
- `journalctl --boot --no-pager --priority=0..4`
- `/usr/sbin/anondate` with any arguments

The [privleap configuration](https://github.com/Kicksecure/systemcheck/blob/53be64f2657bc055d1c730dafa3f8c9b56f6536e/usr/lib/privleap/conf.d/systemcheck.conf#L211-L244) of systemcheck allows these logs only to the `systemcheck` account and gives `user` the limited log-checker output instead. systemcheck now runs these checks through privleap, so the rules are no longer needed.

A default Qubes-Whonix 18 install isn't affected: `user-sysmaint-split` makes sudo runnable only by the sysmaint group (mode 4750), so `user` can't run it at all.

#8 removes these five rules and keeps the others. Its description shows the live runs before and after.

Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

Written with AI assistance.
