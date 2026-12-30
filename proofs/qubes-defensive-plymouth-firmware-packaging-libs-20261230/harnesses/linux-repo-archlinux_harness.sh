#!/bin/bash
# Runs update_repo.sh, sync_qubes-os.org_repo_base.sh and
# commit-testing-to-current.sh of REPO_DIR in a sandbox.
#
# The sandbox has stubs for sudo, systemd-nspawn, repo-add, gpg and rsync. The
# stub of systemd-nspawn runs the command in the bound directory, repo-add
# writes the package names into the database, gpg writes a file for the option
# -o, and rsync records its arguments. The scripts, with their symbolic
# links, are copied to a sandbox. One of the copies has a space in its path.
#
# REPO_DIR    checkout of qubes-linux-repo-archlinux
# VERIFY_TMP  scratch directory
SB="$(mktemp -d "${VERIFY_TMP:-${TMPDIR:-/tmp}}/archlinuxXXXXXX")"
trap 'rm -rf "$SB"' EXIT
FAILED=0
result() {
    if [ "$1" = ok ]; then echo "    ok     $2"; else echo "    FAIL   $2"; [ -n "$3" ] && echo "         ${3//$SB/<sandbox>}"; FAILED=$((FAILED + 1)); fi
}

mkdir -p "$SB/bin"
printf '#!/bin/sh\nexec "$@"\n' > "$SB/bin/sudo"
cat > "$SB/bin/systemd-nspawn" <<'EOF'
#!/bin/bash
for a in "$@"; do
    case "$a" in
        --bind=*) bind="${a#--bind=}"; src="${bind%%:*}"; dst="${bind#*:}" ;;
        --chdir=*) cwd="${a#--chdir=}" ;;
        --*) ;;
        *) [ -z "$cmd_started" ] && cmd_started=1 && cmd=() ; cmd+=("$a") ;;
    esac
done
cd "$src${cwd#"$dst"}" && exec "${cmd[@]}"
EOF
cat > "$SB/bin/repo-add" <<'EOF'
#!/bin/sh
[ -e "$1" ] && cp "$1" "$1.old"
echo "$2" >> "$1"
ln -sf "$1" "${1%.tar.gz}"
EOF
cat > "$SB/bin/gpg" <<EOF
#!/bin/bash
echo "gpg \$*" >> "$SB/gpg-calls"
while [ \$# -gt 1 ]; do [ "\$1" = -o ] && echo "signature of \${@: -1}" > "\$2"; shift; done
EOF
cat > "$SB/bin/rsync" <<EOF
#!/bin/sh
echo "\$*" >> "$SB/rsync-calls"
EOF
chmod +x "$SB"/bin/*
export PATH="$SB/bin:$PATH" VERBOSE=0 DEBUG=0 ARCHLINUX_SIGN_KEY=TESTKEY

# sandbox NAME: copies the scripts to "$SB/NAME/qubes-builder-github/repo", the chroot is in "$SB/NAME"
sandbox() {
    local dir="$SB/$1/qubes-builder-github/repo"
    mkdir -p "$dir" "$SB/$1/chroot-vm-archlinux"
    (cd "$REPO_DIR" && cp -a $(ls) "$dir/")
    echo "$dir"
}
# package DIR TYPE NAME SIGNED: a package in the pkgs directory of r4.1/TYPE
package() {
    local pkgs="$1/r4.1/$2/vm/archlinux/pkgs"
    mkdir -p "$pkgs"
    echo "$3" > "$pkgs/$3"
    [ "$4" = signed ] && echo "sig" > "$pkgs/$3.sig"
    return 0
}

for variant in "plain" "a b"; do
    dir="$(sandbox "$variant")"
    pkgs="$dir/r4.1/current/vm/archlinux/pkgs"
    package "$dir" current qubes-pkg-1.0-1-x86_64.pkg.tar.zst signed
    rm -f "$SB/gpg-calls"
    (cd "$dir" && ./update_repo-current.sh r4.1 > "$SB/out" 2>&1)
    rc=$?
    if [ "$rc" = 0 ] && [ -f "$pkgs/qubes-r4.1-current.db.sig" ] \
            && grep -qx 'qubes-pkg-1.0-1-x86_64.pkg.tar.zst' "$pkgs/qubes-r4.1-current.db"; then
        result ok "update_repo-current.sh signs the database of a signed package ($variant)"
    else
        result fail "update_repo-current.sh signs the database of a signed package ($variant)" "exit $rc: $(tail -n 3 "$SB/out")"
    fi
done

dir="$(sandbox unsigned)"
pkgs="$dir/r4.1/current/vm/archlinux/pkgs"
package "$dir" current qubes-pkg-1.0-1-x86_64.pkg.tar.zst unsigned
rm -f "$SB/gpg-calls"
(cd "$dir" && ./update_repo-current.sh r4.1 > "$SB/out" 2>&1)
rc=$?
if [ "$rc" != 0 ] && [ ! -e "$pkgs/qubes-r4.1-current.db.sig" ] && [ ! -e "$SB/gpg-calls" ]; then
    result ok "an unsigned package stops update_repo-current.sh before the database is signed"
else
    result fail "an unsigned package stops update_repo-current.sh before the database is signed" \
        "exit $rc, database signature: $(ls "$pkgs" | grep -c '\.db\.sig$'), gpg calls: $(wc -l < "$SB/gpg-calls" 2> /dev/null)"
fi

dir="$(sandbox testing)"
package "$dir" current-testing qubes-pkg-1.0-1-x86_64.pkg.tar.zst signed
(cd "$dir" && ./update_repo-current-testing.sh r4.1 > "$SB/out" 2>&1)
if [ -f "$dir/r4.1/current-testing/vm/archlinux/pkgs/qubes-r4.1-current-testing.db" ]; then
    result ok "update_repo-current-testing.sh names the database after the repository"
else
    result fail "update_repo-current-testing.sh names the database after the repository" "$(tail -n 3 "$SB/out")"
fi

dir="$(sandbox sync)"
for script in sync_qubes-os.org_repo-unstable.sh sync_qubes-os.org_repo.sh; do
    rm -f "$SB/rsync-calls"
    (cd "$dir" && ./"$script" r4.1 > /dev/null 2>&1)
    got="$(sed 's/.* \(r4.1\/[a-z-]*\/\) .*/\1/' "$SB/rsync-calls" | tr '\n' ' ')"
    case "$script" in
        *unstable*) want="r4.1/unstable/ " ;;
        *) want="r4.1/current/ r4.1/current-testing/ r4.1/security-testing/ " ;;
    esac
    if [ "$got" = "$want" ]; then
        result ok "$script syncs $want"
    else
        result fail "$script syncs $want" "synced: ${got:-nothing}"
    fi
done

dir="$(sandbox promote)"
package "$dir" current-testing qubes-pkg-1.0-1-x86_64.pkg.tar.zst signed
mkdir -p "$dir/r4.1/current/vm/archlinux/pkgs" "$SB/promote/snapshots"
echo "qubes-pkg-1.0-1-x86_64.pkg.tar.zst" > "$SB/promote/snapshots/current-testing-vm-archlinux-pkg"
touch -d '30 days ago' "$SB/promote/snapshots/current-testing-vm-archlinux-pkg"
printf '#!/bin/sh\necho "$@" >> "%s/update-calls"\n' "$SB" > "$dir/update_repo-current.sh"
(cd "$dir" && BUILDER_DIR="$SB/promote" ./commit-testing-to-current.sh "$SB/promote/snapshots" pkg r4.1 > "$SB/out" 2>&1)
current="$dir/r4.1/current/vm/archlinux/pkgs"
if [ -f "$current/qubes-pkg-1.0-1-x86_64.pkg.tar.zst" ] && [ -f "$current/qubes-pkg-1.0-1-x86_64.pkg.tar.zst.sig" ]; then
    result ok "commit-testing-to-current.sh promotes a package with its signature"
else
    result fail "commit-testing-to-current.sh promotes a package with its signature" \
        "current has: $(ls "$current" | tr '\n' ' '), output: $(tail -n 2 "$SB/out")"
fi

if [ "$FAILED" -eq 0 ]; then echo "    all checks passed"; else echo "    $FAILED checks failed"; fi
[ "$FAILED" -eq 0 ]
