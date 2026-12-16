set -u
C=test-clock
echo "== $(date -u +%FT%TZ) clock qube wrapper with a time-based silent mode (dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)); installed $(rpm -q qubes-core-dom0)"
timeout 100 /usr/lib/qubes/qrexec-client -w 60 -d $C 'root:cat > /usr/local/etc/qubes-rpc/qubes.GetDate && chmod +x /usr/local/etc/qubes-rpc/qubes.GetDate && echo normal > /home/user/clock-mode' <<'EOF'
#!/bin/sh
m=$(cat /home/user/clock-mode)
case "$m" in
  silent) exec sleep 100000 ;;
  silent-until\ *) [ "$(date +%s)" -lt "${m#silent-until }" ] && exec sleep 100000; exec /etc/qubes-rpc/qubes.GetDate "$@" ;;
  stall) date -u -Ins -d '+120 seconds'; exec sleep 100000 ;;
  flood) date -u -Ins -d '+120 seconds'; exec head -c 200000 /dev/zero ;;
  *) exec /etc/qubes-rpc/qubes.GetDate "$@" ;;
esac
EOF
echo "--- /usr/local/etc/qubes-rpc/qubes.GetDate in $C (mode \"silent-until <epoch>\": no answer until that time on the clock qube's own clock)"
timeout 100 /usr/lib/qubes/qrexec-client -w 60 -d $C 'user:cat /usr/local/etc/qubes-rpc/qubes.GetDate' < /dev/null
echo "dom0's hourly clock sync: $(grep -v '^#' /etc/cron.d/qubes-sync-clock.cron); the runs below stay clear of minute 0"
