for p in /proc/[0-9]*; do
    c=$(readlink "$p/cwd" 2>/dev/null)
    case "$c" in
    /srv/qubes-lab/runs/EXP-U56*) echo "PID $(basename "$p") cwd $c $(tr '\0' ' ' < "$p/cmdline" | cut -c1-120)" ;;
    esac
done
pgrep -af "EXP-U56" | grep -v pgrep | head
ls -ld /tmp/libFuzzerTemp* 2>/dev/null | head
df -h / | tail -1
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
