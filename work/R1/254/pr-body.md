qubes-receive-updates accepts packages whenever the UpdateVM sends them, and checks their signatures against every key in dom0's RPM database. On a fresh R4.3 install that database also has the devel and community templates keys (QubesOS/qubes-issues#11404), so a compromised UpdateVM can put a devel build into a normal dom0 update. Parallel transfers also each get their own 90% of the free space, and race on `/var/lib/qubes/updates/rpm`.

With this change, qubes-dom0-update writes the signing keys of the repositories enabled for the run, after `--enablerepo` and `--disablerepo`, to `/var/lib/qubes/updates/keyring.asc` before it starts the download, and removes the file once the packages are received. qubes-receive-updates refuses a transfer while that file is missing, checks the packages against its keys only (imported into a temporary RPM database for the existing `rpmkeys -K` check), and holds a lock on it, so one transfer runs at a time.

The key list comes from `dnf --dump-repo-config` on `/etc/yum.repos.d`, the repository files dom0 also sends to the UpdateVM, so dnf resolves `$releasever` and the repository options. A `gpgkey` that isn't a local `file://` path is skipped with a warning, so packages signed only by such a key are refused. If no key is left, for example with `--disablerepo='*'`, qubes-dom0-update stops before the download. A run killed with SIGKILL leaves the file behind until the next run, which removes it first.

Tested in a nested Qubes OS 4.3.2 lab (KSM on at L0) with `qubes-core-dom0-linux` RPMs built from this branch and from main (f2120f6), installed with `rpm -U`. For the cases below, the UpdateVM (`sys-firewall`) ran a stand-in for its download script that sends what the test names, as a compromised UpdateVM could. Stock 4.3.26 behaves like main in all four.

| The UpdateVM sends | main | This PR |
|---|---|---|
| A Qubes-signed package while no update runs | accepted into the dom0 cache | refused: `No dom0 update in progress` |
| During an update, a package signed by the devel key | accepted, dnf downloads it as an upgrade | refused: `digests SIGNATURES NOT OK` |
| During an update, a package signed by the R4.3 unstable key | accepted | refused; accepted with `--enablerepo=qubes-dom0-unstable` |
| During an update, 4 transfers at once | 4 `qfile-dom0-unpacker`, `FileNotFoundError` tracebacks | 1; the other 3 get `Another update transfer is in progress` |

With the real download script and this PR, a download, the install from the cache, `--check-only`, `qubes-vm-update --targets dom0`, and the updater GUI's two dom0 calls with a tzdata update available all worked, and the file was gone after each run. A container run of the key selection covers the disabled-repository, https, missing-key and no-key cases.

Not run: real hardware, and the progress-reporting path for UpdateVMs with 4.4 agent packages (the lab's templates have 4.3 agents). On release4.3 the qubes-dom0-update part needs a small manual merge, because that branch has no progress-reporting path.

Record and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/64a5a151e906cba389b9a8b83fc2c156ae0b9aef/proofs/QubesOS__qubes-core-admin-linux__254-keyring/README.md

<details><summary>main (f2120f6): the four cases</summary>

```
=== [control] environment
hostname: dom0  boot_id: 099f8b41-1f0b-4333-9dad-c653746d0fc1  date: 2026-12-12T23:56:33Z
nested Qubes OS 4.3.2 lab (QEMU/KVM), KSM on at L0
Qubes release 4.3.2 (R4.3)
updatevm: sys-firewall, template default-dvm
qubes-core-dom0-linux-4.4.1-1.r1main.fc41.x86_64
qubes-core-dom0-linux-kernel-install-4.4.1-1.r1main.fc41.x86_64
rpm-4.20.1-1.fc41.x86_64
dnf5-5.2.17.0-1.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
keys in dom0's RPM database:
  1cbe626c  Qubes OS Devel Host Packages Signing Key public key
  7f3fada4  Qubes OS Release 4.3 Signing Key public key
  9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
  b8d0b898  Qubes OS Release 4.3 Community Templates Signing Key public key
  e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
0b216784ed439e6a5ef7b4d49a0dff7fefeba07883b042cae33bab9b7c01a924  /usr/bin/qubes-dom0-update
7f251b8b99a390a9e8e82aed98f3815215fb9549715c189c653668469a4517c5  /usr/libexec/qubes/qubes-receive-updates
rpm -V qubes-core-dom0-linux: clean
  updatevm: a4f0dcfb9317a2ef3539e1991bb54691e1b437d39ba7352bc3e53113b850e180  kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm
  updatevm: 3e27c54f88cb51a0ac8a7176a59cd8f1beadfc5bf5882b59cab1e2a1b1ed667a  qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
  updatevm: fe1aaf60fa0882b36d6139d6a1fe9ba4ebf4a1291f73cc07e85109f9321937ff  qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
  updatevm: dc85ca170f007406e1a7e15afddbd8518ce8ada7187dd1645eec760fec8605ae  sender.py
  updatevm: 4484323c48d7401bf0029a6c0983f71ba4c9258393403cbfd4874bd7912394ad  fake-download.sh

=== [control] S1 (start): the UpdateVM sends a Qubes-signed package while no qubes-dom0-update runs
  updatevm$ qrexec-client-vm dom0 qubes.ReceiveUpdates qfile-agent qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
  sender exit: 0
  /var/lib/qubes/updates/rpm: qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Wed May 28 12:52:10 2025, Key ID 1c3d9b627f3fada4

=== [control] S2: during qubes-dom0-update the UpdateVM sends a package signed by the devel key (that repository is not enabled)
  $ qubes-dom0-update --clean --downloadonly -y
  keyring.asc while qubes-dom0-update runs: not created
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
    | qubes-rpm-oxide.x86_64 0.2.9-1.1.fc41 qubes-dom0-cached
    | Updating and loading repositories:
    | Repositories loaded.
    | Package                      Arch   Version        Repository             Size
    | Upgrading:
    |  qubes-rpm-oxide             x86_64 0.2.9-1.1.fc41 qubes-dom0-cached 913.4 KiB
    |    replacing qubes-rpm-oxide x86_64 0.2.9-1.fc41   qubes-dom0-cached 908.3 KiB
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

=== [control] S3: during qubes-dom0-update the UpdateVM opens 4 transfers at once (16 MiB each, held open 8 s)
  qfile-dom0-unpacker processes 2.5 s after the first transfer started: 4
    | Downloading updates. This may take a while...
    | *** ERROR while receiving updates:
    | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpfcxqn2fs.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmp8bmwtyon.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpake5l9gl.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpwl_c5v00.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    | --> if you want to use packages that were downloaded correctly, use dnf directly now
    | --> otherwise, you can use --clean to remove left-over packages
  exit: 1
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent
    qrexec log | EOF
    qrexec log | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpfcxqn2fs.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    qrexec log | EOF
    qrexec log | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmp8bmwtyon.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    qrexec log | Traceback (most recent call last):
    qrexec log |   File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 85, in handle_dom0updates
    qrexec log |     subprocess.check_call(["/usr/libexec/qubes/qfile-dom0-unpacker",
    qrexec log |     ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    qrexec log |         str(os.getuid()), tmp_dir, '--only-regular-files'])
    qrexec log |         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    qrexec log |   File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    qrexec log |     raise CalledProcessError(retcode, cmd)
    qrexec log | subprocess.CalledProcessError: Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmp8bmwtyon.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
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
    qrexec log | EOF
    qrexec log | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpake5l9gl.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    qrexec log | Traceback (most recent call last):
    qrexec log |   File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 85, in handle_dom0updates
    qrexec log |     subprocess.check_call(["/usr/libexec/qubes/qfile-dom0-unpacker",
    qrexec log |     ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    qrexec log |         str(os.getuid()), tmp_dir, '--only-regular-files'])
    qrexec log |         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    qrexec log |   File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    qrexec log |     raise CalledProcessError(retcode, cmd)
    qrexec log | subprocess.CalledProcessError: Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpake5l9gl.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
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
    qrexec log | EOF
    qrexec log | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpwl_c5v00.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    qrexec log | Traceback (most recent call last):
    qrexec log |   File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 85, in handle_dom0updates
    qrexec log |     subprocess.check_call(["/usr/libexec/qubes/qfile-dom0-unpacker",
    qrexec log |     ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    qrexec log |         str(os.getuid()), tmp_dir, '--only-regular-files'])
    qrexec log |         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    qrexec log |   File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    qrexec log |     raise CalledProcessError(retcode, cmd)
    qrexec log | subprocess.CalledProcessError: Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpwl_c5v00.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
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

=== [control] S4: during qubes-dom0-update the UpdateVM sends a package signed by the R4.3 unstable key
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

=== [control] done 2026-12-12T23:58:13Z
```

</details>

<details><summary>This PR: the four cases, a failing download, and normal use</summary>

```
=== [revision] environment
hostname: dom0  boot_id: 099f8b41-1f0b-4333-9dad-c653746d0fc1  date: 2026-12-12T23:58:18Z
nested Qubes OS 4.3.2 lab (QEMU/KVM), KSM on at L0
Qubes release 4.3.2 (R4.3)
updatevm: sys-firewall, template default-dvm
qubes-core-dom0-linux-4.4.1-1.r1key.fc41.x86_64
qubes-core-dom0-linux-kernel-install-4.4.1-1.r1key.fc41.x86_64
rpm-4.20.1-1.fc41.x86_64
dnf5-5.2.17.0-1.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
keys in dom0's RPM database:
  1cbe626c  Qubes OS Devel Host Packages Signing Key public key
  7f3fada4  Qubes OS Release 4.3 Signing Key public key
  9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
  b8d0b898  Qubes OS Release 4.3 Community Templates Signing Key public key
  e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
7c0074ba3134b38243a34144055f0528e04bc44123d3e6eeecd4b08610d0d150  /usr/bin/qubes-dom0-update
d636c68f61634a8da9f0d547093e51606626b653887f5a44725bae15269a054d  /usr/libexec/qubes/qubes-receive-updates
rpm -V qubes-core-dom0-linux: clean
  updatevm: a4f0dcfb9317a2ef3539e1991bb54691e1b437d39ba7352bc3e53113b850e180  kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm
  updatevm: 3e27c54f88cb51a0ac8a7176a59cd8f1beadfc5bf5882b59cab1e2a1b1ed667a  qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
  updatevm: fe1aaf60fa0882b36d6139d6a1fe9ba4ebf4a1291f73cc07e85109f9321937ff  qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
  updatevm: dc85ca170f007406e1a7e15afddbd8518ce8ada7187dd1645eec760fec8605ae  sender.py
  updatevm: 4484323c48d7401bf0029a6c0983f71ba4c9258393403cbfd4874bd7912394ad  fake-download.sh

=== [revision] S1 (start): the UpdateVM sends a Qubes-signed package while no qubes-dom0-update runs
  updatevm$ qrexec-client-vm dom0 qubes.ReceiveUpdates qfile-agent qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
EOF
  sender exit: 1
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent
    qrexec log | No dom0 update in progress

=== [revision] S2: during qubes-dom0-update the UpdateVM sends a package signed by the devel key (that repository is not enabled)
  $ qubes-dom0-update --clean --downloadonly -y
  keyring.asc while qubes-dom0-update runs:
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

=== [revision] S3: during qubes-dom0-update the UpdateVM opens 4 transfers at once (16 MiB each, held open 8 s)
  qfile-dom0-unpacker processes 2.5 s after the first transfer started: 1
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | *** ERROR while receiving updates:
    | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpjnzl04oa.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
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
    qrexec log | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpjnzl04oa.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.

=== [revision] S4: during qubes-dom0-update the UpdateVM sends a package signed by the R4.3 unstable key
  -- without --enablerepo
  $ qubes-dom0-update --clean --downloadonly -y
  keyring.asc while qubes-dom0-update runs:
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
  keyring.asc while qubes-dom0-update runs:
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

=== [revision] S6: the UpdateVM side fails before sending anything
  $ qubes-dom0-update --clean --downloadonly -y
  keyring.asc while qubes-dom0-update runs:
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

=== [revision] S5: regression with the real download script: download, install from the cache, check for updates
  $ qubes-dom0-update --downloadonly --action=reinstall -y qubes-rpm-oxide
  keyring.asc while qubes-dom0-update runs:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | --------------------------------------------------------------------------------
    | [1/1] Total                             100% |   0.0   B/s |   0.0   B |  00m00s
    | Complete!
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
    | Package                      Arch   Version      Repository             Size
    | Reinstalling:
    |  qubes-rpm-oxide             x86_64 0.2.9-1.fc41 qubes-dom0-cached 908.3 KiB
    |    replacing qubes-rpm-oxide x86_64 0.2.9-1.fc41 qubes-dom0-cached 908.3 KiB
    | Transaction Summary:
    |  Reinstalling:       1 package
    |  Replacing:          1 package
    | Total size of inbound packages is 269 KiB. Need to download 269 KiB.
    | After this operation, 0 B extra will be used (install 908 KiB, remove 908 KiB).
    | The operation will only download packages for the transaction.
    | [1/1] qubes-rpm-oxide-0:0.2.9-1.fc41.x8 100% |   8.5 MiB/s | 269.4 KiB |  00m00s
    | --------------------------------------------------------------------------------
    | [1/1] Total                             100% |   8.5 MiB/s | 269.4 KiB |  00m00s
    | Complete!
  exit: 0
  /var/lib/qubes/updates/rpm: python3-libdnf5-5.2.17.0-1.fc41.x86_64.rpm qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm qubes-utils-4.3.20-1.fc41.x86_64.rpm qubes-utils-libs-4.3.20-1.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  python3-libdnf5-5.2.17.0-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Fri Oct 31 09:24:34 2025, Key ID d0622462e99d6ad1
  qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Wed May 28 12:52:10 2025, Key ID 1c3d9b627f3fada4
  qubes-utils-4.3.20-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Sun Dec  6 04:35:15 2026, Key ID 1c3d9b627f3fada4
  qubes-utils-libs-4.3.20-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Sun Dec  6 04:35:16 2026, Key ID 1c3d9b627f3fada4
  $ qubes-dom0-update --action=reinstall -y qubes-rpm-oxide
  keyring.asc while qubes-dom0-update runs:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | Repositories loaded.
    | Package                      Arch   Version      Repository             Size
    | Reinstalling:
    |  qubes-rpm-oxide             x86_64 0.2.9-1.fc41 qubes-dom0-cached 908.3 KiB
    |    replacing qubes-rpm-oxide x86_64 0.2.9-1.fc41 qubes-dom0-cached 908.3 KiB
    | Transaction Summary:
    |  Reinstalling:       1 package
    |  Replacing:          1 package
    | Total size of inbound packages is 269 KiB. Need to download 0 B.
    | After this operation, 0 B extra will be used (install 908 KiB, remove 908 KiB).
    | [1/1] qubes-rpm-oxide-0:0.2.9-1.fc41.x8 100% |   0.0   B/s |   0.0   B |  00m00s
    | >>> Already downloaded                                                          
    | --------------------------------------------------------------------------------
    | [1/1] Total                             100% |   0.0   B/s |   0.0   B |  00m00s
    | Running transaction
    | [1/4] Verify package files              100% |   0.0   B/s |   1.0   B |  00m00s
    | [2/4] Prepare transaction               100% |  11.0   B/s |   2.0   B |  00m00s
    | [3/4] Reinstalling qubes-rpm-oxide-0:0. 100% |   1.9 KiB/s | 100.0   B |  00m00s
    | [4/4] Removing qubes-rpm-oxide-0:0.2.9- 100% |  16.0   B/s |   7.0   B |  00m00s
    | Complete!
  exit: 0
  /var/lib/qubes/updates/rpm: python3-libdnf5-5.2.17.0-1.fc41.x86_64.rpm qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm qubes-utils-4.3.20-1.fc41.x86_64.rpm qubes-utils-libs-4.3.20-1.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  python3-libdnf5-5.2.17.0-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Fri Oct 31 09:24:34 2025, Key ID d0622462e99d6ad1
  qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Wed May 28 12:52:10 2025, Key ID 1c3d9b627f3fada4
  qubes-utils-4.3.20-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Sun Dec  6 04:35:15 2026, Key ID 1c3d9b627f3fada4
  qubes-utils-libs-4.3.20-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Sun Dec  6 04:35:16 2026, Key ID 1c3d9b627f3fada4
  qubes-rpm-oxide INSTALLTIME before/after the install run: 1797119557 / 1797119974
  $ qubes-dom0-update --check-only
  keyring.asc while qubes-dom0-update runs: not created
    | Using sys-firewall as UpdateVM for Dom0
    | Checking for dom0 updates...
    | Updating and loading repositories:
    |  Fedora 41 - x86_64 - Updates           100% |  10.3 KiB/s |   3.7 KiB |  00m00s
    |  Qubes Host Repository (updates)        100% |   8.9 KiB/s |   3.2 KiB |  00m00s
    |  Fedora 41 - x86_64                     100% |  10.4 KiB/s |   3.8 KiB |  00m00s
    | Repositories loaded.
    | No new updates available
    | No dom0 updates available
  exit: 0
  /var/lib/qubes/updates/rpm: python3-libdnf5-5.2.17.0-1.fc41.x86_64.rpm qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm qubes-utils-4.3.20-1.fc41.x86_64.rpm qubes-utils-libs-4.3.20-1.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  python3-libdnf5-5.2.17.0-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Fri Oct 31 09:24:34 2025, Key ID d0622462e99d6ad1
  qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Wed May 28 12:52:10 2025, Key ID 1c3d9b627f3fada4
  qubes-utils-4.3.20-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Sun Dec  6 04:35:15 2026, Key ID 1c3d9b627f3fada4
  qubes-utils-libs-4.3.20-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Sun Dec  6 04:35:16 2026, Key ID 1c3d9b627f3fada4

=== [revision] S1 (after a finished qubes-dom0-update run): the UpdateVM sends a Qubes-signed package while no qubes-dom0-update runs
  updatevm$ qrexec-client-vm dom0 qubes.ReceiveUpdates qfile-agent qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
EOF
  sender exit: 1
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent
    qrexec log | No dom0 update in progress

=== [revision] done 2026-12-12T23:59:47Z
```

</details>

<details><summary>This PR: qubes-vm-update and the updater GUI's dom0 calls</summary>

```
=== [revision] updater GUI sequence: 2026-12-13T00:04:40Z boot_id 099f8b41-1f0b-4333-9dad-c653746d0fc1
nested Qubes OS 4.3.2 lab (QEMU/KVM), KSM on at L0
qubes-core-dom0-linux-4.4.1-1.r1key.fc41.x86_64
qubes-desktop-linux-manager-4.3.26-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
UpdateVM download script stand-in mounted: no

$ sudo -u user sudo qubes-dom0-update --refresh --check-only
  keyring.asc seen during the run: no
    | Using sys-firewall as UpdateVM for Dom0
    | Checking for dom0 updates...
    | Updating and loading repositories:
    |  Fedora 41 - x86_64 - Updates           100% |   9.5 KiB/s |   3.7 KiB |  00m00s
    |  Qubes Host Repository (updates)        100% |   8.2 KiB/s |   3.2 KiB |  00m00s
    |  Fedora 41 - x86_64                     100% |   9.5 KiB/s |   3.8 KiB |  00m00s
    | Repositories loaded.
    | No new updates available
    | No dom0 updates available
  exit: 0

$ sudo -u user qubes-vm-update --show-output --just-print-progress --force-update --targets dom0
  keyring.asc seen during the run, keys:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | dom0 pending None
    | dom0:err: Using sys-firewall as UpdateVM for Dom0
    | dom0:err: Downloading updates. This may take a while...
    | dom0:out: dom0:out: Progress reporting requires updateVM based on a template with Qubes 4.4 packages.
    | dom0:err: Updating and loading repositories:
    | dom0:err:  Fedora 41 - x86_64 - Updates           100% |   9.3 KiB/s |   3.7 KiB |  00m00s
    | dom0:err:  Qubes Host Repository (updates)        100% |   8.1 KiB/s |   3.2 KiB |  00m00s
    | dom0:err:  Fedora 41 - x86_64                     100% |   9.4 KiB/s |   3.8 KiB |  00m00s
    | dom0:err: Repositories loaded.
    | dom0:out: dom0:out: [0;31mNothing to do.
    | dom0:out: dom0:out: [0m
    | dom0 updating 50.0
    | dom0:err: dom0 pending None
    | dom0:err: dom0 done no_updates
    | dom0:out: dom0:out: 
    | dom0:out: dom0:err: 
    | dom0 done success
    | dom0:out: 
    | dom0:err: 
  exit: 0
  /var/lib/qubes/updates/keyring.asc after: absent
  /var/lib/qubes/updates/rpm: python3-libdnf5-5.2.17.0-1.fc41.x86_64.rpm qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm qubes-utils-4.3.20-1.fc41.x86_64.rpm qubes-utils-libs-4.3.20-1.fc41.x86_64.rpm 
  qrexec log lines since start:
rpm -V qubes-core-dom0-linux: clean
=== [revision] updater GUI sequence done 2026-12-13T00:05:09Z

=== [revision] updater GUI dom0 calls with an update available: 2026-12-13T00:06:02Z boot_id 099f8b41-1f0b-4333-9dad-c653746d0fc1
nested Qubes OS 4.3.2 lab (QEMU/KVM), KSM on at L0
qubes-core-dom0-linux-4.4.1-1.r1key.fc41.x86_64
tzdata-2025b-1.fc41.noarch
UpdateVM download script stand-in mounted: no
--- make an update available: downgrade tzdata through qubes-dom0-update

$ qubes-dom0-update --action=downgrade -y tzdata
  keyring.asc seen during the run, keys:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | [1/1] tzdata-0:2024a-9.fc41.noarch      100% |   2.7 MiB/s | 714.7 KiB |  00m00s
    | --------------------------------------------------------------------------------
    | [1/1] Total                             100% |   2.3 MiB/s | 714.7 KiB |  00m00s
    | Complete!
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
    | Package             Arch   Version      Repository             Size
    | Downgrading:
    |  tzdata             noarch 2024a-9.fc41 qubes-dom0-cached   1.7 MiB
    |    replacing tzdata noarch 2025b-1.fc41 anaconda            1.6 MiB
    | Transaction Summary:
    |  Replacing:          1 package
    |  Downgrading:        1 package
    | Total size of inbound packages is 427 KiB. Need to download 427 KiB.
    | After this operation, 51 KiB extra will be used (install 2 MiB, remove 2 MiB).
    | [1/1] tzdata-0:2024a-9.fc41.noarch      100% |  19.9 MiB/s | 427.1 KiB |  00m00s
    | --------------------------------------------------------------------------------
    | [1/1] Total                             100% |  19.0 MiB/s | 427.1 KiB |  00m00s
    | Running transaction
    | [1/4] Verify package files              100% |   1.0 KiB/s |   1.0   B |  00m00s
    | [2/4] Prepare transaction               100% |  15.0   B/s |   2.0   B |  00m00s
    | [3/4] Downgrading tzdata-0:2024a-9.fc41 100% | 370.0   B/s | 100.0   B |  00m00s
    | [4/4] Removing tzdata-0:2025b-1.fc41.no 100% |   6.1 KiB/s |   1.8 KiB |  00m00s
    | Complete!
  exit: 0
  /var/lib/qubes/updates/keyring.asc after: absent
tzdata-2024a-9.fc41.noarch
--- the GUI's calls (progress_page.py: --refresh --check-only, then -y if it returned 100), as user

$ sudo -u user sudo qubes-dom0-update --refresh --check-only
  keyring.asc seen during the run: no
    | Using sys-firewall as UpdateVM for Dom0
    | Checking for dom0 updates...
    | Updating and loading repositories:
    |  Fedora 41 - x86_64 - Updates           100% |   9.7 KiB/s |   3.7 KiB |  00m00s
    |  Qubes Host Repository (updates)        100% |   8.5 KiB/s |   3.2 KiB |  00m00s
    |  Fedora 41 - x86_64                     100% |   9.9 KiB/s |   3.8 KiB |  00m00s
    | Repositories loaded.
    | Available updates: 
    | Upgrades
    | tzdata.noarch 2025b-1.fc41 updates
    | There are dom0 updates available
  exit: 100
  /var/lib/qubes/updates/keyring.asc after: absent

$ sudo -u user sudo qubes-dom0-update -y
  keyring.asc seen during the run, keys:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | Complete!
    | Updating and loading repositories:
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
    | tzdata.noarch 2025b-1.fc41 qubes-dom0-cached
    | Updating and loading repositories:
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
    | [1/1] tzdata-0:2025b-1.fc41.noarch      100% |  14.8 MiB/s | 425.7 KiB |  00m00s
    | --------------------------------------------------------------------------------
    | [1/1] Total                             100% |  14.3 MiB/s | 425.7 KiB |  00m00s
    | Running transaction
    | [1/4] Verify package files              100% |   1.0 KiB/s |   1.0   B |  00m00s
    | [2/4] Prepare transaction               100% |  14.0   B/s |   2.0   B |  00m00s
    | [3/4] Upgrading tzdata-0:2025b-1.fc41.n 100% | 500.0   B/s | 100.0   B |  00m00s
    | [4/4] Removing tzdata-0:2024a-9.fc41.no 100% |   7.0 KiB/s |   1.8 KiB |  00m00s
    | Complete!
  exit: 0
  /var/lib/qubes/updates/keyring.asc after: absent
tzdata-2025b-1.fc41.noarch
  qrexec log lines since start:
rpm -V qubes-core-dom0-linux: clean
=== [revision] updater GUI dom0 calls done 2026-12-13T00:06:44Z
```

</details>

<details><summary>Key selection in a Fedora 41 container</summary>

```
container: Fedora Linux 41 (Container Image), dnf5-5.2.17.0-1.fc41.x86_64

--- REPO_OPTS: (none)
WARNING: cannot use signing key file:///etc/pki/rpm-gpg/TEST-missing
WARNING: cannot use signing key https://example.org/TEST-C.asc
  rc=0
  keyring: KEY-A KEY-D1 

--- REPO_OPTS: --enablerepo=b
WARNING: cannot use signing key file:///etc/pki/rpm-gpg/TEST-missing
WARNING: cannot use signing key https://example.org/TEST-C.asc
  rc=0
  keyring: KEY-A KEY-B KEY-D1 

--- REPO_OPTS: --disablerepo=a --disablerepo=d
WARNING: cannot use signing key https://example.org/TEST-C.asc
ERROR: cannot find signing keys of the enabled repositories
  rc=1
  keyring: not written

--- REPO_OPTS: --disablerepo=*
  rc=1
  keyring: not written
ERROR: cannot find signing keys of the enabled repositories
```

</details>

Related to QubesOS/qubes-issues#11404

Written with AI assistance.
