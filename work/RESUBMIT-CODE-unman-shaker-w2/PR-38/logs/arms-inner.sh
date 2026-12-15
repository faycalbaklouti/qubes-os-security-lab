set -u
mkdir -p /home/user
printf '#!/bin/sh\nexec wc -c\n' > /usr/local/bin/qrexec-client-vm; chmod +x /usr/local/bin/qrexec-client-vm
export GIT_EXT_SERVICE=git-upload-pack
req="git-upload-pack 3 repo"
seq 1 20000 > /tmp/in.txt
want=$( (echo "$req"; cat /tmp/in.txt) | wc -c)
echo "image: $(. /etc/os-release; echo $PRETTY_NAME); /bin/sh -> $(readlink -f /bin/sh); bash $(bash -c 'echo $BASH_VERSION')"
echo "each run should forward $want bytes to qrexec-client-vm and leave only the line '$req' in ~/log2"
for shell in $SHELLS; do
  for v in main pr reverted; do
    rm -f /home/user/log /home/user/log2
    ok=0; logok=0; short=""
    for i in $(seq 1 20); do
      # stdout goes to a file; stderr is a pipe that the background logging job inherits, so this returns only after that job has exited
      $( ( $shell /v/git-qrexec.$v sys-git 3 repo < /tmp/in.txt > /tmp/fwd.out ) 2>&1 )
      got=$(cat /tmp/fwd.out)
      if [ "$got" = "$want" ]; then ok=$((ok+1)); else short="$short $got"; fi
      [ "$(cat /home/user/log2)" = "$req" ] && logok=$((logok+1))
    done
    echo "$shell git-qrexec.$v: forwarded every byte in $ok of 20 runs; ~/log2 held only the request line after $logok of 20; ~/log has $(wc -l < /home/user/log) lines, $(grep -cx "$req" /home/user/log) of them the request line${short:+; short runs forwarded:$short}"
  done
done
