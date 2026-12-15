
U=user; UID_=$(id -u $U)
E="env DISPLAY=:0 XAUTHORITY=/home/$U/.Xauthority DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$UID_/bus"
runuser -u $U -- $E xfce4-screensaver-command -q 2>&1
runuser -u $U -- $E xfconf-query -c xfce4-screensaver -p /saver/enabled -n -t bool -s false 2>&1
runuser -u $U -- $E xfconf-query -c xfce4-screensaver -p /lock/enabled -n -t bool -s false 2>&1
runuser -u $U -- $E xfce4-screensaver-command --deactivate 2>&1
runuser -u $U -- $E xfce4-screensaver-command -q 2>&1
