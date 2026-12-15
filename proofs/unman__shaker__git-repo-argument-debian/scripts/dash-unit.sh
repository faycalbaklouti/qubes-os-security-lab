#!/bin/sh
# Runs git/qubes.Git from each tree given under dash, with a stub git-upload-pack that only prints the path it would
# serve, for an argument that matches, differs, is unset or is empty. qubes.Git logs to /tmp/log2, so run this in a
# private /tmp (for example: unshare -m sh -c 'mount -t tmpfs tmpfs /tmp && sh dash-unit.sh A B').
# usage: dash-unit.sh <tree-label>=<path to qubes.Git> ...
set -u
t=$(mktemp -d)
mkdir "$t/bin"
printf '#!/bin/sh\necho "SERVED $1"\n' > "$t/bin/git-upload-pack"
chmod +x "$t/bin/git-upload-pack"
echo "dash $(dpkg-query -W -f='${Version}' dash 2>/dev/null)"
for spec in "$@"; do
    label=${spec%%=*} file=${spec#*=}
    echo "== $label: $(sha256sum "$file" | cut -c1-64)"
    for c in "matching public public" "mismatched secret public" "unset secret" "empty secret ''"; do
        set -- $c
        name=$1 repo=$2
        if [ $# -ge 3 ]; then
            [ "$3" = "''" ] && arg= || arg=$3
            out=$(echo "git-upload-pack 3 $repo" | env -i PATH="$t/bin:/usr/bin:/bin" QREXEC_SERVICE_ARGUMENT="$arg" dash "$file")
            rc=$? shown="'$arg'"
        else
            out=$(echo "git-upload-pack 3 $repo" | env -i PATH="$t/bin:/usr/bin:/bin" dash "$file")
            rc=$? shown=unset
        fi
        echo "$label $name: stdin repository $repo, QREXEC_SERVICE_ARGUMENT $shown: exit $rc, ${out:-nothing served}"
    done
done
rm -r "$t"
