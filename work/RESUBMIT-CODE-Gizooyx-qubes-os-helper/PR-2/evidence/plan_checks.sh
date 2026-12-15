#!/bin/bash
# Scratch evidence for PLAN.md: how GNU tar and bash treat the cases the
# options differ on. Not part of any patch. Runs in its own temp dir.
set -u
B=$(mktemp -d /srv/lanes/RESUBMIT-CODE-Gizooyx-qubes-os-helper/work/exp/pc-XXXXXX)
trap 'rm -rf "$B"' EXIT
cd "$B"
tar --version | head -1; bash --version | head -1

# check A: the stock pipeline check; check B: listing captured first (cut kept)
check_stock() { bash -c 'set -euo pipefail; if tar tvzf "$1" | cut -c1 | grep -q "^l"; then echo REFUSED; exit 1; fi; echo PASSED' _ "$1"; }
check_new()   { bash -c 'set -euo pipefail; TYPES=$(tar tvzf "$1" | cut -c1); if grep -q "^l" <<<"$TYPES"; then echo REFUSED; exit 1; fi; echo PASSED' _ "$1"; }

mkdir -p src/payload
ln -s ../../outside src/payload/evil_link
head -c 1000000 /dev/urandom > src/payload/zz_big
tar czf full.tgz --sort=name -C src payload
head -c $(( $(stat -c %s full.tgz) / 2 )) full.tgz > cut.tgz
echo "--- member order: $(tar tzf full.tgz | tr '\n' ' ')"
for a in full cut; do
  for c in check_stock check_new; do
    out=$($c $a.tgz 2>/dev/null); echo "$a.tgz $c -> rc=$? $out"
  done
done

# long listing after the link (early grep exit, SIGPIPE under pipefail)
rm -rf long; mkdir -p long/payload; ln -s ../x long/payload/a_link
( cd long/payload && seq -f 'f%06g' 1 200000 | xargs touch )
tar czf long.tgz --sort=name -C long payload
for c in check_stock check_new; do
  for i in 1 2 3; do out=$($c long.tgz 2>/dev/null); printf '%s ' "rc=$?:$out"; done; echo " <- long.tgz $c"
done

# benign archive: both checks pass
mkdir -p ok/payload; echo hi > ok/payload/a; tar czf ok.tgz -C ok payload
for c in check_stock check_new; do out=$($c ok.tgz 2>/dev/null); echo "ok.tgz $c -> rc=$? $out"; done

# member selection: extra top-level members are left out
mkdir -p extra/payload; echo ok > extra/payload/init.sls; echo qube > extra/.bashrc; mkdir -p extra/_modules; echo x > extra/_modules/m.py; echo t > extra/top.sls
tar czf extra.tgz -C extra payload .bashrc _modules top.sls
rm -rf d; mkdir d; tar xzf extra.tgz -C d; echo "no member arg  -> $(cd d && find . -mindepth 1 | sort | tr '\n' ' ')"
rm -rf d; mkdir d; tar xzf extra.tgz --no-unquote -C d -- payload; echo "-- payload     -> $(cd d && find . -mindepth 1 | sort | tr '\n' ' ')"

# names a user can pick: space, backslash, leading dash
for n in 'my docs' 'a\b' '-notes'; do
  rm -rf nm d; mkdir -p "nm/$n" d; echo z > "nm/$n/f"; tar czf nm.tgz -C nm -- "$n"
  r1=$(tar xzf nm.tgz -C d -- "$n" 2>&1; echo "rc=$?"); rm -rf d; mkdir d
  r2=$(tar xzf nm.tgz --no-unquote -C d -- "$n" 2>&1; echo "rc=$?"); ok2=$([ -f "d/$n/f" ] && echo copied || echo missing)
  echo "name [$n]: default unquote: $(echo $r1 | tr '\n' ' ') | --no-unquote: $(echo $r2 | tr '\n' ' ') $ok2"
done

# remote_name values the old guard rejected, with member selection
mkdir -p par/payload; echo p > par/payload/f; echo top > par/top.sls
for n in '..' '.' ''; do
  rm -rf d; mkdir d
  ( cd par/payload && tar czf ../../dot.tgz -- "${n:-.}" 2>/dev/null )
  out=$(tar xzf dot.tgz --no-unquote -C d -- "$n" 2>&1 | tr '\n' ' '); rc=${PIPESTATUS[0]}
  echo "remote_name [$n]: rc=$rc extracted=[$(cd d && find . -mindepth 1 | sort | tr '\n' ' ')] $out"
done

# hardlinked files in a normal folder (pnpm, cp -al): what tv prints, and whether it copies
mkdir -p hl/payload; echo same > hl/payload/one; ln hl/payload/one hl/payload/two
tar czf hl.tgz -C hl payload
echo "hardlink listing types: $(tar tvzf hl.tgz | cut -c1 | tr -d '\n')"
for c in check_stock check_new; do out=$($c hl.tgz 2>/dev/null); echo "hl.tgz $c -> rc=$? $out"; done
rm -rf d; mkdir d; tar xzf hl.tgz --no-unquote -C d -- payload; echo "hl copy: $(stat -c '%n links=%h' d/payload/one d/payload/two | tr '\n' ' ')"
echo DONE
