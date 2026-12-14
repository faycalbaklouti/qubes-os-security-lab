#!/bin/bash
# Run the driver for one arm in the user's desktop session: run-arm.sh <arm name> <scenario>...
arm="$1"; shift
out=/home/user/e2e/out/$arm
mkdir -p "$out"
export DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus
cd /home/user
nohup python3 /home/user/e2e/drive.py "$out" "$@" > "$out/drive.log" 2>&1 < /dev/null &
echo "driver for $arm started, pid $!"
