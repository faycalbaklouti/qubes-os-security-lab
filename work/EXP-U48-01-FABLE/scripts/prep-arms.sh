#!/bin/bash
# aws2 side: build the code arms (dom0 src and VM scripts) and the genuine LVFS files for the e2e bundle.
set -euo pipefail
F=/srv/lanes/SG-EXP-U48-01/work/fwupd
E=/srv/lanes/SG-EXP-U48-01/work/e2e
rm -rf "$E"; mkdir -p "$E/arms" "$E/lvfs"
cd "$F"
BR=qubes-metadata-signature
FIX=$(git rev-parse "$BR~1")
echo "main=$(git rev-parse origin/main) branch=$(git rev-parse $BR) fix=$FIX tag 2.1.10=$(git rev-parse '2.1.10^{commit}')"

export_arm() { # name, tree dir holding contrib/qubes
  local d="$E/arms/$1"
  mkdir -p "$d/src" "$d/vm"
  cp "$2"/contrib/qubes/src/*.py "$d/src/"
  cp "$2"/contrib/qubes/src/vms/*.py "$d/vm/"
  chmod 0775 "$d"/vm/*.py
}
W=$(mktemp -d)
git worktree add -q --detach "$W/v2110" 2.1.10
git worktree add -q --detach "$W/main" origin/main
git worktree add -q --detach "$W/patched" "$BR"
git worktree add -q --detach "$W/reverted" "$BR"
git -C "$W/reverted" revert -n "$FIX" >/dev/null
for a in v2110 main patched reverted; do export_arm "$a" "$W/$a"; done
for a in v2110 main patched reverted; do git worktree remove --force "$W/$a"; done
rmdir "$W"

# main cannot download at all without the missing wait in _check_updatevm(); add it identically to every main-based arm
for a in main patched reverted; do
  python3 - "$E/arms/$a/src/qubes_fwupd_update.py" <<'PY'
import sys
path = sys.argv[1]
text = open(path).read()
old = "            cmd_xl_list, stdout=subprocess.PIPE, stderr=subprocess.PIPE\n        )\n        return p.returncode == 0\n"
new = "            cmd_xl_list, stdout=subprocess.PIPE, stderr=subprocess.PIPE\n        )\n        p.communicate()\n        return p.returncode == 0\n"
assert text.count(old) == 1, path
open(path, "w").write(text.replace(old, new))
PY
done
diff -u <(git show origin/main:contrib/qubes/src/qubes_fwupd_update.py) "$E/arms/main/src/qubes_fwupd_update.py" > "$E/check-updatevm-wait.diff" || true
cd "$E/arms"
for a in v2110 main patched reverted; do echo "arm $a: $(cd $a && sha256sum src/*.py vm/*.py | sha256sum | cut -c1-16) (fwupd_receive_updates.py $(sha256sum $a/src/fwupd_receive_updates.py | cut -c1-16))"; done

# genuine LVFS files, as fwupd.org and cdn.fwupd.org serve them today
cd "$E/lvfs"
cp /srv/lanes/SG-EXP-U48-01/work/lvfs/firmware.xml.xz.jcat /srv/lanes/SG-EXP-U48-01/work/lvfs/firmware-*-stable.xml.xz .
cp firmware-*-stable.xml.xz firmware.xml.xz
curl -fsSL -o firmware.xml.zst.jcat https://cdn.fwupd.org/downloads/firmware.xml.zst.jcat
ZID=$(python3 -c "import zlib,json; d=zlib.decompressobj(31); j=json.loads(d.decompress(open('firmware.xml.zst.jcat','rb').read())); print(j['Items'][0]['Id'])")
curl -fsSL -o "$ZID" "https://cdn.fwupd.org/downloads/$ZID"
cp "$ZID" firmware.xml.zst
date -u +%FT%TZ > fetched.at
sha256sum * | tee SHA256SUMS
