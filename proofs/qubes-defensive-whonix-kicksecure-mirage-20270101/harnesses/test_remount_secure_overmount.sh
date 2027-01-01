#!/bin/bash
## Runs remount-secure from TREE on a copy, with stand-ins for findmnt and mount,
## so nothing is mounted. Its status directory is redirected into a scratch
## directory.
## usage: test_remount_secure_overmount.sh TREE ARM
## ARM is one of: overmounted-tmp-is-remounted, hardened-tmp-is-left-alone
set -o nounset
tree=$1
arm=$2
scr=$(mktemp -d) || exit 2
trap 'rm -rf -- "$scr"' EXIT
mkdir -p "$scr/bin" "$scr/root/tmp"
sed -e "s#/run/remount-secure#$scr/status#g" \
    "$tree/usr/bin/remount-secure#security-misc-shared" > "$scr/remount-secure" || exit 2
hardened='rw,nosuid,nodev,noexec,relatime'
case $arm in
overmounted-tmp-is-remounted) tmp_lines="$hardened\nrw,relatime" ;;
hardened-tmp-is-left-alone) tmp_lines="$hardened" ;;
*) exit 2 ;;
esac
cat > "$scr/bin/findmnt" <<EOF
#!/bin/bash
case "\$*" in
*--output*)
    case "\${*: -1}" in
    "$scr/root/tmp") printf '$tmp_lines\n' ;;
    *) echo "$hardened" ;;
    esac ;;
*) exit 0 ;;
esac
EOF
cat > "$scr/bin/mount" <<EOF
#!/bin/bash
echo "mount \$*" >> "$scr/mount.log"
EOF
chmod +x "$scr"/bin/*
: > "$scr/mount.log"
PATH="$scr/bin:$PATH" NEWROOT="$scr/root" bash "$scr/remount-secure" 3 > "$scr/out" 2>&1
rc=$?
[ "$rc" = 0 ] || { cat "$scr/out" >&2; exit 2; }
if grep -q "remount,nosuid,nodev,noexec $scr/root/tmp\$" "$scr/mount.log"; then
    [ "$arm" = overmounted-tmp-is-remounted ]
else
    [ "$arm" = hardened-tmp-is-left-alone ]
fi
