echo "  second Qubes OS, dom0 policy daemon:"
journalctl --since "-60min" --no-pager -o cat | awk -v m="ADV20 CASE G3-two-systems-filecopy-baseline BEGIN" 'index($0, m) {buf = ""; f = 1; next} f {buf = buf $0 "\n"} END {printf "%s", buf}' | grep -E '^qrexec: (test\.|qubes\.Filecopy)' | sed 's/^/    /'
echo "  where the file landed (second Qubes OS):"
for q in air-vault air-drop; do echo "    [$q]\$ find /home/user/QubesIncoming -type f"; qvm-run -q -p --no-gui $q 'find /home/user/QubesIncoming -type f 2>/dev/null | sed "s/^/      /"; true' < /dev/null; done
