set -u
D=/root/completion-20261212/IF3
exec > >(tee -a $D/run-10433-before.log) 2>&1
echo "## $(date -u +%FT%TZ) click Clone qube"
$D/ev.sh mousemove 148 735 click 1
sleep 3
C=$($D/u.sh xdotool search --name "Clone qube" | head -1); echo "clone dialog: $C"; $D/u.sh xdotool getwindowgeometry $C
