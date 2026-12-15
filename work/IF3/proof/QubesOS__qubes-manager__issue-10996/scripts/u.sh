#!/bin/bash
# run a command inside user's XFCE session (lab lane IF3)
exec runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus XDG_RUNTIME_DIR=/run/user/1000 HOME=/home/user "$@"
