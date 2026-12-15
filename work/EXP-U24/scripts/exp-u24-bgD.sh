#!/bin/bash
set -u
cd /srv/exp-u24
[ -d vulns ] || git clone -q --depth 1 https://git.kernel.org/pub/scm/linux/security/vulns.git vulns
echo "clone rc=$?"
cd vulns && git log -1 --format='%h %cd %s' --date=iso && ls && du -sh .
echo DONE-D
