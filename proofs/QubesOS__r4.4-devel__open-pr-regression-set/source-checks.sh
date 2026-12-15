#!/bin/bash
# Source facts behind the regression README: which source each tested file is,
# whether main changed it since, and three notes on single rows.
# Usage: source-checks.sh <directory holding the upstream clones> <main-file-sha256.txt>
# Read-only: no fetch, no checkout.
set -u
R=$1; LIST=$2
echo "date=$(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "### 1. clones: origin/main and time of the last fetch"
for r in qubes-core-admin qubes-core-admin-client qubes-core-qrexec qubes-app-linux-usb-proxy qubes-core-admin-linux qubes-core-agent-linux qubes-gui-daemon; do
  printf '%-28s origin/main=%s  last fetch %s\n' "$r" "$(git -C "$R/$r" rev-parse --short=12 origin/main)" "$(date -u -r "$R/$r/.git/FETCH_HEAD" +%FT%TZ 2>/dev/null)"
done
echo "### 2. files under test: source at the tested commit, the same with the shebang rewritten as RPM does, and changes on main since"
python3 - "$R" "$LIST" <<'PY'
import hashlib, re, subprocess, sys
root, lst = sys.argv[1], sys.argv[2]
REWRITE = [(rb"^#! ?/usr/bin/env python3\n", b"#!/usr/bin/python3\n"),
           (rb"^#!/bin/bash\n", b"#!/usr/bin/bash\n"),
           (rb"^#!/bin/sh\n", b"#!/usr/bin/sh\n")]
for line in open(lst):
    recorded, installed, src = line.split()
    repo, rest = src.split("@", 1)
    commit, path = rest.split(":", 1)
    data = subprocess.run(["git", "-C", root + "/" + repo, "show", commit + ":" + path], capture_output=True, check=True).stdout
    plain = hashlib.sha256(data).hexdigest()
    mangled = data
    for pat, rep in REWRITE:
        mangled = re.sub(pat, rep, mangled, count=1)
    changed = subprocess.run(["git", "-C", root + "/" + repo, "diff", "--quiet", commit, "origin/main", "--", path]).returncode
    print("%s@%s:%s" % (repo, commit, path))
    print("    source sha256            %s (%s the recorded value)" % (plain, "equals" if plain == recorded else "DIFFERS FROM"))
    if mangled != data:
        print("    with rewritten shebang   %s" % hashlib.sha256(mangled).hexdigest())
    print("    changed on origin/main since the tested commit: %s" % ("yes" if changed else "no"))
PY
echo "### 3. qubes-gui-daemon: head of main and the two commits the package changelog ends at"
git -C "$R/qubes-gui-daemon" log -1 --format='%h parents=%p %ad %s' --date=short origin/main
for c in fba5824 b729c6e; do
  git -C "$R/qubes-gui-daemon" merge-base --is-ancestor $c origin/main && echo "$c is in origin/main: $(git -C "$R/qubes-gui-daemon" log -1 --format='%ad %s' --date=short $c)"
done
echo "### 4. qubes-core-agent-linux#712: archlinux/PKGBUILD-keyring.install on origin/main $(git -C "$R/qubes-core-agent-linux" rev-parse --short=12 origin/main)"
git -C "$R/qubes-core-agent-linux" show origin/main:archlinux/PKGBUILD-keyring.install
echo "### 5. options of qvm-backup-restore on qubes-core-admin-client origin/main $(git -C "$R/qubes-core-admin-client" rev-parse --short=12 origin/main)"
git -C "$R/qubes-core-admin-client" show origin/main:qubesadmin/tools/qvm_backup_restore.py \
  | grep -o -E 'add_argument\((["'"'"'][^,)]+,? ?)+' | sed 's/add_argument(//'
echo "occurrences of --yes: $(git -C "$R/qubes-core-admin-client" show origin/main:qubesadmin/tools/qvm_backup_restore.py | grep -c -e '--yes')"
echo "### 6. network/vif-route-qubes in qubes-core-agent-linux: release4.3 $(git -C "$R/qubes-core-agent-linux" rev-parse --short=12 origin/release4.3) against main $(git -C "$R/qubes-core-agent-linux" rev-parse --short=12 origin/main)"
echo "lines that differ: $(git -C "$R/qubes-core-agent-linux" diff origin/release4.3 origin/main -- network/vif-route-qubes | wc -l)"
echo "commit that added the qubes-nat-accel table:"
git -C "$R/qubes-core-agent-linux" log --reverse --format='%h %ad %s' --date=short -S'qubes-nat-accel' origin/main -- network/vif-route-qubes | head -1
