#!/bin/bash
# C1 second review: QubesOS/qubes-builderv2#272 harness (real update-rpmbuildinfo at base and PR head)
set -uo pipefail
L=/srv/qubes-lab/runs/completion-20261212/C1-review-fable
R=$L/src/qubes-builderv2
W=$L/work-b272
rm -rf "$W"; mkdir -p "$W"
cd "$R" || exit 1
git rev-parse gh-main pr-272
S=qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo
git show gh-main:$S > "$W/base.sh"; git show pr-272:$S > "$W/pr.sh"; chmod +x "$W"/*.sh

echo "== 1. syntax / lint"
for f in base pr; do
    sh -n "$W/$f.sh"; echo "sh -n $f rc=$?"
    dash -n "$W/$f.sh"; echo "dash -n $f rc=$?"
    shellcheck -s sh "$W/$f.sh"; echo "shellcheck $f rc=$?"
done

# fake gpg client: passes the text to be signed through unchanged, so outputs are comparable
cat > "$W/fakegpg" <<'EOF'
#!/bin/sh
cat
EOF
chmod +x "$W/fakegpg"

mkbuild() { # $1 = dir ; creates a build dir with 3 packages and a buildinfo
    rm -rf "$1"; mkdir -p "$1/rpm"
    for n in foo-1.0-1.fc41.src.rpm foo-1.0-1.fc41.x86_64.rpm foo-debuginfo-1.0-1.fc41.x86_64.rpm; do
        echo "payload of $n" > "$1/rpm/$n"
    done
    {
        printf 'Format: 0.2-rpm\nSource: foo\nVersion: 1.0-1\nInstalled-Build-Depends:\n bash-5.2\nEnvironment:\n LANG="C"\nChecksums-Sha256:\n'
        for n in foo-1.0-1.fc41.src.rpm foo-1.0-1.fc41.x86_64.rpm foo-debuginfo-1.0-1.fc41.x86_64.rpm; do
            printf ' %s %s %s\n' "$(sha256sum -b "$1/rpm/$n" | cut -c1-64)" "$(stat -c %s "$1/rpm/$n")" "$n"
        done
    } > "$1/rpm/foo.buildinfo"
}
run() { # $1 = base|pr, $2 = shell, $3 = dir
    ( cd / && "$2" "$W/$1.sh" "$3/rpm/foo.buildinfo" "$W/fakegpg" KEYID ) > "$3/out.log" 2>&1
    echo "rc=$?"
}

echo "== 2. normal buildinfo: output must be identical at base and PR, under dash and bash"
for sh in dash bash; do
    for v in base pr; do mkbuild "$W/n-$v-$sh"; echo "$v/$sh $(run $v $sh "$W/n-$v-$sh")"; done
    cmp "$W/n-base-$sh/rpm/foo.buildinfo" "$W/n-pr-$sh/rpm/foo.buildinfo" && echo "IDENTICAL output ($sh)"
done
cat "$W/n-pr-dash/rpm/foo.buildinfo"

echo "== 3. traversal name ../../secret (file outside the build dir)"
for v in base pr; do
    D=$W/t-$v; mkbuild "$D"; echo "host secret $v" > "$D/../secret-$v"
    printf ' %s %s %s\n' 0000 1 "../../secret-$v" >> "$D/rpm/foo.buildinfo"
    cp "$D/rpm/foo.buildinfo" "$D/orig"
    echo "$v $(run $v dash "$D")"; cat "$D/out.log"
    if grep -q "$(sha256sum -b "$D/../secret-$v" | cut -c1-64)" "$D/rpm/foo.buildinfo"; then echo "$v: LEAK: sha256 of outside file is in the signed buildinfo"; else echo "$v: no leak"; fi
    cmp -s "$D/orig" "$D/rpm/foo.buildinfo" && echo "$v: buildinfo left untouched"
done

echo "== 4. symlink inside the build dir pointing outside"
for v in base pr; do
    D=$W/s-$v; mkbuild "$D"; echo "host secret2 $v" > "$W/secret2-$v"; ln -s "$W/secret2-$v" "$D/rpm/link.rpm"
    printf ' %s %s %s\n' 0000 1 "link.rpm" >> "$D/rpm/foo.buildinfo"
    echo "$v $(run $v dash "$D")"; cat "$D/out.log"
    if grep -q "$(sha256sum -b "$W/secret2-$v" | cut -c1-64)" "$D/rpm/foo.buildinfo"; then echo "$v: LEAK via symlink"; else echo "$v: no leak"; fi
done

echo "== 5. other names"
for name in "sub/x.rpm" ".hidden.rpm" ".." "" "-n.rpm" "with space.rpm" 'back\slash.rpm' '*'; do
    for v in base pr; do
        D=$W/o-$v; mkbuild "$D"; mkdir -p "$D/rpm/sub"; echo x > "$D/rpm/sub/x.rpm"; echo h > "$D/rpm/.hidden.rpm"
        echo d > "$D/rpm/-n.rpm"; echo s > "$D/rpm/with space.rpm"; echo b > "$D/rpm/back\\slash.rpm"
        printf ' %s %s %s\n' 0000 1 "$name" >> "$D/rpm/foo.buildinfo"
        printf '%-18q %-4s %s lines_in_signed_block=%s\n' "$name" "$v" "$(run $v dash "$D")" "$(sed -n '/^Signed-Checksums-Sha256:/,$p' "$D/rpm/foo.buildinfo" | grep -c '^ ')"
    done
done

echo "== 6. BEHAVIOUR CHANGE PROBE: buildinfo lists a package that was not copied out (e.g. an unpredicted debuginfo rpm)"
for v in base pr; do
    D=$W/m-$v; mkbuild "$D"; rm "$D/rpm/foo-1.0-1.fc41.x86_64.rpm"   # middle entry missing
    echo "$v $(run $v dash "$D")"; cat "$D/out.log"
    echo "$v: entries in Checksums-Sha256=3, entries in Signed-Checksums-Sha256=$(sed -n '/^Signed-Checksums-Sha256:/,$p' "$D/rpm/foo.buildinfo" | grep -c '^ ')"
done

echo "== 7. real gpg clearsign, then re-sign the already signed file (PR head)"
export GNUPGHOME=$W/gnupg; mkdir -m 700 "$GNUPGHOME"
gpg --batch --quiet --passphrase '' --quick-generate-key 'c1 review test' ed25519 sign never 2>&1 | tail -1
FPR=$(gpg --batch --list-keys --with-colons | awk -F: '/^fpr/{print $10; exit}')
D=$W/g-pr; mkbuild "$D"
( cd / && dash "$W/pr.sh" "$D/rpm/foo.buildinfo" gpg "$FPR" ); echo "first sign rc=$?"
gpg --batch --verify "$D/rpm/foo.buildinfo" 2>&1 | grep -c 'Good signature'
cp "$D/rpm/foo.buildinfo" "$D/first"
echo resigned-content >> "$D/rpm/foo-1.0-1.fc41.x86_64.rpm"
( cd / && dash "$W/pr.sh" "$D/rpm/foo.buildinfo" gpg "$FPR" ); echo "re-sign rc=$?"
gpg --batch --verify "$D/rpm/foo.buildinfo" 2>&1 | grep -c 'Good signature'
echo "Signed-Checksums entries after re-sign: $(sed -n '/^Signed-Checksums-Sha256:/,/^-----BEGIN PGP SIGNATURE/p' "$D/rpm/foo.buildinfo" | grep -c '^ ')"
grep -c "$(sha256sum -b "$D/rpm/foo-1.0-1.fc41.x86_64.rpm" | cut -c1-64)" "$D/rpm/foo.buildinfo"
gpgconf --kill all 2>/dev/null
rm -rf "$GNUPGHOME"
echo "== done"
