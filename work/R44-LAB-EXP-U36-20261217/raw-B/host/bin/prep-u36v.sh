#!/bin/bash
# R44-LAB-EXP-U36: copy and verify the signed Qubes OS devel ISO, extract the installer's Xen, kernel and initrd, create the lab's SSH key.
set -u
E=/srv/e2e/u36v
SRC=/srv/e2e/p855/iso
I=Qubes-devel.202612061907-x86_64.iso
FPR=9B7E61D3BB70C4B1335CE5B67B72A119CCCA57BB
mkdir -p "$E/iso/x" "$E/vm/mux" && chmod 700 "$E/vm/mux" && cd "$E/iso" || exit 1
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) start=$(date -u +%FT%TZ)"
[ -s "$I" ] || cp "$SRC/$I" "$I"
for f in "$I.asc" "$I.DIGESTS" "$I.DIGESTS.asc"; do
  curl -fsS -o "$f" "https://qubes.notset.fr/iso-testing/$f" || echo "FAIL $f"
done
curl -fsS -o weekly-builds-key.asc "https://keyserver.ubuntu.com/pks/lookup?op=get&search=0x$FPR" || echo "FAIL key"
GNUPGHOME="$(mktemp -d "$E/gnupg.XXXX")"
export GNUPGHOME
gpg --batch -q --import weekly-builds-key.asc
gpg --batch --with-colons --fingerprint | awk -F: '/^fpr/{print "key fpr", $10} /^uid/{print "key uid", $10}'
for pair in "$I.asc:$I" "$I.DIGESTS.asc:$I.DIGESTS"; do
  echo "--- gpg --verify ${pair%%:*} ${pair#*:}"
  gpg --batch --status-fd 1 --verify "${pair%%:*}" "${pair#*:}" 2>&1 | grep -E 'VALIDSIG|GOODSIG|BADSIG|ERRSIG|NO_PUBKEY|Good signature|BAD signature'
done
rm -rf "$GNUPGHOME"
want256=$(grep -oE '^[0-9a-f]{64} ' "$I.DIGESTS" | tr -d ' ')
want512=$(grep -oE '^[0-9a-f]{128} ' "$I.DIGESTS" | tr -d ' ')
got256=$(sha256sum "$I" | cut -d' ' -f1)
got512=$(sha512sum "$I" | cut -d' ' -f1)
[ "$want256" = "$got256" ] && echo "SHA256_MATCH $got256" || echo "SHA256_MISMATCH want=$want256 got=$got256"
[ "$want512" = "$got512" ] && echo "SHA512_MATCH" || echo "SHA512_MISMATCH"
echo "size $(stat -c %s "$I") label $(blkid -o value -s LABEL "$I")"
xorriso -osirrox on -indev "$I" -extract /images/pxeboot/xen.gz x/xen.gz \
  -extract /images/pxeboot/vmlinuz x/vmlinuz -extract /images/pxeboot/initrd.img x/initrd.img >/dev/null 2>&1
chmod u+w x/*
gzip -dc x/xen.gz > x/xen
sha256sum x/xen.gz x/xen x/vmlinuz x/initrd.img
[ -f "$E/vm/mux/id_ed25519" ] || ssh-keygen -q -t ed25519 -N "" -C "aws-u36v-mux" -f "$E/vm/mux/id_ed25519"
echo "end=$(date -u +%FT%TZ)"
echo PREP_DONE
