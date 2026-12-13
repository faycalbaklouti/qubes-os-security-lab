set -u
D=/root/completion-20261212/IF3
exec > >(tee -a $D/run-10433-before.log) 2>&1
T=$($D/u.sh xdotool search --name "^terminal: qubes-qube-manager$" | head -1); echo "terminal window: $T"
$D/ev.sh windowmove $T 0 580
$D/ev.sh windowsize $T 1280 218
sleep 1
echo "## $(date -u +%FT%TZ) right-click e2e-if3.dot"
$D/ev.sh mousemove 80 394 click 1
sleep 0.5
$D/ev.sh click 3
sleep 1.5
