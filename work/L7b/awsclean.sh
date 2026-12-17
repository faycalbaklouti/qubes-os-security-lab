#!/bin/bash
L=/srv/qubes-lab/runs/completion-20261212/L7b
cd $L/whonix && rm -rf WhonixInstaller-base.exe WhonixInstaller-pr5.exe deps/Whonix-LXQt-<public-ip>.exe deps/res deps/whonix.ova deps/VirtualBox-Win.exe deps/VC_redist.x64.exe deps/WhonixStarterInstaller.msi b-base b-pr5 src venv vm s*.png
rm -f $L/xfer/k $L/xfer/k.pub $L/xfer/kh
du -sh $L; df -h /srv | tail -1
