A compromised UpdateVM controls which package files it hands to dom0 during an update. dom0 checks those files against every key in its RPM database. On a fresh R4.3 dom0, that database includes two keys that no dom0 update repository uses: the devel host key and the R4.3 community templates key. I showed that a dom0 installed from the R4.3.2 ISO has five keys, and that `rpmcanon`, the first check `qubes-receive-updates` runs, accepts a package signed with the devel host key. With this change, dom0 has three keys and the same check refuses that package.

The UpdateVM can't sign packages. It can still offer packages that already carry one of these signatures, such as devel builds of dom0 packages. The two keys get in through the `50-qubes.ks` post-script, which runs `rpm --import /etc/pki/rpm-gpg/*`. qubes-release installs both key files there for other uses.

This change removes the post-script. Anaconda already imports the keys that the Qubes OS profile lists, so that list is now the only one. I added the unstable key to it, because the dom0 unstable repository needs it. The profile now names Fedora 41 and the primary and unstable Qubes keys for `$releasever`. A devel install therefore gets the devel host key. It also logs one failed import, because qubes-release ships no devel unstable key. A key file that a custom kickstart's `%post` puts into `/etc/pki/rpm-gpg` is no longer imported either. Removing the two key files from qubes-release alone would keep the glob, and the next key file added there would be trusted again.

Existing installs keep both keys. QubesOS/qubes-qubes-release#38 removes them there, so the issue stays open after this merge.

<details><summary><strong>Testing and verification</strong></summary>

I ran unattended installs of the R4.3.2 ISO in a KVM virtual machine with three installers: the released one, one built from `main`, and one built from this change. The released and `main` installers leave five keys, and `rpmcanon` accepts a package signed with the devel host key. This change leaves three keys, and `rpmcanon` refuses that package with "No key available!". In all three installs the other post-scripts still ran and packages signed with the kept keys still verify. A fourth install with this change booted through initial setup with every default, and sys-net, sys-firewall, sys-usb and sys-whonix ran. I didn't test a devel ISO install (I checked the devel key import only in a Fedora 41 container), a full `qubes-dom0-update` run, real hardware or UEFI boot. Logs: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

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

</details>

QubesOS/qubes-core-admin-linux#254 is a separate change in `qubes-dom0-update`. It makes dom0 check updates only against the keys of the repositories in use. This change decides which keys a new install trusts in the first place.

Related to QubesOS/qubes-issues#11404

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the installs in a KVM virtual machine and the devel key check in a container, with nothing checked by hand.
