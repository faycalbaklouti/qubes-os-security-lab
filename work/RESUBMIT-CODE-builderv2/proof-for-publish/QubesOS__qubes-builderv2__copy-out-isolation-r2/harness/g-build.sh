. ~/g-lib.sh
tree ${TREES:-fixed}
rm -rf ~/art
echo "\$ ./qb --builder-conf ~/builder.yml -c app-linux-img-converter -d vm-fc44 package fetch init-cache prep build"
timeout 5400 ./qb --builder-conf ~/builder.yml -c app-linux-img-converter -d vm-fc44 package fetch init-cache prep build > ~/build.log 2>&1
echo "exit=$?"
grep -E 'Using executor|ERROR|Failed' ~/build.log | head -20
tail -5 ~/build.log
echo "built: $(find ~/art/components -name '*.rpm' -printf '%f ' 2>/dev/null)"
echo "staging dirs left in artifacts: $(find ~/art -name '.copy-out-*' | wc -l)"
