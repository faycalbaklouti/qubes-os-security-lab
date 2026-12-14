#!/bin/bash
# shotd-lab2.sh (runs on lab host): a driver in lab host lab2's dom0 writes a name into /home/user/exp-u14-r2-shots/REQ;
# this takes a full-screen QMP screendump of lab2 on lab host under that name and removes REQ (lane EXP-U14-VER-R2).
OUT=/srv/e2e/runs/EXP-U14-VER-R2/shots
ssh -o BatchMode=yes nested-lab dom0 'R=/home/user/exp-u14-r2-shots/REQ; while :; do if [ -s $R ]; then cat $R; echo; while [ -e $R ]; do sleep 0.1; done; fi; sleep 0.2; done' | while read -r name; do
  case "$name" in *[!A-Za-z0-9._-]*|"") continue ;; esac
  ssh -o BatchMode=yes lab host "python3 /srv/e2e/scripts/qmp.py lab2 cmd '{\"execute\":\"screendump\",\"arguments\":{\"filename\":\"$OUT/$name.png\",\"format\":\"png\"}}' >/dev/null && echo \"\$(date -u +%FT%TZ) $name \$(stat -c %s $OUT/$name.png)\" >> $OUT/index.txt"
  ssh -o BatchMode=yes nested-lab dom0 "rm -f /home/user/exp-u14-r2-shots/REQ"
done
