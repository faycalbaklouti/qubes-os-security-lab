# runs in a qube as user: prints each line of the reproducer exactly as written, then runs it in the same shell
cd ~
while IFS= read -r line <&3; do
  printf '[%s] $ %s\n' "$(date -u +%T)" "$line"
  eval "$line" </dev/null 2>&1
  echo "(exit $?)"
done 3< /tmp/k4/repro.txt
