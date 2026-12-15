set -e
cd /out
mkdir -p all; dnf -q download --resolve --alldeps --arch x86_64 --arch noarch --destdir all scrot xwininfo >/dev/null 2>&1 || true
LC_ALL=C sort -u dom0-pkgs.txt > d.txt
for f in all/*.rpm; do n=$(rpm -qp --qf "%{NAME}" $f 2>/dev/null); grep -qx "$n" d.txt || { echo $n; cp $f .; }; done
