Title: vmupdate: make APT partial archive cache writable by _apt [bug:low]

Fix Debian 13 template updates printing an `_apt` permission warning and falling back to unsandboxed `root` package downloads when `/var/cache/apt/archives` was removed during template build cleanup.

`qubes-builder-debian` removes `/var/cache/apt/archives` in `09_cleanup.sh`. Before committing upgrades through `python3-apt`, `APT.upgrade_internal()` recreated `/var/cache/apt/archives/partial` with `Path.mkdir(parents=True, exist_ok=True)`, leaving `partial` owned by `root:root` instead of `_apt:root` (`0700`). On the first `qubes-vm-update` / `qubesctl state.sls update.qubes-vm` run, `pkgAcquire::Run` hit `13: Permission denied` as `_apt` and downloaded packages unsandboxed as `root`.

Ensure `Dir::Cache::Archives` is traversable (`0755`) when created and set `partial` to mode `0700` owned by `APT::Sandbox::User` (`_apt:root`) when running as `root`.

Qubes OS 4.3 is affected and this commit cherry-picks cleanly onto `release4.3`. Checked with `git merge-tree` against open PRs `#250` through `#255` (no conflicts); note that `#213` moves `upgrade_internal()` into `_api_upgrade()` and touches adjacent lines, so this commit can be trivially rebased if `#213` merges first.

Tested end to end on Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, `debian-13-xfce` `4.3.0-202609140233`, `fedora-44-xfce` `4.3.0-202609140233`, Xen `4.19.6`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`; nested lab with KSM on at L0, not timing-sensitive) by building `qubes-core-dom0-linux-4.3.26-1.patched.fc41.x86_64.rpm` from `release4.3` + clean cherry-pick, and with `pytest` (`47 passed`), `black -l80 --check`, `pylint` (`10.00/10`), and `mypy` on `main` ([full proof record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b447be018b3de7c9ba76d275d7b499dc92c3f423/proofs/QubesOS__qubes-core-admin-linux__apt-partial-sandbox-perms/README.md)). Not tested on bare-metal hardware or Ubuntu templates.

| Run | Result |
|---|---|
| Stock `4.3.26-1.fc41` (`debian-13-test`, `/var/cache/apt/archives` absent) | `W:Download is performed unsandboxed as root as file '/var/cache/apt/archives/partial/libunbound8_1.26.3-0+deb13u1_amd64.deb' couldn't be accessed by user '_apt'. - pkgAcquire::Run (13: Permission denied)` |
| Patched `4.3.26-1.patched.fc41` (`debian-13-test`, `/var/cache/apt/archives` absent) | Upgrades `libunbound8` and `python3-unbound` with zero warning; `archives` is `0755 root:root`, `partial` is `0700 _apt:root` |
| Regression (second Debian 13 run + Fedora 44 DNF5 update) | Both return `done no_updates` (`EXIT_CODE=100`) cleanly |

Key lines before vs. after:

```text
# Before (stock 4.3.26-1.fc41):
debian-13-test:err: /usr/lib/python3/dist-packages/apt/cache.py:410: Warning: W:Download is performed unsandboxed as root as file '/var/cache/apt/archives/partial/libunbound8_1.26.3-0+deb13u1_amd64.deb' couldn't be accessed by user '_apt'. - pkgAcquire::Run (13: Permission denied)

# After (patched 4.3.26-1.patched.fc41):
debian-13-test:out: Fetching 2 packages [871.79 KiB]
debian-13-test:out: Fetched.
debian-13-test:out: Updating packages.
drwxr-xr-x 755 root:root /var/cache/apt/archives
drwx------ 700 _apt:root /var/cache/apt/archives/partial
```

<details>
<summary>Before: stock qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 live Debian 13 update trace</summary>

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
<summary>After: patched qubes-core-dom0-linux-4.3.26-1.patched.fc41.x86_64 live Debian 13 update trace</summary>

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
<summary>Regression: repeat Debian 13 check and Fedora 44 DNF5 update trace</summary>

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
<summary>Unit tests and CI checks on main (pytest, coverage, black, mypy, pylint)</summary>

```text
+ PYTHONPATH=/work/qubes-core-admin-client:/work/qubes-core-admin-linux/vmupdate/agent
+ ./run-tests.sh
/usr/lib/python3.13/site-packages/pytest_asyncio/plugin.py:208: PytestDeprecationWarning: The configuration option "asyncio_default_fixture_loop_scope" is unset.
The event loop scope for asynchronous fixtures will default to the fixture caching scope. Future versions of pytest-asyncio will default the loop scope for asynchronous fixtures to function scope. Set the default fixture loop scope explicitly in order to avoid unexpected behavior in the future. Valid fixture loop scopes are: "function", "class", "module", "package", "session"

  warnings.warn(PytestDeprecationWarning(_DEFAULT_FIXTURE_LOOP_SCOPE_UNSET))
============================= test session starts ==============================
platform linux -- Python 3.13.9, pytest-8.3.4, pluggy-1.5.0 -- /usr/bin/python3
cachedir: .pytest_cache
PyQt6 6.8.1 -- Qt runtime 6.8.3 -- Qt compiled 6.8.3
rootdir: /work/qubes-core-admin-linux
plugins: asyncio-0.24.0, xvfb-3.0.0, qt-4.5.0
asyncio: mode=Mode.STRICT, default_loop_scope=None
collecting ... collected 47 items

vmupdate/tests/test_apt_api.py::test_apt_upgrade_prepares_partial_dir_for_sandbox PASSED [  2%]
vmupdate/tests/test_apt_api.py::test_apt_prepare_archive_dir_missing_sandbox_user PASSED [  4%]
vmupdate/tests/test_args.py::test_argparse_options_invalid_choice PASSED [  6%]
vmupdate/tests/test_args.py::test_argparse_options_valid_choice PASSED   [  8%]
vmupdate/tests/test_check_reboot_required.py::test_reboot_required PASSED [ 10%]
vmupdate/tests/test_check_reboot_required.py::test_no_reboot_required PASSED [ 12%]
vmupdate/tests/test_dsa_6607.py::test_already_fixed PASSED               [ 14%]
vmupdate/tests/test_dsa_6607.py::test_update_fetch_error_once PASSED     [ 17%]
vmupdate/tests/test_dsa_6607.py::test_install_fetch_error_once PASSED    [ 19%]
vmupdate/tests/test_dsa_6607.py::test_never_fixed PASSED                 [ 21%]
vmupdate/tests/test_post_update_hook.py::test_missing_hook_is_not_an_error PASSED [ 23%]
vmupdate/tests/test_post_update_hook.py::test_hook_output_is_captured PASSED [ 25%]
vmupdate/tests/test_post_update_hook.py::test_failing_hook_maps_to_post_update_error PASSED [ 27%]
vmupdate/tests/test_post_update_hook.py::test_changing_hook_is_not_an_error PASSED [ 29%]
vmupdate/tests/test_post_update_hook.py::test_hook_result_merges_into_upgrade_code[100-0-100] PASSED [ 31%]
vmupdate/tests/test_post_update_hook.py::test_hook_result_merges_into_upgrade_code[100-10-0] PASSED [ 34%]
vmupdate/tests/test_post_update_hook.py::test_hook_result_merges_into_upgrade_code[0-10-0] PASSED [ 36%]
vmupdate/tests/test_post_update_hook.py::test_hook_result_merges_into_upgrade_code[100-27-27] PASSED [ 38%]
vmupdate/tests/test_post_update_hook.py::test_print_streams_forwards_output PASSED [ 40%]
vmupdate/tests/test_qube_connection.py::test_wait_for_shutdown_when_vm_started_by_update PASSED [ 42%]
vmupdate/tests/test_qube_connection.py::test_do_not_wait_for_shutdown_without_assigned_pci PASSED [ 44%]
vmupdate/tests/test_qube_connection.py::test_do_not_shutdown_if_vm_was_already_running PASSED [ 46%]
vmupdate/tests/test_qube_connection.py::test_limited_lines_cuts_long_lines_and_line_count PASSED [ 48%]
vmupdate/tests/test_qube_connection.py::test_limited_lines_byte_count PASSED [ 51%]
vmupdate/tests/test_qube_connection.py::test_limited_lines_last_line_without_newline PASSED [ 53%]
vmupdate/tests/test_qube_connection.py::test_read_limited PASSED         [ 55%]
vmupdate/tests/test_vmupdate.py::test_no_options_do_nothing PASSED       [ 57%]
vmupdate/tests/test_vmupdate.py::test_preselection PASSED                [ 59%]
vmupdate/tests/test_vmupdate.py::test_selection PASSED                   [ 61%]
vmupdate/tests/test_vmupdate.py::test_restarting PASSED                  [ 63%]
vmupdate/tests/test_vmupdate.py::test_return_codes[no updates: 2x OK] PASSED [ 65%]
vmupdate/tests/test_vmupdate.py::test_return_codes[no updates: tmpl OK] PASSED [ 68%]
vmupdate/tests/test_vmupdate.py::test_return_codes[no updates: app OK] PASSED [ 70%]
vmupdate/tests/test_vmupdate.py::test_return_codes[error: tmpl] PASSED   [ 72%]
vmupdate/tests/test_vmupdate.py::test_return_codes[error: app] PASSED    [ 74%]
vmupdate/tests/test_vmupdate.py::test_return_codes[unhandled retcode] PASSED [ 76%]
vmupdate/tests/test_vmupdate.py::test_return_codes[vm inside error] PASSED [ 78%]
vmupdate/tests/test_vmupdate.py::test_return_codes[vm inside error 2] PASSED [ 80%]
vmupdate/tests/test_vmupdate.py::test_return_codes[vm general inside error] PASSED [ 82%]
vmupdate/tests/test_vmupdate.py::test_return_codes[cancelled] PASSED     [ 85%]
vmupdate/tests/test_vmupdate.py::test_return_codes[cancelled with error] PASSED [ 87%]
vmupdate/tests/test_vmupdate.py::test_return_codes[communication error] PASSED [ 89%]
vmupdate/tests/test_vmupdate.py::test_error PASSED                       [ 91%]
vmupdate/tests/test_vmupdate.py::test_error_apply[template shutdown-11] PASSED [ 93%]
vmupdate/tests/test_vmupdate.py::test_error_apply[app shutdown-12] PASSED [ 95%]
vmupdate/tests/test_vmupdate.py::test_error_apply[app start-13] PASSED   [ 97%]
vmupdate/tests/test_vmupdate.py::test_error_usage_wrong_param PASSED     [100%]

=============================== warnings summary ===============================
vmupdate/tests/conftest.py:40
  /work/qubes-core-admin-linux/vmupdate/tests/conftest.py:40: PytestCollectionWarning: cannot collect test class 'TestVM' because it has a __init__ constructor (from: vmupdate/tests/test_vmupdate.py)
    class TestVM:

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
======================== 47 passed, 1 warning in 0.43s =========================
<sys>:0: RuntimeWarning: coroutine 'wait_for_domain_shutdown' was never awaited
RuntimeWarning: Enable tracemalloc to get the object allocation traceback
+ python3 -m coverage report -m vmupdate/agent/source/apt/apt_api.py
Name                                   Stmts   Miss  Cover   Missing
--------------------------------------------------------------------
vmupdate/agent/source/apt/apt_api.py     111     42    62%   64-84, 102-106, 109, 145-146, 161-169, 173-177, 181-184, 196, 202, 209-211, 214-216
--------------------------------------------------------------------
TOTAL                                    111     42    62%
+ black -l80 --check vmupdate/agent/source/apt/apt_api.py vmupdate/tests/test_apt_api.py
All done! ✨ 🍰 ✨
2 files would be left unchanged.
+ mypy --ignore-missing-imports vmupdate
Success: no issues found in 45 source files
+ PYTHONPATH=/work/qubes-core-admin-client:/work/qubes-core-admin-linux/vmupdate/agent
+ pylint --reports=n --disable=import-error vmupdate/agent/source/apt/apt_api.py vmupdate/tests/test_apt_api.py

------------------------------------
Your code has been rated at 10.00/10
```

</details>

Fixes QubesOS/qubes-issues#10392

Written with AI assistance.
