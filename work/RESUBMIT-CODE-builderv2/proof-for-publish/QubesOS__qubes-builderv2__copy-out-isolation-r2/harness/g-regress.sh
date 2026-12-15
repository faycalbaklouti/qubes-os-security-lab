. ~/g-lib.sh
for t in ${TREES:-stock fixed}; do
    tree $t
    python3 ~/regress.py $t 2>&1
done
