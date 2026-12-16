#!/bin/bash
# runs as user in the Fedora client: one clone of "small", snapshot after 5 s
S=$1
export PATH=/home/user/bin:$PATH
cd ~ && rm -rf ~/an && mkdir ~/an && cd ~/an
echo "\$ git clone 'ext::git-qrexec $S 3 small' small   (in background, snapshot after 5 s)"
git clone "ext::git-qrexec $S 3 small" small > /tmp/an.out 2>&1 &
sleep 5
echo "\$ ps -u user -o pid,ppid,stat,args --forest | grep -E 'git|qrexec|cat|tee' | grep -v grep"
ps -u user -o pid,ppid,stat,args --forest | grep -E 'git|qrexec|cat|tee' | grep -vE 'grep|anatomy'
echo "\$ cat ~/log2     # what the logging pipeline read from git's stdin"
cat ~/log2; echo
echo "\$ ls small 2>&1"; ls small 2>&1
if kill -0 $! 2>/dev/null; then echo "clone still running after 5 s: killing it"; pkill -u user -f '^git '; pkill -u user -f qrexec-client-vm; pkill -u user -x cat; pkill -u user -x tee; else wait $!; echo "clone exited rc=$?"; fi
cat /tmp/an.out
