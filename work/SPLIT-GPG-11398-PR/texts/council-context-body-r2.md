# Context for prose round 2 (SPLIT-GPG-11398-PR-body)

This text is round 1's cut text with three phrases restored, because each carries a required fact:

1. "for all other qubes that use the backend" (round 1 had "for all other clients"): the boundary of the security grounds.
2. "I reproduced this on Qubes OS 4.3.2: one key listing with `--trusted-key` from client A": what was shown, and the
   option that causes the change (a key listing alone changes nothing).
3. "sops encryption through qubes-gpg-client-wrapper fails" (round 1 dropped "sops"): only sops encryption breaks, and
   other encryption through the wrapper keeps working.

The question to the maintainer (both options) and the disclosure sentence are required as well.
