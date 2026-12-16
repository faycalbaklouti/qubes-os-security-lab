A compromised UpdateVM can't sign packages, but it controls which updates dom0 receives. dom0 accepts any package signed by a key in its rpmdb. On Qubes OS 4.3.2 with the keys of a fresh install, dom0 accepted a devel build of qubes-rpm-oxide sent by the UpdateVM and offered it as an upgrade over the R4.3 one. With this change, dom0 refused that build.

A default R4.3.2 install trusts two keys no dom0 repository uses: the R4.3 community templates key `b8d0b898` and the devel host key `1cbe626c`. Every dom0 installed from an R4.3 ISO has the templates key. Systems upgraded from R4.2 may still have the R4.2 templates key `6d5c71b3`.

The installer imports every key file in /etc/pki/rpm-gpg. QubesOS/qubes-anaconda#42 changes that for new installs, and this PR handles existing ones. The current cleanup omits these keys, and its single `rpm -e` removes nothing if any of its 11 keys is missing.

On update, this removes the R4.2, R4.3 and devel community templates keys. On a release, it also removes the devel host key, unless qubes-repo-devel is installed when the timer fires. It removes keys individually, skipping missing ones. The package ships and imports the same keys. Cleanup still runs 5 minutes after the update. dom0 doesn't need the removed keys: qvm-template checks templates with its own key files.

qubes-repo-devel's own timer imports the devel host key seconds after installation. Checking in `%posttrans` instead of at cleanup would remove that key if qubes-repo-devel was installed during the 5-minute delay. On `main`, the devel host key is the release key, so cleanup skips it.

The intended R4.3 backport cherry-picks onto `release4.3` unchanged. Only `main` has QubesOS/qubes-core-admin-linux#254, which checks updates against enabled repositories' keys.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on a Qubes OS 4.3.2 dom0 in a KVM virtual machine, with the keys of a fresh install and the package built with this repository's CI job from `release4.3` plus this commit. A script in the UpdateVM sent a chosen signed RPM through the normal qubes.ReceiveUpdates path, and dom0 ran `qubes-dom0-update --clean --downloadonly -y`. After the real timer removed `b8d0b898` and `1cbe626c`, dom0 refused the devel build and still accepted the R4.3 build and a Fedora 41 package. qubes-repo-devel installed during the 5-minute delay kept the devel key. I didn't test a devel dom0 live, only its build and its scriptlet in a container, and I didn't test a real system upgraded from R4.2.

Full logs, scripts and build logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/aea13ad8cae230e510224cd80ef34cc4aff23eb9/proofs/QubesOS__qubes-qubes-release__38/README.md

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
