# Full traces, QubesOS/qubes-core-admin-linux#254 keyring revision (commit cda98ad)

Each block is one log from `logs/`, with terminal colour codes removed.

<details><summary>stock 4.3.26: stand-in UpdateVM cases (<code>logs/e2e-stock-fake.log</code>)</summary>

```

=== [stock] environment
hostname: dom0  boot_id: dc06f715-8bb8-4f57-afd0-fb617ae0ad11  date: 2026-12-14T05:29:01Z
private nested Qubes OS 4.3.2 lab (QEMU/KVM on an AWS host), KSM on at L0
Qubes release 4.3.2 (R4.3)
updatevm: sys-firewall, template default-dvm
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41.x86_64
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
1983f3dcd87d198e19609b26abda16d903938a5b6238fe9964ea8a45326683aa  /usr/bin/qubes-dom0-update
7f251b8b99a390a9e8e82aed98f3815215fb9549715c189c653668469a4517c5  /usr/libexec/qubes/qubes-receive-updates
/usr/lib/qubes/qubes-export-repo-keys: not installed
rpm -V qubes-core-dom0-linux: clean
  updatevm: a4f0dcfb9317a2ef3539e1991bb54691e1b437d39ba7352bc3e53113b850e180  kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm
  updatevm: 3e27c54f88cb51a0ac8a7176a59cd8f1beadfc5bf5882b59cab1e2a1b1ed667a  qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
  updatevm: fe1aaf60fa0882b36d6139d6a1fe9ba4ebf4a1291f73cc07e85109f9321937ff  qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
  updatevm: b38c820783ce6a0b226cf1a366be66dd31581235cbee44e724d584ed6dd3cf8b  r44/qubes-release-4.3-6.fc41.noarch.rpm
  updatevm: dc85ca170f007406e1a7e15afddbd8518ce8ada7187dd1645eec760fec8605ae  sender.py
  updatevm: 752f312e50590606a033141ede009dbe148240fe5fabb0d5fdb7e206e459680e  fake-download.sh

=== [stock] S1 (no update running): the UpdateVM sends the R4.3-signed package while no qubes-dom0-update runs
  updatevm$ qrexec-client-vm dom0 qubes.ReceiveUpdates qfile-agent qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
  sender exit: 0
  /var/lib/qubes/updates/rpm: qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Wed May 28 12:52:10 2025, Key ID 1c3d9b627f3fada4

=== [stock] S2: during qubes-dom0-update the UpdateVM sends a devel-signed package (that repository is not enabled)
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
    | [1/1] qubes-rpm-oxide-0:0.2.9-1.1.fc41. 100% |   4.1 MiB/s | 275.7 KiB |  00m00s
    | --------------------------------------------------------------------------------
    | [1/1] Total                             100% |   4.0 MiB/s | 275.7 KiB |  00m00s
    | Complete!
    | qubes-rpm-oxide.x86_64 0.2.9-1.1.fc41 qubes-dom0-cached
  exit: 0
  /var/lib/qubes/updates/rpm: qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm: Signature   : EdDSA/SHA256, Mon Dec 22 13:24:29 2025, Key ID c7abbe591cbe626c

=== [stock] S3: during qubes-dom0-update the UpdateVM opens 4 transfers at once (16 MiB each, held open 8 s)
  qfile-dom0-unpacker processes 2.5 s after the first transfer started: 4
    | Downloading updates. This may take a while...
    | *** ERROR while receiving updates:
    | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmphj4q4e68.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmp4023sqmi.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpwd6ww_ap.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpwzv8anfd.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    | --> if you want to use packages that were downloaded correctly, use dnf directly now
    | --> otherwise, you can use --clean to remove left-over packages
  exit: 1
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent
    qrexec log | EOF
    qrexec log | EOF
    qrexec log | EOF
    qrexec log | EOF
    qrexec log | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmphj4q4e68.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    qrexec log | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmp4023sqmi.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    qrexec log | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpwd6ww_ap.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    qrexec log | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpwzv8anfd.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    qrexec log | Traceback (most recent call last):
    qrexec log | Traceback (most recent call last):
    qrexec log | Traceback (most recent call last):
    qrexec log |   File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 85, in handle_dom0updates
    qrexec log |     subprocess.check_call(["/usr/libexec/qubes/qfile-dom0-unpacker",
    qrexec log |     ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    qrexec log |         str(os.getuid()), tmp_dir, '--only-regular-files'])
    qrexec log |         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    qrexec log |   File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    qrexec log |     raise CalledProcessError(retcode, cmd)
    qrexec log | subprocess.CalledProcessError: Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpwd6ww_ap.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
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
    qrexec log |   File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 85, in handle_dom0updates
    qrexec log |     subprocess.check_call(["/usr/libexec/qubes/qfile-dom0-unpacker",
    qrexec log |     ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    qrexec log |         str(os.getuid()), tmp_dir, '--only-regular-files'])
    qrexec log |         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    qrexec log |   File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    qrexec log |     raise CalledProcessError(retcode, cmd)
    qrexec log | subprocess.CalledProcessError: Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpwzv8anfd.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    qrexec log | During handling of the above exception, another exception occurred:
    qrexec log | Traceback (most recent call last):
    qrexec log |   File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 85, in handle_dom0updates
    qrexec log |     subprocess.check_call(["/usr/libexec/qubes/qfile-dom0-unpacker",
    qrexec log |     ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    qrexec log |         str(os.getuid()), tmp_dir, '--only-regular-files'])
    qrexec log |         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    qrexec log |   File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    qrexec log |     raise CalledProcessError(retcode, cmd)
    qrexec log | subprocess.CalledProcessError: Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmp4023sqmi.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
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

=== [stock] S4: during qubes-dom0-update the UpdateVM sends an unstable-signed package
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

=== [stock] J1: release change as qubes-dist-upgrade STAGE 2 does it, with --releasever=4.4; the UpdateVM sends qubes-release signed with the stand-in R4.4 key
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

=== [stock] J1b: the same package (stand-in R4.4 key, imported in dom0's RPM database) during a plain update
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

=== [stock] J2: --repo=qubes-dom0-unstable, the UpdateVM sends the unstable-signed package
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

=== [stock] J3: --setopt=qubes-dom0-unstable.enabled=1, the UpdateVM sends the unstable-signed package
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

=== [stock] J4: --repoid=qubes-dom0-unstable, the UpdateVM sends the unstable-signed package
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

=== [stock] U: qubes-dom0-update run with umask 077, the UpdateVM sends the R4.3-signed package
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

=== [stock] S6: the UpdateVM side fails before sending anything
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

=== [stock] S1 (after the qubes-dom0-update runs above): the UpdateVM sends the R4.3-signed package while no qubes-dom0-update runs
  updatevm$ qrexec-client-vm dom0 qubes.ReceiveUpdates qfile-agent qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
  sender exit: 0
  /var/lib/qubes/updates/rpm: qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Wed May 28 12:52:10 2025, Key ID 1c3d9b627f3fada4

=== [stock] fake done 2026-12-14T05:35:23Z
```

</details>

<details><summary>main (f2120f6): normal use with the real download script (<code>logs/e2e-main-real.log</code>)</summary>

```

=== [main] environment
hostname: dom0  boot_id: dc06f715-8bb8-4f57-afd0-fb617ae0ad11  date: 2026-12-14T05:35:33Z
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

=== [main] R1: normal dom0 update the way the 4.3 updater GUI runs it, with a real update available
  -- make an update available: downgrade tzdata through qubes-dom0-update
  $ qubes-dom0-update --action=downgrade -y tzdata
  keyring.asc while qubes-dom0-update runs: not created
    | [1/1] tzdata-0:2024a-9.fc41.noarch      100% |   1.0 MiB/s | 714.7 KiB |  00m01s
    | --------------------------------------------------------------------------------
    | [1/1] Total                             100% |   1.0 MiB/s | 714.7 KiB |  00m01s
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
    | [1/1] tzdata-0:2024a-9.fc41.noarch      100% |   5.9 MiB/s | 427.1 KiB |  00m00s
    | --------------------------------------------------------------------------------
    | [1/1] Total                             100% |   5.8 MiB/s | 427.1 KiB |  00m00s
    | Running transaction
    | [1/4] Verify package files              100% | 500.0   B/s |   1.0   B |  00m00s
    | [2/4] Prepare transaction               100% |   6.0   B/s |   2.0   B |  00m00s
    | [3/4] Downgrading tzdata-0:2024a-9.fc41 100% | 156.0   B/s | 100.0   B |  00m01s
    | [4/4] Removing tzdata-0:2025b-1.fc41.no 100% |   1.4 KiB/s |   1.8 KiB |  00m01s
    | Complete!
  exit: 0
  /var/lib/qubes/updates/rpm: python3-libdnf5-5.2.17.0-1.fc41.x86_64.rpm qubes-utils-4.3.20-1.fc41.x86_64.rpm qubes-utils-libs-4.3.20-1.fc41.x86_64.rpm tzdata-2024a-9.fc41.noarch.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  python3-libdnf5-5.2.17.0-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Fri Oct 31 09:24:34 2025, Key ID d0622462e99d6ad1
  qubes-utils-4.3.20-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Sun Dec  6 04:35:15 2026, Key ID 1c3d9b627f3fada4
  qubes-utils-libs-4.3.20-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Sun Dec  6 04:35:16 2026, Key ID 1c3d9b627f3fada4
  tzdata-2024a-9.fc41.noarch.rpm: Signature   : RSA/SHA256, Sun Jul 21 05:39:08 2024, Key ID d0622462e99d6ad1
tzdata-2024a-9.fc41.noarch
  -- the GUI's calls (progress_page.py), as user: --refresh --check-only, then -y
  $ sudo -u user sudo qubes-dom0-update --refresh --check-only
    | Using sys-firewall as UpdateVM for Dom0
    | Checking for dom0 updates...
    | Updating and loading repositories:
    |  Fedora 41 - x86_64 - Updates           100% |   5.0 KiB/s |   3.7 KiB |  00m01s
    |  Qubes Host Repository (updates)        100% |   3.9 KiB/s |   3.2 KiB |  00m01s
    |  Fedora 41 - x86_64                     100% |   4.6 KiB/s |   3.8 KiB |  00m01s
    | Repositories loaded.
    | Available updates: 
    | Upgrades
    | tzdata.noarch 2025b-1.fc41 updates
    | There are dom0 updates available
  exit: 100
  $ sudo -u user sudo qubes-dom0-update -y
  keyring.asc while qubes-dom0-update runs: not created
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
    | [1/1] tzdata-0:2025b-1.fc41.noarch      100% |   5.1 MiB/s | 425.7 KiB |  00m00s
    | --------------------------------------------------------------------------------
    | [1/1] Total                             100% |   5.1 MiB/s | 425.7 KiB |  00m00s
    | Running transaction
    | [1/4] Verify package files              100% |   1.0 KiB/s |   1.0   B |  00m00s
    | [2/4] Prepare transaction               100% |  11.0   B/s |   2.0   B |  00m00s
    | [3/4] Upgrading tzdata-0:2025b-1.fc41.n 100% | 273.0   B/s | 100.0   B |  00m00s
    | [4/4] Removing tzdata-0:2024a-9.fc41.no 100% |   2.3 KiB/s |   1.8 KiB |  00m01s
    | Complete!
  exit: 0
  /var/lib/qubes/updates/rpm: python3-libdnf5-5.2.17.0-1.fc41.x86_64.rpm qubes-utils-4.3.20-1.fc41.x86_64.rpm qubes-utils-libs-4.3.20-1.fc41.x86_64.rpm tzdata-2024a-9.fc41.noarch.rpm tzdata-2025b-1.fc41.noarch.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  python3-libdnf5-5.2.17.0-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Fri Oct 31 09:24:34 2025, Key ID d0622462e99d6ad1
  qubes-utils-4.3.20-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Sun Dec  6 04:35:15 2026, Key ID 1c3d9b627f3fada4
  qubes-utils-libs-4.3.20-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Sun Dec  6 04:35:16 2026, Key ID 1c3d9b627f3fada4
  tzdata-2024a-9.fc41.noarch.rpm: Signature   : RSA/SHA256, Sun Jul 21 05:39:08 2024, Key ID d0622462e99d6ad1
  tzdata-2025b-1.fc41.noarch.rpm: Signature   : RSA/SHA256, Sat Mar 29 23:57:45 2025, Key ID d0622462e99d6ad1
tzdata-2025b-1.fc41.noarch

=== [main] R2: --enablerepo=qubes-dom0-current-testing (testing repository), real download
  $ qubes-dom0-update --enablerepo=qubes-dom0-current-testing --action=reinstall -y qubes-utils
  keyring.asc while qubes-dom0-update runs: not created
    | >>> Already downloaded
    | --------------------------------------------------------------------------------
    | [1/1] Total                             100% |   0.0   B/s |   0.0   B |  00m00s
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
    | [1/1] qubes-utils-0:4.3.20-1.fc41.x86_6 100% | 148.5 KiB/s |  30.2 KiB |  00m00s
    | --------------------------------------------------------------------------------
    | [1/1] Total                             100% | 148.5 KiB/s |  30.2 KiB |  00m00s
    | Running transaction
    | [1/4] Verify package files              100% |   0.0   B/s |   1.0   B |  00m00s
    | [2/4] Prepare transaction               100% |   2.0   B/s |   2.0   B |  00m01s
    | [3/4] Reinstalling qubes-utils-0:4.3.20 100% | 155.0   B/s | 100.0   B |  00m01s
    | [4/4] Removing qubes-utils-0:4.3.20-1.f 100% |   2.0   B/s |  21.0   B |  00m10s
    | Complete!
  exit: 0
  /var/lib/qubes/updates/rpm: python3-libdnf5-5.2.17.0-1.fc41.x86_64.rpm qubes-utils-4.3.20-1.fc41.x86_64.rpm qubes-utils-libs-4.3.20-1.fc41.x86_64.rpm tzdata-2024a-9.fc41.noarch.rpm tzdata-2025b-1.fc41.noarch.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  python3-libdnf5-5.2.17.0-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Fri Oct 31 09:24:34 2025, Key ID d0622462e99d6ad1
  qubes-utils-4.3.20-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Sun Dec  6 04:35:15 2026, Key ID 1c3d9b627f3fada4
  qubes-utils-libs-4.3.20-1.fc41.x86_64.rpm: Signature   : RSA/SHA256, Sun Dec  6 04:35:16 2026, Key ID 1c3d9b627f3fada4
  tzdata-2024a-9.fc41.noarch.rpm: Signature   : RSA/SHA256, Sun Jul 21 05:39:08 2024, Key ID d0622462e99d6ad1
  tzdata-2025b-1.fc41.noarch.rpm: Signature   : RSA/SHA256, Sat Mar 29 23:57:45 2025, Key ID d0622462e99d6ad1
  qubes-utils qubes-utils-4.3.20-1.fc41.x86_64, INSTALLTIME before/after: 1797226064 / 1797226712

=== [main] R3: qubes-dist-upgrade STAGE 2 call with --releasever of the running release, real download
  $ qubes-dom0-update --clean --best --allowerasing -y --action=update --releasever=4.3 qubes-release
  keyring.asc while qubes-dom0-update runs: not created
    | Using sys-firewall as UpdateVM for Dom0
    | Performing update. This may take a while...
    | Removed 31 files, 19 directories (total of 112 MiB). 0 errors occurred.
    | Updating and loading repositories:
    |  Qubes Host Repository (updates)        100% |  71.6 KiB/s | 570.1 KiB |  00m08s
    |  Fedora 41 - x86_64 - Updates           100% |   1.0 MiB/s |  11.4 MiB |  00m11s
    |  Fedora 41 - x86_64                     100% |   1.5 MiB/s |  35.3 MiB |  00m24s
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
  keyring.asc while qubes-dom0-update runs: not created
    | Repositories loaded.
    | Package                    Arch   Version    Repository             Size
    | Reinstalling:
    |  qubes-release             noarch 4.3-6.fc41 qubes-dom0-cached 223.3 KiB
    |    replacing qubes-release noarch 4.3-6.fc41 anaconda          223.3 KiB
    | Transaction Summary:
    |  Reinstalling:       1 package
    |  Replacing:          1 package
    | Total size of inbound packages is 64 KiB. Need to download 64 KiB.
    | After this operation, 0 B extra will be used (install 223 KiB, remove 223 KiB).
    | [1/1] qubes-release-0:4.3-6.fc41.noarch 100% | 491.8 KiB/s |  64.4 KiB |  00m00s
    | --------------------------------------------------------------------------------
    | [1/1] Total                             100% | 488.1 KiB/s |  64.4 KiB |  00m00s
    | Running transaction
    | [1/4] Verify package files              100% |   0.0   B/s |   1.0   B |  00m00s
    | [2/4] Prepare transaction               100% |  10.0   B/s |   2.0   B |  00m00s
    | [3/4] Reinstalling qubes-release-0:4.3- 100% | 234.0   B/s | 100.0   B |  00m00s
    | [4/4] Removing qubes-release-0:4.3-6.fc 100% |   7.0   B/s |  25.0   B |  00m03s
    | >>> Running %posttrans scriptlet: qubes-release-0:4.3-6.fc41.noarch             
    | >>> Finished %posttrans scriptlet: qubes-release-0:4.3-6.fc41.noarch            
    | >>> Scriptlet output:                                                           
    | >>> Running timer as unit: run-r8c426bf5ba85447c9ac8155fa6adfb6e.timer          
    | >>> Will run service as unit: run-r8c426bf5ba85447c9ac8155fa6adfb6e.service     
    | >>>                                                                             
    | Complete!
  exit: 0
  /var/lib/qubes/updates/rpm: qubes-release-4.3-6.fc41.noarch.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  qubes-release-4.3-6.fc41.noarch.rpm: Signature   : RSA/SHA256, Thu Oct  1 17:13:33 2026, Key ID 1c3d9b627f3fada4
  qubes-release qubes-release-4.3-6.fc41.noarch, INSTALLTIME before/after: 1796258380 / 1797226972

=== [main] R4: check for updates (--check-only)
  $ qubes-dom0-update --check-only
  keyring.asc while qubes-dom0-update runs: not created
    | Using sys-firewall as UpdateVM for Dom0
    | Checking for dom0 updates...
    | Updating and loading repositories:
    |  Fedora 41 - x86_64 - Updates           100% |   5.9 KiB/s |   3.7 KiB |  00m01s
    |  Qubes Host Repository (updates)        100% |   5.1 KiB/s |   3.2 KiB |  00m01s
    |  Fedora 41 - x86_64                     100% |   6.0 KiB/s |   3.8 KiB |  00m01s
    | Repositories loaded.
    | No new updates available
    | No dom0 updates available
  exit: 0
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent

=== [main] real done 2026-12-14T05:43:38Z
```

</details>

<details><summary>held draft bd41250: stand-in UpdateVM cases (<code>logs/e2e-bd41250-fake.log</code>)</summary>

```

=== [bd41250] environment
hostname: dom0  boot_id: dc06f715-8bb8-4f57-afd0-fb617ae0ad11  date: 2026-12-14T05:44:11Z
private nested Qubes OS 4.3.2 lab (QEMU/KVM on an AWS host), KSM on at L0
Qubes release 4.3.2 (R4.3)
updatevm: sys-firewall, template default-dvm
qubes-core-dom0-linux-4.4.1-1.r2bd.fc41.x86_64
qubes-core-dom0-linux-kernel-install-4.4.1-1.r2bd.fc41.x86_64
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
7c0074ba3134b38243a34144055f0528e04bc44123d3e6eeecd4b08610d0d150  /usr/bin/qubes-dom0-update
d636c68f61634a8da9f0d547093e51606626b653887f5a44725bae15269a054d  /usr/libexec/qubes/qubes-receive-updates
/usr/lib/qubes/qubes-export-repo-keys: not installed
rpm -V qubes-core-dom0-linux: clean
  updatevm: a4f0dcfb9317a2ef3539e1991bb54691e1b437d39ba7352bc3e53113b850e180  kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm
  updatevm: 3e27c54f88cb51a0ac8a7176a59cd8f1beadfc5bf5882b59cab1e2a1b1ed667a  qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
  updatevm: fe1aaf60fa0882b36d6139d6a1fe9ba4ebf4a1291f73cc07e85109f9321937ff  qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
  updatevm: b38c820783ce6a0b226cf1a366be66dd31581235cbee44e724d584ed6dd3cf8b  r44/qubes-release-4.3-6.fc41.noarch.rpm
  updatevm: dc85ca170f007406e1a7e15afddbd8518ce8ada7187dd1645eec760fec8605ae  sender.py
  updatevm: 752f312e50590606a033141ede009dbe148240fe5fabb0d5fdb7e206e459680e  fake-download.sh

=== [bd41250] S1 (no update running): the UpdateVM sends the R4.3-signed package while no qubes-dom0-update runs
  updatevm$ qrexec-client-vm dom0 qubes.ReceiveUpdates qfile-agent qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
EOF
  sender exit: 1
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent
    qrexec log | No dom0 update in progress

=== [bd41250] S2: during qubes-dom0-update the UpdateVM sends a devel-signed package (that repository is not enabled)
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

=== [bd41250] S3: during qubes-dom0-update the UpdateVM opens 4 transfers at once (16 MiB each, held open 8 s)
  qfile-dom0-unpacker processes 2.5 s after the first transfer started: 1
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | *** ERROR while receiving updates:
    | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpqh79hbix.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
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
    qrexec log | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpqh79hbix.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.

=== [bd41250] S4: during qubes-dom0-update the UpdateVM sends an unstable-signed package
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
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
  exit: 0
  /var/lib/qubes/updates/rpm: kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm: Signature   : EdDSA/SHA256, Fri Jan 30 17:43:44 2026, Key ID 4baabfdb9baef944

=== [bd41250] J1: release change as qubes-dist-upgrade STAGE 2 does it, with --releasever=4.4; the UpdateVM sends qubes-release signed with the stand-in R4.4 key
  $ qubes-dom0-update --clean --best --allowerasing -y --action=update --releasever=4.4 qubes-release
  keyring.asc while qubes-dom0-update runs: mode 644, keys:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | Using sys-firewall as UpdateVM for Dom0
    | Performing update. This may take a while...
    | 
  exit: 1
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent
    qrexec log | Error while verifying qubes-release-4.3-6.fc41.noarch.rpm signature: b'/var/lib/qubes/updates/rpm/qubes-release-4.3-6.fc41.noarch.rpm: digests SIGNATURES NOT OK\n'
qubes-release-4.3-6.fc41.noarch

=== [bd41250] J1b: the same package (stand-in R4.4 key, imported in dom0's RPM database) during a plain update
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

=== [bd41250] J2: --repo=qubes-dom0-unstable, the UpdateVM sends the unstable-signed package
  $ qubes-dom0-update --clean --downloadonly -y --repo=qubes-dom0-unstable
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

=== [bd41250] J3: --setopt=qubes-dom0-unstable.enabled=1, the UpdateVM sends the unstable-signed package
  $ qubes-dom0-update --clean --downloadonly -y --setopt=qubes-dom0-unstable.enabled=1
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

=== [bd41250] J4: --repoid=qubes-dom0-unstable, the UpdateVM sends the unstable-signed package
  $ qubes-dom0-update --clean --downloadonly -y --repoid=qubes-dom0-unstable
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

=== [bd41250] U: qubes-dom0-update run with umask 077, the UpdateVM sends the R4.3-signed package
  $ umask 077; qubes-dom0-update --clean --downloadonly -y
  keyring.asc while qubes-dom0-update runs: mode 600, keys:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | EOF
    | 
  exit: 1
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent
    qrexec log | Traceback (most recent call last):
    qrexec log |   File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 173, in <module>
    qrexec log |     main()
    qrexec log |     ~~~~^^
    qrexec log |   File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 169, in main
    qrexec log |     handle_dom0updates(updatevm)
    qrexec log |     ~~~~~~~~~~~~~~~~~~^^^^^^^^^^
    qrexec log |   File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 73, in handle_dom0updates
    qrexec log |     keyring_fd = os.open(updates_keyring, os.O_RDONLY)
    qrexec log | PermissionError: [Errno 13] Permission denied: '/var/lib/qubes/updates/keyring.asc'

=== [bd41250] S6: the UpdateVM side fails before sending anything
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

=== [bd41250] S1 (after the qubes-dom0-update runs above): the UpdateVM sends the R4.3-signed package while no qubes-dom0-update runs
  updatevm$ qrexec-client-vm dom0 qubes.ReceiveUpdates qfile-agent qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
EOF
  sender exit: 1
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent
    qrexec log | No dom0 update in progress

=== [bd41250] fake done 2026-12-14T05:47:57Z
```

</details>

<details><summary>this commit (cda98ad): stand-in UpdateVM cases (<code>logs/e2e-rework-fake.log</code>)</summary>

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

<details><summary>this commit (cda98ad): normal use with the real download script (<code>logs/e2e-rework-real.log</code>)</summary>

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

<details><summary>main (f2120f6) again, after this commit: stand-in UpdateVM cases (<code>logs/e2e-main-again-fake.log</code>)</summary>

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
    qrexec log | EOF
    qrexec log | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmp9298hbhz.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    qrexec log | Traceback (most recent call last):
    qrexec log |   File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 85, in handle_dom0updates
    qrexec log |     subprocess.check_call(["/usr/libexec/qubes/qfile-dom0-unpacker",
    qrexec log |     ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    qrexec log |         str(os.getuid()), tmp_dir, '--only-regular-files'])
    qrexec log |         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    qrexec log |   File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    qrexec log |     raise CalledProcessError(retcode, cmd)
    qrexec log | subprocess.CalledProcessError: Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmp9298hbhz.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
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
    qrexec log | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpb5ggvlef.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
    qrexec log | Traceback (most recent call last):
    qrexec log |   File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 85, in handle_dom0updates
    qrexec log |     subprocess.check_call(["/usr/libexec/qubes/qfile-dom0-unpacker",
    qrexec log |     ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    qrexec log |         str(os.getuid()), tmp_dir, '--only-regular-files'])
    qrexec log |         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    qrexec log |   File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    qrexec log |     raise CalledProcessError(retcode, cmd)
    qrexec log | subprocess.CalledProcessError: Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpb5ggvlef.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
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

<details><summary>held draft bd41250 again, after this commit: stand-in UpdateVM cases (<code>logs/e2e-bd41250-again-fake.log</code>)</summary>

```

=== [bd41250-again] environment
hostname: dom0  boot_id: dc06f715-8bb8-4f57-afd0-fb617ae0ad11  date: 2026-12-14T06:01:22Z
private nested Qubes OS 4.3.2 lab (QEMU/KVM on an AWS host), KSM on at L0
Qubes release 4.3.2 (R4.3)
updatevm: sys-firewall, template default-dvm
qubes-core-dom0-linux-4.4.1-1.r2bd.fc41.x86_64
qubes-core-dom0-linux-kernel-install-4.4.1-1.r2bd.fc41.x86_64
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
7c0074ba3134b38243a34144055f0528e04bc44123d3e6eeecd4b08610d0d150  /usr/bin/qubes-dom0-update
d636c68f61634a8da9f0d547093e51606626b653887f5a44725bae15269a054d  /usr/libexec/qubes/qubes-receive-updates
/usr/lib/qubes/qubes-export-repo-keys: not installed
rpm -V qubes-core-dom0-linux: clean
  updatevm: a4f0dcfb9317a2ef3539e1991bb54691e1b437d39ba7352bc3e53113b850e180  kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm
  updatevm: 3e27c54f88cb51a0ac8a7176a59cd8f1beadfc5bf5882b59cab1e2a1b1ed667a  qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
  updatevm: fe1aaf60fa0882b36d6139d6a1fe9ba4ebf4a1291f73cc07e85109f9321937ff  qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
  updatevm: b38c820783ce6a0b226cf1a366be66dd31581235cbee44e724d584ed6dd3cf8b  r44/qubes-release-4.3-6.fc41.noarch.rpm
  updatevm: dc85ca170f007406e1a7e15afddbd8518ce8ada7187dd1645eec760fec8605ae  sender.py
  updatevm: 752f312e50590606a033141ede009dbe148240fe5fabb0d5fdb7e206e459680e  fake-download.sh

=== [bd41250-again] S1 (no update running): the UpdateVM sends the R4.3-signed package while no qubes-dom0-update runs
  updatevm$ qrexec-client-vm dom0 qubes.ReceiveUpdates qfile-agent qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
EOF
  sender exit: 1
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent
    qrexec log | No dom0 update in progress

=== [bd41250-again] S2: during qubes-dom0-update the UpdateVM sends a devel-signed package (that repository is not enabled)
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

=== [bd41250-again] S3: during qubes-dom0-update the UpdateVM opens 4 transfers at once (16 MiB each, held open 8 s)
  qfile-dom0-unpacker processes 2.5 s after the first transfer started: 1
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | *** ERROR while receiving updates:
    | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmppy3oc4vd.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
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
    qrexec log | Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmppy3oc4vd.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.

=== [bd41250-again] S4: during qubes-dom0-update the UpdateVM sends an unstable-signed package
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
    |  Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
    | Repositories loaded.
  exit: 0
  /var/lib/qubes/updates/rpm: kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm 
  /var/lib/qubes/updates/repodata/repomd.xml: present
  /var/lib/qubes/updates/keyring.asc: absent
  kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm: Signature   : EdDSA/SHA256, Fri Jan 30 17:43:44 2026, Key ID 4baabfdb9baef944

=== [bd41250-again] J1: release change as qubes-dist-upgrade STAGE 2 does it, with --releasever=4.4; the UpdateVM sends qubes-release signed with the stand-in R4.4 key
  $ qubes-dom0-update --clean --best --allowerasing -y --action=update --releasever=4.4 qubes-release
  keyring.asc while qubes-dom0-update runs: mode 644, keys:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | Using sys-firewall as UpdateVM for Dom0
    | Performing update. This may take a while...
    | 
  exit: 1
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent
    qrexec log | Error while verifying qubes-release-4.3-6.fc41.noarch.rpm signature: b'/var/lib/qubes/updates/rpm/qubes-release-4.3-6.fc41.noarch.rpm: digests SIGNATURES NOT OK\n'
qubes-release-4.3-6.fc41.noarch

=== [bd41250-again] J1b: the same package (stand-in R4.4 key, imported in dom0's RPM database) during a plain update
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

=== [bd41250-again] J2: --repo=qubes-dom0-unstable, the UpdateVM sends the unstable-signed package
  $ qubes-dom0-update --clean --downloadonly -y --repo=qubes-dom0-unstable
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

=== [bd41250-again] J3: --setopt=qubes-dom0-unstable.enabled=1, the UpdateVM sends the unstable-signed package
  $ qubes-dom0-update --clean --downloadonly -y --setopt=qubes-dom0-unstable.enabled=1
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

=== [bd41250-again] J4: --repoid=qubes-dom0-unstable, the UpdateVM sends the unstable-signed package
  $ qubes-dom0-update --clean --downloadonly -y --repoid=qubes-dom0-unstable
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

=== [bd41250-again] U: qubes-dom0-update run with umask 077, the UpdateVM sends the R4.3-signed package
  $ umask 077; qubes-dom0-update --clean --downloadonly -y
  keyring.asc while qubes-dom0-update runs: mode 600, keys:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
    | Using sys-firewall as UpdateVM for Dom0
    | Downloading updates. This may take a while...
    | EOF
    | 
  exit: 1
  /var/lib/qubes/updates/rpm: 
  /var/lib/qubes/updates/repodata/repomd.xml: absent
  /var/lib/qubes/updates/keyring.asc: absent
    qrexec log | Traceback (most recent call last):
    qrexec log |   File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 173, in <module>
    qrexec log |     main()
    qrexec log |     ~~~~^^
    qrexec log |   File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 169, in main
    qrexec log |     handle_dom0updates(updatevm)
    qrexec log |     ~~~~~~~~~~~~~~~~~~^^^^^^^^^^
    qrexec log |   File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 73, in handle_dom0updates
    qrexec log |     keyring_fd = os.open(updates_keyring, os.O_RDONLY)
    qrexec log | PermissionError: [Errno 13] Permission denied: '/var/lib/qubes/updates/keyring.asc'

=== [bd41250-again] S6: the UpdateVM side fails before sending anything
  $ qubes-dom0-update --clean --downloadonly -y
  keyring.asc while qubes-dom0-update runs: mode 644, keys:
    7f3fada4  Qubes OS Release 4.3 Signing Key public key
    e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
2026-12-14T06:13:20Z stopped bd41250-again at S6 by hand: the UpdateVM sys-firewall stopped answering qrexec calls (qvm-run timeout; memory 3984 of 4000 MB)
```

</details>

<details><summary>unit tests, mutants, lint and CI checks (<code>logs/unit-checks.log</code>)</summary>

```
host=<lab-host> boot_id=4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725 date=2026-12-14T05:33:35Z
commit under test: cda98ad40936f585141cd37eddcd58ad72deab1c (tree 678eb4ef62c549c3), main: f2120f69f8fa
CI image: registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest created 2026-11-24 23:05:51.0276735 +0000 UTC, default user gitlab-runner
PYTHONPATH for vmupdate/tests/conftest.py (qubesadmin), as in CI: QubesOS/qubes-core-admin-client 9bd168a0688eb48ff711a45994b393adcb1d9945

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

===== 2. new tests on the commit, Fedora 41 (dom0 R4.3's dnf5), as a non-root user
dnf5-5.2.17.0-1.fc41.x86_64
python3-pytest-8.3.4-1.fc41.noarch
(--noconftest: vmupdate/tests/conftest.py needs qubesadmin; this test file uses none of its fixtures)
============================= test session starts ==============================
platform linux -- Python 3.13.9, pytest-8.3.4, pluggy-1.5.0 -- /usr/bin/python3
rootdir: /w/head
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

============================== 14 passed in 0.45s ==============================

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

===== 4. CI lint job (black -l80, pylint-3 with .pylintrc, DIR=vmupdate) on main and on the commit
black-26.5.1-1.fc44.noarch
python3-pylint-4.0.5-3.fc44.noarch
ShellCheck-0.11.0-4.fc44.x86_64
--- main: black -l80 --check vmupdate
All done! ✨ 🍰 ✨
44 files would be left unchanged.
--- main: pylint-3 vmupdate
exit 0
    Your code has been rated at 10.00/10
--- main: shellcheck -s bash dom0-updates/qubes-dom0-update: 14 findings
bash -n qubes-dom0-update: ok
py_compile qubes-receive-updates: ok
--- head: black -l80 --check vmupdate
All done! ✨ 🍰 ✨
45 files would be left unchanged.
--- head: pylint-3 vmupdate
exit 0
    Your code has been rated at 10.00/10 (previous run: 10.00/10, +0.00)
--- head: shellcheck -s bash dom0-updates/qubes-dom0-update: 14 findings
bash -n qubes-dom0-update: ok
py_compile qubes-receive-updates: ok
--- shellcheck findings that differ between main and the commit (line numbers ignored):
    none
--- shellcheck -s bash dom0-updates/qubes-export-repo-keys (new file): 0 findings
bash -n qubes-export-repo-keys: ok

===== 5. CI checks:tests (run-tests.sh) and mypy, CI image with network, main and the commit
running as gitlab-runner (uid 11000), as the CI job does
--- main: PYTHONPATH=core-admin-client ./run-tests.sh
exit 0
    vmupdate/tests/test_dsa_6607.py::test_update_fetch_error_once PASSED     [ 13%]
    vmupdate/tests/test_dsa_6607.py::test_install_fetch_error_once PASSED    [ 15%]
    vmupdate/tests/test_post_update_hook.py::test_missing_hook_is_not_an_error PASSED [ 20%]
    vmupdate/tests/test_post_update_hook.py::test_failing_hook_maps_to_post_update_error PASSED [ 24%]
    vmupdate/tests/test_post_update_hook.py::test_changing_hook_is_not_an_error PASSED [ 26%]
    vmupdate/tests/test_vmupdate.py::test_return_codes[error: tmpl] PASSED   [ 71%]
    vmupdate/tests/test_vmupdate.py::test_return_codes[error: app] PASSED    [ 73%]
    vmupdate/tests/test_vmupdate.py::test_return_codes[vm inside error] PASSED [ 77%]
    vmupdate/tests/test_vmupdate.py::test_return_codes[vm inside error 2] PASSED [ 80%]
    vmupdate/tests/test_vmupdate.py::test_return_codes[vm general inside error] PASSED [ 82%]
    vmupdate/tests/test_vmupdate.py::test_return_codes[cancelled with error] PASSED [ 86%]
    vmupdate/tests/test_vmupdate.py::test_return_codes[communication error] PASSED [ 88%]
    vmupdate/tests/test_vmupdate.py::test_error PASSED                       [ 91%]
    vmupdate/tests/test_vmupdate.py::test_error_apply[template shutdown-11] PASSED [ 93%]
    vmupdate/tests/test_vmupdate.py::test_error_apply[app shutdown-12] PASSED [ 95%]
    vmupdate/tests/test_vmupdate.py::test_error_apply[app start-13] PASSED   [ 97%]
    vmupdate/tests/test_vmupdate.py::test_error_usage_wrong_param PASSED     [100%]/usr/lib/python3.15/site-packages/_pytest/unraisableexception.py:33: RuntimeWarning: coroutine 'wait_for_domain_shutdown' was never awaited
    vmupdate/tests/test_vmupdate.py::test_error_apply[app start-13]
    ======================== 45 passed, 2 warnings in 0.31s ========================
--- main: mypy --install-types --non-interactive --ignore-missing-imports vmupdate
    Success: no issues found in 44 source files
--- head: PYTHONPATH=core-admin-client ./run-tests.sh
exit 0
    vmupdate/tests/test_export_repo_keys.py::test_keys_of_enabled_repos[--enablerepo=qubes-dom0-unstable --setopt=qubes-dom0-unstable.enabled=0-4.3-primary] PASSED [ 30%]
    vmupdate/tests/test_export_repo_keys.py::test_unusable_keys PASSED       [ 32%]
    vmupdate/tests/test_export_repo_keys.py::test_no_keys PASSED             [ 33%]
    vmupdate/tests/test_export_repo_keys.py::test_dnf_error PASSED           [ 35%]
    vmupdate/tests/test_export_repo_keys.py::test_keyring_readable_with_strict_umask PASSED [ 37%]
    vmupdate/tests/test_post_update_hook.py::test_missing_hook_is_not_an_error PASSED [ 38%]
    vmupdate/tests/test_post_update_hook.py::test_failing_hook_maps_to_post_update_error PASSED [ 42%]
    vmupdate/tests/test_post_update_hook.py::test_changing_hook_is_not_an_error PASSED [ 44%]
    vmupdate/tests/test_vmupdate.py::test_return_codes[error: tmpl] PASSED   [ 77%]
    vmupdate/tests/test_vmupdate.py::test_return_codes[error: app] PASSED    [ 79%]
    vmupdate/tests/test_vmupdate.py::test_return_codes[vm inside error] PASSED [ 83%]
    vmupdate/tests/test_vmupdate.py::test_return_codes[vm inside error 2] PASSED [ 84%]
    vmupdate/tests/test_vmupdate.py::test_return_codes[vm general inside error] PASSED [ 86%]
    vmupdate/tests/test_vmupdate.py::test_return_codes[cancelled with error] PASSED [ 89%]
    vmupdate/tests/test_vmupdate.py::test_return_codes[communication error] PASSED [ 91%]
    vmupdate/tests/test_vmupdate.py::test_error PASSED                       [ 93%]
    vmupdate/tests/test_vmupdate.py::test_error_apply[template shutdown-11] PASSED [ 94%]
    vmupdate/tests/test_vmupdate.py::test_error_apply[app shutdown-12] PASSED [ 96%]
    vmupdate/tests/test_vmupdate.py::test_error_apply[app start-13] PASSED   [ 98%]
    vmupdate/tests/test_vmupdate.py::test_error_usage_wrong_param PASSED     [100%]/usr/lib/python3.15/site-packages/_pytest/unraisableexception.py:33: RuntimeWarning: coroutine 'wait_for_domain_shutdown' was never awaited
    vmupdate/tests/test_vmupdate.py::test_error_usage_wrong_param
    ======================== 59 passed, 2 warnings in 0.71s ========================
--- head: mypy --install-types --non-interactive --ignore-missing-imports vmupdate
    Success: no issues found in 45 source files

done 2026-12-14T05:35:42Z
```

</details>

<details><summary>key selection against the UpdateVM's own dnf (container) (<code>logs/updatevm-equivalence.log</code>)</summary>

```
host=<lab-host> boot_id=4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725 date=2026-12-14T05:36:31Z
qubes-core-agent-linux release4.3 e1cf5585c03149ec9e331983515b0431779f2da0 (package-managers/qubes-download-dom0-updates.sh)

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
  UpdateVM's dnf:  upgrade --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* -y
  its repositories' keys:  fedora-41-test qubes-4.3-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         match
  keyring.asc, rework:  fedora-41-test qubes-4.3-primary         match

--- qubes-dom0-update --clean --best --allowerasing -y --action=update --releasever=4.4 qubes-release
  UpdateVM's dnf:  update --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* -y --releasever=4.4 qubes-release
  its repositories' keys:  fedora-41-test qubes-4.4-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         MISMATCH
  keyring.asc, rework:  fedora-41-test qubes-4.4-primary         match

--- qubes-dom0-update --clean --best --allowerasing --enablerepo=qubes-dom0-current-testing -y --action=update --releasever=4.4 qubes-release
  UpdateVM's dnf:  update --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* --enablerepo=qubes-dom0-current-testing -y --releasever=4.4 qubes-release
  its repositories' keys:  fedora-41-test qubes-4.4-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         MISMATCH
  keyring.asc, rework:  fedora-41-test qubes-4.4-primary         match

--- qubes-dom0-update --repo=qubes-dom0-unstable
  UpdateVM's dnf:  upgrade --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* --repo=qubes-dom0-unstable
  its repositories' keys:  qubes-4.3-unstable 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         MISMATCH
  keyring.asc, rework:  qubes-4.3-unstable                       match

--- qubes-dom0-update --repoid=qubes-dom0-unstable
  UpdateVM's dnf:  upgrade --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* --repoid=qubes-dom0-unstable
  its repositories' keys:  qubes-4.3-unstable 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         MISMATCH
  keyring.asc, rework:  qubes-4.3-unstable                       match

--- qubes-dom0-update --setopt=qubes-dom0-unstable.enabled=1
  UpdateVM's dnf:  upgrade --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* --setopt=qubes-dom0-unstable.enabled=1
  its repositories' keys:  fedora-41-test qubes-4.3-primary qubes-4.3-unstable 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         MISMATCH
  keyring.asc, rework:  fedora-41-test qubes-4.3-primary qubes-4.3-unstable  match

--- qubes-dom0-update --enablerepo=qubes-dom0-unstable
  UpdateVM's dnf:  upgrade --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* --enablerepo=qubes-dom0-unstable
  its repositories' keys:  fedora-41-test qubes-4.3-primary qubes-4.3-unstable 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary qubes-4.3-unstable  match
  keyring.asc, rework:  fedora-41-test qubes-4.3-primary qubes-4.3-unstable  match

--- qubes-dom0-update --enablerepo=qubes-dom0-unstable --setopt=qubes-dom0-unstable.enabled=0
  UpdateVM's dnf:  upgrade --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* --enablerepo=qubes-dom0-unstable --setopt=qubes-dom0-unstable.enabled=0
  its repositories' keys:  fedora-41-test qubes-4.3-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary qubes-4.3-unstable  MISMATCH
  keyring.asc, rework:  fedora-41-test qubes-4.3-primary         match

--- qubes-dom0-update --disablerepo=qubes-dom0-current --enablerepo=qubes-dom0-unstable
  UpdateVM's dnf:  upgrade --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* --disablerepo=qubes-dom0-current --enablerepo=qubes-dom0-unstable
  its repositories' keys:  fedora-41-test qubes-4.3-unstable 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-unstable        match
  keyring.asc, rework:  fedora-41-test qubes-4.3-unstable        match

--- qubes-dom0-update --disablerepo=fedora --enablerepo=qubes-dom0-current-testing -y
  UpdateVM's dnf:  upgrade --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* --disablerepo=fedora --enablerepo=qubes-dom0-current-testing -y
  its repositories' keys:  qubes-4.3-primary 
  keyring.asc, bd41250: qubes-4.3-primary                        match
  keyring.asc, rework:  qubes-4.3-primary                        match

--- qubes-dom0-update --setvar=releasever=4.4 -y
  UpdateVM's dnf:  upgrade --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* --setvar=releasever=4.4 -y
  its repositories' keys:  fedora-41-test qubes-4.4-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         MISMATCH
  keyring.asc, rework:  fedora-41-test qubes-4.4-primary         match

--- qubes-dom0-update --action=install --allowerasing pipewire pipewire-pulseaudio
  UpdateVM's dnf:  install --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* pipewire pipewire-pulseaudio
  its repositories' keys:  fedora-41-test qubes-4.3-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         match
  keyring.asc, rework:  fedora-41-test qubes-4.3-primary         match

--- qubes-dom0-update --allowerasing --action=swap pipewire pulseaudio
  UpdateVM's dnf:  swap --noplugins -y --allowerasing --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* pipewire pulseaudio
  its repositories' keys:  fedora-41-test qubes-4.3-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         match
  keyring.asc, rework:  fedora-41-test qubes-4.3-primary         match

--- qubes-dom0-update --best --allowerasing -y --downloadonly --action=distro-sync
  UpdateVM's dnf:  distro-sync --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* -y
  its repositories' keys:  fedora-41-test qubes-4.3-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         match
  keyring.asc, rework:  fedora-41-test qubes-4.3-primary         match

--- qubes-dom0-update -- --releasever=4.4 qubes-release
  UpdateVM's dnf:  install --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* --releasever=4.4 qubes-release
  its repositories' keys:  fedora-41-test qubes-4.4-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         MISMATCH
  keyring.asc, rework:  fedora-41-test qubes-4.4-primary         match

rework: 15 of 15 command lines match the UpdateVM's dnf

===== registry.fedoraproject.org/fedora:44
container: Fedora Linux 44 (Container Image), dnf5-5.4.9.0-1.fc44.x86_64
rpm-6.0.2-1.fc44.x86_64
1814c92ffa3d9d1f9c23013e3f5f66be73cd2af5685f0875c4fb387fc0880898  /w/qubes-dom0-update
6b6ecbe329ef8988b327e109e7473274fe49314544105d1acb5b91d42331cb3f  /w/qubes-export-repo-keys
344a298839ef0945fd141a120ff0a15e022be8de0c345d011b842f6477feb762  /w/qubes-dom0-update.bd41250
386228304d6eff843a0c13d0592daebd6929b831a745b5866abaa3d0f9782a1d  /w/qubes-download-dom0-updates.sh
error: package no is not installed
error: package package is not installed
error: package provides is not installed
error: package system-release(releasever) is not installed
Failed to connect to audit log, ignoring: Invalid argument
Creating group 'qubes' with GID 999.
system-release(releasever) provided by: qubes-release-4.3-6.fc41.noarch

--- qubes-dom0-update -y
  UpdateVM's dnf:  upgrade --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* -y
  its repositories' keys:  fedora-41-test qubes-4.3-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         match
  keyring.asc, rework:  fedora-41-test qubes-4.3-primary         match

--- qubes-dom0-update --clean --best --allowerasing -y --action=update --releasever=4.4 qubes-release
  UpdateVM's dnf:  update --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* -y --releasever=4.4 qubes-release
  its repositories' keys:  fedora-41-test qubes-4.4-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         MISMATCH
  keyring.asc, rework:  fedora-41-test qubes-4.4-primary         match

--- qubes-dom0-update --clean --best --allowerasing --enablerepo=qubes-dom0-current-testing -y --action=update --releasever=4.4 qubes-release
  UpdateVM's dnf:  update --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* --enablerepo=qubes-dom0-current-testing -y --releasever=4.4 qubes-release
  its repositories' keys:  fedora-41-test qubes-4.4-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         MISMATCH
  keyring.asc, rework:  fedora-41-test qubes-4.4-primary         match

--- qubes-dom0-update --repo=qubes-dom0-unstable
  UpdateVM's dnf:  upgrade --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* --repo=qubes-dom0-unstable
  its repositories' keys:  qubes-4.3-unstable 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         MISMATCH
  keyring.asc, rework:  qubes-4.3-unstable                       match

--- qubes-dom0-update --repoid=qubes-dom0-unstable
  UpdateVM's dnf:  upgrade --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* --repoid=qubes-dom0-unstable
  its repositories' keys:  qubes-4.3-unstable 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         MISMATCH
  keyring.asc, rework:  qubes-4.3-unstable                       match

--- qubes-dom0-update --setopt=qubes-dom0-unstable.enabled=1
  UpdateVM's dnf:  upgrade --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* --setopt=qubes-dom0-unstable.enabled=1
  its repositories' keys:  fedora-41-test qubes-4.3-primary qubes-4.3-unstable 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         MISMATCH
  keyring.asc, rework:  fedora-41-test qubes-4.3-primary qubes-4.3-unstable  match

--- qubes-dom0-update --enablerepo=qubes-dom0-unstable
  UpdateVM's dnf:  upgrade --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* --enablerepo=qubes-dom0-unstable
  its repositories' keys:  fedora-41-test qubes-4.3-primary qubes-4.3-unstable 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary qubes-4.3-unstable  match
  keyring.asc, rework:  fedora-41-test qubes-4.3-primary qubes-4.3-unstable  match

--- qubes-dom0-update --enablerepo=qubes-dom0-unstable --setopt=qubes-dom0-unstable.enabled=0
  UpdateVM's dnf:  upgrade --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* --enablerepo=qubes-dom0-unstable --setopt=qubes-dom0-unstable.enabled=0
  its repositories' keys:  fedora-41-test qubes-4.3-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary qubes-4.3-unstable  MISMATCH
  keyring.asc, rework:  fedora-41-test qubes-4.3-primary         match

--- qubes-dom0-update --disablerepo=qubes-dom0-current --enablerepo=qubes-dom0-unstable
  UpdateVM's dnf:  upgrade --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* --disablerepo=qubes-dom0-current --enablerepo=qubes-dom0-unstable
  its repositories' keys:  fedora-41-test qubes-4.3-unstable 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-unstable        match
  keyring.asc, rework:  fedora-41-test qubes-4.3-unstable        match

--- qubes-dom0-update --disablerepo=fedora --enablerepo=qubes-dom0-current-testing -y
  UpdateVM's dnf:  upgrade --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* --disablerepo=fedora --enablerepo=qubes-dom0-current-testing -y
  its repositories' keys:  qubes-4.3-primary 
  keyring.asc, bd41250: qubes-4.3-primary                        match
  keyring.asc, rework:  qubes-4.3-primary                        match

--- qubes-dom0-update --setvar=releasever=4.4 -y
  UpdateVM's dnf:  upgrade --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* --setvar=releasever=4.4 -y
  its repositories' keys:  fedora-41-test qubes-4.4-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         MISMATCH
  keyring.asc, rework:  fedora-41-test qubes-4.4-primary         match

--- qubes-dom0-update --action=install --allowerasing pipewire pipewire-pulseaudio
  UpdateVM's dnf:  install --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* pipewire pipewire-pulseaudio
  its repositories' keys:  fedora-41-test qubes-4.3-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         match
  keyring.asc, rework:  fedora-41-test qubes-4.3-primary         match

--- qubes-dom0-update --allowerasing --action=swap pipewire pulseaudio
  UpdateVM's dnf:  swap --noplugins -y --allowerasing --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* pipewire pulseaudio
  its repositories' keys:  fedora-41-test qubes-4.3-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         match
  keyring.asc, rework:  fedora-41-test qubes-4.3-primary         match

--- qubes-dom0-update --best --allowerasing -y --downloadonly --action=distro-sync
  UpdateVM's dnf:  distro-sync --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* -y
  its repositories' keys:  fedora-41-test qubes-4.3-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         match
  keyring.asc, rework:  fedora-41-test qubes-4.3-primary         match

--- qubes-dom0-update -- --releasever=4.4 qubes-release
  UpdateVM's dnf:  install --noplugins -y --allowerasing --downloadonly --installroot <D> --config=<D>/etc/dnf/dnf.conf --setopt=reposdir=<D>/etc/yum.repos.d --setopt=cachedir=<D>/var/cache/dnf --setopt=protected_packages= --exclude=qubes-template-* --releasever=4.4 qubes-release
  its repositories' keys:  fedora-41-test qubes-4.4-primary 
  keyring.asc, bd41250: fedora-41-test qubes-4.3-primary         MISMATCH
  keyring.asc, rework:  fedora-41-test qubes-4.4-primary         match

rework: 15 of 15 command lines match the UpdateVM's dnf
```

</details>
