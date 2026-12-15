#!/bin/bash
# shotd.sh: capture service: a script in dom0 writes a name into /home/user/exp-u14-ver-shots/REQ;
# this takes a full-screen QMP screendump under that name and removes REQ.
DIR=/srv/e2e/exp-u14-ver-2
$DIR/d0 'R=/home/user/exp-u14-ver-shots/REQ; while :; do if [ -s $R ]; then cat $R; echo; while [ -e $R ]; do sleep 0.1; done; fi; sleep 0.2; done' | while read -r name; do
  [ -n "$name" ] || continue
  $DIR/shot.sh "$name" >> $DIR/work/shotd.log 2>&1
  $DIR/d0 "rm -f /home/user/exp-u14-ver-shots/REQ"
done
