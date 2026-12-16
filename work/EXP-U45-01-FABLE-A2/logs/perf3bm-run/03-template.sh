#!/bin/sh
set -eu
. /root/e2e/U45A2/env.sh
exec > "$d/logs/template.log" 2>&1
set -x
qvm-clone fedora-44-xfce "$T"
qvm-prefs "$T" netvm ''
qvm-start "$T"
qvm-copy-to-vm "$T" "$d"/deps44/*.rpm "$d"/vm44/*.rpm "$d"/xterm44/*.rpm "$d/inside-template.sh"
qvm-run -p -u root --no-gui "$T" 'sh /home/user/QubesIncoming/dom0/inside-template.sh'
qvm-shutdown --wait "$T"
