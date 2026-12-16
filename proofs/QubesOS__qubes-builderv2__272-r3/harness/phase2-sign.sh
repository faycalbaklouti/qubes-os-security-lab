#!/bin/bash
# Phase 2 of the end-to-end check for QubesOS/qubes-builderv2#272 (revision):
# sign copies of the phase 1 artifacts with four builder trees (stock main,
# PR head, revision, revision with the script change reverted), then run the
# new unit test in three arms, CI's pytest job and its linters.
set -uo pipefail
W=/w
exec > >(tee -a "$W/logs/phase2-sign.log") 2>&1
export HOME="$W/home"
G="$W/gpg"
FPR=$(GNUPGHOME=$G gpg --batch --with-colons --list-secret-keys | awk -F: '/^fpr/ {print $10; exit}')
REV=$(git -C "$W/src/stock" rev-parse fix/rpmbuildinfo-validate-filenames)
PRH=5577325734ef9b618207d218a3224f7bf8f7345b
BASE=12fc331b832e7384ceeba902a2af6978464857cc
EA=components/example-advanced/1.0.4-1/host-fc41/build/rpm
DP=components/dummy-psu/1.0.1-4/host-fc41/build/rpm

echo "=== qubes-builderv2#272 revision: phase 2, signing with each tree ==="
echo "Date (UTC): $(date -u +%FT%TZ)"
echo "Container: qubesos-ci:latest ($(cat /etc/fedora-release)); host kernel boot_id $(cat /proc/sys/kernel/random/boot_id)"
echo "stock $BASE | PR head $PRH | revision $REV | signing key $FPR"

for v in prhead revision reverted basetest; do
    rm -rf "$W/src/$v"
    git -C "$W/src/stock" worktree prune
done
git -C "$W/src/stock" worktree add -q --detach "$W/src/prhead" "$PRH"
git -C "$W/src/stock" worktree add -q --detach "$W/src/revision" "$REV"
git -C "$W/src/stock" worktree add -q --detach "$W/src/reverted" "$REV"
git -C "$W/src/reverted" checkout -q "$BASE" -- qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo
git -C "$W/src/stock" worktree add -q --detach "$W/src/basetest" "$BASE"
git -C "$W/src/basetest" checkout -q "$REV" -- tests/test_scripts.py
for v in prhead revision reverted basetest; do
    git -C "$W/src/$v" submodule update -q --init
done
for v in stock prhead revision reverted basetest; do
    echo "tree $v: $(git -C "$W/src/$v" rev-parse HEAD) script sha256 $(sha256sum "$W/src/$v/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo" | cut -c1-16) test sha256 $(sha256sum "$W/src/$v/tests/test_scripts.py" | cut -c1-16)"
done

head -c 48 /dev/urandom | base64 > /host-secret.txt
SECRET_SHA=$(sha256sum /host-secret.txt | cut -c1-64)
echo "host file /host-secret.txt sha256 $SECRET_SHA"

mkart() {
    rm -rf "$1"
    rsync -a --exclude cache/ --exclude logs/ "$W/base-artifacts/" "$1/"
}
qbv() {
    local t=$1 a=$2; shift 2
    ( cd "$W/src/$t" && GNUPGHOME=$G ./qb --builder-conf "$W/builder.yml" --option artifacts-dir="$a" "$@" ) > "$a.qb.log" 2>&1
}
listed() { sed -n '/^Checksums-Sha256:/,/^[^ ]/{ /^ /p}' "$1" | wc -l; }
signed() { sed -n '/^Signed-Checksums-Sha256:/,/^-----BEGIN PGP SIGNATURE/{ /^ /p}' "$1" | wc -l; }
verify() { GNUPGHOME=$G gpg --batch --verify "$1" 2>&1 | grep -c 'Good signature'; }
matches_disk() {
    local b=$1 d bad=0
    d=$(dirname "$b")
    while read -r sum size name; do
        [ "$(sha256sum -b "$d/$name" | cut -c1-64) $(stat -c %s "$d/$name")" = "$sum $size" ] || bad=$((bad + 1))
    done < <(sed -n '/^Signed-Checksums-Sha256:/,/^-----BEGIN PGP SIGNATURE/{ /^ /p}' "$b")
    echo "$bad"
}

echo
echo "== Case A: the example-data buildinfo also lists ../../(...)/host-secret.txt"
for v in stock prhead revision reverted; do
    A=$W/art-$v-trav; mkart "$A"
    B=$A/$EA/qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo
    printf ' %s %s %s\n' 0 0 "$(printf '../%.0s' $(seq 12))host-secret.txt" >> "$B"
    qbv "$v" "$A" -c example-advanced package sign; rc=$?
    echo "[$v] qb package sign rc=$rc host_file_hash_in_buildinfo=$(grep -c "$SECRET_SHA" "$B") buildinfo_signed=$(grep -c 'BEGIN PGP SIGNED MESSAGE' "$B")"
    grep -h -E 'ERROR|An error occurred' "$A.qb.log" | grep -v -i 'metalink' | sed 's/^/    /' | head -3
done

echo
echo "== Case A2: the example-data buildinfo also lists '..'"
for v in stock prhead revision reverted; do
    A=$W/art-$v-dotdot; mkart "$A"
    B=$A/$EA/qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo
    printf ' %s %s %s\n' 0 0 .. >> "$B"
    qbv "$v" "$A" -c example-advanced package sign; rc=$?
    echo "[$v] qb package sign rc=$rc buildinfo_signed=$(grep -c 'BEGIN PGP SIGNED MESSAGE' "$B") signed_entries_for_dotdot=$(sed -n '/^Signed-Checksums-Sha256:/,/^-----BEGIN PGP SIGNATURE/p' "$B" | grep -c ' \.\.$')"
    grep -h -E 'ERROR|An error occurred' "$A.qb.log" | sed 's/^/    /' | head -3
done

echo
echo "== Case B: dummy-psu as built (its buildinfo lists dummy-psu-debugsource, which copy-out skipped)"
for v in stock prhead revision reverted; do
    A=$W/art-$v-dpsu; mkart "$A"
    B=$A/$DP/dummy-psu-1.0.1-4.fc41.x86_64.buildinfo
    qbv "$v" "$A" -c dummy-psu package sign; rc=$?
    echo "[$v] qb package sign rc=$rc listed=$(listed "$B") signed=$(signed "$B") good_signature=$(verify "$B")"
    grep -h -E 'ERROR|An error occurred' "$A.qb.log" | sed 's/^/    /' | head -3
done

echo
echo "== Regression: sign, sign again, publish (stock and revision)"
for v in stock revision; do
    A=$W/art-$v-ok; mkart "$A"
    qbv "$v" "$A" package sign; rc1=$?
    qbv "$v" "$A" package sign; rc2=$?
    for b in $A/$EA/*.buildinfo $A/$DP/*.buildinfo; do
        echo "[$v] $(basename "$b"): listed=$(listed "$b") signed=$(signed "$b") good_signature=$(verify "$b") entries_not_matching_disk=$(matches_disk "$b")"
    done
    qbv "$v" "$A" package publish; rc3=$?
    P=$A/repository-publish/rpm/r4.3/current-testing/host/fc41
    rm -rf "$A/rpmdb"; mkdir -p "$A/rpmdb"
    GNUPGHOME=$G gpg --batch --armor --export "$FPR" > "$A/key.asc"
    rpmkeys --dbpath="$A/rpmdb" --import "$A/key.asc"
    nok=$(rpmkeys --dbpath="$A/rpmdb" --checksig "$P"/rpm/*.rpm | grep -c 'digests signatures OK')
    nall=$(ls "$P"/rpm/*.rpm | wc -l)
    echo "[$v] sign rc=$rc1, sign again rc=$rc2, publish rc=$rc3; published RPMs with good signatures: $nok of $nall; repomd.xml.asc good_signature=$(GNUPGHOME=$G gpg --batch --verify "$P/repodata/repomd.xml.asc" "$P/repodata/repomd.xml" 2>&1 | grep -c 'Good signature')"
    grep -h -E 'An error occurred|ERROR' "$A.qb.log" | grep -v -i metalink | sed 's/^/    /' | head -3
done
echo "Signed-Checksums names, stock vs revision (example-advanced and dummy-psu):"
for b in $EA/qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo $EA/qubes-example-dom0-1.0.4-1.fc41.x86_64.buildinfo $DP/dummy-psu-1.0.1-4.fc41.x86_64.buildinfo; do
    s=$(sed -n '/^Signed-Checksums-Sha256:/,/^-----BEGIN PGP SIGNATURE/{ /^ /p}' "$W/art-stock-ok/$b" | awk '{print $3}' | tr '\n' ' ')
    r=$(sed -n '/^Signed-Checksums-Sha256:/,/^-----BEGIN PGP SIGNATURE/{ /^ /p}' "$W/art-revision-ok/$b" | awk '{print $3}' | tr '\n' ' ')
    [ "$s" = "$r" ] && echo "  same: $(basename "$b"): $r" || echo "  DIFFERENT: $(basename "$b"): stock=[$s] revision=[$r]"
done

echo
echo "== Unit test arms: tests/test_scripts.py -k update_rpmbuildinfo"
dnf install -y -q python3-pytest python3-pytest-mock python3-pytest-cov python3-lxml python3-psutil python3-pycdlib sequoia-sqv sequoia-sq ShellCheck >/dev/null 2>&1
rpm -q python3-pytest ShellCheck
for v in basetest revision reverted; do
    ( cd "$W/src/$v" && env -u GNUPGHOME PYTHONPATH=. pytest-3 -q -rA -p no:cacheprovider tests/test_scripts.py -k update_rpmbuildinfo 2>&1 | tail -4 )
    echo "[$v] arm done"
done

echo
echo "== CI pytest job targets, main and revision"
T="tests/test_executors.py tests/test_functions.py tests/test_objects.py tests/test_scripts.py tests/test_log.py tests/test_plugins.py tests/test_self_upgrade.py"
for v in stock revision; do
    ( cd "$W/src/$v" && env -u GNUPGHOME PYTHONPATH=. pytest-3 -q -rA -p no:cacheprovider $T > "$W/logs/pytest-ci-$v.log" 2>&1; echo "[$v] pytest rc=$?" )
    tail -1 "$W/logs/pytest-ci-$v.log"
    grep -E '^(FAILED|ERROR) ' "$W/logs/pytest-ci-$v.log" | sort > "$W/logs/pytest-ci-$v.failed"
done
echo "failures only on revision:"; comm -13 "$W/logs/pytest-ci-stock.failed" "$W/logs/pytest-ci-revision.failed"
echo "failures only on main:"; comm -23 "$W/logs/pytest-ci-stock.failed" "$W/logs/pytest-ci-revision.failed"

echo
echo "== CI linters on main and revision"
pip install -q black mypy >/dev/null 2>&1
for v in stock revision; do
    ( cd "$W/src/$v"
      black -l80 --check --extend-exclude artifacts/ qubesbuilder >/dev/null 2>&1; echo "[$v] black qubesbuilder rc=$?"
      black -l80 --check tests/test_scripts.py >/dev/null 2>&1; echo "[$v] black tests/test_scripts.py rc=$?"
      shellcheck -x -e SC1117 $(grep -l '^#!/bin/\(ba\)\?sh' $(git ls-files)) > "$W/logs/shellcheck-$v.log" 2>&1; echo "[$v] shellcheck rc=$? lines=$(wc -l < "$W/logs/shellcheck-$v.log")"
      shellcheck -x -e SC1117 qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo; echo "[$v] shellcheck update-rpmbuildinfo rc=$?"
      mypy --install-types --non-interactive qubesbuilder > "$W/logs/mypy-$v.log" 2>&1; echo "[$v] mypy rc=$? $(tail -1 "$W/logs/mypy-$v.log")" )
done
echo "PHASE2_DONE"
