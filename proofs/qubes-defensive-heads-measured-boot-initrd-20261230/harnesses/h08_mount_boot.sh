#!/bin/bash
## mount-boot.sh runs the signed commands in the last sector of a disk. Text
## placed in front of the signed block must not run, and a sector without any
## signature (an unsigned OpenPGP literal packet) must be refused.
## Runs the real initrd/mount-boot.sh on a disk image. Only the path of the
## trusted keyring is changed, so that nothing is written to the host root.
. "$HARNESS_DIR/lib.sh"
make_owner_key
## recovery would open a shell loop: stop the script instead
cat >> /etc/functions.sh <<'EOF'
recovery() { echo "recovery: $*"; exit 1; }
EOF
gpg --export > "$WORK/trustedkeys.gpg"
sed "s|/trustedkeys.gpg|$WORK/trustedkeys.gpg|" "$HEADS_SRC/initrd/mount-boot.sh" > "$WORK/mount-boot.sh"
chmod +x "$WORK/mount-boot.sh"

## a disk of 8 sectors whose last sector is the given file, padded with zeros
mkdisk() { # mkdisk SECTOR_FILE
	mount -t tmpfs tmpfs /sys/class/block 2>/dev/null
	mkdir -p /sys/class/block/bootdisk
	echo 8 > /sys/class/block/bootdisk/size
	head -c 3584 /dev/zero > "$WORK/bootdisk"
	{ cat "$1"; head -c $((512 - $(stat -c %s "$1"))) /dev/zero; } >> "$WORK/bootdisk"
}

echo 'touch /tmp/ran_signed' > "$WORK/cmd"
gpg --batch --quiet --yes --clearsign -o "$WORK/signed.asc" "$WORK/cmd"

run() { # run SECTOR_FILE
	rm -f /tmp/ran_signed /tmp/ran_unsigned /tmp/mount-boot /tmp/mount-boot.asc
	mkdisk "$1"
	"$WORK/mount-boot.sh" "$WORK/bootdisk" > "$WORK/mount-boot.log" 2>&1
}

run "$WORK/signed.asc"
[ -e /tmp/ran_signed ] && pass "the signed commands run" || { cat "$WORK/mount-boot.log"; fail "the signed commands do not run"; }

{ printf '\ntouch /tmp/ran_unsigned\n'; cat "$WORK/signed.asc"; } > "$WORK/spoofed.asc"
run "$WORK/spoofed.asc"
if [ -e /tmp/ran_unsigned ]; then fail "text in front of the signed block ran as a command"; else pass "text in front of the signed block did not run"; fi

## an unsigned literal data packet: gpg decrypt writes its text, gpg verify refuses it
gpg --batch --quiet --armor --store -o "$WORK/literal.asc" "$WORK/cmd"
run "$WORK/literal.asc"
if [ -e /tmp/ran_signed ]; then fail "an unsigned literal packet ran as a command"; else pass "an unsigned literal packet did not run"; fi
finish
