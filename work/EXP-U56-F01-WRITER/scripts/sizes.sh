#!/bin/bash
R=/srv/qubes-lab/runs/completion-20261212
cd $R
du -sh EXP-U56/finding-01/proof-held EXP-U56/finding-01/poc EXP-U56/finding-01/poc/bochs/runs EXP-U56/finding-01/poc/bochs/runs-sweep EXP-U56/finding-01/poc/images EXP-U56/finding-01/arms EXP-U56-ver/logs EXP-U56-ver/logs/bochs-runs/runs EXP-U56-ver/logs/build/xtf 2>&1
find EXP-U56/finding-01/proof-held -type f | xargs ls -la | awk '{print $5, $9}' | sort -k2 | head -120
echo ==; find EXP-U56-ver/logs -maxdepth 2 -type f | xargs ls -la | awk '{print $5, $9}'
echo ==; ls -la EXP-U56-ver/logs/bochs-runs/runs/dom0v2-4.22.0-stock-fred1 EXP-U56-ver/logs/bochs-runs/runs/xdom-4.22.0-stock-fred1 EXP-U56-ver/logs/bochs-runs/runs/4.22.0-stock-test-pv64-pv-ldt-return-fred1
echo ==; ls -la EXP-U56/notes/ EXP-U56/finding-01/poc/bochs/runs | head -60
echo ==; ls -la EXP-U56-ver/logs/build/xtf/tests EXP-U56/finding-01/poc/xdom/tests 2>&1 | head -40
df -h /srv | tail -1
