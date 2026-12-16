Title: tests: fix setting up IMAP on Whonix
Repository: QubesOS/qubes-app-linux-split-gpg2 (https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/26, merged 2025-06-10T20:40:25Z)

Whonix recently introduced user-sysmaint-split, which blocks sudo on
normal user account. And also a related but separate change blocks
logging as "user" with a password (even when set). Fix both issues by:
- not using sudo during setup
- not using PAM for authentication, and configuring dovecot with a
  static password instead

Fixes QubesOS/qubes-issues#9995
