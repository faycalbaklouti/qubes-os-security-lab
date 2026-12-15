D=/root/completion-20261212/IF3
cat > $D/triage-10354-buf.py
{ echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
  echo "## triage of QubesOS/qubes-issues#10354: does the policy editor's buffer path drop the trailing newline?"
  rpm -q qubes-desktop-linux-manager qubes-core-qrexec gtksourceview4
  echo "## script:"; cat $D/triage-10354-buf.py
  echo "## output (run as root on the session display):"
  DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority timeout 60 python3 $D/triage-10354-buf.py 2>&1 | grep -v Gtk-WARNING
} > $D/triage-10354.log 2>&1
cat $D/triage-10354.log
