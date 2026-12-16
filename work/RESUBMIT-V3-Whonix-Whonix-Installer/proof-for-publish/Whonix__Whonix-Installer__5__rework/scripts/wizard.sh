#!/bin/bash
# wizard.sh <tag>: click through the Whonix installer like a user (Full Installation, keep Hyper-V setting, Execute),
# with a full-framebuffer screenshot after each step
T=$1; W=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-Whonix-Whonix-Installer/e2e; cd $W
d() { WAIT=${WAIT:-3} bash wdo.sh $T "$@"; }
sleep 20
d w01 drag 540 241 540 12
sleep 10
d w01b drag 540 241 540 12
d w02 click 258 658
d w03 click 700 708
d w04 click 700 708
d w05 drag 842 370 842 690
d w06 click 257 449
WAIT=5 d w07 click 700 708
WAIT=20 d w08 click 257 405
