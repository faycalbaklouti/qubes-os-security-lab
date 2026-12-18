#!/bin/bash
cd /srv/lanes/FINDINGS-EXP-U35-A2/work/checks
echo "host: $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)" > run-env.txt
sh vmm-option-check.sh > vmm-option-check.log 2>&1; echo "vmm rc=$?" >> run-status.txt
sh map-function-origin.sh > map-function-origin.log 2>&1; echo "origin rc=$?" >> run-status.txt
sh drm-commits-since-1.3.0.sh > drm-commits-since-1.3.0.log 2>&1; echo "drm rc=$?" >> run-status.txt
sh heads-check.sh > heads-at-publication.log 2>&1; echo "heads rc=$?" >> run-status.txt
sh repo-check.sh > repo-check.log 2>&1; echo "repo rc=$?" >> run-status.txt
bash run-package-check.sh; echo "package rc=$?" >> run-status.txt
sh library-check-one-line.sh > library-check-one-line.log 2>&1; echo "library rc=$?" >> run-status.txt
echo ALL-DONE >> run-status.txt
