#!/bin/bash
# shotd.sh: capture service for lane EXP-U14-ver. A driver in dom0 writes a name into
# /home/user/exp-u14-ver-shots/REQ; this takes a full-screen QMP screendump of the lab
# under that name and removes REQ, which lets the driver continue.
DIR=/srv/e2e/exp-u14-ver-1
$DIR/d0 'R=/home/user/exp-u14-ver-shots/REQ; while :; do if [ -s $R ]; then cat $R; echo; while [ -e $R ]; do sleep 0.1; done; fi; sleep 0.2; done' | while read -r name; do
  [ -n "$name" ] || continue
  $DIR/shot.sh "$name" >> $DIR/work/shotd.log 2>&1
  $DIR/d0 "rm -f /home/user/exp-u14-ver-shots/REQ"
done
