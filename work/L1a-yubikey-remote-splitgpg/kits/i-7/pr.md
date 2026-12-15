NOT FOR SENDING NOW (package not shipped for R4.2/R4.3, see VERDICT.md).

Title: Actually disable sshd password login in dom0

`dom0_sshd_hardening()` is meant to turn off password login while remote support runs, but on Fedora dom0 it changes nothing. Fedora's `sshd_config` has only `#PasswordAuthentication yes`. The sed makes it `#PasswordAuthentication no`, and `sshd -T` still reports `passwordauthentication yes`.

During a session, sys-whonix may connect to dom0's sshd (`qubes.ConnectTCP+22`), and the script treats sys-whonix as untrusted. So a compromised sys-whonix could try the dom0 user's password.

This writes the setting to `/etc/ssh/sshd_config.d/10-qubes-remote-support.conf` instead. sshd reads that directory before the rest of `sshd_config` and uses the first value it finds.

Tested by running the real `dom0_sshd_hardening()` as root in a Fedora 41 container: `sshd -T` gives `passwordauthentication yes` before and after the old code, and `no` after the new code. Not tested on a live dom0 or with a full remote-support session. If sshd was already running before the session, the new setting applies after its next reload, as before.

Written with AI assistance.
