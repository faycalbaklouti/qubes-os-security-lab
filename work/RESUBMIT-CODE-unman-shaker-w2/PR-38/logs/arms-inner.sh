set -u
mkdir -p /home/user
printf '#!/bin/sh\nexec wc -c\n' > /usr/local/bin/qrexec-client-vm; chmod +x /usr/local/bin/qrexec-client-vm
seq 1 20000 > /tmp/in.txt
want=$( (echo 3 repo; cat /tmp/in.txt) | wc -c)
echo "image: $(. /etc/os-release; echo $PRETTY_NAME); /bin/sh -> $(readlink -f /bin/sh); bash $(bash -c 'echo $BASH_VERSION'); every run should hand qrexec-client-vm $want bytes"
for shell in $SHELLS; do
  for v in main pr reverted; do
    ok=0; short=""
    for i in $(seq 1 20); do
      got=$($shell /v/git-qrexec.$v sys-git 3 repo < /tmp/in.txt)
      if [ "$got" = "$want" ]; then ok=$((ok+1)); else short="$short $got"; fi
    done
    echo "$shell git-qrexec.$v: $ok of 20 runs got every byte${short:+; short runs got:$short}"
  done
done
