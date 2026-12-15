set -u
D=/root/completion-20261212/IF3
exec > >(tee -a $D/run-10433-before.log) 2>&1
echo "## $(date -u +%FT%TZ) click at end of the name field, BackSpace x7, type 'copy'"
$D/ev.sh mousemove 700 388 click 1
sleep 0.5
$D/ev.sh key --delay 150 BackSpace BackSpace BackSpace BackSpace BackSpace BackSpace BackSpace
$D/ev.sh type --delay 150 copy
sleep 1
