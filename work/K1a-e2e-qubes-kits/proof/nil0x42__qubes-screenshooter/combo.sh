#!/bin/bash
# one exclusive dom0 session for both GUI tests (run under flock /root/e2e/LOCK)
cd /root/e2e/K1a/ss && bash ss-run.sh > ss-run.log 2>&1; echo "ss rc=$?"
cd /root/e2e/K1a/kp && bash kp-run.sh > kp-run.log 2>&1; echo "kp rc=$?"
