Title: Anti Evil Maid mounts its USB stick over /usr/lib when the stick's label is aem/../../../lib [bug:mid]

### Qubes OS release

R4.3 (anti-evil-maid 4.2.1-1). main has the same code.

### Brief summary

Anti Evil Maid accepts a USB stick with a crafted label at boot, and its sealing service then mounts the stick over /usr/lib. With the ext4 label `aem/../../../lib`, the unseal step accepts the stick and only fails to unseal, so no secret is shown. After the disk is unlocked, the sealing service mounts the stick at `/mnt/anti-evil-maid/aem/../../../lib`, which is /usr/lib. It also writes the freshness token to `/var/lib/secret.fre`, outside the AEM directories. I reproduced this in a Fedora 41 VM with an emulated TPM 2.0. I did not boot Qubes OS.

### Steps to reproduce

1. On a test system, install AEM on a USB stick with the default label `aem`.
2. Boot once in AEM mode to seal the secrets. Remove the stick when AEM asks.
3. With the stick plugged in, change the label of its AEM partition as root: `e2label /dev/sdX1 'aem/../../../lib'`
4. Reboot in AEM mode with the stick plugged in. Unlock the disk even though AEM shows no secret, and remove the stick when AEM asks.
5. After boot, run `ls -l /var/lib/secret.fre`

### Expected behavior

`anti-evil-maid-unseal` refuses the stick with its existing "AEM boot device ... has wrong label" message, and nothing is sealed or mounted.

### Actual behavior

AEM accepts the label at boot. The sealing service later mounts the stick over /usr/lib and writes the freshness token to /var/lib.

### Additional information

`anti-evil-maid-unseal` only checks that the label starts with `aem` ([L57-L61](https://github.com/QubesOS/qubes-antievilmaid/blob/c085d776c499618cffbb4de062a43c39dd85920d/90anti-evil-maid/anti-evil-maid-unseal#L57-L61)). Before it unseals, it saves the rest of the label for the sealing service ([L117-L120](https://github.com/QubesOS/qubes-antievilmaid/blob/c085d776c499618cffbb4de062a43c39dd85920d/90anti-evil-maid/anti-evil-maid-unseal#L117-L120)). The sealing service builds its mount and file paths from that suffix.

I filed this as a bug and not as a security issue. Changing the label needs write access to the stick, and using a USB stick for AEM already exposes dom0 to that device ([security considerations](https://doc.qubes-os.org/en/latest/user/security-in-qubes/anti-evil-maid.html#security-considerations)). No workaround is needed beyond keeping the label the installer sets.

QubesOS/qubes-antievilmaid#49 fixes this by checking the label in seal, unseal and install.

The test VM was set up like dom0 for AEM: a LUKS2 root, swtpm, and two emulated USB sticks, sealing to PCRs 0 and 13. Xen, a DRTM launch and a hardware TPM were not tested. The scripts, per-boot logs and full serial consoles are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/188922135a5ae3c132b8f35b8982ab7b86999a52/proofs/QubesOS__qubes-antievilmaid__49/README.md). The stock boot is in trace-stock.txt there.

AI models found this bug, ran the test in a VM and wrote this text. Nothing was checked by hand.

<details><summary>Decisive lines from the stock boot (host name replaced by vm)</summary>

```
anti-evil-maid-unseal: Mounting /dev/disk/by-uuid/420f6ddb-... ("aem/../../../lib")...
anti-evil-maid-unseal: Freshness token unsealing failed!
Sealed /var/lib/anti-evil-maid/aem/../../../lib/secret.fre using --pcr 0 --pcr 13
Syncing to /mnt/anti-evil-maid/aem/../../../lib
vm systemd[1]: usr-lib.mount: Deactivated successfully.
-rw-r--r--. 1 root root 20 Dec 12 10:56 /var/lib/secret.fre
```

</details>
