
cd /srv/qubes-lab/tracker/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions
grep -nE 'device\.(pci|block)\.(Assign|Attach|Set\.assignment)|vm\.property\.Set |vm\.Start ' decisions-fix/decisions-unset.txt | head -30
git -C /srv/qubes-lab/tracker log -1 --format='%h %ad' -- proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/decisions-fix/decisions-unset.txt
sed -n '150,160p' README.md
