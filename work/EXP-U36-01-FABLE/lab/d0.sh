#!/bin/bash
set -u
CFG=/srv/e2e/u36f/vm/mux/ssh_config
case "$1" in
  run) f=$2; t=${3:-900}; n=$(basename "$f")
       timeout "$t" ssh -F $CFG dom0 "mkdir -p /root/deferred-template-test && cat > /root/deferred-template-test/$n && bash /root/deferred-template-test/$n" < "$f" ;;
  put) timeout 600 ssh -F $CFG dom0 "cat > $3" < "$2" ;;
  get) timeout 600 ssh -F $CFG dom0 "cat $2" > "$3" ;;
  *) echo "usage: d0.sh run <script> [timeout] | put <local> <remote> | get <remote> <local>"; exit 2 ;;
esac
