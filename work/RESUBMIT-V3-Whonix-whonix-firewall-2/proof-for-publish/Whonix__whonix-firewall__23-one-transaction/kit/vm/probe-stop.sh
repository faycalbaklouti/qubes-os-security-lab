#!/bin/bash
# usage: probe-stop.sh TRIAL
touch /run/kit/out/stop-$1
for i in 1 2 3 4 5 6 7 8 9 10; do [ -s /run/kit/out/probe-$1.json ] && break; sleep 0.5; done
cat /run/kit/out/probe-$1.json; echo
