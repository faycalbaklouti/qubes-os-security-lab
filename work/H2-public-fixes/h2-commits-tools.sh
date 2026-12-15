set -e
L=/srv/qubes-lab/runs/completion-20261212/H2-public-fixes
cd $L/xen
grep -q ALLDONE $L/h2-build-all.out || { echo "builds still running"; exit 1; }
git checkout -q -B h2/qmp fd1959f8f6f5
python3 $L/h2-qmp-fix.py
cat > $L/msg-qmp.txt <<'EOF'
tools/libxl: reject QMP replies to commands not yet sent

libxl__ev_qmp only expects a reply once the command it belongs to has
been written to the socket.  It checks the id of a reply, but not
whether the command with that id has actually gone out:

- A reply to qmp_capabilities that arrives together with the greeting,
  before the POLLOUT handler has sent the command, moves the state to
  waiting_reply while ev->tx_buf is still set.  The next POLLOUT then
  trips assert(!ev->tx_buf) in qmp_ev_callback_writable(), aborting the
  process (xl or the libxl user).

- In waiting_reply, a second reply carrying the id of the previous
  command is taken as the reply to the caller's command, although that
  command (ev->msg) has not been sent yet, and the callback is invoked
  with that data.

QEMU never does either of these, but the QMP peer is the device model,
and in the stub domain case it runs in another domain.  Treat such a
reply as a protocol error, like a reply with a wrong id.

Fixes: a40e753fa1d1 ("libxl_qmp: Implementation of libxl__ev_qmp_*")
EOF
git commit -q -a --author="faycalbaklouti <uugzozefng@proton.me>" -F $L/msg-qmp.txt
git log -1 --format='%h %s'
git log -1 --format='%h ("%s")' --abbrev=12 a40e753fa1
git checkout -q -B h2/vchan fd1959f8f6f5
python3 - <<'PY'
p="tools/vchan/vchan-socket-proxy.c"
s=open(p).read()
old1="""            if (verbose)
                fprintf(stderr, "from-unix: %.*s\\n", ret, inbuf + insiz);"""
new1="""            if (verbose && ret > 0)
                fprintf(stderr, "from-unix: %.*s\\n", ret, inbuf + insiz);"""
old2="""            if (ret)
                insiz += ret;"""
new2="""            if (ret > 0)
                insiz += ret;"""
assert s.count(old1)==1 and s.count(old2)==1
s=s.replace(old1,new1).replace(old2,new2)
open(p,"w").write(s)
PY
git diff --stat
git log --format='%h %ad %s' --date=short -S'insiz += ret' -- tools/vchan/vchan-socket-proxy.c tools/libvchan/vchan-socket-proxy.c | tail -2
