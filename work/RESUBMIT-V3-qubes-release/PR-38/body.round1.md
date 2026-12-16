A compromised UpdateVM can't sign anything, but it controls which files dom0 receives as updates, and dom0 accepts any of them that is signed by a key in its rpmdb. On Qubes OS 4.3.2 with the keys of a fresh install, dom0 accepted a devel build of qubes-rpm-oxide sent by the UpdateVM and offered it as an upgrade over the R4.3 one. With this change, dom0 refused that build.

This works because a default R4.3.2 install trusts two keys that no dom0 repository uses: the R4.3 community templates key `b8d0b898` and the devel host key `1cbe626c`. The UpdateVM can only send packages that Qubes OS signed with them, but those include devel builds. Every dom0 installed from an R4.3 ISO has the templates key. R4.3.2 installs also have the devel key, because qubes-release ships its key file since 4.3-5. Systems upgraded from R4.2 may still have the R4.2 templates key `6d5c71b3`.

The installer imports every key file in /etc/pki/rpm-gpg. QubesOS/qubes-anaconda#42 changes that for new installs, and this PR handles existing ones. The current cleanup can't do it. It doesn't list these keys, and its single `rpm -e` removes nothing when any of its 11 keys is missing. Fresh R4.3 installs have none of them.

On update, this removes the R4.2, R4.3 and devel community templates keys. On a release, it also removes the devel host key, unless qubes-repo-devel is installed when the timer fires. It removes the keys one at a time and skips the ones that aren't installed. The package still ships and imports the same keys, and the cleanup still runs 5 minutes after the update. dom0 doesn't need the removed keys: qvm-template checks templates with its own key files, and qubes-repo-devel imports the devel host key itself.

qubes-repo-devel imports that key through its own timer, a few seconds after it is installed. So the check for it runs when the cleanup timer fires, not in `%posttrans`. Otherwise a qubes-repo-devel installed during the 5-minute delay would lose its key. On main the devel host key is the release key, so the `%if` leaves this part out there.

This is meant for R4.3 too, and it cherry-picks onto `release4.3` with the same diff. main already has QubesOS/qubes-core-admin-linux#254, which checks updates against the keys of the enabled repositories. `release4.3` doesn't have it.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on a Qubes OS 4.3.2 dom0 in a KVM virtual machine, with the keys of a fresh install and the package built by this repository's CI job from `release4.3` plus this commit. A script in the UpdateVM sent a chosen signed RPM through the normal qubes.ReceiveUpdates path, and dom0 ran `qubes-dom0-update --clean --downloadonly -y`. With stock 4.3-6, dom0 accepted the devel build. After the real timer removed `b8d0b898` and `1cbe626c`, dom0 refused the devel build and still accepted the R4.3 build and a Fedora 41 package. A qubes-repo-devel installed after the update but before the timer fired kept the devel key. I didn't test a devel dom0 live, only its build and its scriptlet in a container, and I didn't test a real system upgraded from R4.2.

Full logs, scripts and build logs: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

Before, stock qubes-release-4.3-6:
```
qubes-rpm-oxide.x86_64 0.2.9-1.1.fc41 qubes-dom0-cached
qubes-dom0-update exit: 0
  received: qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
  signed by key: EdDSA/SHA256, Mon 22 Dec 2025 01:24:29 PM UTC, Key ID c7abbe591cbe626c
```

After, once the timer fired:
```
dom0 rpmdb keys after the timer fired:
  7f3fada4  Qubes OS Release 4.3 Signing Key public key
  9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
  e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
--- the UpdateVM sends the devel build again
qubes-dom0-update exit: 1
  errors: Error canonicalizing /var/tmp/qubes-updates-tmpygjietg8.UNTRUSTED/qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
--- regression: the UpdateVM sends the R4.3 build
qubes-dom0-update exit: 0
  received: qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
--- regression: the UpdateVM sends a Fedora 41 package
qubes-dom0-update exit: 0
  received: tree-2.1.0-6.fc41.x86_64.rpm
```

</details>

Related to QubesOS/qubes-issues#11404

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the builds, the container checks and the live test on Qubes OS 4.3.2, with nothing checked by hand.
