#!/bin/bash
# wkill.sh: stop installer processes left over from a run
bash /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-Whonix-Whonix-Installer/e2e/wq.sh "taskkill /f /im WhonixInstaller-base.exe & taskkill /f /im WhonixInstaller-pr5.exe" 2>&1
