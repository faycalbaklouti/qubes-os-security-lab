#!/bin/bash
# Source lines behind the initial-setup finding: the order of the setup tasks,
# what a failing command does, and the defaults of the qrexec timeout and of the
# default disposable template.
# Usage: source-checks.sh <directory holding the upstream clones>
# Read-only: no fetch, no checkout.
set -u
R=$1
A=$R/qubes-anaconda-addon
echo "date=$(date -u +%FT%TZ)"
echo "### qubes-anaconda-addon origin/main $(git -C "$A" rev-parse origin/main)"
git -C "$A" log -5 --format='%h %ad %s' --date=short origin/main
echo "### service/tasks.py: a failing command raises (lines 36-66)"
git -C "$A" show origin/main:org_qubes_os_initial_setup/service/tasks.py | sed -n '36,66p' | grep -n -E 'def run_command|ignore_failure and cmd.returncode|process_error =|raise Exception' | sed 's/^/  /'
echo "### service/tasks.py: the two tasks (lines 306-349)"
git -C "$A" show origin/main:org_qubes_os_initial_setup/service/tasks.py | sed -n '306,349p'
echo "### service/qubes.py: order in which the tasks are queued (lines 222-261)"
git -C "$A" show origin/main:org_qubes_os_initial_setup/service/qubes.py | sed -n '222,261p' | grep -n -E 'tasks.append|Task\(' | sed 's/^/  /'
C=$R/qubes-core-admin
echo "### qubes-core-admin origin/main $(git -C "$C" rev-parse --short=12 origin/main): default_qrexec_timeout"
git -C "$C" show origin/main:qubes/app.py | grep -n -A6 'default_qrexec_timeout = qubes.property'
echo "### qubes-core-admin origin/main $(git -C "$C" rev-parse --short=12 origin/main): default_dispvm"
git -C "$C" show origin/main:qubes/app.py | grep -n -A5 'default_dispvm = qubes.VMProperty'
