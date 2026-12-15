#!/bin/bash
# usage: detach.sh <log name> <script in /root/e2e/w2d> [args]
# Starts a lab script fully detached, so the ssh session that started it can
# end; its output goes to logs/<log name>.nohup.
n=$1
shift
cd /root/e2e/w2d
(setsid nohup bash "$@" < /dev/null > logs/$n.nohup 2>&1 &)
sleep 1
echo "started $*"
