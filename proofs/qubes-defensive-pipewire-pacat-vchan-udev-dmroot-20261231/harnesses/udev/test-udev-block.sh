#!/bin/bash
# Runs a copy of udev/udev-block-add-change against a fake sysfs and fake
# udevadm/qubesdb commands.  Usage: test-udev-block.sh PATH-TO-SCRIPT
# Prints one PASS or FAIL line per check and exits with the number of failures.

SCRIPT=$(readlink -f -- "${1:?usage: $0 path-to-udev-block-add-change}")
T=$(mktemp -d "${TMPDIR:-/tmp}/udev-block-test.XXXXXX")
trap 'rm -rf -- "$T"' EXIT
failures=0

check() {
    if [ "$1" = 0 ]; then
        echo "PASS: $2"
    else
        echo "FAIL: $2"
        failures=$((failures + 1))
    fi
}

mkdir -p "$T/bin" "$T/run/qubes" "$T/udev-db" "$T/sys/block"

# The script reads /sys, /run/qubes and /sbin directly; point the copy at $T.
sed -e "s#/sys#$T/sys#g" -e "s#/run/qubes#$T/run/qubes#g" \
    -e "s#/sbin/#$T/bin/#g" "$SCRIPT" > "$T/udev-block-add-change"
chmod +x "$T/udev-block-add-change"

# the script runs its helpers with a cleared environment, so the stubs
# carry their paths themselves
QDB_LOG=$T/qdb-log
cat > "$T/bin/udevadm" <<EOF
#!/bin/sh
# udevadm info -q all -x -p DEVPATH: print the fixture for that device
for last; do :; done
cat "$T/udev-db/\$(echo "\$last" | tr / _)"
EOF
cat > "$T/bin/qubesdb-write" <<EOF
#!/bin/sh
echo "\$@" >> "$QDB_LOG"
EOF
for cmd in qubesdb-read qubesdb-rm findmnt lsblk modprobe; do
    printf '#!/bin/sh\nexit 0\n' > "$T/bin/$cmd"
done
printf '#!/bin/sh\nexit 1\n' > "$T/bin/qubesdb-read"
chmod +x "$T/bin/"*

# a device node in the fake sysfs
add_device() {
    local dir=$1 major=$2
    mkdir -p "$dir"
    echo 2048 > "$dir/size"
    echo 0 > "$dir/ro"
    printf 'MAJOR=%s\nDEVNAME=%s\n' "$major" "${dir##*/}" > "$dir/uevent"
}

# fixture for udevadm: the properties the script passes on
add_properties() {
    local devpath=$1 name=$2 major=$3 label=$4
    {
        echo "P: $devpath"
        echo "E: DEVPATH=$devpath"
        echo "E: DEVNAME=/dev/$name"
        echo "E: MAJOR=$major"
        echo "E: ID_MODEL=Fake"
        printf 'E: ID_FS_LABEL=%s\n' "$label"
    } > "$T/udev-db/$(echo "$devpath" | tr / _)"
}

run_script() {   # DEVPATH NAME MAJOR
    : > "$QDB_LOG"
    env -i PATH="$T/bin:$PATH" \
        DEVPATH="$1" DEVNAME="/dev/$2" MAJOR="$3" ID_MODEL=Fake \
        "$T/udev-block-add-change" > "$T/stdout" 2> "$T/stderr"
}

exported() {   # was NAME written to QubesDB?
    grep -q "/qubes-block-devices/$1/desc" "$QDB_LOG"
}

# ---- partitions of loop devices and .qubes-exclude-block-devices ----

LOOP=/devices/virtual/block/loop0
add_device "$T/sys$LOOP" 7
add_device "$T/sys$LOOP/loop0p1" 259
touch "$T/sys$LOOP/loop0p1/partition"
mkdir -p "$T/sys$LOOP/loop"
ln -s "../devices/virtual/block/loop0" "$T/sys/block/loop0"
add_properties "$LOOP" loop0 7 ""
add_properties "$LOOP/loop0p1" loop0p1 259 ""

mkdir -p "$T/excluded" "$T/shared"
touch "$T/excluded/.qubes-exclude-block-devices"

echo "$T/excluded/vm.img" > "$T/sys$LOOP/loop/backing_file"
run_script "$LOOP" loop0 7
exported loop0; check "$((! $?))" "a loop device in an excluded directory is not exported"
run_script "$LOOP/loop0p1" loop0p1 259
exported loop0p1; check "$((! $?))" "a partition of a loop device in an excluded directory is not exported"

echo "$T/shared/vm.img" > "$T/sys$LOOP/loop/backing_file"
run_script "$LOOP/loop0p1" loop0p1 259
exported loop0p1; check "$?" "a partition of a loop device outside excluded directories is exported"

# ---- properties that contain a TAB must not become commands ----

DISK=/devices/pci0000:00/0000:00:1f.2/block/sda
add_device "$T/sys$DISK" 8
add_device "$T/sys$DISK/sda1" 8
touch "$T/sys$DISK/sda1/partition"
ln -s "../devices/pci0000:00/0000:00:1f.2/block/sda" "$T/sys/block/sda"
add_properties "$DISK" sda 8 "$(printf 'safe\ttouch\t%s' "$T/injected-marker")"
add_properties "$DISK/sda1" sda1 8 ""
run_script "$DISK/sda1" sda1 8
[ ! -e "$T/injected-marker" ]; check "$?" "a TAB in a parent device property does not run a command"
exported sda; check "$?" "the parent device is still processed with its properties"

exit "$failures"
