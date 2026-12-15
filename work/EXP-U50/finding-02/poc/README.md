Scripts as run. g50lock_dom0.sh: dom0 lock, one xfwm4 restart, captures (under /root/e2e/LOCK.display).
g50lock3.sh: the same in the GUI domain plus the idle-activation control; rfbshot.py reads what a VNC viewer gets from x11vnc.
g50lock.sh + popper.py + lockplan.json: lock with a qube re-mapping a popup, unlock by typing the password (run 1 happened after an
xfwm4 restart, run 2 with an intact lock). g50wm.sh + g50wm.py: window-manager crash timing. logs/ and captures/ hold the results.
