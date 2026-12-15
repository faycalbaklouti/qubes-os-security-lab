#!/bin/bash
. /root/recheck/u57lib.sh
cd "$D"
for q in "$A" "$B"; do
    for f in "$@"; do
        qvm-run -p "$q" "cat > /home/user/$f && chmod +x /home/user/$f" < "$f"
    done
    qvm-run -p "$q" "cd /home/user && sha256sum $*"
done
