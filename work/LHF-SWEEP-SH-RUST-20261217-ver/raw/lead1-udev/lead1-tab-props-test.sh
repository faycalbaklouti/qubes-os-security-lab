#!/bin/bash
# Lead 1 live check on aws2: can a partition table or filesystem written by an untrusted disk put a TAB or newline into the udev properties that refresh_another() word-splits?
set -u
echo "== host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id) date: $(date -u +%FT%TZ) $(systemctl --version | head -1)"
W=$(mktemp -d /srv/lanes/LHF-SWEEP-SH-RUST-20261217-ver/tmp/tabtest.XXXX)
img="$W/disk.img"
truncate -s 64M "$img"
TAB=$'\t'
NL=$'\n'
printf 'label: gpt\n,32M,L\n,,L\n' | sfdisk -q "$img"
sgdisk -c 1:"evil${TAB}/bin/id${TAB}x" -c 2:"two${NL}/bin/id" "$img" >/dev/null 2>&1 && echo "GPT names set with sgdisk" || echo "sgdisk not available or refused"
dev=$(losetup -fP --show "$img")
mkfs.ext4 -q -F -L "lab${TAB}/bin/id" "${dev}p1" 2>&1 | head -2
mkfs.vfat -n "V${TAB}ID" "${dev}p2" >/dev/null 2>&1 || echo "mkfs.vfat refused the TAB label"
echo "--- what the on-disk data holds (raw bytes as written) ---"
sgdisk -i 1 "$img" 2>/dev/null | grep -i "partition name" | cat -A
blkid -p -o value -s LABEL "${dev}p1" | cat -A
udevadm trigger --action=change --settle "/sys/class/block/${dev#/dev/}" "/sys/class/block/${dev#/dev/}p1" "/sys/class/block/${dev#/dev/}p2"
udevadm settle
for d in "${dev#/dev/}" "${dev#/dev/}p1" "${dev#/dev/}p2"; do
  p="/sys/class/block/$d"
  echo "--- $d: properties whose value has a TAB (^I) or that carry the names/labels ---"
  udevadm info -q all -x -p "$p" | grep ^E: | grep -E 'PART_ENTRY_NAME|FS_LABEL|PARTLABEL|\^I' | cat -A
  udevadm info -q all -x -p "$p" | grep ^E: | grep -c $'\t' | sed 's/^/E: lines containing a TAB byte: /'
  launch_env=$(udevadm info -q all -x -p "$p" | grep ^E: | cut -d ' ' -f 2- | tr ' ' ':')
  n=0; bad=0
  for w in $launch_env; do n=$((n+1)); case "$w" in *=*) ;; *) bad=$((bad+1)); echo "word without '=': $w";; esac; done
  echo "refresh_another words: $n  words-without-equals: $bad"
done
echo "--- udev database lines for the partitions (raw) ---"
for d in "${dev#/dev/}p1" "${dev#/dev/}p2"; do mm=$(cat /sys/class/block/$d/dev); grep -E 'PART_ENTRY_NAME|FS_LABEL' /run/udev/data/b$mm | cat -A; done
losetup -d "$dev"
rm -f "$img"; rmdir "$W"
echo "cleanup: loop devices still on our image: $(losetup -a | grep -c tabtest || true)"

echo
echo "== mechanism model: refresh_another() fed one property value that contains a TAB (stub udevadm, no real device)"
M=$(mktemp -d /srv/lanes/LHF-SWEEP-SH-RUST-20261217-ver/tmp/model.XXXX)
cat > "$M/udevadm" <<'EOF'
#!/bin/bash
printf 'P: /devices/virtual/block/loop9\nE: DEVNAME=/dev/loop9\nE: SOME_VALUE=a\t/usr/bin/printf\tINJECTED-WORD-RAN-AS-COMMAND\\n\nE: SUBSYSTEM=block\n'
EOF
chmod +x "$M/udevadm"
cat > "$M/self" <<'EOF'
#!/bin/bash
echo "script re-run as intended for DEVNAME=$DEVNAME"
EOF
chmod +x "$M/self"
PATH="$M:$PATH" bash -c '
refresh_another() {
    local devpath=$1
    local launch_env=$(udevadm info -q all -x -p "$devpath" \
            | grep ^E: | cut -d " " -f 2- | tr " " ":")
    env -i PATH=$PATH $launch_env '"$M"'/self
}
refresh_another /devices/virtual/block/loop9'
rm -rf "$M"
