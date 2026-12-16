The AEM media's filesystem label becomes part of paths in the initramfs and in dom0, but unseal only checks that the label starts with "aem". An ext4 label may contain "/". When I boot with a stick labelled `aem/../../../lib`, the seal service writes the freshness token to /var/lib/secret.fre and mounts the stick over /usr/lib. Installing on a stick labelled `../qubes` moves /var/lib/qubes to /var/lib/anti-evil-maid/aem. Seal also follows a symlinked `aem` directory on the stick, so it deletes and rewrites the `tpms` directory at the symlink's target.

AEM doesn't protect against whoever changes the AEM media, so I filed this as a bug and not as a security issue. It affects media prepared elsewhere and then enrolled with anti-evil-maid-install, and media that someone has changed.

This PR applies one label rule wherever the label becomes a path. It is the rule the installer already enforces for `-s`.

- The first commit moves that check into anti-evil-maid-lib as `validlabel()`, with no change in behaviour. It also drops the SC2102 disable line, because shellcheck 0.11.0 (the version CI uses) no longer reports it.
- The second commit makes unseal, seal and the install rename refuse any label that fails `validlabel()`. Seal needs its own check because it takes the label from the suffix cached at boot. Media installed earlier still boot their own older initramfs, and that unseal has no check.
- The third commit makes `synctpms()` refuse to sync when `<mount>/aem` is a symlink. A symlinked `aem/tpms` needs no check, because `rm -rf` removes the link itself and `mkdir` then creates a directory on the stick.

<details><summary><strong>Testing and verification</strong></summary>

I ran the same steps on the signed stock anti-evil-maid-4.2.1 package and on an RPM built from this branch. They ran in a throwaway Fedora 41 VM set up like a dom0 for AEM, with root on LUKS2, a swtpm TPM 2.0 and two USB sticks. Each failure above happened with stock and was refused with the branch, and CI's shellcheck commands pass on each commit. Normal use behaved the same with both: `install -s 'a/b'` still prints usage, relabelling from aem.b to aem.c still moves the secrets, and a normal boot shows the secret and reseals. I didn't test a TXT/tboot launch, booting Xen, a hardware TPM or booting from the AEM media, because in the VM the kernel boots directly and sealing uses PCRs 0 and 13. Full logs are on the proof page: PROOF_URL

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

Written with AI assistance: AI models found the bug; Claude Opus 5.5 rewrote the patch and this text and ran the tests in the VM, and no step was checked by hand.
