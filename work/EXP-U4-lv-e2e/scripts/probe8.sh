journalctl -u virtxend --since "16:50" --no-pager | grep -v -E "audit|libvirt version|hostname:" | tail -12
for p in 2402 6406; do echo "=== coredump PID $p ==="; coredumpctl info $p --no-pager 2>&1 | grep -E "PID|Signal|Timestamp|Command Line|Executable|Stack trace|#[0-9]+ " | head -30; done
journalctl -b --since 15:45 --until 16:12 --no-pager -o short | grep -E "qvm-|virsh|detach|sys-net: (Starting|Activating)|Halted|shutdown" | grep -v audit | head -30
