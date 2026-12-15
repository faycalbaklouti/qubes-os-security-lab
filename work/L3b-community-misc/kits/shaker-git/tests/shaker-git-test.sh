#!/bin/bash
# End-to-end test of shaker's sys-git qrexec service with real git (Debian 12 container).
# Usage (inside container): bash shaker-git-test.sh /path/to/qubes.Git
# The qrexec hop is a stand-in that applies the README's per-repo policy:
#   qubes.Git +public client sys-git allow ; everything else denied
# and then runs the service with QREXEC_SERVICE_ARGUMENT set, like qrexec does.
set -u
SVC=$1
id user >/dev/null 2>&1 || useradd -m user
rm -rf /home/user/repos /work; mkdir -p /home/user/repos /work/bin
for r in public secret; do
  git init -q --bare /home/user/repos/$r
  git clone -q /home/user/repos/$r /work/seed-$r 2>/dev/null
  (cd /work/seed-$r && git -c user.name=t -c user.email=t@t commit -q --allow-empty -m "$r-commit" && git push -q origin HEAD:master)
done
cp "$SVC" /work/bin/qubes.Git; chmod 755 /work/bin/qubes.Git

cat > /work/bin/qrexec-client-vm <<'EOF'
#!/bin/sh
# stand-in: policy allows only qubes.Git+public to sys-git
[ "$1" = sys-git ] || exit 126
case "$2" in
  qubes.Git+public) exec env QREXEC_SERVICE_ARGUMENT=public /work/bin/qubes.Git ;;
  *) echo "policy: denied $2" >&2; exit 126 ;;
esac
EOF
# the client's git-qrexec as shipped
cat > /work/bin/git-qrexec <<'EOF'
#!/bin/sh
(echo $GIT_EXT_SERVICE $2 $3; exec cat) | qrexec-client-vm $1 qubes.Git+$3
EOF
# a compromised client: asks for the allowed argument, names another repo on stdin
cat > /work/bin/git-qrexec-evil <<'EOF'
#!/bin/sh
(echo $GIT_EXT_SERVICE $2 secret; exec cat) | qrexec-client-vm $1 qubes.Git+public
EOF
chmod 755 /work/bin/*
export PATH=/work/bin:$PATH
G="timeout 20 git -c protocol.ext.allow=always -c user.name=t -c user.email=t@t"
fail=0
check() { if [ "$2" = "$3" ]; then echo "PASS $1"; else echo "FAIL $1 (got: $2, want: $3)"; fail=1; fi; }

out=$($G clone -q "ext::git-qrexec sys-git 3 public" /work/c-public 2>&1 && git -C /work/c-public log -1 --format=%s)
check "legit clone of allowed repo 'public'" "$(echo "$out" | tail -1)" "public-commit"

out=$($G clone -q "ext::git-qrexec sys-git 3 secret" /work/c-secret 2>&1 && echo CLONED || echo REFUSED)
check "legit clone of 'secret' denied by policy" "$(echo "$out" | tail -1)" "REFUSED"

out=$($G clone -q "ext::git-qrexec-evil sys-git 3 x" /work/c-evil 2>&1 && git -C /work/c-evil log -1 --format=%s || echo REFUSED)
check "compromised client reads 'secret' through the 'public' grant" "$(echo "$out" | tail -1)" "REFUSED"

(cd /work/c-public && $G commit -q --allow-empty -m pushed && $G push -q origin HEAD:master 2>/dev/null)
check "legit push to 'public'" "$(git -C /home/user/repos/public log -1 --format=%s master)" "pushed"

if [ -d /work/c-public ]; then
  (cd /work/c-public && git remote add evil "ext::git-qrexec-evil sys-git 3 x" && $G push -q -f evil HEAD:master 2>/dev/null)
fi
check "compromised client pushes into 'secret' through the 'public' grant" "$(git -C /home/user/repos/secret log -1 --format=%s master)" "secret-commit"
echo "RESULT: $([ $fail = 0 ] && echo ALL PASS || echo SOME FAIL)"
