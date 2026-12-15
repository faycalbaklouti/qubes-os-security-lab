#!/bin/bash
# shotd.sh (runs on the build host): a driver in lab2's dom0 writes a name into /home/user/rcmw2-shots/REQ; this takes a
# full-screen QMP screendump of lab2's display on the lab's host under that name and removes REQ.
OUT=/srv/e2e/runs/RESUBMIT-CODE-manager-w2/shots
ssh -o BatchMode=yes lab-host "mkdir -p $OUT"
ssh -o BatchMode=yes lab-dom0 'R=/home/user/rcmw2-shots/REQ; while :; do if [ -s $R ]; then cat $R; echo; while [ -e $R ]; do sleep 0.1; done; fi; sleep 0.2; done' | while read -r name; do
  case "$name" in *[!A-Za-z0-9._-]*|"") continue ;; esac
  ssh -o BatchMode=yes lab-host "python3 /srv/e2e/scripts/qmp.py lab2 cmd '{\"execute\":\"screendump\",\"arguments\":{\"filename\":\"$OUT/$name.png\",\"format\":\"png\"}}' >/dev/null && echo \"\$(date -u +%FT%TZ) $name \$(stat -c %s $OUT/$name.png)\" >> $OUT/index.txt"
  ssh -o BatchMode=yes lab-dom0 "rm -f /home/user/rcmw2-shots/REQ"
  echo "$(date -u +%FT%TZ) shot $name"
done
