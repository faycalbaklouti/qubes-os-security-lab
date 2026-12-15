#!/bin/bash
# pull.sh: copy the Whonix proof folder from aws4 to the lane dir on the main host (temporary key)
X=/srv/qubes-lab/runs/completion-20261212/L7b/xfer
P=/srv/qubes-lab/runs/completion-20261212/L7b/proof/Whonix__Whonix-Installer__5
mkdir -p $P
rsync -a -e "ssh -i $X/k -o BatchMode=yes -o UserKnownHostsFile=$X/kh" ubuntu@<host-ip>:/srv/qubes-lab/runs/completion-20261212/L7b/whonix/proof/ $P/
ls $P
