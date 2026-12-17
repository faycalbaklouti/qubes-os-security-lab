cd /fuzz/serve
find . -type f -name '*.rpm' | sort | while read -r f; do
    printf '%s %s: ' "$(stat -c %s "$f")" "$f"
    rpmkeys --dbpath=/fuzz/keydb -K --define='_pkgverify_level all' "$f" 2>&1 | sed 's/^[^:]*: //' | tr '\n' ' '
    echo
done > CHECKS.txt
find . -type f -name '*.rpm' | sort | xargs sha256sum > SHA256SUMS
cat CHECKS.txt; wc -l SHA256SUMS; du -sh .
