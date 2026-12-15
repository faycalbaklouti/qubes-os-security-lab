#!/bin/bash
cd /root/e2e/L4
while ! grep -q "p3b end" pipeline-p3b.log 2>/dev/null; do sleep 60; done
./s706fast.sh > logs/s706fast.log 2>&1
echo "p3c end $(date -u +%FT%TZ)"
