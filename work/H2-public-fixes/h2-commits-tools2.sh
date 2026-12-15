set -e
L=/srv/qubes-lab/runs/completion-20261212/H2-public-fixes
cd $L/xen
FX=$(git log -1 --format='%h ("%s")' --abbrev=12 a40e753fa1)
FV=$(git log -1 --format='%h ("%s")' --abbrev=12 14fe3ace50)
git checkout -q h2/qmp
sed -i "s/^Fixes: .*/Fixes: $FX/" $L/msg-qmp.txt
git commit -q --amend --author="faycalbaklouti <uugzozefng@proton.me>" -F $L/msg-qmp.txt
git log -1 --format='%h %s%n%b' | tail -2
git checkout -q h2/vchan
cat > $L/msg-vchan.txt <<EOF
tools/vchan-socket-proxy: don't shrink the input buffer on EAGAIN

The socket is non-blocking, and data_loop() tolerates read() failing
with EAGAIN, but then adds the -1 it returned to insiz.  insiz goes
negative (or loses the last byte read), and the next vchan_wr() passes
it to libxenvchan_write() as a huge size_t and to memmove().

Only account for data that was actually read.  Likewise only print it
in verbose mode when there is some.

Fixes: $FV
EOF
git commit -q -a --author="faycalbaklouti <uugzozefng@proton.me>" -F $L/msg-vchan.txt
git log -1 --format='%h %s%n%b' | tail -2
