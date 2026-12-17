
cd /srv/qubes-lab/tracker
ls advisories/retracted/ | grep -i -E '19|gui' | head
f=$(ls advisories/retracted/ | grep -i 'RETRACTED-19' | head -1); echo "#### $f"; head -c 7000 "advisories/retracted/$f"
echo; echo "#### lanes revisiting limited sys-gui + devices"
cd /srv/qubes-lab/runs/completion-20261212; grep -rliE 'admin-global-permissions.{0,200}(device|pci\.Attach|pci\.Assign)|(pci\.Attach|pci\.Assign|device.{0,20}Attach).{0,200}(\bro\b mode|limited sys-gui|admin-local-rwx)' --include='*.md' . 2>/dev/null | grep -v ENTRY-ADMINAPI | head -20
echo "#### tracker advisories mentioning limited GUI domain"; grep -rliE 'limited (gui|sys-gui)|admin-global-permissions' /srv/qubes-lab/tracker/advisories | head
