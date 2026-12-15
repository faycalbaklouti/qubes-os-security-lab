# Tracker note from the #272 revision (QubesOS/qubes-builderv2)

Noticed while revising https://github.com/QubesOS/qubes-builderv2/pull/272. It is a separate, non-security bug on `main` (`12fc331`). No user has reported it, and non-security submissions are stopped (user, 14 Dec), so it stays here and isn't part of the PR.

## Signed buildinfo files can leave out some packages

`update-rpmbuildinfo` signs the list of packages a build produced (`Signed-Checksums-Sha256`). When one package listed in the buildinfo is missing next to it, the script stops listing there and signs only the entries before it, with exit status 0. The hashing loop runs inside the pipe to gpg, so the failing `sha256sum` or `stat` doesn't stop the script.

A listed package is missing in normal builds: `rpmbuildinfo` lists every RPM mock built (`find %{_rpmdir}`), but copy-out only takes the names the source stage predicted (`query-builtrpms`). dummy-psu builds `dummy-psu-debugsource`, which isn't predicted.

How to see it:

- 25 of 1,740 published R4.3 buildinfo files on yum.qubes-os.org (host fc41, vm fc42 and fc43, `current` and `current-testing`, read 15 Dec 2026) have fewer `Signed-Checksums-Sha256` entries than `Checksums-Sha256` entries: 16 distinct builds of anaconda, dummy-psu, libvirt-python, libwnck3 and xorg-x11-server. For example `dummy-psu-1.0.1-4.fc41.x86_64.buildinfo` lists 6 packages and signs 1. Script and data: `tmp/published-buildinfo-check.json` in this lane on aws2.
- Built locally with stock `main` (qubesos-ci container, local executor): dummy-psu 1.0.1-4 for host-fc41 lists 6 packages, `dummy-psu-debugsource` isn't copied out, and `qb package sign` exits 0 with 2 signed entries (proof `logs/phase2-sign.log`, Case B).

Effect: whoever checks a package against the signed buildinfo (for example a rebuilder) finds no signed checksum for the packages after the missing one. The RPMs themselves are still signed.

A possible fix: list only the files present, so the signed list covers every package that is published, or predict the extra debugsource names in `query-builtrpms`. Either changes what official builds sign, so it is its own change for the maintainers to decide; making a missing file an error (as the earlier head of #272 did) would make the sign stage fail for these five packages.
