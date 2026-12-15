# EXP-U25 finding 05 (tracker only): an upgraded dom0 keeps trusting the R4.2 and Fedora 37 package keys

Hardening note, no security impact demonstrated; a variant of EXP-U1 finding 01 (dom0 trusts every key in its RPM keyring, not only the keys its repositories name).

After `qubes-dist-upgrade` to R4.3, dom0's RPM keyring still holds the R4.2 release key, the R4.2 Unstable key, the R4.2 Community Templates key and the Fedora 37 key, next to the R4.3, R4.3 Unstable and Fedora 41 keys (`B-08-config-dump-upgraded.txt`). The repository files only name the R4.3 and Fedora 41 keys (identical to a fresh install, `F-01-baseline-and-config-dump-fresh.txt`). A fresh R4.3.2 install has the R4.3, R4.3 Unstable, R4.3 Community, Devel Host and Fedora 41 keys.

| Key | Fresh R4.3.2 | Upgraded from R4.2.4 |
|---|---|---|
| Qubes OS Release 4.3 Signing Key | yes | yes |
| Qubes OS Release 4.3 Unstable Signing Key | yes | yes |
| Qubes OS Release 4.3 Community Templates Signing Key | yes | no |
| Qubes OS Devel Host Packages Signing Key | yes | no |
| Fedora 41 | yes | yes |
| Qubes OS Release 4.2 Signing Key | no | yes |
| Qubes OS Release 4.2 Unstable Signing Key | no | yes |
| Qubes OS Release 4.2 Community Templates Signing Key | no | yes |
| Fedora 37 | no | yes |

A compromised UpdateVM could offer genuine old R4.2 or Fedora 37 packages; dnf only installs them if their version is higher than the installed one, which was not shown for any package. Suggested hardening: stage 5 of the upgrade could drop the R4.2 and Fedora 37 keys (`rpm -e gpg-pubkey-8e34d89f-...` and the others) once dom0 runs R4.3. Not tested.
