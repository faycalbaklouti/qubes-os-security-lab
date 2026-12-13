set -u
D=/root/completion-20261212/IF3
exec > >(tee -a $D/run-10996-before.log) 2>&1
echo "## $(date -u +%FT%TZ) click Start/Resume"
$D/ev.sh mousemove 222 105 click 1
sleep 4
echo "## windows now:"; for w in $($D/u.sh xdotool search --onlyvisible --name "." 2>/dev/null); do n=$($D/u.sh xdotool getwindowname $w 2>/dev/null); case "$n" in *Error*|*Qube*|*rror*) echo "$w $n";; esac; done
