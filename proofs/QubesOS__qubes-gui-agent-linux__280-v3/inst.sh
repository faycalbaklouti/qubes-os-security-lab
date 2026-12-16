touch /root/arm-start
L=""
if command -v rpm >/dev/null && ls *.rpm >/dev/null 2>&1; then
  for f in *.rpm; do case $f in *debuginfo*|*debugsource*) continue;; esac
    rpm -q "$(rpm -qp --qf %{NAME} $f)" >/dev/null 2>&1 && L="$L $f"; done
  rpm -Uvh --oldpackage --replacepkgs $L 2>&1 | tail -1
else
  for f in *.deb; do case $f in *dbgsym*) continue;; esac
    dpkg -s "$(dpkg-deb -f $f Package)" >/dev/null 2>&1 && L="$L $f"; done
  dpkg -i $L 2>&1 | grep -E "^(Setting up|dpkg: error)" | sed "s/^/  /"
fi
systemctl restart qubes-gui-agent; sleep 5; echo "  qubes-gui-agent $(systemctl is-active qubes-gui-agent)"
