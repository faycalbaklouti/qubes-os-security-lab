cd /fuzz/random-disagree && ls | head -400 | while read f; do
  c=$(/fuzz/shipped/usr/bin/rpmcanon --allow-old-pkgs --dbpath=/fuzz/keydb -- "$f" /tmp/o.rpm 2>&1 >/dev/null && echo ACCEPT || true)
  k=$(LC_ALL=C rpmkeys --dbpath /fuzz/keydb -K --define='_pkgverify_level all' --define='_pkgverify_flags 0x0' -- "$f" 2>&1 | sed 's/^[^:]*: //' | head -1)
  echo "canon=[${c:0:70}] keys=[${k:0:50}]"
done | sort | uniq -c | sort -rn | head -25
rm -f /tmp/o.rpm