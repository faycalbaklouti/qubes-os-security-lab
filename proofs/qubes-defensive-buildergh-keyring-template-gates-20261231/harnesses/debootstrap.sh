#!/bin/bash
# usage: debootstrap.sh TREE debian|ubuntu
# Runs bootstrap() of 01_install_core.sh with a fake debootstrap that records
# its arguments, then prints the default mirrors and the Ubuntu apt sources.
# shellcheck disable=SC2034
set -u
tree=$(readlink -f "$1")
flavor=$2
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
dir=$tree/template_$flavor

mkdir -p "$work/bin"
cat > "$work/bin/debootstrap" <<EOF
#!/bin/bash
echo "debootstrap \$*" >> "$work/calls.log"
EOF
chmod +x "$work/bin/debootstrap"
export PATH="$work/bin:$PATH"

# default mirrors from vars.sh, without the builder library it sources
sed -n '/^DEFAULT_DEBIAN_MIRRORS=(/,/^)/p' "$dir/vars.sh" > "$work/mirrors.sh"
# shellcheck disable=SC1091
. "$work/mirrors.sh"
echo "default mirrors:"
printf '  %s\n' "${DEFAULT_DEBIAN_MIRRORS[@]}"

# bootstrap() with the files debootstrap would have left behind
INSTALL_DIR=$work/root
TMPDIR=/tmp
DIST_CODENAME=trixie
DIST_NAME=debian
[ "$flavor" = ubuntu ] && { DIST_CODENAME=noble; DIST_NAME=ubuntu; }
KEYS_DIR=$work/keys
DEBIAN_MIRRORS=("https://mirror.example.invalid/$DIST_NAME")
DEBOOTSTRAP_PREFIX=()
eatmydata_maybe=
mkdir -p "$INSTALL_DIR/var/cache/apt/archives" "$INSTALL_DIR/var/lib/apt/lists" "$INSTALL_DIR/etc/apt"
touch "$INSTALL_DIR/var/cache/apt/archives/a.deb"
lists=$INSTALL_DIR/var/lib/apt/lists/mirror.example.invalid_${DIST_NAME}_dists_${DIST_CODENAME}
touch "${lists}_Release" "${lists}_main_binary-amd64_Packages" "${lists}_universe_binary-amd64_Packages"
sed -n '/^bootstrap() {/,/^}/p' "$dir/01_install_core.sh" > "$work/bootstrap.sh"
# shellcheck disable=SC1091
. "$work/bootstrap.sh"
bootstrap >/dev/null 2>&1
echo "debootstrap runs: $(wc -l < "$work/calls.log")"
while read -r call; do
    if [[ "$call" == *--force-check-gpg* ]]; then echo "  with --force-check-gpg"; else echo "  WITHOUT --force-check-gpg"; fi
done < "$work/calls.log"

if [ "$flavor" = ubuntu ]; then
    sed -n '/^function updateQubuntuSourceList() {/,/^}/p' "$tree/template_debian/distribution.sh" > "$work/sources.sh"
    # shellcheck disable=SC1091
    . "$work/sources.sh"
    aptUpdate() { :; }
    : > "$INSTALL_DIR/etc/apt/sources.list"
    updateQubuntuSourceList
    echo "ubuntu security and updates sources:"
    grep -E 'security|updates' "$INSTALL_DIR/etc/apt/sources.list" | cut -d' ' -f1-3 | sed 's/^/  /'
fi
