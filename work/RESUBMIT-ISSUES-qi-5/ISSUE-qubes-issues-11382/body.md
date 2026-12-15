### Qubes OS release

R4.3 (`anti-evil-maid` 4.2.1-1)

### Brief summary

Anti Evil Maid temporarily mounts its USB stick over `/usr/lib` after the disk is unlocked at boot, when the stick has the label `aem/../../../lib`. I tested the R4.3 package in a Fedora 41 VM set up like dom0 for AEM, with an emulated TPM 2.0 and a key file that unlocks the disk. I didn't boot Qubes OS.

### Steps to reproduce

1. On a test system with a test disk password, install AEM on a USB stick with the default label `aem`.
2. Boot once in AEM mode to seal the secrets, and remove the stick when AEM asks.
3. With the stick plugged in, change the label of its AEM partition as root: `e2label /dev/sdX1 'aem/../../../lib'`.
4. Reboot in AEM mode with the stick plugged in.
5. Unlock the disk with the test password, although AEM shows no secret.
6. Remove the stick when AEM asks.

### Expected behavior

`anti-evil-maid-unseal` refuses the stick with `AEM boot device ... has wrong label`, and the sealing service doesn't run.

### Actual behavior

`anti-evil-maid-unseal` accepts the label and reports `Freshness token unsealing failed!`. AEM shows no secret. After the disk is unlocked, the sealing service mounts the stick at `/mnt/anti-evil-maid/aem/../../../lib`, which resolves to `/usr/lib`. The journal then shows `usr-lib.mount: Deactivated successfully`. The freshness token is at `/var/lib/secret.fre`, outside the AEM directories.

### Additional information

`anti-evil-maid-unseal` only [checks](https://github.com/QubesOS/qubes-antievilmaid/blob/c085d776c499618cffbb4de062a43c39dd85920d/90anti-evil-maid/anti-evil-maid-unseal#L57-L61) that the label starts with `aem`, but an ext4 label may contain slashes. Before it tries to unseal, it [saves the rest of the label](https://github.com/QubesOS/qubes-antievilmaid/blob/c085d776c499618cffbb4de062a43c39dd85920d/90anti-evil-maid/anti-evil-maid-unseal#L117-L120) for the sealing service. That service builds its mount and file paths from this suffix.

I'm treating this as a bug, not a security issue. Changing the label requires write access to the stick, and sealing runs only after the disk is unlocked, although AEM showed no secret. The [AEM documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/anti-evil-maid.html#security-considerations) also presents AEM as a choice between protecting dom0 from a potentially malicious USB drive and protecting against Evil Maid attacks.

Fix: QubesOS/qubes-antievilmaid#49.

<details><summary>Boot with anti-evil-maid 4.2.1 and the label aem/../../../lib: console excerpts, file listing and journal (12 Dec 2026, VM host name replaced)</summary>

[Record of this run](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/188922135a5ae3c132b8f35b8982ab7b86999a52/proofs/QubesOS__qubes-antievilmaid__49/README.md), with the raw logs.

```text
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
-rw-r--r--. 1 root root 20 Dec 12 10:56 /var/lib/secret.fre
# journal of that boot:
[   23.589067] vm systemd[1]: usr-lib.mount: Deactivated successfully.
```

</details>

Models used: finding by unknown, verification by Claude Opus 5.5 and unknown, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, title wording by Gemini 4 Neon.

Written with AI assistance.
