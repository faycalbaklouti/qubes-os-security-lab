. /root/proof/scripts/lib.sh
key=$1
id=$(xdo search --onlyvisible --name 'Operation execution' 2>/dev/null | head -1)
[ -n "$id" ] || { echo "NO PROMPT"; exit 1; }
xdo windowactivate --sync "$id"
sleep 2
echo "pressing $key in the prompt window at $(date -u +%FT%TZ)"
xdo key --clearmodifiers "$key"
sleep 2
if xdo search --onlyvisible --name 'Operation execution' >/dev/null 2>&1; then echo "prompt still open"; else echo "prompt closed"; fi
