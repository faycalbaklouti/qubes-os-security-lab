#!/bin/bash
timeout 40 /srv/e2e/lab-u27v/d0 'cd /root/completion-20261212/EXP-U27-ver/runs/f1-s3-patched && cat endA endB && echo --- tick && cat tick.log && echo --- qdbwatch && cut -c1-200 qdbwatch.log && echo --- nftwatch && cut -c1-200 nftwatch.log && echo --- fwlistwatch && cut -c1-220 fwlistwatch.log && echo --- states && cat states-after-resume.txt' < /dev/null
