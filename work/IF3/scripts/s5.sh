echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
cat > /tmp/if3-buf.py
DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0 timeout 60 python3 /tmp/if3-buf.py 2>&1 | grep -v Gtk-WARNING
rm -f /tmp/if3-buf.py
