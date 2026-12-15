
cd /srv/qubes-lab
for t in "password-hash" "admin-global-permissions" "50-config-input" "arkenfox" "autoconfig" "how-to-use-usb-devices" "volume-backup-revert" "qvm-volume revert" "managing-vm-kernels" "installing-contributed-packages" "qubes-repo-contrib"; do
  echo "##### $t"
  grep -rlF -- "$t" tracker/advisories tracker/docs tracker/proofs runs/completion-20261212 --include=*.md --include=*.json 2>/dev/null | grep -v EXP-U51 | head -8
done
echo "##### sys-gui-vnc + default_guivm (tracker)"; grep -rlF "sys-gui-vnc" tracker/advisories tracker/docs tracker/proofs 2>/dev/null | xargs grep -l "default_guivm" 2>/dev/null | head
echo "##### password-hash lines"; grep -rhF "password-hash" tracker/advisories tracker/docs 2>/dev/null | cut -c1-300 | head -6
