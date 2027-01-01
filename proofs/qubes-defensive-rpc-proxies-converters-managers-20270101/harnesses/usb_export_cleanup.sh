#!/bin/bash
## Usage: usb_export_cleanup.sh <checkout of qubes-app-linux-usb-proxy>
##
## Runs the real src/usb-export against a fake sysfs tree and a fake QubesDB
## (a directory). Only the three path constants at the top of the script are
## pointed at the fake tree. Exit status: 0 all checks pass, 1 a check fails,
## 2 the checks could not be set up.
set -o nounset
set -o pipefail

checkout="${1:?usage: $0 <checkout>}"
script="${checkout}/src/usb-export"
[ -r "${script}" ] || { echo "no ${script}" >&2; exit 2; }

tmp="$(mktemp -d)"
agent_pid=
cleanup() {
   [ -n "${agent_pid}" ] && kill "${agent_pid}" 2>/dev/null
   rm -rf -- "${tmp}"
}
trap cleanup EXIT

qdb="${tmp}/qdb"
dev="${tmp}/sys/devices/1-1"
mkdir -p "${tmp}/bin" "${tmp}/run" "${tmp}/sys/usbip-host" "${dev}" "${qdb}"
echo 1 > "${dev}/busnum"
echo 2 > "${dev}/devnum"
echo 480 > "${dev}/speed"
echo 1 > "${dev}/usbip_status"
: > "${tmp}/stdin"

## QubesDB and tools that usb-export calls.
cat > "${tmp}/bin/qubesdb-write" <<'EOF'
#!/bin/bash
while [ "$#" -ge 2 ]; do
   key="$1"; value="$2"; shift 2
   if [ "${key}" = /qubes-usb-devices ]; then
      echo notified >> "${QDB}/.notified"
   else
      mkdir -p "${QDB}$(dirname "${key}")"
      printf %s "${value}" > "${QDB}${key}"
   fi
done
EOF
cat > "${tmp}/bin/qubesdb-read" <<'EOF'
#!/bin/bash
cat -- "${QDB}${1}" 2>/dev/null
EOF
cat > "${tmp}/bin/qubesdb-rm" <<'EOF'
#!/bin/bash
for key in "$@"; do rm -rf -- "${QDB}${key}"; done
EOF
cat > "${tmp}/bin/sleep" <<'EOF'
#!/bin/bash
exec /bin/sleep 0.05
EOF
printf '#!/bin/bash\nexit 0\n' > "${tmp}/bin/modprobe"
printf '#!/bin/bash\nexit 0\n' > "${tmp}/bin/udevadm"
printf '#!/bin/bash\nexit 0\n' > "${tmp}/bin/usbguard"
chmod +x "${tmp}"/bin/*

sed -e "s#^SYS_USB_DEVICES=.*#SYS_USB_DEVICES=${tmp}/sys/devices#" \
    -e "s#^SYS_USBIP_HOST=.*#SYS_USBIP_HOST=${tmp}/sys/usbip-host#" \
    -e "s#/var/run/qubes/#${tmp}/run/#" \
    -e '/^echo 0 > "$devpath\/usbip_sockfd"/a echo 2 > "$devpath/usbip_status"' \
    "${script}" > "${tmp}/usb-export"
grep -q "^echo 2 > " "${tmp}/usb-export" || { echo "cannot adapt the script" >&2; exit 2; }

export QDB="${qdb}" PATH="${tmp}/bin:${PATH}"
export QREXEC_REMOTE_DOMAIN=vm1
trap '' USR1
export QREXEC_AGENT_PID=$$

failed=0
check() {
   if [ "$2" = yes ]; then
      echo "ok: $1"
   else
      echo "FAIL: $1"
      failed=1
   fi
}
wait_for() {
   local i
   for i in $(seq 200); do
      if eval "$1"; then return 0; fi
      /bin/sleep 0.05
   done
   return 1
}
start_export() {
   echo 1 > "${dev}/usbip_status"
   rm -rf -- "${qdb}" && mkdir -p "${qdb}"
   bash "${tmp}/usb-export" 1-1 0<>"${tmp}/stdin" > "${tmp}/out" 2>&1 &
   agent_pid=$!
   wait_for "[ -s '${qdb}/qubes-usb-devices/1-1/x-pid' ]" || {
      echo "usb-export did not publish its entries:" >&2; cat "${tmp}/out" >&2; exit 2; }
}
stop_export() {
   echo 1 > "${dev}/usbip_status"
   wait_for "! kill -0 ${agent_pid} 2>/dev/null"
   local rc=$?
   agent_pid=
   return "${rc}"
}

## 1. The export that ends normally removes its own entries.
start_export
check "the export publishes connected-to" \
   "$([ "$(cat "${qdb}/qubes-usb-devices/1-1/connected-to")" = vm1 ] && echo yes)"
stop_export || { echo "usb-export did not end" >&2; exit 2; }
check "a finished export removes connected-to and x-pid" \
   "$([ ! -e "${qdb}/qubes-usb-devices/1-1/connected-to" ] && [ ! -e "${qdb}/qubes-usb-devices/1-1/x-pid" ] && echo yes)"
check "a finished export notifies the watchers" \
   "$([ "$(cat "${qdb}/.notified" 2>/dev/null | wc -l)" -ge 2 ] && echo yes)"

## 2. An old export ends after a newer one has published its entries.
start_export
printf 22222 > "${qdb}/qubes-usb-devices/1-1/x-pid"
printf vm2 > "${qdb}/qubes-usb-devices/1-1/connected-to"
stop_export || { echo "usb-export did not end" >&2; exit 2; }
check "an old export leaves connected-to of the newer export alone" \
   "$([ "$(cat "${qdb}/qubes-usb-devices/1-1/connected-to" 2>/dev/null)" = vm2 ] && echo yes)"
check "an old export leaves x-pid of the newer export alone" \
   "$([ "$(cat "${qdb}/qubes-usb-devices/1-1/x-pid" 2>/dev/null)" = 22222 ] && echo yes)"

if [ "${failed}" -ne 0 ]; then
   exit 1
fi
echo "usb-export checks passed"
