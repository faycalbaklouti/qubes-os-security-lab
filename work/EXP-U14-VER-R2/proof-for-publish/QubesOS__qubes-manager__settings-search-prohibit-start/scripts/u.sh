#!/bin/bash
# run a command inside the user's XFCE session (lab lane EXP-U14-ver)
exec runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus XDG_RUNTIME_DIR=/run/user/1000 HOME=/home/user "$@"
