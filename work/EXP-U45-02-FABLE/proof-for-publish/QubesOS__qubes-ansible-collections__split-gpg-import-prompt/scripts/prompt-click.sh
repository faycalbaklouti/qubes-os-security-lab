. /root/proof/scripts/lib.sh
x=$1; y=$2
echo "click at $x,$y at $(date -u +%FT%TZ)"
xdo mousemove "$x" "$y"
sleep 0.5
xdo click 1
sleep 2
if xdo search --onlyvisible --name 'Operation execution' >/dev/null 2>&1; then echo "prompt still open"; else echo "prompt closed"; fi
