dom0-update: verify packages with the enabled repos' keys only [sec:mid]

A compromised UpdateVM can get dom0 to take packages from repositories that the update doesn't use. qubes-receive-updates accepts whatever the UpdateVM sends, at any time, if any key in dom0's RPM database signed it. On a fresh R4.3 install that database also holds the devel and community templates keys (QubesOS/qubes-issues#11404). The UpdateVM is untrusted in the Qubes threat model, and in the runs below main accepts a devel-signed build while `qubes-dom0-update` runs, and dnf lists it as an upgrade. It can only pick among packages signed with keys that dom0 already has. Parallel transfers also each get their own 90% of the free space and race on `/var/lib/qubes/updates/rpm`.

As suggested in the review, qubes-dom0-update now writes the keys of the repositories that the UpdateVM's dnf uses for the run to `/var/lib/qubes/updates/keyring.asc` before the download, and removes the file once the packages are received. qubes-receive-updates refuses a transfer while the file is missing, checks the packages against its keys only (imported into a temporary RPM database for the existing `rpmkeys -K` check), and holds a lock on it, so one transfer runs at a time.

A small helper, `qubes-export-repo-keys`, picks the keys, so that part has tests. It runs `dnf --dump-repo-config` on `/etc/yum.repos.d` with the options from `UPDATEVM_OPTS` that select repositories or set the release or variables in `gpgkey` (`--enablerepo`, `--disablerepo`, `--repo`, `--repoid`, `--releasever`, `--setopt`, `--setvar`), in their order. So qubes-dist-upgrade's `--releasever` call (STAGE 2) gets that release's key. The other options stay out: `--dump-repo-config` refuses options of dnf commands such as `--allowerasing`, and with a command dnf would also run it. A `gpgkey` that isn't a local file is skipped with a warning, and with no key left the update stops before the download. The file is mode 0644 because qubes-receive-updates reads it as the user.

Tested in a nested Qubes OS 4.3.2 lab (KSM on at L0) with `qubes-core-dom0-linux` RPMs built from this branch and from main (f2120f6), installed with `rpm -U`. For the cases below, the UpdateVM (`sys-firewall`) ran a stand-in for its download script that sends what the test names, as a compromised UpdateVM could. Stock 4.3.26 behaves like main in each.

| The UpdateVM sends | main | This PR |
|---|---|---|
| A Qubes-signed package while no update runs | accepted into the dom0 cache | refused: `No dom0 update in progress` |
| During an update, a devel-signed package | accepted, dnf lists it as an upgrade | refused: `digests SIGNATURES NOT OK` |
| During an update, an unstable-signed package | accepted | refused; accepted with `--enablerepo=`, `--repo=`, `--repoid=` or `--setopt=...enabled=1` for `qubes-dom0-unstable` |
| During qubes-dist-upgrade's STAGE 2 call (`--action=update --releasever=4.4 qubes-release`), `qubes-release` signed with a stand-in R4.4 key that was placed and imported first, as the script does | accepted | accepted, the keyring holds the stand-in key |
| The same package during a plain update | accepted | refused |
| During an update, 4 transfers at once | 4 `qfile-dom0-unpacker`, `FileNotFoundError` tracebacks | 1; the other 3 get `Another update transfer is in progress` |

With the real download script, these work as on main and the file is gone after each run: a tzdata update done the way the updater GUI does it (`--refresh --check-only`, then `-y`), `--enablerepo=qubes-dom0-current-testing`, the STAGE 2 call with `--releasever=4.3`, and `--check-only`. With umask 077 the file is still mode 0644, and the transfer works. `vmupdate/tests/test_export_repo_keys.py` passes with dnf5 in Fedora 41 and in the CI image. A container run of the UpdateVM's own download script with 15 qubes-dom0-update command lines found the keyring matching the repositories its dnf used in each.

Not run: real hardware, an UpdateVM with dnf4 instead of dnf5, the progress-reporting path for UpdateVMs with 4.4 agent packages, and a real upgrade to R4.4 (there is no R4.4 repository or key yet, so a stand-in key was used). On release4.3 this needs a manual merge.

Record and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c3e94171e5e251094a6d3a5c1e85a69cb6c4921a/proofs/QubesOS__qubes-core-admin-linux__254-keyring/README.md

<details><summary>This PR: the stand-in UpdateVM cases</summary>

```

=== [rework] environment
hostname: dom0  boot_id: dc06f715-8bb8-4f57-afd0-fb617ae0ad11  date: 2026-12-14T05:48:03Z
private nested Qubes OS 4.3.2 lab (QEMU/KVM on an AWS host), KSM on at L0
Qubes release 4.3.2 (R4.3)
updatevm: sys-firewall, template default-dvm
qubes-core-dom0-linux-4.4.1-1.r2v2.fc41.x86_64
qubes-core-dom0-linux-kernel-install-4.4.1-1.r2v2.fc41.x86_64
qubes-release-4.3-6.fc41.noarch
qubes-utils-libs-4.3.20-1.fc41.x86_64
rpm-4.20.1-1.fc41.x86_64
dnf5-5.2.17.0-1.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
qubes-rpm-oxide-0.2.9-1.fc41.x86_64
tzdata-2025b-1.fc41.noarch
keys in dom0's RPM database:
  1cbe626c  Qubes OS Devel Host Packages Signing Key public key
  7f3fada4  Qubes OS Release 4.3 Signing Key public key
  93717b0f  Test key standing in for the Qubes OS 4.4 release key (lab only) <lab-test@invalid> public key
  9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
  b8d0b898  Qubes OS Release 4.3 Community Templates Signing Key public key
  e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
1e6422b7eddc414d67fb40c6ee329f3d6b87f45253eb1e509c19d4605e0a8705  /usr/bin/qubes-dom0-update
d636c68f61634a8da9f0d547093e51606626b653887f5a44725bae15269a054d  /usr/libexec/qubes/qubes-receive-updates
bc53ff79fac76994909fa8cdcd8f126e9f85ad72c8fc1313a33db37512d669de  /usr/lib/qubes/qubes-export-repo-keys
rpm -V qubes-core-dom0-linux: clean
  updatevm: a4f0dcfb9317a2ef3539e1991bb54691e1b437d39ba7352bc3e53113b850e180  kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm
  updatevm: 3e27c54f88cb51a0ac8a7176a59cd8f1beadfc5bf5882b59cab1e2a1b1ed667a  qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
  updatevm: fe1aaf60fa0882b36d6139d6a1fe9ba4ebf4a1291f73cc07e85109f9321937ff  qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
  updatevm: b38c820783ce6a0b226cf1a366be66dd31581235cbee44e724d584ed6dd3cf8b  r44/qubes-release-4.3-6.fc41.noarch.rpm
  updatevm: dc85ca170f007406e1a7e15afddbd8518ce8ada7187dd1645eec760fec8605ae  sender.py
  updatevm: 752f312e50590606a033141ede009dbe148240fe5fabb0d5fdb7e206e459680e  fake-download.sh

=== [rework] S1 (no update running): the UpdateVM sends the R4.3-signed package while no qubes-dom0-update runs
  updatevm$ qrexec-client-vm dom0 qubes.ReceiveUpdates qfile-agent qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
EOF
  sender exit: 1
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent
    qrexec log | No dom0 update in progress

=== [rework] S2: during qubes-dom0-update the UpdateVM sends a devel-signed package (that repository is not enabled)
  $ qubes-dom0-update --clean --downloadonly -y
  keyring.asc while qubes-dom0-update runs: mode 644, keys:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | 
  exit: 1
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent
    qrexec log | Error while verifying qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm signature: b'/var/lib/qubes/updates/rpm/qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm: digests SIGNATURES NOT OK\n'

=== [rework] S3: during qubes-dom0-update the UpdateVM opens 4 transfers at once (16 MiB each, held open 8 s)
  qfile-dom0-unpacker processes 2.5 s after the first transfer started: 1
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | *** ERROR while receiving updates:
    | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmp8__g8oai.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    | --> if you want to use packages that were downloaded correctly, use dnf directly now
    | --> otherwise, you can use --clean to remove left-over packages
  exit: 1
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent
    qrexec log | Another update transfer is in progress
    qrexec log | Another update transfer is in progress
    qrexec log | Another update transfer is in progress
    qrexec log | EOF
    qrexec log | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmp8__g8oai.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.

=== [rework] S4: during qubes-dom0-update the UpdateVM sends an unstable-signed package
  -- without --enablerepo
  $ qubes-dom0-update --clean --downloadonly -y
  keyring.asc while qubes-dom0-update runs: mode 644, keys:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | 
  exit: 1
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent
    qrexec log | Error while verifying kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm signature: b'/var/lib/qubes/updates/rpm/kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm: digests SIGNATURES NOT OK\n'
  -- with --enablerepo=qubes-dom0-unstable
  $ qubes-dom0-update --clean --downloadonly -y --enablerepo=qubes-dom0-unstable
  keyring.asc while qubes-dom0-update runs: mode 644, keys:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   1.5 MiB/s |   1.5 KiB |  00m00s
    | Repositories loaded.
  exit: 0
  /var/lib/qubes/updates/rpm: kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm: Signature   : EdDSA/SHA256, Fri Jan 30 17:43:44 2026, Key ID 4baabfdb9baef944

=== [rework] J1: release change as qubes-dist-upgrade STAGE 2 does it, with --releasever=4.4; the UpdateVM sends qubes-release signed with the stand-in R4.4 key
  $ qubes-dom0-update --clean --best --allowerasing -y --action=update --releasever=4.4 qubes-release
  keyring.asc while qubes-dom0-update runs: mode 644, keys:
    93717b0f  Test key standing in for the Qubes OS 4.4 release key (lab only) <lab-test@invalid> public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | Using sys-firewall as UpdateVM for Dom0
    | Performing update. This may take a while...
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
    | Nothing to do.
  exit: 0
  /var/lib/qubes/updates/rpm: qubes-release-4.3-6.fc41.noarch.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  qubes-release-4.3-6.fc41.noarch.rpm: Signature   : RSA/SHA256, Mon Dec 14 05:14:56 2026, Key ID 35493ed293717b0f
qubes-release-4.3-6.fc41.noarch

=== [rework] J1b: the same package (stand-in R4.4 key, imported in dom0's RPM database) during a plain update
  $ qubes-dom0-update --clean --downloadonly -y
  keyring.asc while qubes-dom0-update runs: mode 644, keys:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | 
  exit: 1
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent
    qrexec log | Error while verifying qubes-release-4.3-6.fc41.noarch.rpm signature: b'/var/lib/qubes/updates/rpm/qubes-release-4.3-6.fc41.noarch.rpm: digests SIGNATURES NOT OK\n'

=== [rework] J2: --repo=qubes-dom0-unstable, the UpdateVM sends the unstable-signed package
  $ qubes-dom0-update --clean --downloadonly -y --repo=qubes-dom0-unstable
  keyring.asc while qubes-dom0-update runs: mode 644, keys:
    9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
  exit: 0
  /var/lib/qubes/updates/rpm: kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm: Signature   : EdDSA/SHA256, Fri Jan 30 17:43:44 2026, Key ID 4baabfdb9baef944

=== [rework] J3: --setopt=qubes-dom0-unstable.enabled=1, the UpdateVM sends the unstable-signed package
  $ qubes-dom0-update --clean --downloadonly -y --setopt=qubes-dom0-unstable.enabled=1
  keyring.asc while qubes-dom0-update runs: mode 644, keys:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
  exit: 0
  /var/lib/qubes/updates/rpm: kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm: Signature   : EdDSA/SHA256, Fri Jan 30 17:43:44 2026, Key ID 4baabfdb9baef944

=== [rework] J4: --repoid=qubes-dom0-unstable, the UpdateVM sends the unstable-signed package
  $ qubes-dom0-update --clean --downloadonly -y --repoid=qubes-dom0-unstable
  keyring.asc while qubes-dom0-update runs: mode 644, keys:
    9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
  exit: 0
  /var/lib/qubes/updates/rpm: kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm: Signature   : EdDSA/SHA256, Fri Jan 30 17:43:44 2026, Key ID 4baabfdb9baef944
    qrexec log | 2026-12-14 05:50:37.025 qrexec-daemon[18119]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout
    qrexec log | 2026-12-14 05:50:37.025 qrexec-daemon[18119]: qrexec-daemon-common.c:540:run_qrexec_to_dom0: qrexec connection timeout
    qrexec log | 2026-12-14 05:50:37.077 qrexec-daemon[5834]: qrexec-daemon.c:827:reap_children: qrexec-policy-exec for connection SOCKET12 exited with code 125, but the response (allow) was already sent

=== [rework] U: qubes-dom0-update run with umask 077, the UpdateVM sends the R4.3-signed package
  $ umask 077; qubes-dom0-update --clean --downloadonly -y
  keyring.asc while qubes-dom0-update runs: mode 644, keys:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
  exit: 0
  /var/lib/qubes/updates/rpm: qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Wed May 28 12:52:10 2025, Key ID 1c3d9b627f3fada4

=== [rework] S6: the UpdateVM side fails before sending anything
  $ qubes-dom0-update --clean --downloadonly -y
  keyring.asc while qubes-dom0-update runs: mode 644, keys:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | fake download: failing on purpose
    | 
  exit: 1
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent

=== [rework] S1 (after the qubes-dom0-update runs above): the UpdateVM sends the R4.3-signed package while no qubes-dom0-update runs
  updatevm$ qrexec-client-vm dom0 qubes.ReceiveUpdates qfile-agent qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
EOF
  sender exit: 1
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent
    qrexec log | No dom0 update in progress

=== [rework] fake done 2026-12-14T05:51:34Z
```

</details>

<details><summary>main: the same cases</summary>

These ran after the runs of this PR, in the same dom0 boot, with main's build installed again, so the log calls them `main-again`.

```

=== [main-again] environment
hostname: dom0  boot_id: dc06f715-8bb8-4f57-afd0-fb617ae0ad11  date: 2026-12-14T05:58:54Z
private nested Qubes OS 4.3.2 lab (QEMU/KVM on an AWS host), KSM on at L0
Qubes release 4.3.2 (R4.3)
updatevm: sys-firewall, template default-dvm
qubes-core-dom0-linux-4.4.1-1.r2main.fc41.x86_64
qubes-core-dom0-linux-kernel-install-4.4.1-1.r2main.fc41.x86_64
qubes-release-4.3-6.fc41.noarch
qubes-utils-libs-4.3.20-1.fc41.x86_64
rpm-4.20.1-1.fc41.x86_64
dnf5-5.2.17.0-1.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
qubes-rpm-oxide-0.2.9-1.fc41.x86_64
tzdata-2025b-1.fc41.noarch
keys in dom0's RPM database:
  1cbe626c  Qubes OS Devel Host Packages Signing Key public key
  7f3fada4  Qubes OS Release 4.3 Signing Key public key
  93717b0f  Test key standing in for the Qubes OS 4.4 release key (lab only) <lab-test@invalid> public key
  9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
  b8d0b898  Qubes OS Release 4.3 Community Templates Signing Key public key
  e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
0b216784ed439e6a5ef7b4d49a0dff7fefeba07883b042cae33bab9b7c01a924  /usr/bin/qubes-dom0-update
7f251b8b99a390a9e8e82aed98f3815215fb9549715c189c653668469a4517c5  /usr/libexec/qubes/qubes-receive-updates
/usr/lib/qubes/qubes-export-repo-keys: not installed
rpm -V qubes-core-dom0-linux: clean
  updatevm: a4f0dcfb9317a2ef3539e1991bb54691e1b437d39ba7352bc3e53113b850e180  kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm
  updatevm: 3e27c54f88cb51a0ac8a7176a59cd8f1beadfc5bf5882b59cab1e2a1b1ed667a  qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
  updatevm: fe1aaf60fa0882b36d6139d6a1fe9ba4ebf4a1291f73cc07e85109f9321937ff  qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
  updatevm: b38c820783ce6a0b226cf1a366be66dd31581235cbee44e724d584ed6dd3cf8b  r44/qubes-release-4.3-6.fc41.noarch.rpm
  updatevm: dc85ca170f007406e1a7e15afddbd8518ce8ada7187dd1645eec760fec8605ae  sender.py
  updatevm: 752f312e50590606a033141ede009dbe148240fe5fabb0d5fdb7e206e459680e  fake-download.sh

=== [main-again] S1 (no update running): the UpdateVM sends the R4.3-signed package while no qubes-dom0-update runs
  updatevm$ qrexec-client-vm dom0 qubes.ReceiveUpdates qfile-agent qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
  sender exit: 0
  /var/lib/qubes/updates/rpm: qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Wed May 28 12:52:10 2025, Key ID 1c3d9b627f3fada4

=== [main-again] S2: during qubes-dom0-update the UpdateVM sends a devel-signed package (that repository is not enabled)
  $ qubes-dom0-update --clean --downloadonly -y
  keyring.asc while qubes-dom0-update runs: not created
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
    | qubes-rpm-oxide.x86_64 0.2.9-1.1.fc41 qubes-dom0-cached
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
    | Package                      Arch   Version        Repository             Size
    | Upgrading:
    |  qubes-rpm-oxide             x86_64 0.2.9-1.1.fc41 qubes-dom0-cached 913.4 KiB
    |    replacing qubes-rpm-oxide x86_64 0.2.9-1.fc41   anaconda          908.3 KiB
    | Transaction Summary:
    |  Upgrading:          1 package
    |  Replacing:          1 package
    | Total size of inbound packages is 276 KiB. Need to download 276 KiB.
    | After this operation, 5 KiB extra will be used (install 913 KiB, remove 908 KiB).
    | The operation will only download packages for the transaction.
    | [1/1] qubes-rpm-oxide-0:0.2.9-1.1.fc41. 100% |  12.8 MiB/s | 275.7 KiB |  00m00s
    | --------------------------------------------------------------------------------
    | [1/1] Total                             100% |  12.2 MiB/s | 275.7 KiB |  00m00s
    | Complete!
    | qubes-rpm-oxide.x86_64 0.2.9-1.1.fc41 qubes-dom0-cached
  exit: 0
  /var/lib/qubes/updates/rpm: qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm: Signature   : EdDSA/SHA256, Mon Dec 22 13:24:29 2025, Key ID c7abbe591cbe626c

=== [main-again] S3: during qubes-dom0-update the UpdateVM opens 4 transfers at once (16 MiB each, held open 8 s)
  qfile-dom0-unpacker processes 2.5 s after the first transfer started: 4
    | Downloading updates. This may take a while...
    | *** ERROR while receiving updates:
    | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpzvi_3p0f.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmp6b8_83v7.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmp9298hbhz.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpb5ggvlef.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    | --> if you want to use packages that were downloaded correctly, use dnf directly now
    | --> otherwise, you can use --clean to remove left-over packages
  exit: 1
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent
    qrexec log | EOF
    qrexec log | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpzvi_3p0f.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    qrexec log | EOF
    qrexec log | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmp6b8_83v7.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    qrexec log | Traceback (most recent call last):
    qrexec log |   File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 85, in handle_dom0updates
    qrexec log |     subprocess.check_call(["/usr/libexec/qubes/qfile-dom0-unpacker",
    qrexec log |     ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    qrexec log |         str(os.getuid()), tmp_dir, '--only-regular-files'])
    qrexec log |         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    qrexec log |   File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    qrexec log |     raise CalledProcessError(retcode, cmd)
    qrexec log | subprocess.CalledProcessError: Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmp6b8_83v7.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    qrexec log | During handling of the above exception, another exception occurred:
    qrexec log | Traceback (most recent call last):
    qrexec log |   File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 151, in <module>
    qrexec log |     main()
    qrexec log |     ~~~~^^
    qrexec log |   File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 147, in main
    qrexec log |     handle_dom0updates(updatevm)
    qrexec log |     ~~~~~~~~~~~~~~~~~~^^^^^^^^^^
    qrexec log |   File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 129, in handle_dom0updates
    qrexec log |     dom0updates_fatal(str(e))
    qrexec log |     ~~~~~~~~~~~~~~~~~^^^^^^^^
    qrexec log |   File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 58, in dom0updates_fatal
    qrexec log |     shutil.rmtree(updates_rpm_dir)
    qrexec log |     ~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^
    qrexec log |   File "/usr/lib64/python3.13/shutil.py", line 763, in rmtree
    qrexec log |     _rmtree_safe_fd(stack, onexc)
    qrexec log |     ~~~~~~~~~~~~~~~^^^^^^^^^^^^^^
    qrexec log |   File "/usr/lib64/python3.13/shutil.py", line 704, in _rmtree_safe_fd
    qrexec log |     onexc(func, path, err)
    qrexec log |     ~~~~~^^^^^^^^^^^^^^^^^
    qrexec log |   File "/usr/lib64/python3.13/shutil.py", line 665, in _rmtree_safe_fd
    qrexec log |     orig_st = os.lstat(name, dir_fd=dirfd)
    qrexec log | FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/qubes/updates/rpm'

    qrexec log | (2 more identical tracebacks, one per transfer; full log: logs/e2e-main-again-fake.log)
=== [main-again] S4: during qubes-dom0-update the UpdateVM sends an unstable-signed package
  -- without --enablerepo
  $ qubes-dom0-update --clean --downloadonly -y
  keyring.asc while qubes-dom0-update runs: not created
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
  exit: 0
  /var/lib/qubes/updates/rpm: kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm: Signature   : EdDSA/SHA256, Fri Jan 30 17:43:44 2026, Key ID 4baabfdb9baef944
  -- with --enablerepo=qubes-dom0-unstable
  $ qubes-dom0-update --clean --downloadonly -y --enablerepo=qubes-dom0-unstable
  keyring.asc while qubes-dom0-update runs: not created
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
  exit: 0
  /var/lib/qubes/updates/rpm: kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm: Signature   : EdDSA/SHA256, Fri Jan 30 17:43:44 2026, Key ID 4baabfdb9baef944

=== [main-again] J1: release change as qubes-dist-upgrade STAGE 2 does it, with --releasever=4.4; the UpdateVM sends qubes-release signed with the stand-in R4.4 key
  $ qubes-dom0-update --clean --best --allowerasing -y --action=update --releasever=4.4 qubes-release
  keyring.asc while qubes-dom0-update runs: not created
    | Using sys-firewall as UpdateVM for Dom0
    | Performing update. This may take a while...
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
    | Nothing to do.
  exit: 0
  /var/lib/qubes/updates/rpm: qubes-release-4.3-6.fc41.noarch.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  qubes-release-4.3-6.fc41.noarch.rpm: Signature   : RSA/SHA256, Mon Dec 14 05:14:56 2026, Key ID 35493ed293717b0f
qubes-release-4.3-6.fc41.noarch

=== [main-again] J1b: the same package (stand-in R4.4 key, imported in dom0's RPM database) during a plain update
  $ qubes-dom0-update --clean --downloadonly -y
  keyring.asc while qubes-dom0-update runs: not created
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
  exit: 0
  /var/lib/qubes/updates/rpm: qubes-release-4.3-6.fc41.noarch.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  qubes-release-4.3-6.fc41.noarch.rpm: Signature   : RSA/SHA256, Mon Dec 14 05:14:56 2026, Key ID 35493ed293717b0f

=== [main-again] J2: --repo=qubes-dom0-unstable, the UpdateVM sends the unstable-signed package
  $ qubes-dom0-update --clean --downloadonly -y --repo=qubes-dom0-unstable
  keyring.asc while qubes-dom0-update runs: not created
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
  exit: 0
  /var/lib/qubes/updates/rpm: kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm: Signature   : EdDSA/SHA256, Fri Jan 30 17:43:44 2026, Key ID 4baabfdb9baef944

=== [main-again] J3: --setopt=qubes-dom0-unstable.enabled=1, the UpdateVM sends the unstable-signed package
  $ qubes-dom0-update --clean --downloadonly -y --setopt=qubes-dom0-unstable.enabled=1
  keyring.asc while qubes-dom0-update runs: not created
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
  exit: 0
  /var/lib/qubes/updates/rpm: kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm: Signature   : EdDSA/SHA256, Fri Jan 30 17:43:44 2026, Key ID 4baabfdb9baef944

=== [main-again] J4: --repoid=qubes-dom0-unstable, the UpdateVM sends the unstable-signed package
  $ qubes-dom0-update --clean --downloadonly -y --repoid=qubes-dom0-unstable
  keyring.asc while qubes-dom0-update runs: not created
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
  exit: 0
  /var/lib/qubes/updates/rpm: kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm: Signature   : EdDSA/SHA256, Fri Jan 30 17:43:44 2026, Key ID 4baabfdb9baef944

=== [main-again] U: qubes-dom0-update run with umask 077, the UpdateVM sends the R4.3-signed package
  $ umask 077; qubes-dom0-update --clean --downloadonly -y
  keyring.asc while qubes-dom0-update runs: not created
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
  exit: 0
  /var/lib/qubes/updates/rpm: qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Wed May 28 12:52:10 2025, Key ID 1c3d9b627f3fada4

=== [main-again] S6: the UpdateVM side fails before sending anything
  $ qubes-dom0-update --clean --downloadonly -y
  keyring.asc while qubes-dom0-update runs: not created
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | fake download: failing on purpose
    | 
  exit: 1
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent

=== [main-again] S1 (after the qubes-dom0-update runs above): the UpdateVM sends the R4.3-signed package while no qubes-dom0-update runs
  updatevm$ qrexec-client-vm dom0 qubes.ReceiveUpdates qfile-agent qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
  sender exit: 0
  /var/lib/qubes/updates/rpm: qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Wed May 28 12:52:10 2025, Key ID 1c3d9b627f3fada4

=== [main-again] fake done 2026-12-14T06:01:17Z
```

</details>

<details><summary>This PR: normal use with the real download script</summary>

```

=== [rework] environment
hostname: dom0  boot_id: dc06f715-8bb8-4f57-afd0-fb617ae0ad11  date: 2026-12-14T05:51:34Z
private nested Qubes OS 4.3.2 lab (QEMU/KVM on an AWS host), KSM on at L0
Qubes release 4.3.2 (R4.3)
updatevm: sys-firewall, template default-dvm
qubes-core-dom0-linux-4.4.1-1.r2v2.fc41.x86_64
qubes-core-dom0-linux-kernel-install-4.4.1-1.r2v2.fc41.x86_64
qubes-release-4.3-6.fc41.noarch
qubes-utils-libs-4.3.20-1.fc41.x86_64
rpm-4.20.1-1.fc41.x86_64
dnf5-5.2.17.0-1.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
qubes-rpm-oxide-0.2.9-1.fc41.x86_64
tzdata-2025b-1.fc41.noarch
keys in dom0's RPM database:
  1cbe626c  Qubes OS Devel Host Packages Signing Key public key
  7f3fada4  Qubes OS Release 4.3 Signing Key public key
  93717b0f  Test key standing in for the Qubes OS 4.4 release key (lab only) <lab-test@invalid> public key
  9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
  b8d0b898  Qubes OS Release 4.3 Community Templates Signing Key public key
  e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
1e6422b7eddc414d67fb40c6ee329f3d6b87f45253eb1e509c19d4605e0a8705  /usr/bin/qubes-dom0-update
d636c68f61634a8da9f0d547093e51606626b653887f5a44725bae15269a054d  /usr/libexec/qubes/qubes-receive-updates
bc53ff79fac76994909fa8cdcd8f126e9f85ad72c8fc1313a33db37512d669de  /usr/lib/qubes/qubes-export-repo-keys
rpm -V qubes-core-dom0-linux: clean
  updatevm: a4f0dcfb9317a2ef3539e1991bb54691e1b437d39ba7352bc3e53113b850e180  kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm
  updatevm: 3e27c54f88cb51a0ac8a7176a59cd8f1beadfc5bf5882b59cab1e2a1b1ed667a  qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
  updatevm: fe1aaf60fa0882b36d6139d6a1fe9ba4ebf4a1291f73cc07e85109f9321937ff  qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
  updatevm: b38c820783ce6a0b226cf1a366be66dd31581235cbee44e724d584ed6dd3cf8b  r44/qubes-release-4.3-6.fc41.noarch.rpm
  updatevm: dc85ca170f007406e1a7e15afddbd8518ce8ada7187dd1645eec760fec8605ae  sender.py
  updatevm: 752f312e50590606a033141ede009dbe148240fe5fabb0d5fdb7e206e459680e  fake-download.sh

=== [rework] R1: normal dom0 update the way the 4.3 updater GUI runs it, with a real update available
  -- make an update available: downgrade tzdata through qubes-dom0-update
  $ qubes-dom0-update --action=downgrade -y tzdata
  keyring.asc while qubes-dom0-update runs: mode 644, keys:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | [1/1] tzdata-0:2024a-9.fc41.noarch      100% |   2.8 MiB/s | 714.7 KiB |  00m00s
    | --------------------------------------------------------------------------------
    | [1/1] Total                             100% |   2.8 MiB/s | 714.7 KiB |  00m00s
    | Complete!
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
    | Package             Arch   Version      Repository             Size
    | Downgrading:
    |  tzdata             noarch 2024a-9.fc41 qubes-dom0-cached   1.7 MiB
    |    replacing tzdata noarch 2025b-1.fc41 qubes-dom0-cached   1.6 MiB
    | Transaction Summary:
    |  Replacing:          1 package
    |  Downgrading:        1 package
    | Total size of inbound packages is 427 KiB. Need to download 427 KiB.
    | After this operation, 51 KiB extra will be used (install 2 MiB, remove 2 MiB).
    | [1/1] tzdata-0:2024a-9.fc41.noarch      100% |  22.0 MiB/s | 427.1 KiB |  00m00s
    | --------------------------------------------------------------------------------
    | [1/1] Total                             100% |  22.0 MiB/s | 427.1 KiB |  00m00s
    | Running transaction
    | [1/4] Verify package files              100% |   1.0 KiB/s |   1.0   B |  00m00s
    | [2/4] Prepare transaction               100% |  11.0   B/s |   2.0   B |  00m00s
    | [3/4] Downgrading tzdata-0:2024a-9.fc41 100% | 416.0   B/s | 100.0   B |  00m00s
    | [4/4] Removing tzdata-0:2025b-1.fc41.no 100% |   5.0 KiB/s |   1.8 KiB |  00m00s
    | Complete!
  exit: 0
  /var/lib/qubes/updates/rpm: qubes-release-4.3-6.fc41.noarch.rpm tzdata-2024a-9.fc41.noarch.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  qubes-release-4.3-6.fc41.noarch.rpm: Signature   : RSA/SHA256, Thu Oct  1 17:13:33 2026, Key ID 1c3d9b627f3fada4
  tzdata-2024a-9.fc41.noarch.rpm: Signature   : RSA/SHA256, Sun Jul 21 05:39:08 2024, Key ID d0622462e99d6ad1
tzdata-2024a-9.fc41.noarch
  -- the GUI's calls (progress_page.py), as user: --refresh --check-only, then -y
  $ sudo -u user sudo qubes-dom0-update --refresh --check-only
    | Using sys-firewall as UpdateVM for Dom0
    | Checking for dom0 updates...
    | Updating and loading repositories:
    |  Fedora 41 - x86_64 - Updates           100% |   9.0 KiB/s |   3.7 KiB |  00m00s
    |  Qubes Host Repository (updates)        100% |   7.8 KiB/s |   3.2 KiB |  00m00s
    |  Fedora 41 - x86_64                     100% |   9.1 KiB/s |   3.8 KiB |  00m00s
    | Repositories loaded.
    | Available updates: 
    | Upgrades
    | tzdata.noarch 2025b-1.fc41 updates
    | There are dom0 updates available
  exit: 100
  $ sudo -u user sudo qubes-dom0-update -y
  keyring.asc while qubes-dom0-update runs: mode 644, keys:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
    | tzdata.noarch 2025b-1.fc41 qubes-dom0-cached
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
    | Package             Arch   Version      Repository             Size
    | Upgrading:
    |  tzdata             noarch 2025b-1.fc41 qubes-dom0-cached   1.6 MiB
    |    replacing tzdata noarch 2024a-9.fc41 qubes-dom0-cached   1.7 MiB
    | Transaction Summary:
    |  Upgrading:          1 package
    |  Replacing:          1 package
    | Total size of inbound packages is 426 KiB. Need to download 426 KiB.
    | After this operation, 51 KiB will be freed (install 2 MiB, remove 2 MiB).
    | [1/1] tzdata-0:2025b-1.fc41.noarch      100% |  13.0 MiB/s | 425.7 KiB |  00m00s
    | --------------------------------------------------------------------------------
    | [1/1] Total                             100% |  12.6 MiB/s | 425.7 KiB |  00m00s
    | Running transaction
    | [1/4] Verify package files              100% |   1.0 KiB/s |   1.0   B |  00m00s
    | [2/4] Prepare transaction               100% |   8.0   B/s |   2.0   B |  00m00s
    | [3/4] Upgrading tzdata-0:2025b-1.fc41.n 100% | 454.0   B/s | 100.0   B |  00m00s
    | [4/4] Removing tzdata-0:2024a-9.fc41.no 100% |   4.5 KiB/s |   1.8 KiB |  00m00s
    | Complete!
  exit: 0
  /var/lib/qubes/updates/rpm: qubes-release-4.3-6.fc41.noarch.rpm tzdata-2024a-9.fc41.noarch.rpm tzdata-2025b-1.fc41.noarch.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  qubes-release-4.3-6.fc41.noarch.rpm: Signature   : RSA/SHA256, Thu Oct  1 17:13:33 2026, Key ID 1c3d9b627f3fada4
  tzdata-2024a-9.fc41.noarch.rpm: Signature   : RSA/SHA256, Sun Jul 21 05:39:08 2024, Key ID d0622462e99d6ad1
  tzdata-2025b-1.fc41.noarch.rpm: Signature   : RSA/SHA256, Sat Mar 29 23:57:45 2025, Key ID d0622462e99d6ad1
tzdata-2025b-1.fc41.noarch

=== [rework] R2: --enablerepo=qubes-dom0-current-testing (testing repository), real download
  $ qubes-dom0-update --enablerepo=qubes-dom0-current-testing --action=reinstall -y qubes-utils
  keyring.asc while qubes-dom0-update runs: mode 644, keys:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | [1/1] qubes-utils-0:4.3.20-1.fc41.x86_6 100% |   8.3 KiB/s |  33.7 KiB |  00m04s
    | --------------------------------------------------------------------------------
    | [1/1] Total                             100% |   8.1 KiB/s |  33.7 KiB |  00m04s
    | Complete!
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
    | Package                  Arch   Version       Repository             Size
    | Reinstalling:
    |  qubes-utils             x86_64 4.3.20-1.fc41 qubes-dom0-cached  50.8 KiB
    |    replacing qubes-utils x86_64 4.3.20-1.fc41 qubes-dom0-cached  50.8 KiB
    | Transaction Summary:
    |  Reinstalling:       1 package
    |  Replacing:          1 package
    | Total size of inbound packages is 30 KiB. Need to download 30 KiB.
    | After this operation, 0 B extra will be used (install 51 KiB, remove 51 KiB).
    | [1/1] qubes-utils-0:4.3.20-1.fc41.x86_6 100% |  25.2 KiB/s |  30.2 KiB |  00m01s
    | --------------------------------------------------------------------------------
    | [1/1] Total                             100% |  25.1 KiB/s |  30.2 KiB |  00m01s
    | Running transaction
    | [1/4] Verify package files              100% |   0.0   B/s |   1.0   B |  00m00s
    | [2/4] Prepare transaction               100% |   1.0   B/s |   2.0   B |  00m01s
    | [3/4] Reinstalling qubes-utils-0:4.3.20 100% |  54.0   B/s | 100.0   B |  00m02s
    | [4/4] Removing qubes-utils-0:4.3.20-1.f 100% |   0.0   B/s |  21.0   B |  01m00s
    | Complete!
  exit: 0
  /var/lib/qubes/updates/rpm: qubes-release-4.3-6.fc41.noarch.rpm qubes-utils-4.3.20-1.fc41.x86_64.rpm tzdata-2024a-9.fc41.noarch.rpm tzdata-2025b-1.fc41.noarch.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  qubes-release-4.3-6.fc41.noarch.rpm: Signature   : RSA/SHA256, Thu Oct  1 17:13:33 2026, Key ID 1c3d9b627f3fada4
  qubes-utils-4.3.20-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Sun Dec  6 04:35:15 2026, Key ID 1c3d9b627f3fada4
  tzdata-2024a-9.fc41.noarch.rpm: Signature   : RSA/SHA256, Sun Jul 21 05:39:08 2024, Key ID d0622462e99d6ad1
  tzdata-2025b-1.fc41.noarch.rpm: Signature   : RSA/SHA256, Sat Mar 29 23:57:45 2025, Key ID d0622462e99d6ad1
  qubes-utils qubes-utils-4.3.20-1.fc41.x86_64, INSTALLTIME before/after: 1797226712 / 1797227633

=== [rework] R3: qubes-dist-upgrade STAGE 2 call with --releasever of the running release, real download
  $ qubes-dom0-update --clean --best --allowerasing -y --action=update --releasever=4.3 qubes-release
  keyring.asc while qubes-dom0-update runs: mode 644, keys:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | Using sys-firewall as UpdateVM for Dom0
    | Performing update. This may take a while...
    | Removed 30 files, 19 directories (total of 110 MiB). 0 errors occurred.
    | Updating and loading repositories:
    |  Fedora 41 - x86_64 - Updates           100% |   2.2 MiB/s |  11.5 MiB |  00m05s
    |  Fedora 41 - x86_64                     100% |   6.6 MiB/s |  61.2 MiB |  00m09s
    |  Qubes Host Repository (updates)        100% |  46.3 KiB/s | 458.4 KiB |  00m10s
    | Repositories loaded.
    | Nothing to do.
    | No packages downloaded
    | Nothing downloaded
  exit: 0
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent
  -- the same with --action=reinstall, so that qubes-release is downloaded and received
  $ qubes-dom0-update --clean --best --allowerasing -y --action=reinstall --releasever=4.3 qubes-release
  keyring.asc while qubes-dom0-update runs: mode 644, keys:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | Repositories loaded.
    | Package                    Arch   Version    Repository             Size
    | Reinstalling:
    |  qubes-release             noarch 4.3-6.fc41 qubes-dom0-cached 223.3 KiB
    |    replacing qubes-release noarch 4.3-6.fc41 qubes-dom0-cached 223.3 KiB
    | Transaction Summary:
    |  Reinstalling:       1 package
    |  Replacing:          1 package
    | Total size of inbound packages is 64 KiB. Need to download 64 KiB.
    | After this operation, 0 B extra will be used (install 223 KiB, remove 223 KiB).
    | [1/1] qubes-release-0:4.3-6.fc41.noarch 100% |   2.5 MiB/s |  64.4 KiB |  00m00s
    | --------------------------------------------------------------------------------
    | [1/1] Total                             100% |   2.4 MiB/s |  64.4 KiB |  00m00s
    | Running transaction
    | [1/4] Verify package files              100% |   0.0   B/s |   1.0   B |  00m00s
    | [2/4] Prepare transaction               100% |  19.0   B/s |   2.0   B |  00m00s
    | [3/4] Reinstalling qubes-release-0:4.3- 100% |   1.6 KiB/s | 100.0   B |  00m00s
    | [4/4] Removing qubes-release-0:4.3-6.fc 100% |  52.0   B/s |  25.0   B |  00m00s
    | >>> Running %posttrans scriptlet: qubes-release-0:4.3-6.fc41.noarch             
    | >>> Finished %posttrans scriptlet: qubes-release-0:4.3-6.fc41.noarch            
    | >>> Scriptlet output:                                                           
    | >>> Running timer as unit: run-rb710ea0abf084b96b0f6ae98d35e2423.timer          
    | >>> Will run service as unit: run-rb710ea0abf084b96b0f6ae98d35e2423.service     
    | >>>                                                                             
    | Complete!
  exit: 0
  /var/lib/qubes/updates/rpm: qubes-release-4.3-6.fc41.noarch.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  qubes-release-4.3-6.fc41.noarch.rpm: Signature   : RSA/SHA256, Thu Oct  1 17:13:33 2026, Key ID 1c3d9b627f3fada4
  qubes-release qubes-release-4.3-6.fc41.noarch, INSTALLTIME before/after: 1797226972 / 1797227917

=== [rework] R4: check for updates (--check-only)
  $ qubes-dom0-update --check-only
  keyring.asc while qubes-dom0-update runs: not created
    | Using sys-firewall as UpdateVM for Dom0
    | Checking for dom0 updates...
    | Updating and loading repositories:
    |  Fedora 41 - x86_64 - Updates           100% |   5.2 KiB/s |   3.7 KiB |  00m01s
    |  Qubes Host Repository (updates)        100% |   4.5 KiB/s |   3.2 KiB |  00m01s
    |  Fedora 41 - x86_64                     100% |   5.2 KiB/s |   3.8 KiB |  00m01s
    | Repositories loaded.
    | No new updates available
    | No dom0 updates available
  exit: 0
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent

=== [rework] real done 2026-12-14T05:58:49Z
```

</details>

<details><summary>Tests of the key selection: unit tests, mutants, and the comparison with the UpdateVM's dnf</summary>

In these logs `rework` is this PR, and `bd41250` is an earlier, unpushed version that gave the key export only `--enablerepo` and `--disablerepo`. It is kept as a control: the tests and the comparison both catch its mistake.

```
===== 1. new tests on the commit, CI image (uid 1000, no network)
dnf5 version 5.4.6.0
============================= test session starts ==============================
platform linux -- Python 3.15.2, pytest-9.1.1, pluggy-1.6.0 -- /usr/sbin/python3
rootdir: /w/head
plugins: mock-3.15.1, requests-mock-1.12.1, cov-7.1.0
collecting ... collected 14 items

vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--exclude=qubes-template-* -y-4.3-primary] PASSED [  7%]
vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--exclude=qubes-template-* --clean --best --allowerasing -y --action=update --releasever=4.4 qubes-release-4.4-primary] PASSED [ 14%]
vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--setvar=releasever=4.4-4.4-primary] PASSED [ 21%]
vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--enablerepo=qubes-dom0-unstable-4.3-primary 4.3-unstable] PASSED [ 28%]
vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--setopt=qubes-dom0-unstable.enabled=1-4.3-primary 4.3-unstable] PASSED [ 35%]
vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--repo=qubes-dom0-unstable-4.3-unstable] PASSED [ 42%]
vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--repoid=qubes-dom0-unstable-4.3-unstable] PASSED [ 50%]
vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--disablerepo=qubes-dom0-current --enablerepo=qubes-dom0-unstable-4.3-unstable] PASSED [ 57%]
vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--disable-repo=qubes-dom0-current --enable-repo=qubes-dom0-unstable-4.3-unstable] PASSED [ 64%]
vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--enablerepo=qubes-dom0-unstable --setopt=qubes-dom0-unstable.enabled=0-4.3-primary] PASSED [ 71%]
vmupdate/tests/test_export_repo_keys.py::test_unusable_keys PASSED       [ 78%]
vmupdate/tests/test_export_repo_keys.py::test_no_keys PASSED             [ 85%]
vmupdate/tests/test_export_repo_keys.py::test_dnf_error PASSED           [ 92%]
vmupdate/tests/test_export_repo_keys.py::test_keyring_readable_with_strict_umask PASSED [100%]

============================== 14 passed in 0.47s ==============================

===== 3. mutants: each change to the helper below must turn tests red
  --- bd41250-rule: <         --enablerepo=*|--disablerepo=*|--enable-repo=*|--disable-repo=*|\ <         --repo=*|--repoid=*|--releasever=*|--setopt=*|--setvar=*) >         --enablerepo=*|--disablerepo=*) < cat -- "${keys[@]}" > "$keyring"
      FAILED vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--exclude=qubes-template-* --clean --best --allowerasing -y --action=update --releasever=4.4 qubes-release-4.4-primary]
      FAILED vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--setvar=releasever=4.4-4.4-primary]
      FAILED vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--setopt=qubes-dom0-unstable.enabled=1-4.3-primary 4.3-unstable]
      FAILED vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--repo=qubes-dom0-unstable-4.3-unstable]
      FAILED vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--repoid=qubes-dom0-unstable-4.3-unstable]
      FAILED vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--disable-repo=qubes-dom0-current --enable-repo=qubes-dom0-unstable-4.3-unstable]
      FAILED vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--enablerepo=qubes-dom0-unstable --setopt=qubes-dom0-unstable.enabled=0-4.3-primary]
      FAILED vmupdate/tests/test_export_repo_keys.py::test_keyring_readable_with_strict_umask
      8 failed, 6 passed in 0.57s
  --- no-releasever: <         --repo=*|--repoid=*|--releasever=*|--setopt=*|--setvar=*) >         --repo=*|--repoid=*|--setopt=*|--setvar=*) 
      FAILED vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--exclude=qubes-template-* --clean --best --allowerasing -y --action=update --releasever=4.4 qubes-release-4.4-primary]
      1 failed, 13 passed in 0.43s
  --- no-repo: <         --repo=*|--repoid=*|--releasever=*|--setopt=*|--setvar=*) >         --releasever=*|--setopt=*|--setvar=*) 
      FAILED vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--repo=qubes-dom0-unstable-4.3-unstable]
      FAILED vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--repoid=qubes-dom0-unstable-4.3-unstable]
      2 failed, 12 passed in 0.42s
  --- no-setvar: <         --repo=*|--repoid=*|--releasever=*|--setopt=*|--setvar=*) >         --repo=*|--repoid=*|--releasever=*|--setopt=*) 
      FAILED vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--setvar=releasever=4.4-4.4-primary]
      1 failed, 13 passed in 0.42s
  --- no-dnf5-spelling: <         --enablerepo=*|--disablerepo=*|--enable-repo=*|--disable-repo=*|\ >         --enablerepo=*|--disablerepo=*|\ 
      FAILED vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--disable-repo=qubes-dom0-current --enable-repo=qubes-dom0-unstable-4.3-unstable]
      1 failed, 13 passed in 0.42s
  --- no-setopt: <         --repo=*|--repoid=*|--releasever=*|--setopt=*|--setvar=*) >         --repo=*|--repoid=*|--releasever=*|--setvar=*) 
      FAILED vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--setopt=qubes-dom0-unstable.enabled=1-4.3-primary 4.3-unstable]
      FAILED vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--enablerepo=qubes-dom0-unstable --setopt=qubes-dom0-unstable.enabled=0-4.3-primary]
      2 failed, 12 passed in 0.43s
  --- no-chmod: < cat -- "${keys[@]}" > "$keyring" && chmod 0644 -- "$keyring" > cat -- "${keys[@]}" > "$keyring" 
      FAILED vmupdate/tests/test_export_repo_keys.py::test_keyring_readable_with_strict_umask
      1 failed, 13 passed in 0.41s
  --- no-exit-on-dnf-error: <         --dump-repo-config='*') || exit >         --dump-repo-config='*') 
      FAILED vmupdate/tests/test_export_repo_keys.py::test_dnf_error - AssertionErr...
      1 failed, 13 passed in 0.43s


===== logs/updatevm-equivalence.log, Fedora 41 part, without the lines that record the UpdateVM's
===== dnf command line (they are in the full log)
===== registry.fedoraproject.org/fedora:41
container: Fedora Linux 41 (Container Image), dnf5-5.2.17.0-1.fc41.x86_64
rpm-4.20.1-1.fc41.x86_64
1814c92ffa3d9d1f9c23013e3f5f66be73cd2af5685f0875c4fb387fc0880898  /w/qubes-dom0-update
6b6ecbe329ef8988b327e109e7473274fe49314544105d1acb5b91d42331cb3f  /w/qubes-export-repo-keys
344a298839ef0945fd141a120ff0a15e022be8de0c345d011b842f6477feb762  /w/qubes-dom0-update.bd41250
386228304d6eff843a0c13d0592daebd6929b831a745b5866abaa3d0f9782a1d  /w/qubes-download-dom0-updates.sh
error: package no is not installed
error: package package is not installed
error: package provides is not installed
error: package system-release(releasever) is not installed
system-release(releasever) provided by: qubes-release-4.3-6.fc41.noarch

--- qubes-dom0-update -y
  its repositories' keys:  fedora-41-test qubes-4.3-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         match
  keyring.asc, rework:  fedora-41-test qubes-4.3-primary         match

--- qubes-dom0-update --clean --best --allowerasing -y --action=update --releasever=4.4 qubes-release
  its repositories' keys:  fedora-41-test qubes-4.4-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         MISMATCH
  keyring.asc, rework:  fedora-41-test qubes-4.4-primary         match

--- qubes-dom0-update --clean --best --allowerasing --enablerepo=qubes-dom0-current-testing -y --action=update --releasever=4.4 qubes-release
  its repositories' keys:  fedora-41-test qubes-4.4-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         MISMATCH
  keyring.asc, rework:  fedora-41-test qubes-4.4-primary         match

--- qubes-dom0-update --repo=qubes-dom0-unstable
  its repositories' keys:  qubes-4.3-unstable 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         MISMATCH
  keyring.asc, rework:  qubes-4.3-unstable                       match

--- qubes-dom0-update --repoid=qubes-dom0-unstable
  its repositories' keys:  qubes-4.3-unstable 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         MISMATCH
  keyring.asc, rework:  qubes-4.3-unstable                       match

--- qubes-dom0-update --setopt=qubes-dom0-unstable.enabled=1
  its repositories' keys:  fedora-41-test qubes-4.3-primary qubes-4.3-unstable 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         MISMATCH
  keyring.asc, rework:  fedora-41-test qubes-4.3-primary qubes-4.3-unstable  match

--- qubes-dom0-update --enablerepo=qubes-dom0-unstable
  its repositories' keys:  fedora-41-test qubes-4.3-primary qubes-4.3-unstable 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary qubes-4.3-unstable  match
  keyring.asc, rework:  fedora-41-test qubes-4.3-primary qubes-4.3-unstable  match

--- qubes-dom0-update --enablerepo=qubes-dom0-unstable --setopt=qubes-dom0-unstable.enabled=0
  its repositories' keys:  fedora-41-test qubes-4.3-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary qubes-4.3-unstable  MISMATCH
  keyring.asc, rework:  fedora-41-test qubes-4.3-primary         match

--- qubes-dom0-update --disablerepo=qubes-dom0-current --enablerepo=qubes-dom0-unstable
  its repositories' keys:  fedora-41-test qubes-4.3-unstable 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-unstable        match
  keyring.asc, rework:  fedora-41-test qubes-4.3-unstable        match

--- qubes-dom0-update --disablerepo=fedora --enablerepo=qubes-dom0-current-testing -y
  its repositories' keys:  qubes-4.3-primary 
  keyring.asc, bd41250: qubes-4.3-primary                        match
  keyring.asc, rework:  qubes-4.3-primary                        match

--- qubes-dom0-update --setvar=releasever=4.4 -y
  its repositories' keys:  fedora-41-test qubes-4.4-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         MISMATCH
  keyring.asc, rework:  fedora-41-test qubes-4.4-primary         match

--- qubes-dom0-update --action=install --allowerasing pipewire pipewire-pulseaudio
  its repositories' keys:  fedora-41-test qubes-4.3-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         match
  keyring.asc, rework:  fedora-41-test qubes-4.3-primary         match

--- qubes-dom0-update --allowerasing --action=swap pipewire pulseaudio
  its repositories' keys:  fedora-41-test qubes-4.3-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         match
  keyring.asc, rework:  fedora-41-test qubes-4.3-primary         match

--- qubes-dom0-update --best --allowerasing -y --downloadonly --action=distro-sync
  its repositories' keys:  fedora-41-test qubes-4.3-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         match
  keyring.asc, rework:  fedora-41-test qubes-4.3-primary         match

--- qubes-dom0-update -- --releasever=4.4 qubes-release
  its repositories' keys:  fedora-41-test qubes-4.4-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         MISMATCH
  keyring.asc, rework:  fedora-41-test qubes-4.4-primary         match

rework: 15 of 15 command lines match the UpdateVM's dnf
===== registry.fedoraproject.org/fedora:41
rework: 15 of 15 command lines match the UpdateVM's dnf
===== registry.fedoraproject.org/fedora:44
rework: 15 of 15 command lines match the UpdateVM's dnf
```

</details>

Related to QubesOS/qubes-issues#11404

Written with AI assistance.
