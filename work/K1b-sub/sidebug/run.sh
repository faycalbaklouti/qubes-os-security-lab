sh_name=$(readlink -f /bin/sh); echo "== $(. /etc/os-release; echo $PRETTY_NAME); /bin/sh -> $sh_name; $(bash --version | head -1)"
for shell in "/bin/sh" "bash" "bash --posix"; do
  res=""; for i in $(seq 1 10); do res="$res $(seq 1 20000 | timeout 10 $shell /t.sh)"; done
  echo "$shell: foreground bytes per run:$res (expected $(( $(seq 1 20000 | wc -c) + 11 )))"
done
