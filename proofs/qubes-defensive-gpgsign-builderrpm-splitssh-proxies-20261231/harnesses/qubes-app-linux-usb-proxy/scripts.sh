#!/bin/bash
# Runs src/usb-export and src/usb-import of qubes-usb-proxy in a fake root
# directory with stand-ins for sysfs and for the commands they call.
#
# usb-export hands a device to a qube: it binds the device to usbip-host,
# checks that it is available, optionally resets it (QUBES_USB_RESET from
# udev, or the service usb-reset-on-attach) and sends the connection data. A
# device that a qube left without a detach is still bound to usbip-host when
# it is exported again, and the reset has to happen then too.
#
# usb-import connects the device in the qube and keeps a state file with the
# port. The file has to be gone when usb-import ends.
#
# usage: scripts.sh CHECKOUT [GROUP]
#   CHECKOUT is a checkout of qubes-app-linux-usb-proxy. It is only read.
#   GROUP is one of
#     export     the reset of usb-export
#     import     the state file of usb-import
#     all        every group (default)
#
# The scripts are copied with every path under /sys, /var/run/qubes and
# /run/qubes-service moved into the fake root, and run with a PATH that has
# stand-ins for modprobe, udevadm, usb-reset, usbguard, qubesdb-write,
# qubesdb-rm and sleep first. Nothing touches the real /sys or loads a module.
# Exit status: 0 if every case passes, 1 otherwise.

checkout="${1:?usage: $0 CHECKOUT [GROUP]}"
group="${2:-all}"
checkout="$(cd "$checkout" && pwd)"
tmp="$(cd "$(mktemp -d)" && pwd -P)" || exit 2
trap 'rm -rf "$tmp"' EXIT
# the scripts tell the agent to hand over the connection with USR1
trap : USR1

failures=0
check() {
    local name="$1" want="$2" got="$3"
    if [[ "$got" == "$want" ]]; then
        echo "PASS $name"
    else
        echo "FAIL $name: got \"$got\", want \"$want\""
        failures=$((failures + 1))
    fi
}

# make_root NAME: the fake root $tmp/NAME with the stand-ins and the scripts
make_root() {
    local f="$tmp/$1" script
    mkdir -p "$f/bin" "$f/sys/bus/usb/devices" "$f/sys/bus/usb/drivers/usbip-host" \
        "$f/sys/bus/usb/drivers/other" "$f/sys/devices/platform/vhci_hcd.0" \
        "$f/var/run/qubes" "$f/run/qubes-service"
    for command in modprobe qubesdb-write qubesdb-rm usbguard; do
        printf '#!/bin/sh\nexit 0\n' > "$f/bin/$command"
    done
    cat > "$f/bin/udevadm" <<'EOF'
#!/bin/sh
if [ "$1" = info ]; then echo "${FAKE_QUBES_USB_RESET:-}"; fi
EOF
    cat > "$f/bin/usb-reset" <<'EOF'
#!/bin/sh
echo "$1" >> "$FAKE_ROOT/reset.log"
EOF
    # sleep plays the kernel for usb-import: attaching the device while it
    # waits for the attach, and removing it while it waits for the detach
    cat > "$f/bin/sleep" <<'EOF'
#!/bin/sh
case "$1" in
0.2)
    if [ "$FAKE_MODE" = attach ] && [ -s "$DEVPATH_FAKE/attach" ]; then
        printf 'hub port sta spd dev sockfd local_busid\nhs 0000 006 480 00020003 000003 1-1\n' > "$DEVPATH_FAKE/status"
        mkdir -p "$FAKE_ROOT/sys/bus/usb/devices/1-1"
    fi
    ;;
1)
    cp "$FAKE_STATEFILE" "$FAKE_ROOT/state.during" 2> /dev/null
    rmdir "$FAKE_ROOT/sys/bus/usb/devices/1-1" 2> /dev/null
    ;;
esac
exit 0
EOF
    chmod +x "$f"/bin/*
    for script in usb-export usb-import; do
        sed -e "s#/sys/#$f/sys/#g" -e "s#/var/run/qubes#$f/var/run/qubes#g" \
            -e "s#/run/qubes-service#$f/run/qubes-service#g" \
            -e "s#/usr/lib/qubes/usb-reset#$f/bin/usb-reset#g" \
            -e "s#/usr/bin/udevadm#$f/bin/udevadm#g" "$checkout/src/$script" > "$f/$script"
    done
}

# run_export NAME DRIVER STATUS [UDEV_RESET] [SERVICE_FLAG]: exports the device
# 2-1, bound to DRIVER (other or usbip-host) with the usbip status STATUS. The
# status of usb-export is in $rc, the paths it wrote to in $unbound, $bound
# and $resets.
run_export() {
    local f="$tmp/$1"
    rm -rf "$f/sys/bus/usb/devices/2-1" "$f/reset.log"
    mkdir "$f/sys/bus/usb/devices/2-1"
    echo 2 > "$f/sys/bus/usb/devices/2-1/busnum"
    echo 3 > "$f/sys/bus/usb/devices/2-1/devnum"
    echo 480 > "$f/sys/bus/usb/devices/2-1/speed"
    echo "$3" > "$f/sys/bus/usb/devices/2-1/usbip_status"
    : > "$f/sys/bus/usb/devices/2-1/usbip_sockfd"
    ln -s "$f/sys/bus/usb/drivers/$2" "$f/sys/bus/usb/devices/2-1/driver"
    : > "$f/sys/bus/usb/drivers/other/unbind"
    : > "$f/sys/bus/usb/drivers/usbip-host/bind"
    : > "$f/reset.log"
    rm -f "$f/run/qubes-service/usb-reset-on-attach"
    if [[ -n "${5:-}" ]]; then : > "$f/run/qubes-service/usb-reset-on-attach"; fi
    PATH="$f/bin:$PATH" FAKE_ROOT="$f" FAKE_QUBES_USB_RESET="${4:-}" \
        QREXEC_AGENT_PID=$$ QREXEC_REMOTE_DOMAIN=work \
        bash "$f/usb-export" 2-1 0<> "$f/stdin" > "$f/export.out" 2>&1
    rc=$?
    unbound="$(cat "$f/sys/bus/usb/drivers/other/unbind")"
    bound="$(cat "$f/sys/bus/usb/drivers/usbip-host/bind")"
    resets="$(wc -l < "$f/reset.log" | tr -d ' ')"
}

group_export() {
    make_root export

    run_export export other 1
    check "another driver: the export succeeds" "0" "$rc"
    check "another driver: the device is unbound from it" "2-1" "$unbound"
    check "another driver: the device is bound to usbip-host" "2-1" "$bound"
    check "another driver, nothing configured: no reset" "0" "$resets"

    run_export export other 1 1
    check "another driver, QUBES_USB_RESET: one reset" "1" "$resets"
    run_export export other 1 "" yes
    check "another driver, usb-reset-on-attach: one reset" "1" "$resets"

    run_export export usbip-host 1
    check "bound to usbip-host: the export succeeds" "0" "$rc"
    check "bound to usbip-host: nothing is unbound" "" "$unbound"
    check "bound to usbip-host: nothing is bound again" "" "$bound"
    check "bound to usbip-host, nothing configured: no reset" "0" "$resets"

    run_export export usbip-host 1 1
    check "bound to usbip-host, QUBES_USB_RESET: one reset" "1" "$resets"
    run_export export usbip-host 1 "" yes
    check "bound to usbip-host, usb-reset-on-attach: one reset" "1" "$resets"

    run_export export usbip-host 2 1 yes
    check "bound to usbip-host and in use: the export fails" "1" "$rc"
    check "bound to usbip-host and in use: no reset" "0" "$resets"
}

# run_import NAME MODE: runs usb-import with the device 2-3 of the backend. In
# the mode attach the device appears, and the script ends when it is gone. In
# the mode timeout it never appears. The status is in $rc.
run_import() {
    local f="$tmp/$1"
    rm -f "$f/state" "$f/state.during" "$f/sys/devices/platform/vhci_hcd.0/attach"
    rm -rf "$f/sys/bus/usb/devices/1-1"
    printf 'hub port sta spd dev sockfd local_busid\nhs 0000 004 000 00000000 000000 0-0\n' \
        > "$f/sys/devices/platform/vhci_hcd.0/status"
    : > "$f/sys/devices/platform/vhci_hcd.0/attach"
    : > "$f/sys/devices/platform/vhci_hcd.0/detach"
    printf '131075 480\n' | PATH="$f/bin:$PATH" FAKE_ROOT="$f" FAKE_MODE="$2" \
        FAKE_STATEFILE="$f/state" DEVPATH_FAKE="$f/sys/devices/platform/vhci_hcd.0" \
        QREXEC_AGENT_PID=$$ SERVICE_ATTACH_PID='' \
        timeout 60 sh "$f/usb-import" "$f/state" > "$f/import.out" 2>&1
    rc=${PIPESTATUS[1]}
}

group_import() {
    make_root import

    run_import import attach
    check "attach and detach: usb-import succeeds" "0" "$rc"
    check "attach and detach: the state file holds the port while attached" "0000" \
        "$(cat "$tmp/import/state.during" 2> /dev/null)"
    check "attach and detach: the state file is gone at the end" "no" \
        "$([[ -e "$tmp/import/state" ]] && echo yes || echo no)"

    run_import import timeout
    check "attach timeout: usb-import fails" "1" "$rc"
    check "attach timeout: the port is detached again" "0000" "$(cat "$tmp/import/sys/devices/platform/vhci_hcd.0/detach")"
    check "attach timeout: the state file is gone" "no" \
        "$([[ -e "$tmp/import/state" ]] && echo yes || echo no)"
}

case "$group" in
    export | import) "group_$group" ;;
    all) group_export; group_import ;;
    *) echo "unknown group: $group"; exit 2 ;;
esac

[[ "$failures" -eq 0 ]]
