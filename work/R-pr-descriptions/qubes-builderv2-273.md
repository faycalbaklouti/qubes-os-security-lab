Verify RPM OpenPGP signatures on template RPMs downloaded in `iso-templates-cache` so an unsigned or non-Qubes-signed template cannot enter a signed Qubes OS ISO.

`dnf download` ignores `gpgcheck=1`, and no later step verifies template RPMs before first-boot runs `qvm-template install --nogpgcheck`. Importing keys from disabled `[fedora]`/`[fedora-updates]` repos would also let a Fedora-signed non-template RPM pass `rpmkeys`.

| Case (Fedora 41 `rpm-4.20.1` & Fedora 44 `rpm-6.0.2`) | Before | After |
|---|---|---|
| Unsigned RPM (valid SHA256 digest) | Accepted | Rejected |
| Tampered payload / attacker key / Fedora-key spoof | Accepted | Rejected |
| Real Qubes 4.3 ITL (RSA-4096) & Community (Ed25519) templates | Accepted | Accepted |

Trade-offs: a private ISO build that takes templates from an unsigned repository now fails at this step. Keys are not tied to a repository, so any key imported from the remaining repo files (including the Qubes dom0 repo) is accepted for any template. The filter skips keys only by the section names `[fedora]` and `[fedora-updates]`, the names `DNF_OPTS_TEMPLATES` disables; a kickstart naming its Fedora updates repo `[updates]` (which `LORAX_OPTS` also disables) would have that key imported.

Tested against the real `Makefile` targets and `ksparser` in Fedora 41 and Fedora 44 containers. Full ISO build and install were not run.

Fixes QubesOS/qubes-issues#11391

Written with AI assistance.
