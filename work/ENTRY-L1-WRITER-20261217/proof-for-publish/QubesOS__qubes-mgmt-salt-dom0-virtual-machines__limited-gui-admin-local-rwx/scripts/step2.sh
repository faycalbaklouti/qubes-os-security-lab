qvm-create --class AppVM --template fedora-44-xfce --label black --prop netvm= --prop guivm= --prop memory=600 --prop maxmem=0 --prop qrexec_timeout=300 e2e-l1w-gui
qvm-create --class AppVM --template fedora-44-xfce --label blue --prop netvm= --prop guivm=e2e-l1w-gui e2e-l1w-work
qvm-start e2e-l1w-gui
