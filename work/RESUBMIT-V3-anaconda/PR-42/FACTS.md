# Facts for the description of QubesOS/qubes-anaconda#42

Title: `Import only the RPM keys that dom0 update repositories use [sec:mid]`. The PR has one commit; its message and diff are in the diff file. The title is the commit subject plus the tag.

## Security grounds (first in the text)

- Attacker: a compromised UpdateVM, the qube that downloads dom0 updates (sys-firewall by default). It controls which package files it hands to dom0 during an update. It can't sign packages, so it can only offer packages that already carry a signature, for example development builds of dom0 packages signed with the devel host key.
- Boundary: from the UpdateVM into the packages of dom0. In R4.3, dom0 checks a received update against every key in its RPM database, so it accepts a package signed with a key that no dom0 update repository uses.
- Precondition: dom0 was installed from the R4.3.2 ISO (every fresh install has the two extra keys), and the UpdateVM is compromised when dom0 updates.
- What was shown: dom0 installed from the released R4.3.2 ISO has five keys in its RPM database, and `rpmcanon`, the first check that `qubes-receive-updates` runs on a received package, accepts a package signed with the devel host key. dom0 installed with this change has three keys, and the same check refuses that package.
- Not shown: installing such a package to the end, or any harm from one.

## What goes wrong, for whom, when

- A fresh R4.3 dom0 trusts two RPM signing keys that no dom0 update repository uses: the devel host key and the R4.3 community templates key.
- The two keys are in every install from the R4.3.2 ISO, and in every install with an installer built from `main`, which builds the devel installer.
- Existing installs keep the two keys; QubesOS/qubes-qubes-release#38 removes them there.

## Where the change matters (a limit that changes the merge decision: visible, at most two sentences)

- On `main`, QubesOS/qubes-core-admin-linux#254, merged on 15 Dec, already makes dom0 check received updates only against the keys of the enabled repositories. So on the devel line this change is hardening: new installs no longer hold keys that no dom0 repository uses, and the installer no longer imports every key file that a package installs into `/etc/pki/rpm-gpg`.
- R4.3 has neither change. Its installer is built from `release4.3`, and the `release4.3` branch of qubes-core-admin-linux (version 4.3.26) doesn't have #254. This commit cherry-picks to `release4.3` of this repository unchanged (checked on 16 Dec).

## Cause

- Two things import keys during an install. Anaconda imports the keys that the Qubes OS profile (`qubesos.conf`) lists: the Fedora 41 key and the R4.3 key.
- Then the post-script `50-qubes.ks` runs `rpm --import /etc/pki/rpm-gpg/*`. qubes-release installs more key files there for other uses: the devel host key for the devel ISOs and the community templates key.

## The change

- The profile lists the three keys that the dom0 repository files name: Fedora 41, `RPM-GPG-KEY-qubes-$releasever-primary` and `RPM-GPG-KEY-qubes-$releasever-unstable`.
- `50-qubes.ks` is removed, with its `Source8:` line in the spec.

## Why this design (only where a maintainer would ask)

- One place imports keys instead of two, and the list stays in the profile, where the key paths already are.
- Removing the two key files from qubes-release alone would keep the glob, and the next key file added there would be trusted again.
- Anaconda replaces `$releasever` with `VERSION_ID` of the installed system, so a devel install (`main` builds the devel installer) gets the devel host key.

Behaviour changes beyond the two keys, each worth at most one clause:

- A devel install logs one failed key import and goes on, because qubes-release ships no devel unstable key file.
- A key file that a custom kickstart's `%post` puts into `/etc/pki/rpm-gpg` is no longer imported by the installer.

## Verification (for the testing fold: three to five plain sentences)

- Where: three unattended installs of the R4.3.2 ISO in a KVM virtual machine, with the installer as released, built from `main`, and built from this change. A second installer boot read each installed disk. CI's own build job passed on this tree.
- Before and after: the released ISO and the `main` build leave five keys, and `rpmcanon` accepts a package signed with the devel host key. This change leaves three keys (Fedora 41, R4.3, R4.3 unstable), and `rpmcanon` refuses the package with "No key available!".
- Normal use, checked in all three installs: the other post-scripts still ran (hostname `dom0`, graphical target, initial setup enabled, template packages copied), and packages signed with the three kept keys still verify. qvm-template's own check still accepts the copied Whonix gateway template.
- First boot: a fourth install with this change was booted, and initial setup finished with every default. All four templates are installed, and sys-net, sys-firewall, sys-usb and sys-whonix run.
- Devel: no devel ISO install. In a Fedora 41 container, the key import of the built package left two keys with the devel qubes-release: Fedora 41 and the devel host key.
- Not tested: a devel ISO install, a complete `qubes-dom0-update` run on the new installs, real hardware, a UEFI boot through GRUB.
- Proof page with all logs: PROOF_URL

Decisive lines, verbatim (a fold below the testing fold may quote them):

Before, dom0 installed from the released R4.3.2 ISO:

```
== keys in the RPM database of the installed system
1cbe626c  Mon Dec 14 18:04:39 2026  Qubes OS Devel Host Packages Signing Key public key
7f3fada4  Mon Dec 14 18:02:25 2026  Qubes OS Release 4.3 Signing Key public key
9baef944  Mon Dec 14 18:04:39 2026  Qubes OS Release 4.3 Unstable Signing Key public key
b8d0b898  Mon Dec 14 18:04:39 2026  Qubes OS Release 4.3 Community Templates Signing Key public key
e99d6ad1  Mon Dec 14 18:02:24 2026  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
--- qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm (signed with key c7abbe591cbe626c)
$ rpmcanon --allow-old-pkgs -- qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm canon-qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
exit 0
```

After, dom0 installed with this change:

```
== keys in the RPM database of the installed system
7f3fada4  Mon Dec 14 17:22:43 2026  Qubes OS Release 4.3 Signing Key public key
9baef944  Mon Dec 14 17:22:43 2026  Qubes OS Release 4.3 Unstable Signing Key public key
e99d6ad1  Mon Dec 14 17:22:43 2026  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
--- qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm (signed with key c7abbe591cbe626c)
$ rpmcanon --allow-old-pkgs -- qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm canon-qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
Error canonicalizing file: No key available!
exit 1
```

## Limit that may change the decision

- This change alone doesn't clean existing installs; QubesOS/qubes-qubes-release#38 does. So the issue stays open after this merge.

## References (the last lines of the text)

- `Related to QubesOS/qubes-issues#11404`, not `Fixes`: existing installs also need QubesOS/qubes-qubes-release#38.
- QubesOS/qubes-core-admin-linux#254 is placed in the section above; no second sentence about it.

## For the writer

- Don't write an AI disclosure line; it is added after you.
- Keep `PROOF_URL` exactly as written; it is replaced by the link when the proof page is published.
