Updating a fresh Debian or Whonix template with the Qubes updater makes APT print a permission warning and download the packages as root, outside its `_apt` sandbox. This is QubesOS/qubes-issues#10392, reported on 4.2 and 4.3.

The template build removes `/var/cache/apt/archives` during cleanup (`template_debian/09_cleanup.sh` in qubes-builder-debian). `APT.upgrade_internal()` then recreates `archives/partial` with a plain `mkdir`, which leaves it `root:root 0755`. APT downloads into `partial` as `_apt`, can't create files there, prints the warning and falls back to root.

`APT._prepare_archive_dir()` now sets the directories up the way libapt-pkg's `SetupAPTPartialDirectory()` does when `apt-get` takes the archives lock. A missing `archives` is created `0755`, and `partial` gets mode `0700`, owner `APT::Sandbox::User` (`_apt`) and group `root`. Like libapt, it skips the `chown` when not running as root, when the sandbox user is `root`, or when that user doesn't exist.

Qubes OS 4.3 is affected, and the commit cherry-picks cleanly onto `release4.3`. #213 also edits `upgrade_internal()` (it moves the code into `_api_upgrade()`), so if #213 lands first this needs a small rebase.

Tested on Qubes OS 4.3.2 in a nested lab (KSM on at the outer host) with the stock `qubes-core-dom0-linux-4.3.26-1.fc41`, then with the same version rebuilt from `release4.3` with this commit. Each run cloned `debian-13-xfce` (`4.3.0-202609140233`), removed `/var/cache/apt/archives` in the clone to match a fresh template, and updated the clone with `qubes-vm-update --force-update`. The regression checks ran a second Debian update and a Fedora 44 template update with the patched package. `./run-tests.sh` passes with this commit, and both new tests fail on `main` without the fix. Not tested on bare metal or with Ubuntu templates.

| Run | Result |
|---|---|
| Stock 4.3.26, fresh `debian-13` clone | `W:Download is performed unsandboxed as root ... couldn't be accessed by user '_apt'. - pkgAcquire::Run (13: Permission denied)` |
| With this commit, fresh `debian-13` clone | no warning; `archives` is `0755 root:root`, `partial` is `0700 _apt:root`; `libunbound8` and `python3-unbound` upgraded |
| With this commit, second Debian update and Fedora 44 update | both end with `done no_updates` (exit code 100), no warnings |

Key lines from the two Debian runs:

```text
# Stock 4.3.26:
debian-13-test:err: /usr/lib/python3/dist-packages/apt/cache.py:410: Warning: W:Download is performed unsandboxed as root as file '/var/cache/apt/archives/partial/libunbound8_1.26.3-0+deb13u1_amd64.deb' couldn't be accessed by user '_apt'. - pkgAcquire::Run (13: Permission denied)

# With this commit:
debian-13-test:out: Fetching 2 packages [871.79 KiB]
debian-13-test:out: Fetched.
debian-13-test:out: Updating packages.
drwxr-xr-x 755 root:root /var/cache/apt/archives
drwx------ 700 _apt:root /var/cache/apt/archives/partial
```

<details>
<summary>Before: stock qubes-core-dom0-linux-4.3.26-1.fc41, Debian 13 update</summary>

```text
$ hostname && cat /proc/sys/kernel/random/boot_id && uname -r && xl info | grep xen_version
dom0
7224ae64-3a36-4d89-9b7f-b443dfecc63f
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
$ rpm -Uvh --force /root/rpms/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm /root/rpms/qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41.x86_64.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-dom0-linux-kernel-install-4########################################
qubes-core-dom0-linux-4.3.26-1.fc41   ########################################
Cleaning up / removing...
qubes-core-dom0-linux-4.3.26-1.patched########################################
qubes-core-dom0-linux-kernel-install-4########################################
$ rpm -q qubes-core-dom0 qubes-core-dom0-linux && rpm -V qubes-core-dom0-linux
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
f412a2e5411b998c7776600ed09ef0011a0aaa84d29ddb22a41250a6799bc95e  /usr/lib/python3.13/site-packages/vmupdate/agent/source/apt/apt_api.py
$ qvm-clone debian-13-xfce debian-13-test
debian-13-test: Cloning private volume
debian-13-test: Cloning root volume
$ qvm-run --pass-io -u root debian-13-test 'rm -rf /var/cache/apt/archives && ls -ld /var/cache/apt/archives 2>&1 || true'
ls: cannot access '/var/cache/apt/archives': No such file or directory
$ qubes-vm-update --show-output --just-print-progress --force-update --max-concurrency 1 --targets debian-13-test
debian-13-test updating 0
debian-13-test updating 0
debian-13-test:out: Nothing to do, apt already fixed.
debian-13-test:out: Refreshing package info
debian-13-test:out: Refreshing available packages.
debian-13-test updating 0
debian-13-test updating 4.0
debian-13-test:out: Refreshed.
debian-13-test:out: Fetching 2 packages [871.79 KiB]
debian-13-test updating 4.0
debian-13-test updating 38.68
debian-13-test updating 38.68
debian-13-test updating 42.03
debian-13-test updating 42.03
debian-13-test updating 52.0
debian-13-test:out: Fetched.
debian-13-test:err: /usr/lib/python3/dist-packages/apt/cache.py:410: Warning: W:Download is performed unsandboxed as root as file '/var/cache/apt/archives/partial/libunbound8_1.26.3-0+deb13u1_amd64.deb' couldn't be accessed by user '_apt'. - pkgAcquire::Run (13: Permission denied)
debian-13-test:err:   res = fetcher.run()
debian-13-test:out: Updating packages.
debian-13-test:out: (Reading database ... (Reading database ... 5%(Reading database ... 10%(Reading database ... 15%(Reading database ... 20%(Reading database ... 25%(Reading database ... 30%(Reading database ... 35%(Reading database ... 40%(Reading database ... 45%(Reading database ... 50%(Reading database ... 55%(Reading database ... 60%(Reading database ... 65%(Reading database ... 70%(Reading database ... 75%(Reading database ... 80%(Reading database ... 85%(Reading database ... 90%(Reading database ... 95%(Reading database ... 100%(Reading database ... 154199 files and directories currently installed.)
debian-13-test:out: Preparing to unpack .../libunbound8_1.26.3-0+deb13u1_amd64.deb ...
debian-13-test updating 52.0
debian-13-test updating 57.33
debian-13-test:out: Unpacking libunbound8:amd64 (1.26.3-0+deb13u1) over (1.26.2-0+deb13u1) ...
debian-13-test updating 57.33
debian-13-test updating 62.67
debian-13-test:out: Preparing to unpack .../python3-unbound_1.26.3-0+deb13u1_amd64.deb ...
debian-13-test updating 62.67
debian-13-test updating 68.0
debian-13-test:out: Unpacking python3-unbound (1.26.3-0+deb13u1) over (1.26.2-0+deb13u1) ...
debian-13-test updating 68.0
debian-13-test updating 73.33
debian-13-test:out: Setting up libunbound8:amd64 (1.26.3-0+deb13u1) ...
debian-13-test updating 73.33
debian-13-test updating 78.67
debian-13-test updating 78.67
debian-13-test updating 84.0
debian-13-test:out: Setting up python3-unbound (1.26.3-0+deb13u1) ...
debian-13-test updating 84.0
debian-13-test updating 89.33
debian-13-test updating 89.33
debian-13-test updating 94.67
debian-13-test:out: Processing triggers for libc-bin (2.41-12+deb13u6) ...
debian-13-test:err: Reading package lists...
debian-13-test:err: Building dependency tree...
debian-13-test:err: Reading state information...
debian-13-test:err: Calculating upgrade...
debian-13-test:err: The following packages were automatically installed and are no longer required:
debian-13-test:err:   liborcus-0.18-0 liborcus-parser-0.18-0 librnp0 libsexpp0
debian-13-test:err:   linux-image-6.12.107+deb13-amd64 python3-zmq
debian-13-test:err: Use 'apt autoremove' to remove them.
debian-13-test:err: 0 upgraded, 0 newly installed, 0 to remove and 0 not upgraded.
debian-13-test:out: Updated.
debian-13-test updating 94.67
debian-13-test updating 100.0
debian-13-test:out: Reading package lists...
debian-13-test:out: Building dependency tree...
debian-13-test:out: Reading state information...
debian-13-test:out: The following packages were automatically installed and are no longer required:
debian-13-test:out:   liborcus-0.18-0 liborcus-parser-0.18-0 librnp0 libsexpp0 python3-zmq
debian-13-test:out: Use 'apt autoremove' to remove them.
debian-13-test:out: The following packages will be REMOVED:
debian-13-test:out:   linux-image-6.12.107+deb13-amd64
debian-13-test:out: 0 upgraded, 0 newly installed, 1 to remove and 0 not upgraded.
debian-13-test:out: After this operation, 111 MB disk space will be freed.
debian-13-test:out: (Reading database ... (Reading database ... 5%(Reading database ... 10%(Reading database ... 15%(Reading database ... 20%(Reading database ... 25%(Reading database ... 30%(Reading database ... 35%(Reading database ... 40%(Reading database ... 45%(Reading database ... 50%(Reading database ... 55%(Reading database ... 60%(Reading database ... 65%(Reading database ... 70%(Reading database ... 75%(Reading database ... 80%(Reading database ... 85%(Reading database ... 90%(Reading database ... 95%(Reading database ... 100%(Reading database ... 154199 files and directories currently installed.)
debian-13-test:out: Removing linux-image-6.12.107+deb13-amd64 (6.12.107-1) ...
debian-13-test:out: /etc/kernel/postrm.d/initramfs-tools:
debian-13-test:out: update-initramfs: Deleting /boot/initrd.img-6.12.107+deb13-amd64
debian-13-test:out: /etc/kernel/postrm.d/zz-update-grub:
debian-13-test:out: Generating grub configuration file ...
debian-13-test:out: Found background image: /usr/share/images/desktop-base/desktop-grub.png
debian-13-test:out: Found linux image: /boot/vmlinuz-6.12.121+deb13-amd64
debian-13-test:out: Found initrd image: /boot/initrd.img-6.12.121+deb13-amd64
debian-13-test:out: Found linux image: /boot/vmlinuz-6.12.118+deb13-amd64
debian-13-test:out: Found initrd image: /boot/initrd.img-6.12.118+deb13-amd64
debian-13-test:out: Found linux image: /boot/vmlinuz-6.12.121+deb13-amd64
debian-13-test:out: Found initrd image: /boot/initrd.img-6.12.121+deb13-amd64
debian-13-test:out: Found linux image: /boot/vmlinuz-6.12.118+deb13-amd64
debian-13-test:out: Found initrd image: /boot/initrd.img-6.12.118+deb13-amd64
debian-13-test:out: Found linux image: /boot/vmlinuz-6.12.121+deb13-amd64
debian-13-test:out: Found initrd image: /boot/initrd.img-6.12.121+deb13-amd64
debian-13-test:out: Found linux image: /boot/vmlinuz-6.12.118+deb13-amd64
debian-13-test:out: Found initrd image: /boot/initrd.img-6.12.118+deb13-amd64
debian-13-test:out: Warning: os-prober will not be executed to detect other bootable partitions.
debian-13-test:out: Systems on them will not be added to the GRUB boot configuration.
debian-13-test:out: Check GRUB_DISABLE_OS_PROBER documentation entry.
debian-13-test:out: Adding boot menu entry for UEFI Firmware Settings ...
debian-13-test:out: done
debian-13-test:err: Reading package lists...
debian-13-test:err: Building dependency tree...
debian-13-test:err: Reading state information...
debian-13-test:err: Calculating upgrade...
debian-13-test:err: The following packages were automatically installed and are no longer required:
debian-13-test:err:   liborcus-0.18-0 liborcus-parser-0.18-0 librnp0 libsexpp0 python3-zmq
debian-13-test:err: Use 'apt autoremove' to remove them.
debian-13-test:err: 0 upgraded, 0 newly installed, 0 to remove and 0 not upgraded.
debian-13-test:out: Installed packages:
debian-13-test:out: None
debian-13-test:out: Updated packages:
debian-13-test:out: libunbound8 1.26.2-0+deb13u1 -> 1.26.3-0+deb13u1
debian-13-test:out: python3-unbound 1.26.2-0+deb13u1 -> 1.26.3-0+deb13u1
debian-13-test:out: Removed packages:
debian-13-test:out: linux-image-6.12.107+deb13-amd64 ['6.12.107-1']
debian-13-test:err: Hit:1 https://deb.debian.org/debian trixie InRelease
debian-13-test:err: Hit:2 https://deb.debian.org/debian-security trixie-security InRelease
debian-13-test:err: Hit:3 https://deb.qubes-os.org/r4.3/vm trixie InRelease
debian-13-test:err: Get:4 https://deb.qubes-os.org/r4.3/vm trixie-securitytesting InRelease [4,769 B]
debian-13-test:err: Fetched 4,769 B in 1s (5,692 B/s)
debian-13-test:err: Reading package lists...
debian-13-test:err: Reading package lists...
debian-13-test:err: Building dependency tree...
debian-13-test:err: Reading state information...
debian-13-test:err: Calculating upgrade...
debian-13-test:err: The following packages were automatically installed and are no longer required:
debian-13-test:err:   liborcus-0.18-0 liborcus-parser-0.18-0 librnp0 libsexpp0 python3-zmq
debian-13-test:err: Use 'apt autoremove' to remove them.
debian-13-test:err: 0 upgraded, 0 newly installed, 0 to remove and 0 not upgraded.
debian-13-test done success
debian-13-test:out: 
debian-13-test:err: 
EXIT_CODE=0
```

</details>

<details>
<summary>After: qubes-core-dom0-linux 4.3.26 with this commit, Debian 13 update</summary>

```text
$ rpm -Uvh --force /root/rpms/qubes-core-dom0-linux-4.3.26-1.patched.fc41.x86_64.rpm /root/rpms/qubes-core-dom0-linux-kernel-install-4.3.26-1.patched.fc41.x86_64.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-dom0-linux-kernel-install-4########################################
qubes-core-dom0-linux-4.3.26-1.patched########################################
Cleaning up / removing...
qubes-core-dom0-linux-4.3.26-1.fc41   ########################################
qubes-core-dom0-linux-kernel-install-4########################################
$ rpm -q qubes-core-dom0-linux && rpm -V qubes-core-dom0-linux
qubes-core-dom0-linux-4.3.26-1.patched.fc41.x86_64
dc96ad2e6ac8c2eb8471f2e60471036c146ece1268ce64bc550e9bd0a1e20451  /usr/lib/python3.13/site-packages/vmupdate/agent/source/apt/apt_api.py
$ qvm-clone debian-13-xfce debian-13-test
debian-13-test: Cloning private volume
debian-13-test: Cloning root volume
$ qvm-run --pass-io -u root debian-13-test 'rm -rf /var/cache/apt/archives && ls -ld /var/cache/apt/archives 2>&1 || true'
ls: cannot access '/var/cache/apt/archives': No such file or directory
$ qubes-vm-update --show-output --just-print-progress --force-update --max-concurrency 1 --targets debian-13-test
debian-13-test updating 0
debian-13-test updating 0
debian-13-test:out: Nothing to do, apt already fixed.
debian-13-test:out: Refreshing package info
debian-13-test:out: Refreshing available packages.
debian-13-test updating 0
debian-13-test updating 4.0
debian-13-test:out: Refreshed.
debian-13-test:out: Fetching 2 packages [871.79 KiB]
debian-13-test updating 4.0
debian-13-test updating 38.68
debian-13-test updating 38.68
debian-13-test updating 52.0
debian-13-test:out: Fetched.
debian-13-test:out: Updating packages.
debian-13-test:out: (Reading database ... (Reading database ... 5%(Reading database ... 10%(Reading database ... 15%(Reading database ... 20%(Reading database ... 25%(Reading database ... 30%(Reading database ... 35%(Reading database ... 40%(Reading database ... 45%(Reading database ... 50%(Reading database ... 55%(Reading database ... 60%(Reading database ... 65%(Reading database ... 70%(Reading database ... 75%(Reading database ... 80%(Reading database ... 85%(Reading database ... 90%(Reading database ... 95%(Reading database ... 100%(Reading database ... 154199 files and directories currently installed.)
debian-13-test:out: Preparing to unpack .../libunbound8_1.26.3-0+deb13u1_amd64.deb ...
debian-13-test updating 52.0
debian-13-test updating 57.33
debian-13-test:out: Unpacking libunbound8:amd64 (1.26.3-0+deb13u1) over (1.26.2-0+deb13u1) ...
debian-13-test updating 57.33
debian-13-test updating 62.67
debian-13-test:out: Preparing to unpack .../python3-unbound_1.26.3-0+deb13u1_amd64.deb ...
debian-13-test updating 62.67
debian-13-test updating 68.0
debian-13-test:out: Unpacking python3-unbound (1.26.3-0+deb13u1) over (1.26.2-0+deb13u1) ...
debian-13-test updating 68.0
debian-13-test updating 73.33
debian-13-test:out: Setting up libunbound8:amd64 (1.26.3-0+deb13u1) ...
debian-13-test updating 73.33
debian-13-test updating 78.67
debian-13-test updating 78.67
debian-13-test updating 84.0
debian-13-test:out: Setting up python3-unbound (1.26.3-0+deb13u1) ...
debian-13-test updating 84.0
debian-13-test updating 89.33
debian-13-test updating 89.33
debian-13-test updating 94.67
debian-13-test:out: Processing triggers for libc-bin (2.41-12+deb13u6) ...
debian-13-test:err: Reading package lists...
debian-13-test:err: Building dependency tree...
debian-13-test:err: Reading state information...
debian-13-test:err: Calculating upgrade...
debian-13-test:err: The following packages were automatically installed and are no longer required:
debian-13-test:err:   liborcus-0.18-0 liborcus-parser-0.18-0 librnp0 libsexpp0
debian-13-test:err:   linux-image-6.12.107+deb13-amd64 python3-zmq
debian-13-test:err: Use 'apt autoremove' to remove them.
debian-13-test:err: 0 upgraded, 0 newly installed, 0 to remove and 0 not upgraded.
debian-13-test:out: Updated.
debian-13-test updating 94.67
debian-13-test updating 100.0
debian-13-test:out: Reading package lists...
debian-13-test:out: Building dependency tree...
debian-13-test:out: Reading state information...
debian-13-test:out: The following packages were automatically installed and are no longer required:
debian-13-test:out:   liborcus-0.18-0 liborcus-parser-0.18-0 librnp0 libsexpp0 python3-zmq
debian-13-test:out: Use 'apt autoremove' to remove them.
debian-13-test:out: The following packages will be REMOVED:
debian-13-test:out:   linux-image-6.12.107+deb13-amd64
debian-13-test:out: 0 upgraded, 0 newly installed, 1 to remove and 0 not upgraded.
debian-13-test:out: After this operation, 111 MB disk space will be freed.
debian-13-test:out: (Reading database ... (Reading database ... 5%(Reading database ... 10%(Reading database ... 15%(Reading database ... 20%(Reading database ... 25%(Reading database ... 30%(Reading database ... 35%(Reading database ... 40%(Reading database ... 45%(Reading database ... 50%(Reading database ... 55%(Reading database ... 60%(Reading database ... 65%(Reading database ... 70%(Reading database ... 75%(Reading database ... 80%(Reading database ... 85%(Reading database ... 90%(Reading database ... 95%(Reading database ... 100%(Reading database ... 154199 files and directories currently installed.)
debian-13-test:out: Removing linux-image-6.12.107+deb13-amd64 (6.12.107-1) ...
debian-13-test:out: /etc/kernel/postrm.d/initramfs-tools:
debian-13-test:out: update-initramfs: Deleting /boot/initrd.img-6.12.107+deb13-amd64
debian-13-test:out: /etc/kernel/postrm.d/zz-update-grub:
debian-13-test:out: Generating grub configuration file ...
debian-13-test:out: Found background image: /usr/share/images/desktop-base/desktop-grub.png
debian-13-test:out: Found linux image: /boot/vmlinuz-6.12.121+deb13-amd64
debian-13-test:out: Found initrd image: /boot/initrd.img-6.12.121+deb13-amd64
debian-13-test:out: Found linux image: /boot/vmlinuz-6.12.118+deb13-amd64
debian-13-test:out: Found initrd image: /boot/initrd.img-6.12.118+deb13-amd64
debian-13-test:out: Found linux image: /boot/vmlinuz-6.12.121+deb13-amd64
debian-13-test:out: Found initrd image: /boot/initrd.img-6.12.121+deb13-amd64
debian-13-test:out: Found linux image: /boot/vmlinuz-6.12.118+deb13-amd64
debian-13-test:out: Found initrd image: /boot/initrd.img-6.12.118+deb13-amd64
debian-13-test:out: Found linux image: /boot/vmlinuz-6.12.121+deb13-amd64
debian-13-test:out: Found initrd image: /boot/initrd.img-6.12.121+deb13-amd64
debian-13-test:out: Found linux image: /boot/vmlinuz-6.12.118+deb13-amd64
debian-13-test:out: Found initrd image: /boot/initrd.img-6.12.118+deb13-amd64
debian-13-test:out: Warning: os-prober will not be executed to detect other bootable partitions.
debian-13-test:out: Systems on them will not be added to the GRUB boot configuration.
debian-13-test:out: Check GRUB_DISABLE_OS_PROBER documentation entry.
debian-13-test:out: Adding boot menu entry for UEFI Firmware Settings ...
debian-13-test:out: done
debian-13-test:err: Reading package lists...
debian-13-test:err: Building dependency tree...
debian-13-test:err: Reading state information...
debian-13-test:err: Calculating upgrade...
debian-13-test:err: The following packages were automatically installed and are no longer required:
debian-13-test:err:   liborcus-0.18-0 liborcus-parser-0.18-0 librnp0 libsexpp0 python3-zmq
debian-13-test:err: Use 'apt autoremove' to remove them.
debian-13-test:err: 0 upgraded, 0 newly installed, 0 to remove and 0 not upgraded.
debian-13-test:out: Installed packages:
debian-13-test:out: None
debian-13-test:out: Updated packages:
debian-13-test:out: libunbound8 1.26.2-0+deb13u1 -> 1.26.3-0+deb13u1
debian-13-test:out: python3-unbound 1.26.2-0+deb13u1 -> 1.26.3-0+deb13u1
debian-13-test:out: Removed packages:
debian-13-test:out: linux-image-6.12.107+deb13-amd64 ['6.12.107-1']
debian-13-test:err: Hit:1 https://deb.debian.org/debian trixie InRelease
debian-13-test:err: Hit:2 https://deb.debian.org/debian-security trixie-security InRelease
debian-13-test:err: Hit:3 https://deb.qubes-os.org/r4.3/vm trixie InRelease
debian-13-test:err: Get:4 https://deb.qubes-os.org/r4.3/vm trixie-securitytesting InRelease [4,769 B]
debian-13-test:err: Fetched 4,769 B in 1s (5,906 B/s)
debian-13-test:err: Reading package lists...
debian-13-test:err: Reading package lists...
debian-13-test:err: Building dependency tree...
debian-13-test:err: Reading state information...
debian-13-test:err: Calculating upgrade...
debian-13-test:err: The following packages were automatically installed and are no longer required:
debian-13-test:err:   liborcus-0.18-0 liborcus-parser-0.18-0 librnp0 libsexpp0 python3-zmq
debian-13-test:err: Use 'apt autoremove' to remove them.
debian-13-test:err: 0 upgraded, 0 newly installed, 0 to remove and 0 not upgraded.
debian-13-test done success
debian-13-test:out: 
debian-13-test:err: 
EXIT_CODE=0
$ qvm-run --pass-io -u root debian-13-test "stat -c %A_%a_%U:%G_%n /var/cache/apt/archives /var/cache/apt/archives/partial && dpkg-query -W libunbound8 python3-unbound"
drwxr-xr-x 755 root:root /var/cache/apt/archives
drwx------ 700 _apt:root /var/cache/apt/archives/partial
libunbound8:amd64	1.26.3-0+deb13u1
python3-unbound	1.26.3-0+deb13u1
```

</details>

<details>
<summary>Regression checks with this commit: second Debian 13 update and a Fedora 44 update</summary>

```text
$ qubes-vm-update --show-output --just-print-progress --force-update --signal-no-updates --targets debian-13-test
debian-13-test updating 0
debian-13-test updating 0
debian-13-test:out: Nothing to do, apt already fixed.
debian-13-test:out: Refreshing package info
debian-13-test:out: Refreshing available packages.
debian-13-test updating 0
debian-13-test updating 4.0
debian-13-test:out: Refreshed.
debian-13-test:out: Fetched.
debian-13-test:out: Updating packages.
debian-13-test updating 4.0
debian-13-test updating 52.0
debian-13-test:err: Reading package lists...
debian-13-test:err: Building dependency tree...
debian-13-test:err: Reading state information...
debian-13-test:err: Calculating upgrade...
debian-13-test:err: The following packages were automatically installed and are no longer required:
debian-13-test:err:   liborcus-0.18-0 liborcus-parser-0.18-0 librnp0 libsexpp0 python3-zmq
debian-13-test:err: Use 'apt autoremove' to remove them.
debian-13-test:err: 0 upgraded, 0 newly installed, 0 to remove and 0 not upgraded.
debian-13-test:out: Updated.
debian-13-test updating 52.0
debian-13-test updating 100.0
debian-13-test:out: Installed packages:
debian-13-test:out: None
debian-13-test:out: Updated packages:
debian-13-test:out: None
debian-13-test:out: Removed packages:
debian-13-test:out: None
debian-13-test:err: Hit:1 https://deb.debian.org/debian trixie InRelease
debian-13-test:err: Hit:2 https://deb.debian.org/debian-security trixie-security InRelease
debian-13-test:err: Hit:3 https://deb.qubes-os.org/r4.3/vm trixie InRelease
debian-13-test:err: Get:4 https://deb.qubes-os.org/r4.3/vm trixie-securitytesting InRelease [4,769 B]
debian-13-test:err: Fetched 4,769 B in 1s (6,044 B/s)
debian-13-test:err: Reading package lists...
debian-13-test:err: Reading package lists...
debian-13-test:err: Building dependency tree...
debian-13-test:err: Reading state information...
debian-13-test:err: Calculating upgrade...
debian-13-test:err: The following packages were automatically installed and are no longer required:
debian-13-test:err:   liborcus-0.18-0 liborcus-parser-0.18-0 librnp0 libsexpp0 python3-zmq
debian-13-test:err: Use 'apt autoremove' to remove them.
debian-13-test:err: 0 upgraded, 0 newly installed, 0 to remove and 0 not upgraded.
debian-13-test done no_updates
debian-13-test:out: 
debian-13-test:err: 
DEBIAN_SECOND_RUN_EXIT_CODE=100
$ qvm-clone fedora-44-xfce fedora-44-test && qubes-vm-update --show-output --just-print-progress --force-update --signal-no-updates --targets fedora-44-test
fedora-44-test: Cloning private volume
fedora-44-test: Cloning root volume
fedora-44-test updating 0
fedora-44-test updating 0
fedora-44-test:out: Refreshing package info
fedora-44-test:out: Removed 0 files, 0 directories (total of 0 B). 0 errors occurred.
fedora-44-test:out: Installed packages:
fedora-44-test:out: None
fedora-44-test:out: Updated packages:
fedora-44-test:out: None
fedora-44-test:out: Removed packages:
fedora-44-test:out: None
fedora-44-test done no_updates
fedora-44-test:out: 
fedora-44-test:err: 
FEDORA_DNF5_EXIT_CODE=100
```

</details>

<details>
<summary>Unit tests and linters: the new tests on main without the fix, then the CI commands with it</summary>

```text
# Fedora 41 container, commands from .gitlab-ci.yml and the shared lint job; Python 3.13.9,
# pytest 8.3.4, pylint 4.2.0, black 26.12.0, mypy 1.16.0; qubes-core-admin-client 9bd168a.
# Output trimmed to the result lines.

$ git checkout main && git checkout <this PR> -- vmupdate/tests/test_apt_api.py
$ PYTHONPATH=~/core-admin-client python3 -m pytest -q vmupdate/tests/test_apt_api.py
E       AssertionError: assert 448 == 493
E        +  where 448 = S_IMODE(16832)
E       AssertionError: assert 493 == 448
E        +  where 493 = S_IMODE(16877)
FAILED vmupdate/tests/test_apt_api.py::test_apt_upgrade_prepares_partial_dir_for_sandbox
FAILED vmupdate/tests/test_apt_api.py::test_apt_prepare_archive_dir_missing_sandbox_user
2 failed in 0.03s

$ git checkout <this PR>
$ PYTHONPATH=~/core-admin-client ./run-tests.sh
======================== 47 passed, 1 warning in 0.44s =========================

$ black -l80 --check vmupdate
All done! ✨ 🍰 ✨
45 files would be left unchanged.

$ python3 -m pylint --ignore=artifacts vmupdate
Your code has been rated at 10.00/10
# (same 10.00/10 on main)

$ mypy --ignore-missing-imports vmupdate
Success: no issues found in 45 source files
```

</details>

Full proof record with the raw logs: [proofs/QubesOS__qubes-core-admin-linux__apt-partial-sandbox-perms](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b447be018b3de7c9ba76d275d7b499dc92c3f423/proofs/QubesOS__qubes-core-admin-linux__apt-partial-sandbox-perms/README.md)

Fixes QubesOS/qubes-issues#10392

Written with AI assistance.
