
cd /srv/qubes-lab/tracker/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions
ls; ls decisions-fix 2>/dev/null
for f in decisions-fix/decisions-unset.txt decisions-fix/decisions-ro.txt; do echo "#### $f"; head -5 $f; grep -nE 'device\.(pci|block|usb|mic)\.(Assign|Attach)|property\.Set|volume\.Import|feature\.Set|vm\.Start' $f | head -20; wc -l $f; done
echo "#### how the decisions were produced"; grep -rn -iE 'decisions-(unset|ro)|policy-decision|qrexec-policy|evaluate' README.md | head -12
