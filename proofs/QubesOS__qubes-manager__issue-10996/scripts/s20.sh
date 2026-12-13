set -u
D=/root/completion-20261212/IF3
exec > >(tee -a $D/run-10433-before.log) 2>&1
echo "## $(date -u +%FT%TZ) Cancel the clone dialog, then type 'e2e-if3.' in the search box"
$D/ev.sh mousemove 892 486 click 1
sleep 1.5
$D/ev.sh mousemove 222 158 click 1
sleep 0.5
$D/ev.sh type --delay 150 e2e-if3.
sleep 1.5
echo "## qvm-ls after cancel (no clone expected):"; qvm-ls --raw-list | grep e2e-if3
