set -u
name=$1
script=$2
for i in $(seq 1 300); do
  pgrep -f "proof/$script" > /dev/null || break
  sleep 1
done
echo "== personal output ($script), finished $(date -u +%FT%TZ)"
cat "/root/proof/logs/import-$name.out"
bash /root/proof/scripts/arm-check.sh "patched-$name" "$(cat "/root/proof/mark-$name")"
