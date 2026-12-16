Remove five `NOPASSWD` rules unused by systemcheck.

systemcheck now reads the boot journal and apparmor-info output through privleap's log-checker. It runs anondate only through privleap actions with fixed arguments. If `user` can run sudo, these rules let them bypass log-checker to read the full boot journal and run anondate with any arguments, both as root.

On Qubes-Whonix 18, `user-sysmaint-split` blocks sudo for `user` by default, so these rules have no effect.

Other rules have callers or grant `user` no more than privleap does.

[collapsed: Testing and verification]

[collapsed: Decisive log lines]

Fixes #7

Written with AI assistance: AI agents found the leftover rules, wrote the commit and this description, and ran the Qubes-Whonix and CI tests, with nothing re-run by hand.
