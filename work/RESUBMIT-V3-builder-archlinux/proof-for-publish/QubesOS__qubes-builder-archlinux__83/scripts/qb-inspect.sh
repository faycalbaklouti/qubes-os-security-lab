set -u
if [ "$(df -T /dev | tail -1 | cut -f 1 -d ' ')" = tmpfs ]; then mount -t devtmpfs none /dev; fi
IMG=$(ls /qb/artifacts/templates/qubeized_images/archlinux-pr83qb/root.img)
ls -ls "$IMG"
LOOP=$(losetup -P -r -f --show "$IMG"); for i in $(seq 100); do [ -b "${LOOP}p3" ] && break; sleep 0.2; done
mkdir -p /tmp/i && mount -o ro,noload "${LOOP}p3" /tmp/i
K=/tmp/i/etc/pacman.d/gnupg/private-keys-v1.d
echo "[qb] image private-keys-v1.d: $(stat -c 'mode=%a' $K) attrs=$(lsattr -d $K | cut -d' ' -f1)"
find $K -mindepth 1 -printf '  %M %s %p\n'
echo "[qb] image secret key files on disk: $(find $K -type f ! -name README | wc -l)"
cp -a /tmp/i/etc/pacman.d/gnupg /tmp/kr && chmod 700 /tmp/kr
echo "[qb] image gpg secret keys: $(gpg --homedir /tmp/kr --batch --no-permission-warning --no-auto-check-trustdb --list-secret-keys --with-colons 2>/dev/null | grep -c '^sec')"
echo "[qb] archlinux-keyring: $(ls /tmp/i/var/lib/pacman/local | grep -E '^archlinux-keyring-')"
umount /tmp/i; losetup -d "$LOOP"
