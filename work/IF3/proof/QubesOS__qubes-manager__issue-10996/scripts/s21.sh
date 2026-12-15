set -u
D=/root/completion-20261212/IF3
exec > >(tee -a $D/run-10433-before.log) 2>&1
echo "## $(date -u +%FT%TZ) close Qube Manager (Ctrl+Q) and the terminal"
W=$($D/u.sh xdotool search --name "^Qube Manager$" | head -1)
$D/ev.sh windowactivate --sync $W key ctrl+q
sleep 2
pgrep -af qubes-qube-manager | grep -v xfce4-terminal || echo "(qubes-qube-manager exited)"
cp /tmp/if3-qm-run2.log $D/10433-before-terminal.log; echo "terminal output:"; cat /tmp/if3-qm-run2.log
T=$($D/u.sh xdotool search --name "^terminal: qubes-qube-manager$" | head -1); [ -n "$T" ] && $D/ev.sh windowkill $T
sleep 1
