Backing up dom0 fails if its home directory contains an immutable file. The reporter uses it to lock desktop icons in place. `qvm-backup` prints "Got empty response from qubesd", and the Qubes Backup wizard shows "Failed to get backup summary: insufficient permissions". Even requesting a backup summary for dom0 gives the dom0 user ownership of root-owned files in dom0 home.

Before reading dom0 home, qubesd runs `sudo chown -R <user> <home>`, which fails on immutable files. Drop that chown. qubesd reads dom0 home as root, and restore already gives the restored copies to the dom0 user.

The archive now preserves root ownership of files in dom0 home. `qvm-backup-restore` still gives the restored directory to the dom0 user, but manual extraction shows the real owners.

4.3 is affected. The fix cherry-picks cleanly onto `release4.3`.

<details><summary><strong>Testing and verification</strong></summary>

On Qubes OS 4.3.2 under QEMU/KVM, not real hardware, I tested signed `qubes-core-dom0` 4.3.53, the same version rebuilt with this change, then the signed package again (full logs and screenshots on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2244aefa063a68695c7c3dc2adcdadbc8656cbff/proofs/QubesOS__qubes-core-admin__dom0-home-chown/README.md)). With the signed package, backing up an immutable file exits 1 and root-owned files change owner. With the change it exits 0, no owner changes, the immutable flag stays set, and the restored copies belong to the dom0 user with the same content. Backup and restore of dom0 home with ordinary files and a symlink, and of a qube without dom0, work with both packages. I didn't test backing up dom0 to a qube or restoring through the wizard, and the branch got only lint and unit tests.

</details>

<details><summary>Signed 4.3.53, immutable file in dom0 home</summary>

```
$ qvm-backup --yes --passphrase-file /var/tmp/bk8867-pass.txt /var/tmp/bk8867 dom0
Backup preparation error: Got empty response from qubesd. See journalctl in dom0 for details.
### exit=1
journal: subprocess.CalledProcessError: Command '['sudo', 'chown', '-R', 'user', '/home/user']' returned non-zero exit status 1.
```

</details>

<details><summary>4.3.53 rebuilt with the change, same command</summary>

```
### exit=0
root:root 600 regular file '/home/user/bk8867-root-owned.txt'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
```

</details>

Fixes QubesOS/qubes-issues#8867

Written with AI assistance: a user reported the bug, and AI models wrote the patch and this text and ran the tests on a Qubes OS 4.3.2 test system, with no check by hand.
