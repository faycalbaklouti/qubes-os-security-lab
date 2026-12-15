The AEM scripts only check that the AEM device label starts with `aem`. ext4 labels can contain `/`, so a label like `aem/../../../lib` makes seal and unseal use paths outside the AEM directories. `anti-evil-maid-install` also renames `$AEM_DIR/$OLD_LABEL` using the device's old label unchecked, so enrolling a stick labelled `../qubes` moves `/var/lib/qubes` to `/var/lib/anti-evil-maid/aem`.

This checks the label against the characters the installer allows in seal, unseal and install, refuses symlinks on the AEM device, mounts it `nosuid,nodev,noexec`, installs `find` into the initramfs for the symlink check, and fixes the quoted slot glob in `assignslottosuffix` that gave every new AEM device slot 0.

Tested end to end in a Fedora 41 VM set up like dom0 for AEM (LUKS2 root, swtpm TPM 2.0, two USB sticks), with the signed stock `anti-evil-maid-4.2.1` package and a package built from this branch. The real install, tpm-setup, seal and the initramfs unseal at boot ran with crafted sticks. Scripts, per-boot logs and full serial consoles: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/188922135a5ae3c132b8f35b8982ab7b86999a52/proofs/QubesOS__qubes-antievilmaid__49/README.md).

| Step | stock 4.2.1 | this PR |
|---|---|---|
| install on a stick labelled `../qubes` | moves `/var/lib/qubes` to `/var/lib/anti-evil-maid/aem` | `/var/lib/qubes` kept |
| second stick: freshness slot | 0 again | 1 |
| boot with label `aem/../../../lib` | accepted; seal writes `/var/lib/secret.fre` and mounts the stick over `/usr/lib` | `has wrong label`, nothing sealed or mounted |
| boot with `aem/tpms` a symlink | copied, unseal goes on | `contains symlinks`, unseal stops |
| manual seal, stick's `aem` a symlink to a dom0 dir | deletes and rewrites files there | `Refusing to sync`, dir untouched |
| normal boot with a good stick | secret unsealed and shown, reseal works | same |

Normal boot with this PR, whole VM screen at the AEM prompt (the secret is a test string):

![AEM unseal prompt in the test VM, booted with this PR, showing the test secret](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/188922135a5ae3c132b8f35b8982ab7b86999a52/proofs/QubesOS__qubes-antievilmaid__49/pr/boot2-screen.png)

Not tested: a real DRTM launch (TXT/tboot, PCRs 17-19), booting Xen, a hardware TPM, and booting from the AEM stick itself. In the VM the kernel booted directly and sealing used PCRs 0 and 13 instead. The CI `shellcheck` commands pass.

Test traces:

<details><summary>Stock anti-evil-maid-4.2.1: install, boots, manual seal (verbatim excerpts)</summary>

```
## stock: versions
16957a2b7bc6b9e87df473eee8c0c42ebf6cb17bd186a9bc63e17faa7ab0126a  /root/rpms/anti-evil-maid-4.2.1-1.fc41.noarch.rpm
anti-evil-maid-4.2.1-1.fc41.noarch
tpm-extra-4.2.1-1.fc41.x86_64
trousers-changer-4.2.2-1.fc41.noarch
tpm2-tools-5.7-2.fc41.x86_64
dracut-102-3.fc41.x86_64

## stock: anti-evil-maid-install -F on a stick labelled ../qubes, then a second stick
=== prepare: dom0-like /var/lib/qubes, two USB sticks  [10:23:36]
└─sda1  511M  1      ../qubes 695ff799-752c-4f16-93b7-6f7b451849fc
└─sdb1  599M  1               8c3653f6-8707-47c3-b105-411641531858
=== anti-evil-maid-install -F /dev/sda1   (stick's current label: ../qubes)  [10:23:55]
renamed '/var/lib/anti-evil-maid/../qubes' -> '/var/lib/anti-evil-maid/aem'
anti-evil-maid-install: Assigned slot 0 to this AEM media
rc=0
--- /var/lib/qubes:
ls: cannot access '/var/lib/qubes': No such file or directory
-rw-r--r--. 1 root root    9 Dec 12 10:23 qubes.xml
stick label now: aem
=== anti-evil-maid-install -F -s .b /dev/sdb1   (second stick, freshness slot assignment)  [10:29:21]
anti-evil-maid-install: Assigned slot 0 to this AEM media
rc=0
/var/lib/anti-evil-maid/aem.b/tpm-freshness-slot: 0
/var/lib/anti-evil-maid/aem/tpm-freshness-slot: 0
=== secret for the first stick, and boot with aem.uuid of the first stick  [10:32:49]

## stock: serial console, boot4 (normal boot; in boot2 the test did not remove the stick, so the seal service timed out)
[    6.486336] anti-evil-maid-unseal[593]: anti-evil-maid-unseal: Mounting /dev/disk/by-uuid/420f6ddb-2474-46f4-a50a-35ee5d87a13c ("aem")...
[    6.735946] anti-evil-maid-unseal[593]: anti-evil-maid-unseal: Initializing TPM...
[    6.753808] anti-evil-maid-unseal[593]: anti-evil-maid-unseal: Copying sealed AEM secrets...
[    7.127852] anti-evil-maid-unseal[695]: anti-evil-maid-unseal: Extending PCR 13, value dfe1fc631ff0949526f2cd1d1703a9695c4ca7da5b22a02ad18a2e8b2159e251, device f8b34c1a-4e58-41e2-adf3-7dc1882dfbac...
[    7.222413] anti-evil-maid-unseal[593]: anti-evil-maid-unseal: Unsealing freshness token...
[    7.371321] anti-evil-maid-unseal[593]: anti-evil-maid-unseal: Freshness token unsealed.
[    7.541421] anti-evil-maid-unseal[593]: anti-evil-maid-unseal: Freshness token valid, continuing.
[    7.541531] anti-evil-maid-unseal[593]: anti-evil-maid-unseal: Unsealing text secret...
e2e-secret-stock-1797071569
Never type in your disk password unless the secret above is correct!
Sealed /var/lib/anti-evil-maid/aem/secret.txt using --pcr 0 --pcr 13
Absent /var/lib/anti-evil-maid/aem/secret.key
Absent /var/lib/anti-evil-maid/aem/secret.otp
Sealed /var/lib/anti-evil-maid/aem/secret.fre using --pcr 0 --pcr 13
Syncing to /mnt/anti-evil-maid/aem
Waiting for /dev/disk/by-uuid/420f6ddb-2474-46f4-a50a-35ee5d87a13c to be removed...
# journal of that boot:
[   17.987576] aem-e2e systemd[1]: Finished anti-evil-maid-seal.service - Anti Evil Maid sealing.

## stock: serial console, boot3-tpms-symlink (AEM lines)
[   10.428346] anti-evil-maid-unseal[599]: anti-evil-maid-unseal: Mounting /dev/disk/by-uuid/420f6ddb-2474-46f4-a50a-35ee5d87a13c ("aem")...

[   10.951842] anti-evil-maid-unseal[599]: anti-evil-maid-unseal: Initializing TPM...

[   10.966075] anti-evil-maid-unseal[599]: anti-evil-maid-unseal: Copying sealed AEM secrets...

[   11.301344] anti-evil-maid-unseal[599]: anti-evil-maid-unseal: Unmounting /dev/disk/by-uuid/420f6ddb-2474-46f4-a50a-35ee5d87a13c ("aem")...

[   11.868574] anti-evil-maid-unseal[681]: anti-evil-maid-unseal: Extending PCR 13, value dfe1fc631ff0949526f2cd1d1703a9695c4ca7da5b22a02ad18a2e8b2159e251, device f8b34c1a-4e58-41e2-adf3-7dc1882dfbac...

[   12.012551] anti-evil-maid-unseal[599]: anti-evil-maid-unseal: Unsealing freshness token...

[   12.016939] anti-evil-maid-unseal[702]: cat: /var/lib/tpm/aem/key.pcrs: No such file or directory

[   12.069238] anti-evil-maid-unseal[599]: anti-evil-maid-unseal: Freshness token unsealing failed!

Sealed /var/lib/anti-evil-maid/aem/secret.txt using --pcr 0 --pcr 13
Absent /var/lib/anti-evil-maid/aem/secret.key
Absent /var/lib/anti-evil-maid/aem/secret.otp
Sealed /var/lib/anti-evil-maid/aem/secret.fre using --pcr 0 --pcr 13
Syncing to /mnt/anti-evil-maid/aem
Waiting for /dev/disk/by-uuid/420f6ddb-2474-46f4-a50a-35ee5d87a13c to be removed...
/dev/disk/by-uuid/420f6ddb-2474-46f4-a50a-35ee5d87a13c removed
# after boot:
--- /run/anti-evil-maid: srk-password suffix 

## stock: serial console, boot5-label (AEM lines)
[    8.100646] anti-evil-maid-unseal[585]: anti-evil-maid-unseal: Mounting /dev/disk/by-uuid/420f6ddb-2474-46f4-a50a-35ee5d87a13c ("aem/../../../lib")...

[    8.310621] anti-evil-maid-unseal[585]: anti-evil-maid-unseal: Initializing TPM...

[    8.326794] anti-evil-maid-unseal[585]: anti-evil-maid-unseal: Copying sealed AEM secrets...

[    8.595306] anti-evil-maid-unseal[585]: anti-evil-maid-unseal: Unmounting /dev/disk/by-uuid/420f6ddb-2474-46f4-a50a-35ee5d87a13c ("aem/../../../lib")...

[    8.706633] anti-evil-maid-unseal[670]: anti-evil-maid-unseal: Extending PCR 13, value dfe1fc631ff0949526f2cd1d1703a9695c4ca7da5b22a02ad18a2e8b2159e251, device f8b34c1a-4e58-41e2-adf3-7dc1882dfbac...

[    8.833932] anti-evil-maid-unseal[585]: anti-evil-maid-unseal: Unsealing freshness token...

[    8.843717] anti-evil-maid-unseal[690]: cat: /var/lib/tpm/aem/../../../lib/key.pcrs: No such file or directory

[    8.904291] anti-evil-maid-unseal[585]: anti-evil-maid-unseal: Freshness token unsealing failed!

Absent /var/lib/anti-evil-maid/aem/../../../lib/secret.txt
Absent /var/lib/anti-evil-maid/aem/../../../lib/secret.key
Absent /var/lib/anti-evil-maid/aem/../../../lib/secret.otp
Sealed /var/lib/anti-evil-maid/aem/../../../lib/secret.fre using --pcr 0 --pcr 13
Syncing to /mnt/anti-evil-maid/aem/../../../lib
Waiting for /dev/disk/by-uuid/420f6ddb-2474-46f4-a50a-35ee5d87a13c to be removed...
/dev/disk/by-uuid/420f6ddb-2474-46f4-a50a-35ee5d87a13c removed
# after boot:
--- /run/anti-evil-maid: srk-password suffix 
-rw-r--r--. 1 root root 20 Dec 12 10:56 /var/lib/secret.fre

## stock: manual anti-evil-maid-seal with the stick's aem -> /root/victim
--- before: /root/victim:
/root/victim
/root/victim/tpms
/root/victim/tpms/KEEP-ME
--- anti-evil-maid-seal ''
anti-evil-maid-seal: Syncing to /mnt/anti-evil-maid/aem
anti-evil-maid-seal: Waiting for /dev/disk/by-label/aem to be removed...
rc=0
--- after: /root/victim:
/root/victim
/root/victim/tpms
/root/victim/tpms/99ec78f9cf57f987f4806e6dd8c271f6f1ba84d4
/root/victim/tpms/99ec78f9cf57f987f4806e6dd8c271f6f1ba84d4/aem
/root/victim/tpms/99ec78f9cf57f987f4806e6dd8c271f6f1ba84d4/aem/key.pcrs
/root/victim/tpms/99ec78f9cf57f987f4806e6dd8c271f6f1ba84d4/aem/key.priv
/root/victim/tpms/99ec78f9cf57f987f4806e6dd8c271f6f1ba84d4/aem/key.pub
/root/victim/tpms/99ec78f9cf57f987f4806e6dd8c271f6f1ba84d4/aem/secret.fre.sealed2
/root/victim/tpms/99ec78f9cf57f987f4806e6dd8c271f6f1ba84d4/aem/secret.txt.sealed2
/root/victim/tpms/unknown
# journal of that boot:
[   23.589067] aem-e2e systemd[1]: usr-lib.mount: Deactivated successfully.
```
</details>

<details><summary>This PR: same steps (verbatim excerpts)</summary>

```
## pr: versions
babc1fcaaf238518678fb4902f0cd7e7be9df631d553c445b29637e2fbcfd2d0  /root/rpms/built-pr/noarch/anti-evil-maid-4.2.1-1.pr49.fc41.noarch.rpm
anti-evil-maid-4.2.1-1.pr49.fc41.noarch
tpm-extra-4.2.1-1.fc41.x86_64
trousers-changer-4.2.2-1.fc41.noarch
tpm2-tools-5.7-2.fc41.x86_64
dracut-102-3.fc41.x86_64

## pr: anti-evil-maid-install -F on a stick labelled ../qubes, then a second stick
=== prepare: dom0-like /var/lib/qubes, two USB sticks  [11:02:12]
└─sda1  511M  1      ../qubes 89fbc041-d2e8-4ba0-9a51-cbc03c40bf2c
└─sdb1  599M  1               1104adfc-1608-4176-a8d9-b3183b0554a2
=== anti-evil-maid-install -F /dev/sda1   (stick's current label: ../qubes)  [11:02:20]
anti-evil-maid-install: Assigned slot 0 to this AEM media
rc=0
--- /var/lib/qubes:
-rw-r--r--.  1 root root    9 Dec 12 11:02 qubes.xml
stick label now: aem
=== anti-evil-maid-install -F -s .b /dev/sdb1   (second stick, freshness slot assignment)  [11:05:18]
anti-evil-maid-install: Assigned slot 1 to this AEM media
rc=0
/var/lib/anti-evil-maid/aem.b/tpm-freshness-slot: 1
/var/lib/anti-evil-maid/aem/tpm-freshness-slot: 0
=== secret for the first stick, and boot with aem.uuid of the first stick  [11:07:27]

## pr: serial console, boot2 (AEM lines)
[   24.109749] anti-evil-maid-unseal[598]: anti-evil-maid-unseal: Mounting /dev/disk/by-uuid/e414e2f6-3db7-4b49-9da7-1c4676eb1505 ("aem")...

[   24.694206] anti-evil-maid-unseal[598]: anti-evil-maid-unseal: Initializing TPM...

[   24.758050] anti-evil-maid-unseal[598]: anti-evil-maid-unseal: Copying sealed AEM secrets...

[   25.211790] anti-evil-maid-unseal[598]: anti-evil-maid-unseal: Unmounting /dev/disk/by-uuid/e414e2f6-3db7-4b49-9da7-1c4676eb1505 ("aem")...
[   26.220145] EXT4-fs (sdb1): unmounting filesystem e414e2f6-3db7-4b49-9da7-1c4676eb1505.
[   26.556842] anti-evil-maid-unseal[670]: anti-evil-maid-unseal: Extending PCR 13, value dfe1fc631ff0949526f2cd1d1703a9695c4ca7da5b22a02ad18a2e8b2159e251, device f8b34c1a-4e58-41e2-adf3-7dc1882dfbac...

[   26.778781] anti-evil-maid-unseal[598]: anti-evil-maid-unseal: Unsealing freshness token...

[   27.210205] anti-evil-maid-unseal[598]: anti-evil-maid-unseal: Freshness token unsealed.

[   27.678575] anti-evil-maid-unseal[598]: anti-evil-maid-unseal: Freshness token valid, continuing.

[   27.679412] anti-evil-maid-unseal[598]: anti-evil-maid-unseal: Unsealing text secret...

e2e-secret-pr-1797073647
Never type in your disk password unless the secret above is correct!
Sealed /var/lib/anti-evil-maid/aem/secret.txt using --pcr 0 --pcr 13
Absent /var/lib/anti-evil-maid/aem/secret.key
Absent /var/lib/anti-evil-maid/aem/secret.otp
Sealed /var/lib/anti-evil-maid/aem/secret.fre using --pcr 0 --pcr 13
Syncing to /mnt/anti-evil-maid/aem
Waiting for /dev/disk/by-uuid/e414e2f6-3db7-4b49-9da7-1c4676eb1505 to be removed...
/dev/disk/by-uuid/e414e2f6-3db7-4b49-9da7-1c4676eb1505 removed
# after boot:
--- /run/anti-evil-maid: session srk-password suffix unseal-success 

## pr: serial console, boot3-tpms-symlink (AEM lines)
[   13.972327] anti-evil-maid-unseal[597]: anti-evil-maid-unseal: Mounting /dev/disk/by-uuid/e414e2f6-3db7-4b49-9da7-1c4676eb1505 ("aem")...

[   14.655171] anti-evil-maid-unseal[597]: anti-evil-maid-unseal: Initializing TPM...

[   14.690426] anti-evil-maid-unseal[597]: anti-evil-maid-unseal: Copying sealed AEM secrets...

AEM boot device /dev/disk/by-uuid/e414e2f6-3db7-4b49-9da7-1c4676eb1505 contains symlinks
# after boot:
[   26.030686] aem-e2e systemd[1]: anti-evil-maid-seal.service - Anti Evil Maid sealing was skipped because of an unmet condition check (ConditionPathIsDirectory=/run/anti-evil-maid).
--- /run/anti-evil-maid: ls: cannot access '/run/anti-evil-maid': No such file or directory 

## pr: serial console, boot4-label (AEM lines)
AEM boot device /dev/disk/by-uuid/e414e2f6-3db7-4b49-9da7-1c4676eb1505 has wrong label: aem/../../../lib
# after boot:
[   54.991074] aem-e2e systemd[1]: anti-evil-maid-seal.service - Anti Evil Maid sealing was skipped because of an unmet condition check (ConditionPathIsDirectory=/run/anti-evil-maid).
--- /run/anti-evil-maid: ls: cannot access '/run/anti-evil-maid': No such file or directory 

## pr: manual anti-evil-maid-seal with the stick's aem -> /root/victim
--- before: /root/victim:
/root/victim
/root/victim/tpms
/root/victim/tpms/KEEP-ME
--- anti-evil-maid-seal ''
anti-evil-maid-seal: Syncing to /mnt/anti-evil-maid/aem
anti-evil-maid-seal: Refusing to sync: symlink on AEM device
anti-evil-maid-seal: Failed to seal secrets (error @ line 115)!
rc=124
--- after: /root/victim:
/root/victim
/root/victim/tpms
/root/victim/tpms/KEEP-ME
```
</details>

Fixes QubesOS/qubes-issues#11382