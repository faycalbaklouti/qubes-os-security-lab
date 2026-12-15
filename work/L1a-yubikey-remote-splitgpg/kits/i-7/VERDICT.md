# i-7 qubes-remote-support: "PasswordAuthentication no" hardening is a no-op on Fedora dom0

Recommendation: DO_NOT_SEND (component not shipped for any supported release). If the package comes back for R4.3 (qubes-issues#8140), offer the 1-change patch then, as a comment on #8140 or a small PR. `[low priority]` tag if ever sent: yes.

## Facts
- Upstream `main` = `a3ca3f5e020c08fb982ff3f5d9c34cb16467c6ce` ("Remove deprecated pkg_resources", 2024-05-06). No commits since.
- Bug present: `dom0_sshd_hardening()` in `qubes-remote-support-receiver-start` runs `sed -i "s/PasswordAuthentication yes/PasswordAuthentication no/g" /etc/ssh/sshd_config`. Fedora's file has only `#PasswordAuthentication yes`, which becomes `#PasswordAuthentication no`. `sshd -T` still says `passwordauthentication yes` (Fedora 41 openssh-server; `logs/upstream-sshd-T.log`). Keyboard-interactive is already `no` on Fedora 41.
- Not shipped: `qubes-remote-support-receiver-dom0` is in yum.qubes-os.org only for r4.1 (fc32, EOL) and a stale r4.2 current-testing fc32 build. It is absent from r4.2 dom0 fc37 and r4.3 dom0/host fc41, current and current-testing (checked 2026-12-12). qubes-issues#8140 (open, `eol-4.2-candidate`) says it cannot be installed since R4.2 because magic-wormhole is missing from Fedora. The same index pages do list `qubes-yubikey-dom0`, so the listing check works.
- Duplicates: none for the sshd setting (org search for PasswordAuthentication / remote-support sshd password: 0 hits).

## Threat model (plain)
- Design: sys-whonix publishes a Tor v3 onion service with client authorization (`anon-auth-autogen client=1`); the support provider receives the Tor client key and a fresh SSH key over magic-wormhole and gets a full dom0 shell. dom0 policy gets `sys-whonix dom0 allow,target=dom0` for `qubes.ConnectTCP+22` while the session runs.
- The remote provider is fully trusted by design, so password login gives them nothing more.
- The script treats sys-whonix as untrusted ("a compromised VM should not get access to dom0 SSH server keys"). While a session runs, a compromised sys-whonix can open dom0:22 and try the dom0 user's password. Key-only login would stop that. So the impact is: online guessing of the dom0 password by a compromised sys-whonix during an opt-in session. Nothing was demonstrated beyond the `sshd -T` setting.
- Since nobody can install the package on R4.2/R4.3, no supported user is affected today.

## Fix (prepared, not proposed now)
`patch/0001-Actually-disable-sshd-password-login-in-dom0.patch` on `a3ca3f5` (commit `d23cd4be88c7cc965792fa391f9ac35baac12f58`): writes `PasswordAuthentication no` to `/etc/ssh/sshd_config.d/10-qubes-remote-support.conf` (read before the main file; first value wins). Caveat: if sshd was already running before the session, the setting applies only after its next reload; the script does not reload a running sshd (upstream did not either). The tracker patch (`s5-admin-salt-ansible-aem/qubes-remote-support.patch`, +64/-28 over 4 files incl. GUI and policy-file changes) is too broad.

## Evidence (tier: container config test, Fedora 41; not live)
- `tests/sshd-t.sh` extracts the real `dom0_sshd_hardening()` and runs it as root in a Fedora 41 container, then `sshd -T`.
- `logs/upstream-sshd-T.log`: before/after both `passwordauthentication yes`.
- `logs/patched-sshd-T.log`: after = `passwordauthentication no`. `bash -n` passes.
- Not tested: an actual password login attempt, a live dom0, the full start/stop flow (needs Whonix, Tor, wormhole).
