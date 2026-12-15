
U=user; export DISPLAY=:0 XAUTHORITY=/home/$U/.Xauthority
pgrep -a -u $U -f 'xscreensaver|light-locker|xfce4-screensaver|xss-lock' || echo "(no screen saver process found)"
runuser -u $U -- env DISPLAY=:0 XAUTHORITY=/home/$U/.Xauthority xset s off -dpms s noblank && echo "xset done"
runuser -u $U -- env DISPLAY=:0 XAUTHORITY=/home/$U/.Xauthority xscreensaver-command -deactivate 2>&1 | head -2
runuser -u $U -- env DISPLAY=:0 XAUTHORITY=/home/$U/.Xauthority xscreensaver-command -exit 2>&1 | head -2
runuser -u $U -- env DISPLAY=:0 XAUTHORITY=/home/$U/.Xauthority xset q | grep -A3 -E 'Screen Saver|DPMS' 
