#!/bin/sh
# runs inside the container; /m is this directory
echo "== $(. /etc/os-release; echo $PRETTY_NAME); /bin/sh -> $(readlink -f /bin/sh); $(bash --version | head -1)"
expect=$(( $(seq 1 20000 | wc -c) + $(echo git-upload-pack 3 repo | wc -c) ))
shells="/bin/sh bash"; shells="$shells bash_posix"; command -v dash >/dev/null && shells="$shells dash"
for v in stock fixed; do
 for shell in $shells; do
  sh_cmd=$shell; [ $shell = bash_posix ] && sh_cmd="bash --posix"
  ok=0; res=""
  for i in $(seq 1 20); do
    rm -f /tmp/log /tmp/log2
    n=$(seq 1 20000 | timeout 10 $sh_cmd /m/t-$v.sh e2e 3 repo); res="$res $n"
    [ "$n" = "$expect" ] && ok=$((ok+1))
  done
  sleep 0.2
  echo "$v | $sh_cmd | $ok/20 runs got all $expect bytes | log after last run: $(head -c 60 /tmp/log | tr "\n" "|") | bytes:$res"
 done
done
