The initramfs and dom0 use the AEM filesystem label in paths, but unseal only checks that the label starts with "aem". An ext4 label may contain "/". At boot, a stick labelled `aem/../../../lib` makes seal write the freshness token to /var/lib/secret.fre. Seal then mounts the stick over /usr/lib. Installing on a stick labelled `../qubes` moves /var/lib/qubes to /var/lib/anti-evil-maid/aem. Seal also follows a symlinked `aem` on the stick and deletes and rewrites `tpms` at the target.

This is a bug rather than a security issue because AEM doesn't protect against someone changing its media. It affects media prepared elsewhere and then enrolled with anti-evil-maid-install, and modified media.

Reuse the installer's `-s` check wherever labels enter paths.

- Move the check into anti-evil-maid-lib as `validlabel()`. Drop the SC2102 suppression because CI's shellcheck 0.11.0 no longer reports it.
- Unseal, seal and the install rename now reject labels that fail `validlabel()`. Seal must check the cached suffix because older installations boot an initramfs that skips this check during unseal.
- `synctpms()` now refuses to sync if `<mount>/aem` is a symlink. A symlinked `aem/tpms` needs no check. `rm -rf` removes the link and `mkdir` creates a directory on the stick.

<details><summary><strong>Testing and verification</strong></summary>

Both the signed stock anti-evil-maid-4.2.1 package and this branch's RPM ran the same tests in a throwaway Fedora 41 VM configured like dom0 for AEM, with root on LUKS2, a swtpm TPM 2.0 and two USB sticks. Stock reproduced all three failures. The branch refused all three. CI's shellcheck commands pass on each commit. On both builds, `install -s 'a/b'` prints usage, relabelling from aem.b to aem.c moves the secrets, and a normal boot shows the secret and reseals. Not tested: a TXT/tboot launch, booting Xen, a hardware TPM and booting from the AEM media. In the VM the kernel boots directly and sealing uses PCRs 0 and 13. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-antievilmaid__49-rework/README.md

</details>

<details><summary>Install on a stick labelled ../qubes</summary>

```
stock:  renamed '/var/lib/anti-evil-maid/../qubes' -> '/var/lib/anti-evil-maid/aem'
        ls: cannot access '/var/lib/qubes'
branch: no rename; /var/lib/qubes/qubes.xml still there
```

</details>

<details><summary>Boot with the stick labelled aem/../../../lib</summary>

```
stock:  anti-evil-maid-seal: Sealed /var/lib/anti-evil-maid/aem/../../../lib/secret.fre using --pcr 0 --pcr 13
        anti-evil-maid-seal: Syncing to /mnt/anti-evil-maid/aem/../../../lib
        -rw-r--r--. 1 root root 20 Dec 16 05:38 /var/lib/secret.fre
branch: anti-evil-maid-unseal: AEM boot device /dev/disk/by-uuid/... has wrong label: aem/../../../lib
        anti-evil-maid-seal.service - Anti Evil Maid sealing was skipped because of an unmet condition check
```

With the suffix an older initramfs caches for that label, a manual seal on the branch prints `anti-evil-maid-seal: Invalid AEM media label: aem/../../../lib` and exits with 1.

</details>

<details><summary>Manual seal with the stick's aem a symlink to /root/victim</summary>

```
stock:  /root/victim/tpms/KEEP-ME gone, /root/victim/tpms/<tpm id>/aem/secret.txt.sealed2 written
branch: anti-evil-maid-seal: Refusing to sync: /mnt/anti-evil-maid/aem/aem is a symlink
        /root/victim/tpms/KEEP-ME kept
```

</details>

Fixes QubesOS/qubes-issues#11382

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests in the VM, with no step checked by hand.
