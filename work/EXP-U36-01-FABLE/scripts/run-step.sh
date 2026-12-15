#!/bin/bash
set -u
cd /srv/e2e/u36f
name=$1; t=${2:-900}
bash d0.sh run run/$name $t > out/$name.log 2>&1
echo "STEP $name rc=$? lines=$(wc -l < out/$name.log) $(date -u +%FT%TZ)"
