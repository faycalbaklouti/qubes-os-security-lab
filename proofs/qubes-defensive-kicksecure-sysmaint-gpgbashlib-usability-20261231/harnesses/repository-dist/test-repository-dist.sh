#!/bin/bash
# Checks the changed code of repository-dist in the tree TREE. The scripts run in
# copies that point their absolute paths to a temporary directory. HELPER-TREE is
# a tree of helper-scripts, which the scripts source.
#
# Usage: test-repository-dist.sh TREE HELPER-TREE

TREE=$(cd "$1" && pwd)
HELPER=$(cd "$2" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
source "$HERE/../lib.sh"
WORK=$(mktemp -d /tmp/test-repository-dist.XXXXXX)
trap 'rm -rf -- "$WORK"' EXIT
export HELPER_SCRIPTS_PATH=$HELPER PYTHONPATH=$HELPER/usr/lib/python3/dist-packages
SOURCES=$WORK/etc/apt/sources.list.d/derivative.sources
mkdir -p "$WORK/bin" "$WORK/etc/apt/sources.list.d" "$WORK/var/lib/repository-dist"

printf '%s\n' '#!/bin/sh' 'echo trixie' > "$WORK/bin/lsb_release"
printf '%s\n' '#!/bin/sh' 'exit 0' > "$WORK/bin/sq"
printf '%s\n' '#!/bin/sh' '[ "$1" = -u ] && echo 0 || /usr/bin/id "$@"' > "$WORK/bin/id"
cat > "$WORK/bin/sponge" <<'EOF'
#!/bin/sh
append=no
[ "$1" = -a ] && { append=yes; shift; }
[ "$1" = -- ] && shift
if [ "$append" = yes ]; then cat >> "$1"; else cat > "$1"; fi
EOF
chmod +x "$WORK/bin/lsb_release" "$WORK/bin/sq" "$WORK/bin/id" "$WORK/bin/sponge"
sed -e "s|/etc/apt/sources.list.d/derivative|$WORK/etc/apt/sources.list.d/derivative|g" \
    -e "s|/usr/share/keyrings/derivative.asc|$TREE/usr/share/keyrings/derivative.asc|g" \
    -e "s|/var/cache/setup-dist|$WORK/var/cache/setup-dist|g" \
    -e "s|/usr/libexec/helper-scripts|$HELPER/usr/libexec/helper-scripts|g" \
    "$TREE/usr/bin/repository-dist" > "$WORK/bin/repository-dist"
chmod +x "$WORK/bin/repository-dist"

repository_dist() {   # ARGUMENT...
    rm -f "$SOURCES"
    PATH="$WORK/bin:$HELPER/usr/bin:$PATH" repository-dist "$@" > /dev/null 2>&1
}

repository_dist
check "repository-dist without arguments: no file, exit status 1" test "$?" = 1 -a ! -e "$SOURCES"
repository_dist --verbose
check "repository-dist --verbose: no file" test ! -e "$SOURCES"
repository_dist --verbose
check "repository-dist --verbose: exit status is not 0" test "$?" != 0
repository_dist --transport onion
check "repository-dist --transport onion: no file" test ! -e "$SOURCES"
repository_dist --repository testers
check "repository-dist --repository testers: no file" test ! -e "$SOURCES"
repository_dist --enable
check "repository-dist --enable: the file is created" test "$?" = 0 -a -s "$SOURCES"
repository_dist --enable --verbose --transport onion
check "repository-dist --enable --verbose --transport onion: the file is created" test "$?" = 0 -a -s "$SOURCES"
touch "$SOURCES"
PATH="$WORK/bin:$HELPER/usr/bin:$PATH" repository-dist --disable > /dev/null 2>&1
check "repository-dist --disable: the file is removed" test "$?" = 0 -a ! -e "$SOURCES"

# --- repository-dist-initializer

sed -e "s|/var/lib/repository-dist|$WORK/var/lib/repository-dist|g" \
    "$TREE/usr/libexec/repository-dist/repository-dist-initializer" > "$WORK/initializer"
OPTS=$WORK/var/lib/repository-dist/derivative_apt_repository_opts
DONE=$WORK/var/lib/repository-dist/initializer.done

initializer() {   # CONTENT OF derivative_apt_repository_opts
    rm -f "$SOURCES" "$DONE"
    printf '%s' "$1" > "$OPTS"
    PATH="$WORK/bin:$HELPER/usr/bin:$PATH" bash "$WORK/initializer" > /dev/null 2>&1
}

initializer ''
check "initializer, empty options file: exit status 0" test "$?" = 0
initializer ''
check "initializer, empty options file: no file, and it is not marked as done" test ! -e "$SOURCES" -a ! -e "$DONE"
initializer $'\n'
check "initializer, options file with a newline: exit status 0" test "$?" = 0
initializer '--enable --repository stable'
check "initializer, --enable --repository stable: the file is created and the run is marked as done" \
    test "$?" = 0 -a -s "$SOURCES" -a -e "$DONE"

# --- debian/control of repository-dist-wizard

depends_of() {   # CONTROL-FILE PACKAGE
    python3 - "$1" "$2" <<'EOF'
import sys

for paragraph in open(sys.argv[1], encoding="utf-8").read().split("\n\n"):
    fields = {}
    key = None
    for line in paragraph.splitlines():
        if line.startswith("#"):
            continue
        if line[:1] in " \t" and key:
            fields[key] += " " + line.strip()
        elif ":" in line:
            key, value = line.split(":", 1)
            fields[key] = value.strip()
    if fields.get("Package") == sys.argv[2]:
        print(" ".join(sorted(d.strip().split(" ")[0] for d in fields.get("Depends", "").split(","))))
EOF
}
wizard_depends=$(depends_of "$TREE/debian/control" repository-dist-wizard)
for package in helper-scripts python3-yaml repository-dist; do
    check "repository-dist-wizard depends on $package" bash -c '[[ " $1 " == *" $2 "* ]]' _ "$wizard_depends" "$package"
done

finish
