A compromised UpdateVM controls which package files dom0 receives during an update, and in R4.3 dom0 accepts a package signed with any key in its RPM database, even one that no dom0 update repository uses. The UpdateVM can't sign packages itself, but it can offer packages that already carry a signature, such as development builds of dom0 packages signed with the devel host key. I showed that `rpmcanon`, the first check that `qubes-receive-updates` runs, accepts such a package on a dom0 installed from the R4.3.2 ISO. It refuses the same package on a dom0 installed with this change. I didn't install such a package all the way, and I didn't show any harm from one.

Every fresh R4.3 install has two such keys: the devel host key and the R4.3 community templates key. The `50-qubes.ks` post-script imports every file in `/etc/pki/rpm-gpg`, and qubes-release puts these two key files there for other uses.

This change removes that post-script. The only keys imported are now the ones Anaconda takes from the Qubes OS profile. The profile now lists the three keys that the dom0 repository files name: Fedora 41 and the `$releasever` primary and unstable keys. Anaconda replaces `$releasever` with `VERSION_ID`, so a devel install gets the devel host key. A devel install also logs one failed import and continues, because qubes-release ships no devel unstable key. The installer also stops importing key files that a custom kickstart's `%post` puts into `/etc/pki/rpm-gpg`. Removing the two key files from qubes-release alone wouldn't be enough, because the glob would stay and the next key file added there would be trusted again.

On `main`, QubesOS/qubes-core-admin-linux#254 already makes dom0 check updates only against the keys of the enabled repositories, so this change only adds hardening there. R4.3 has neither change, and this commit cherry-picks to `release4.3` unchanged.

Existing installs keep the two keys, and QubesOS/qubes-qubes-release#38 removes them. That is why the issue should stay open after this merge.

<details><summary><strong>Testing and verification</strong></summary>

I ran unattended installs of the R4.3.2 ISO in a KVM virtual machine with three installers: as released, built from `main`, and built from this change. The released and `main` installers leave five keys, and `rpmcanon` accepts a package signed with the devel host key. This change leaves three keys (Fedora 41, R4.3, R4.3 unstable), and `rpmcanon` refuses that package with "No key available!". In all three installs the other post-scripts still ran, and packages signed with the kept keys still verify. qvm-template still accepts the copied Whonix gateway template. I booted one more install with this change: initial setup finished with every default, all four templates were installed, and sys-net, sys-firewall, sys-usb and sys-whonix ran. I didn't test a devel ISO install, a complete `qubes-dom0-update` run, real hardware, or a UEFI boot through GRUB. All logs are on the proof page: PROOF_URL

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

Related to QubesOS/qubes-issues#11404

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests in KVM virtual machines and a container, with nothing checked by hand.
