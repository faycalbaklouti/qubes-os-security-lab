#!/bin/bash
cd /srv/qubes-lab/repos/qubes-core-qrexec
V=205db68abd6d89dff1bc03bce8ce0c88749b7248
echo "== policy.RegisterArgument L20-50 at v4.3.15"; git show $V:qubes-rpc-dom0/policy.RegisterArgument | cat -n | sed -n 20,50p
echo "== qrexec/policy/admin.py around 230-255 at v4.3.15"; git show $V:qrexec/policy/admin.py | cat -n | sed -n 228,256p
echo "== Makefile 60-75 at v4.3.15"; git show $V:Makefile | cat -n | sed -n 60,75p
echo "== parser validate_service_and_argument at v4.3.15"; git show $V:qrexec/policy/parser.py | grep -n -A3 -E 'def validate_service_and_argument|disallowed=' | head -30
echo "== daemon umask"; git show $V:daemon/qrexec-daemon.c | cat -n | sed -n 200,210p
