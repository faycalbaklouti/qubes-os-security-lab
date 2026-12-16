set -e
L=/srv/lanes/FINDINGS-EXP-U57; T=$L/tracker; A2=$L/src/A2/EXP-U57-11369-FABLE-A2/tracker-fix/tracker-fix.diff
P1=proofs/QubesOS__qubes-issues__11369-xen-mitigations/README.md; P2=proofs/README.md
rm -rf $L/applytest; for d in a b; do mkdir -p $L/applytest/$d/proofs/QubesOS__qubes-issues__11369-xen-mitigations; (cd $T && git show HEAD:$P1) > $L/applytest/$d/$P1; (cd $T && git show HEAD:$P2) > $L/applytest/$d/$P2; done
cd $L/applytest/a
git apply $L/docs.patch && echo "A1 docs.patch applied on HEAD copies"
git apply --include=$P2 $A2 && echo "A2 index hunk applied after docs.patch"
git apply --check $A2 2>/dev/null && echo "UNEXPECTED: full A2 still applies" || echo "full A2 no longer applies (expected)"
cd $L/applytest/b
git apply $A2 && echo "B1 full A2 applied on HEAD copies"
git apply --check $L/docs.patch 2>/dev/null && echo "UNEXPECTED: docs.patch applies on top of A2" || echo "docs.patch doesn't apply on top of full A2 (expected)"
git apply -R --include=$P1 $A2 && echo "B2 A2 page hunks reverted"
git apply $L/docs.patch && echo "B3 docs.patch applied"
cmp $L/applytest/a/$P1 $L/applytest/b/$P1 && cmp $L/applytest/a/$P2 $L/applytest/b/$P2 && echo "both orders give the same two files"
