set -u
for d in /tmp/libFuzzerTemp.FuzzWithFork1767764.dir /tmp/libFuzzerTemp.FuzzWithFork1767765.dir /tmp/libFuzzerTemp.FuzzWithFork1767766.dir /tmp/libFuzzerTemp.FuzzWithFork1767767.dir; do
    if grep -rqs "/srv/qubes-lab/runs/EXP-U56" "$d" 2>/dev/null || [ -z "$(ls -A "$d" 2>/dev/null)" ] || grep -rqsl "EXP-U56" "$d"; then echo "mine: $d"; else echo "UNSURE: $d $(ls "$d" | head -3 | tr '\n' ' ')"; fi
done
