Where the user account can run sudo, five leftover passwordless rules from systemcheck let it read the raw boot journal, kernel log and AppArmor log as root, and run anondate with any arguments. These are the rules in `etc/sudoers.d/systemcheck`:

- `dmesg ""`
- `apparmor-info --boot`
- `journalctl --boot --no-pager`
- `journalctl --boot --no-pager --priority=0..4`
- `/usr/sbin/anondate` with any arguments

The privleap configuration of systemcheck allows these logs only to the `systemcheck` account and gives `user` the limited log-checker output instead. systemcheck runs its checks through privleap now, so the rules are no longer needed.

A default Qubes-Whonix 18 install isn't affected: `user-sysmaint-split` makes sudo runnable only by the sysmaint group (mode 4750), so `user` can't run it at all.

#8 removes these five rules and keeps the others. Its description shows the live runs before and after.

Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

Written with AI assistance.
