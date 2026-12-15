
cd /srv/qubes-lab
for t in "admin-global-permissions" "50-config-input" "nostrictreset" "no-strict-reset" "writeFiltering" "pci_strictreset"; do
  echo "##### $t (tracker advisories/docs/proofs)"; grep -rlF -- "$t" tracker/advisories tracker/docs tracker/proofs 2>/dev/null | head -12
done
echo "##### lines: admin-global-permissions"; grep -rhF "admin-global-permissions" tracker/advisories tracker/docs tracker/proofs 2>/dev/null | cut -c1-240 | head -8
echo "##### lines: 50-config-input + highstate"; grep -rlF "50-config-input" tracker/advisories tracker/docs tracker/proofs 2>/dev/null | xargs grep -l -i "highstate" 2>/dev/null | head
echo "##### lines: nostrictreset"; grep -rhF "nostrictreset" tracker/advisories tracker/docs tracker/proofs 2>/dev/null | cut -c1-240 | head -8
echo "##### runs: pci_strictreset / strict reset False"; grep -rlE "no-strict-reset.{0,20}(False|false)|pci_strictreset" runs/completion-20261212 --include=*.md 2>/dev/null | grep -v EXP-U51 | head
