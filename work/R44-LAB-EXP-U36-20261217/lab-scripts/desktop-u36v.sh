#!/bin/bash
# R44-LAB-EXP-U36 lab-only: keep the logged-in dom0 desktop of user unlocked and lit for screenshots.
set -u
U=$(id -u user)
X="sudo -u user env DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$U/bus"
$X xfconf-query -c xfce4-screensaver -p /saver/enabled -n -t bool -s false
$X xfconf-query -c xfce4-screensaver -p /lock/enabled -n -t bool -s false
$X xfconf-query -c xfce4-power-manager -p /xfce4-power-manager/dpms-enabled -n -t bool -s false
$X xset s off -dpms
loginctl list-sessions --no-legend
pgrep -af qrexec-policy-agent | cut -c1-120
echo DESKTOP_DONE
