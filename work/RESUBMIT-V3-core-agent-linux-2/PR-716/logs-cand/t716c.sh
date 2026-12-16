#!/bin/bash
# Scratch check (not committed): run qvm-copy-to-vm.gnome (copy and move names) from each tree
# with the real qubes-fs-tree-check built from that tree, stubs for zenity and qrexec-client-vm,
# and a private TMPDIR to see whether a temporary file is left behind.
# usage (inside the CI image): t716b.sh <label>=<srcdir> ...
set -u
for arg in "$@"; do
    label=${arg%%=*} src=${arg#*=}
    make -s -C "$src/qubes-rpc" qubes-fs-tree-check >/dev/null 2>&1 || { echo "$label: build failed"; continue; }
    t=$(mktemp -d); mkdir -p "$t/bin" "$t/files" "$t/tmp"
    printf '#!/bin/sh\necho "zenity $*" >> %s/calls\n' "$t" > "$t/bin/zenity"
    printf '#!/bin/sh\necho "qrexec-client-vm $*" >> %s/calls\n' "$t" > "$t/bin/qrexec-client-vm"
    chmod +x "$t/bin/zenity" "$t/bin/qrexec-client-vm"
    for name in qvm-copy-to-vm.gnome qvm-move-to-vm.gnome; do
        sed -e "s|/usr/lib/qubes/qubes-fs-tree-check|$src/qubes-rpc/qubes-fs-tree-check|g" \
            -e "s|/usr/lib/qubes/qrexec-client-vm|$t/bin/qrexec-client-vm|" \
            "$src/qubes-rpc/qvm-copy-to-vm.gnome" > "$t/$name"
    done
    run() { : > "$t/calls"; rm -f "$t/files/"*; ln -s /dev/null "$t/files/foo"; echo data > "$t/files/plain"; echo data > "$t/files/tab"$'\t'x
        PATH="$t/bin:$PATH" TMPDIR="$t/tmp" "$@" bash "$t/$name" "$f" 2>"$t/err"; rc=$?
        echo "$label | $name | $case | exit $rc | stderr: $(tr '\n' ' ' < "$t/err") | calls: $(tr '\n' ' ' < "$t/calls") | left in TMPDIR: $(ls -A "$t/tmp" | wc -l) | source still there: $([ -e "$f" ] || [ -L "$f" ] && echo yes || echo no)"; }
    for name in qvm-copy-to-vm.gnome qvm-move-to-vm.gnome; do
        case="symlink to /dev/null" f=$t/files/foo; run env
        case="plain file" f=$t/files/plain; run env
        case="plain file, loader warning" f=$t/files/plain; run env LD_PRELOAD=/nonexistent-lib.so
        case="name with a TAB (status 2)" f=$t/files/tab$'\t'x; run env
        case="symlink, stderr closed" f=$t/files/foo; run sh -c 'exec 2>&-; exec "$@"' sh
    done
    rm -rf "$t"
done
