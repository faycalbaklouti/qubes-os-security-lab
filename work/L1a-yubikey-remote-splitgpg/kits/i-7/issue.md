NOT FOR SENDING NOW (package not shipped for R4.2/R4.3, see VERDICT.md). Draft kept for when qubes-issues#8140 is resolved; then post it as a comment on #8140 instead of a new issue.

---

Comment draft for qubes-issues#8140:

If this package comes back for 4.3, one thing to fix first: `dom0_sshd_hardening()` in `qubes-remote-support-receiver-start` doesn't disable password login on Fedora. It replaces `PasswordAuthentication yes` in `sshd_config`, but Fedora ships only the commented-out `#PasswordAuthentication yes`, so the line becomes `#PasswordAuthentication no` and `sshd -T` still reports `passwordauthentication yes`.

That matters because the session adds a `qubes.ConnectTCP+22` rule from sys-whonix to dom0, and the script treats sys-whonix as untrusted. Writing the setting to `/etc/ssh/sshd_config.d/10-qubes-remote-support.conf` works, because sshd reads that directory first. I have a one-change patch for it, checked with `sshd -T` in a Fedora 41 container (not on a live dom0).

Written with AI assistance.
