#!/bin/sh
# git-qrexec with the logging line unchanged; wc -c stands in for qrexec-client-vm
( echo svc 3 repo; exec cat)| tee -a /tmp/log > /tmp/log2 &
(echo svc 3 repo; exec cat) | wc -c
