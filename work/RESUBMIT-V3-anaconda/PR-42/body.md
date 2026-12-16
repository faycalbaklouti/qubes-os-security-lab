A compromised UpdateVM controls which packages dom0 receives. In R4.3, dom0 accepts packages signed with any key in its RPM database, even keys no dom0 update repository uses. The UpdateVM can't sign packages itself, but it can offer existing dom0 development builds signed with the devel host key. I showed that the first `qubes-receive-updates` check, `rpmcanon`, accepted such a package on a fresh R4.3.2 install and refused it on a patched install. I didn't complete the package installation or demonstrate harm.

Every fresh R4.3 install has two such keys: the devel host key and the R4.3 community templates key. The `50-qubes.ks` post-script imports everything in `/etc/pki/rpm-gpg`, including both keys that qubes-release ships for other uses.

Removing that post-script leaves Anaconda to import only the keys in the Qubes OS profile. The profile now lists the three keys named by the dom0 repositories: Fedora 41 and the `$releasever` primary and unstable keys. Anaconda replaces `$releasever` with `VERSION_ID`, so a devel install gets the devel host key. It logs one failed import and continues because qubes-release ships no devel unstable key. The installer no longer imports keys added to `/etc/pki/rpm-gpg` by a custom kickstart's `%post`. Removing just those two files from qubes-release would leave the glob trusting any key added later.

On `main`, QubesOS/qubes-core-admin-linux#254 already restricts dom0 update checks to enabled repositories' keys, so this change is hardening there. R4.3 has neither change, and this commit cherry-picks to `release4.3` unchanged.

Keep the issue open after this merge: existing installs retain both keys until QubesOS/qubes-qubes-release#38 removes them.

<details><summary><strong>Testing and verification</strong></summary>

In unattended R4.3.2 ISO installs under KVM, the released and `main` installers left five keys, and `rpmcanon` accepted a package signed with the devel host key. The patched installer left three keys (Fedora 41, R4.3, R4.3 unstable), and `rpmcanon` refused it with "No key available!". In all three installs, the other post-scripts ran, packages signed with the retained keys verified, and qvm-template accepted the copied Whonix gateway template. On another patched install, initial setup with defaults installed all four templates; sys-net, sys-firewall, sys-usb and sys-whonix ran. I didn't test a devel ISO install, a complete `qubes-dom0-update` run, real hardware, or a UEFI boot through GRUB. [All logs](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/097f5592854d97b0c32f21446f71443cd5df188f/proofs/QubesOS__qubes-anaconda__42/README.md)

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
