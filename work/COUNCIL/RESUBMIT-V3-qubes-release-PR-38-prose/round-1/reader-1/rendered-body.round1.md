A compromised UpdateVM can't sign packages, but it chooses which updates dom0 receives. dom0 accepts any package signed by a key in its rpmdb. On Qubes OS 4.3.2 with the keys of a fresh install, dom0 accepted a devel build of qubes-rpm-oxide sent by the UpdateVM and offered it as an upgrade over the R4.3 one. With this change, dom0 refused that build.

A default R4.3.2 install trusts two keys no dom0 repository uses: the R4.3 community templates key `b8d0b898` and the devel host key `1cbe626c`. Only packages Qubes OS already signed with those keys qualify, including devel builds. Every dom0 installed from an R4.3 ISO has the templates key. R4.3.2 installs also have the devel key, shipped since qubes-release 4.3-5. Systems upgraded from R4.2 may still have the R4.2 templates key `6d5c71b3`.

The installer imports every key file in /etc/pki/rpm-gpg. QubesOS/qubes-anaconda#42 changes that for new installs, and this PR handles existing ones. The current cleanup omits these keys, and its single `rpm -e` removes nothing if any of its 11 keys is missing. Fresh R4.3 installs have none of them.

On update, this removes the R4.2, R4.3 and devel community templates keys. On a release, it also removes the devel host key, unless qubes-repo-devel is installed when the timer fires. It removes keys individually, skipping missing ones. The package ships and imports the same keys. Cleanup runs 5 minutes after the update. qvm-template checks templates with its own key files.

qubes-repo-devel's own timer imports the devel host key seconds after installation. Checking in `%posttrans` instead of at cleanup would remove that key if qubes-repo-devel was installed during the 5-minute delay. On `main`, the devel host key is the release key, so cleanup skips it.

The intended R4.3 backport cherry-picks onto `release4.3` unchanged. Only `main` has QubesOS/qubes-core-admin-linux#254, which checks updates against enabled repositories' keys.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Related to QubesOS/qubes-issues#11404

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the builds, the container checks and the live test on Qubes OS 4.3.2, with nothing checked by hand.
