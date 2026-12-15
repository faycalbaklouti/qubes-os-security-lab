set -u
D=/root/completion-20261212/IF3
exec > >(tee -a $D/run-10996-before.log) 2>&1
echo "## $(date -u +%FT%TZ) click OK on the remaining dialog"
$D/ev.sh mousemove 763 318 click 1
sleep 4
echo "## qubes-qube-manager process:"; pgrep -af "qubes-qube-manager" | grep -v xfce4-terminal || echo "(no qubes-qube-manager process)"
echo "## windows named Qube Manager:"; $D/u.sh xdotool search --name "^Qube Manager$" || echo "(none)"
echo "## terminal log /tmp/if3-qm-run.log:"; cat /tmp/if3-qm-run.log
echo "## coredumpctl:"; coredumpctl list --no-pager 2>&1 | tail -3
