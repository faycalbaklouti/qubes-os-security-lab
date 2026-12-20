# Context for the plan round

## The review (QubesOS/qubes-core-agent-linux#712, 19 Dec 2026)

marmarek, inline comment 4989163700 on archlinux/PKGBUILD.install line 419 (the line `if pacman-key --gpgdir "$gnupg" --init && pacman-key --gpgdir "$gnupg" --populate &&`), 17:55:52 UTC:

> Why `--gpgdir`? The intention is to adjust keyring that pacman will use, regardless of its location, no?

Review 6425379359, CHANGES_REQUESTED, 18:06:31 UTC, no body. Nothing newer on the PR.

## The PR head 4545eea0 (one commit on main 573c5c05), its diff

```diff
diff --git a/archlinux/PKGBUILD.install b/archlinux/PKGBUILD.install
index 4e5ef045..c9fe11bd 100644
--- a/archlinux/PKGBUILD.install
+++ b/archlinux/PKGBUILD.install
@@ -401,6 +401,33 @@ post_upgrade() {
 
     configure_systemd 1
 
+    # Templates built since January 2021 (qubes-builder-archlinux f077e5e)
+    # have the secret part of the pacman master key on the root volume, hidden
+    # below the ramfs on private-keys-v1.d. A bind mount shows it. Anyone can
+    # copy it from the public template package, so stop trusting that key.
+    local gnupg=/etc/pacman.d/gnupg disk key fpr
+    if [ "$(df --output=fstype "$gnupg/private-keys-v1.d" | tail -n 1)" = ramfs ]; then
+        disk=$(mktemp -d)
+        if mount --bind "$gnupg" "$disk"; then
+            for key in "$disk"/private-keys-v1.d/*.key; do
+                [ -e "$key" ] || continue
+                fpr=$(gpg --homedir "$gnupg" --no-permission-warning --batch --with-colons --with-keygrip --list-keys |
+                    grep -B 1 "^grp:.*:$(basename "$key" .key):" | grep ^fpr: | cut -d : -f 10)
+                [ -n "$fpr" ] || continue
+                # The keys of the installed keyrings are signed with that key.
+                # Sign them with a master key that exists only in the ramfs first.
+                if pacman-key --gpgdir "$gnupg" --init && pacman-key --gpgdir "$gnupg" --populate &&
+                        pacman-key --gpgdir "$gnupg" --delete "$fpr"; then
+                    rm -f "$key"
+                    echo "Removed pacman master key $fpr: its secret part was on the root volume."
+                else
+                    echo "Removing pacman master key $fpr failed: its secret part is on the root volume." >&2
+                fi
+            done
+            umount "$disk"
+        fi
+        rmdir "$disk"
+    fi
 
     update_finalize
 }
```

## pacman 7.1.0, /usr/bin/pacman-key (Arch container, 20 Dec)

```
657:		--gpgdir)         shift; PACMAN_KEYRING_DIR=$1 ;;
699:CONFIG=${CONFIG:-/etc/pacman.conf}
707:# if PACMAN_KEYRING_DIR isn't assigned, try to get it from the config
709:PACMAN_KEYRING_DIR=${PACMAN_KEYRING_DIR:-$(pacman-conf --config="$CONFIG" gpgdir)}
711:GPG_PACMAN=(gpg --homedir "${PACMAN_KEYRING_DIR}" --no-permission-warning)
```

## The ramfs line, archlinux/PKGBUILD.in:114-119 (marmarek, 66c561eb, May 2025)

```
    # Adjust fstab for Arch
    mv "$pkgdir/etc/fstab" "$pkgdir/etc/fstab.qubes"
    echo "
# This MUST be a ramfs, not a tmpfs!  The data here is incredibly sensitive
# (allows root access) and must not be leaked to disk.
tmpfs                   /etc/pacman.d/gnupg/private-keys-v1.d       ramfs   defaults,noexec,nosuid,nodev,mode=600    0 0" >> "$pkgdir/etc/fstab.qubes"
```

## marmarek's populate_keyring(), QubesOS/qubes-meta-packages archlinux/PKGBUILD-repo.install (96abff3, 29 Dec 2020, main df1b8331)

```
populate_keyring() {
    keyid=$(head -n 1 usr/share/pacman/keyrings/qubesos-vm-trusted|cut -f 1 -d :)
    if usr/bin/pacman-key -l "$keyid" >/dev/null 2>&1; then
        # already done
        return
    fi
    if [ "$(df --output=fstype etc/pacman.d/gnupg/private-keys-v1.d|tail -n 1)" = "ramfs" ]; then
        # if pacman's keyring is volatile, generate new one (note: private key
        # won't survive anyway)
        usr/bin/pacman-key --init
        usr/bin/pacman-key --populate
    else
        # otherwise, import just new keys
        usr/bin/pacman-key --populate qubesos-vm
    fi
}
```

## archlinux/PKGBUILD-keyring.install (this repository)

```
post_upgrade() {
	if usr/bin/pacman-key -l >/dev/null 2>&1; then
		usr/bin/pacman-key --populate qubesos-vm
	fi
	...
```
