#!/bin/bash
# Which git hooks fire during get-and-verify-source's "update existing checkout" path?
set -e
W=$(mktemp -d /srv/qubes-lab/runs/completion-20261212/EXP-U13-ver/hooktest.XXXX)
U=https://github.com/QubesOS/qubes-app-linux-img-converter
cd "$W"
git clone -q $U z
cd z
git --version
for h in reference-transaction post-merge post-checkout pre-auto-gc post-rewrite; do
  printf '#!/bin/sh\necho %s >> %s/fired\n' "$h" "$W" > .git/hooks/$h
  chmod +x .git/hooks/$h
done
upd() {
  git fetch --recurse-submodules=no -q --tags -- $U main
  rev=$(git rev-parse -q --verify 'FETCH_HEAD^{commit}')
  git -c merge.verifySignatures=no merge --ff-only --commit -q "$rev"
  if [ -f .git/refs/remotes/origin/main ]; then git update-ref -- refs/remotes/origin/main "$rev"; fi
}
upd
echo "--- fired (already up to date):"; sort -u "$W/fired" 2>/dev/null || echo none
rm -f "$W/fired"
git reset -q --hard HEAD~3
rm -f "$W/fired"
upd
echo "--- fired (behind upstream):"; sort -u "$W/fired" 2>/dev/null || echo none
rm -rf "$W"
