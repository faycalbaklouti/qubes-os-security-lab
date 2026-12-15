#!/bin/bash
# runs as user in the Fedora client: 30 clones of big, then a summary of ~/log
S=$1; T=${2:-15}; export PATH=/home/user/bin:$PATH
rm -rf ~/lp ~/log ~/log2; mkdir ~/lp; cd ~/lp
ok=0; for i in $(seq 1 30); do timeout -k 5 $T git clone -q "ext::git-qrexec $S 3 big" b$i && git -C b$i fsck --no-progress >/dev/null 2>&1 && ok=$((ok+1)); rm -rf b$i; done
echo "30 clones of big (timeout ${T}s each): $ok succeeded (git fsck clean)"
echo "~/log after the loop: $(wc -l < ~/log) lines, $(wc -c < ~/log) bytes, $(grep -ac '^git-upload-pack 3 big$' ~/log) of them the request line 'git-upload-pack 3 big'"
