#!/usr/bin/env bash
LD=/srv/qubes-lab/runs/completion-20261212/EXP-U33-F01-FABLE
timeout 20 ssh -i "$LD/buildvm/win-build.key" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=yes -o LogLevel=ERROR -o ConnectTimeout=8 -p 22436 user@127.0.0.1 'cmd /c ver' 2>/dev/null | tr -d '\r' | grep -q 'Microsoft Windows' && echo BUILDVM_SSH_OK || echo BUILDVM_SSH_NOT_YET
