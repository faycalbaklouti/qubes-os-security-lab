# FACTS for QubesOS/qubes-antievilmaid#49 (revision)

Title: Refuse AEM media labels the installer could not have set [bug:mid]  (the commit subject of the main fix, per D2.1; old title: "aem: validate label, refuse symlinks, harden mounts [bug:mid]")
Kind: bug (no security claim: the person who changes the label or contents of the user's AEM media is outside what AEM
protects against; its README treats copied or stolen AEM media as compromised unless the user revokes it). Priority mid.
Base: main c085d77 (version 4.2.1). Branch fix/aem-label-traversal-and-mounts, 3 commits.

## Symptom
- AEM uses the filesystem label of the AEM media in paths in the initramfs and in dom0 (/var/lib/anti-evil-maid/<label>,
  /var/lib/tpm/<label>, the mount point /mnt/anti-evil-maid/<label>). The only check was that the label starts with "aem".
- An ext4 label may contain "/". With the label "aem/../../../lib", the boot-time seal service writes the freshness token
  to /var/lib/secret.fre and mounts the AEM media over /usr/lib (/mnt/anti-evil-maid/aem/../../../lib).
- anti-evil-maid-install renames "$AEM_DIR/$OLD_LABEL" to the new label for any old label. Installing on a device that is
  labelled "../qubes" moves /var/lib/qubes to /var/lib/anti-evil-maid/aem.
- synctpms() (used by seal and install) deletes and rewrites <mount>/aem/tpms. If "aem" on the media is a symlink, it
  follows it: a manual anti-evil-maid-seal deleted /root/victim/tpms/KEEP-ME and wrote sealed blobs there.

## Who is affected and when
AEM users whose AEM media carries such a label or symlink: a device prepared elsewhere and then enrolled with
anti-evil-maid-install, or media someone changed. Not a default Qubes component; AEM is opt-in.

## Cause
anti-evil-maid-unseal checked `[[ "$LABEL" != "$LABEL_PREFIX"* ]]` only; anti-evil-maid-install checked only that the old
label is non-empty before the rename; synctpms() runs rm -rf and mkdir -p under <mount>/aem without checking it.

## The change (3 commits)
1. Extract validlabel() function: the installer already limits the suffix to 0-13 characters from 0-9a-zA-Z=.- for -s.
   That check moves into anti-evil-maid-lib as validlabel(); install calls it. No behaviour change. The shellcheck
   SC2102 disable line is dropped (shellcheck 0.11.0, CI's version, no longer reports it).
2. Refuse AEM media labels the installer could not have set: unseal, seal and the install rename call validlabel().
   Seal needs its own check: its label comes from the suffix cached at boot, and AEM media installed earlier boot their
   own older initramfs (the package's %post doesn't regenerate it), whose unseal has no check.
   Fixes QubesOS/qubes-issues#11382.
3. Don't sync through a symlinked aem directory: synctpms() returns an error when <mount>/aem is a symlink. A symlinked
   aem/tpms needs no check: rm -rf removes the symlink itself, then mkdir creates a directory on the media.

## Why this design
- One label rule, the one the installer already enforces, used everywhere the label turns into a path; no second
  pattern (the earlier head had a separate regex).
- No new initramfs tool and no new mount options: no failure shown needs them (#46 kept the initramfs small).
- diff vs main: 4 files, +22 -5 (the PR as first posted: 5 files, +23 -6).

## Verification
Where: a throwaway Fedora 41 VM set up like a dom0 for AEM (root on LUKS2, swtpm TPM 2.0, two USB sticks). Same steps
on the signed stock anti-evil-maid-4.2.1 package and on an RPM built from the branch (head f5cca706). The branch with its
three commits reverted has main's tree, and its built payload is identical file by file to the stock package, so the
stock run is the reverted run. CI's two shellcheck commands pass on each commit (shellcheck 0.11.0).
Proof page: PROOF_URL (the README there has the full table and all logs).

Before (stock) / after (branch), decisive lines:
- install on a stick labelled ../qubes:
  stock:  renamed '/var/lib/anti-evil-maid/../qubes' -> '/var/lib/anti-evil-maid/aem'   and   ls: cannot access '/var/lib/qubes'
  branch: no rename; /var/lib/qubes/qubes.xml still there
- boot with the stick labelled aem/../../../lib:
  stock:  anti-evil-maid-seal: Sealed /var/lib/anti-evil-maid/aem/../../../lib/secret.fre using --pcr 0 --pcr 13
          anti-evil-maid-seal: Syncing to /mnt/anti-evil-maid/aem/../../../lib      (that path resolves to /usr/lib)
          afterwards: -rw-r--r--. 1 root root 20 Dec 16 05:38 /var/lib/secret.fre
  branch: anti-evil-maid-unseal: AEM boot device /dev/disk/by-uuid/... has wrong label: aem/../../../lib
          anti-evil-maid-seal.service - Anti Evil Maid sealing was skipped because of an unmet condition check
- manual seal with the suffix an older initramfs caches for that label:
  stock:  writes /var/lib/secret.fre
  branch: anti-evil-maid-seal: Invalid AEM media label: aem/../../../lib   rc=1
- manual anti-evil-maid-seal with the stick's aem a symlink to /root/victim:
  stock:  /root/victim/tpms/KEEP-ME gone, /root/victim/tpms/<tpm id>/aem/secret.txt.sealed2 written
  branch: anti-evil-maid-seal: Refusing to sync: /mnt/anti-evil-maid/aem/aem is a symlink   and KEEP-ME kept
Normal use, same on both: install -s 'a/b' still prints usage; relabel -s .b -> -s .c still moves the secrets
("renamed '/var/lib/anti-evil-maid/aem.b' -> '/var/lib/anti-evil-maid/aem.c'"); a normal boot shows the secret
("Freshness token valid, continuing.", then the test secret and "Never type in your disk password unless the secret
above is correct!") and the seal service reseals and syncs; a symlinked aem/tpms on the stick fails freshness
unsealing and the seal service replaces it with a directory on the stick.

## Limits
Not tested: a TXT/tboot launch (PCRs 17-19), booting Xen, a hardware TPM, booting from the AEM media itself. In the VM
the kernel boots directly and sealing uses PCRs 0 and 13 instead. The changed code doesn't touch the TPM or TXT paths.

## References
- Issue: https://github.com/QubesOS/qubes-issues/issues/11382
- Installer label rule: sbin/anti-evil-maid-install (LABEL_SUFFIX_CHARS, b8e51f3 "Decouple external installations
  from boot partitions", 2015)
