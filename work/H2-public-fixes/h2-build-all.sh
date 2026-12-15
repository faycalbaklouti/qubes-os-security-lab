cd /srv/qubes-lab/runs/completion-20261212/H2-public-fixes
rm -f logs/build-*-x86_64-*.log logs/build-driver*.log
for a in "base fd1959f8f6f5" "stack h2/stack" "mtrr h2/mtrr" "vtd1 h2/vtd~1" "vtd2 h2/vtd" "hypfs h2/hypfs"; do
  for d in n y; do
    bash h2-build-one.sh $a $d
  done
done
echo ALLDONE
