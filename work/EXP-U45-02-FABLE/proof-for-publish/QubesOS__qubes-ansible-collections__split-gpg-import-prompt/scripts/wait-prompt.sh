. /root/proof/scripts/lib.sh
for i in $(seq 1 120); do
  id=$(xdo search --onlyvisible --name 'Operation execution' 2>/dev/null | head -1)
  if [ -n "$id" ]; then
    echo "PROMPT window=$id after ${i} s: $(xdo getwindowname "$id")"
    xdo getwindowgeometry "$id"
    exit 0
  fi
  sleep 1
done
echo "NO PROMPT after 120 s; visible window names:"
xdo search --onlyvisible --name . 2>/dev/null | while read -r w; do xdo getwindowname "$w"; done | sort -u | head -30
exit 1
