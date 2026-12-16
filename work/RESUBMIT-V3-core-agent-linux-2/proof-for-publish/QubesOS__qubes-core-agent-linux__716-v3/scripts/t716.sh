#!/bin/bash
# Scratch check (not committed): run qvm-copy-to-vm.gnome from three trees with the real
# qubes-fs-tree-check built from the tree, and stubs for zenity and qrexec-client-vm.
# usage (inside the CI image): t716.sh <label>=<srcdir> ...
set -u
for arg in "$@"; do
    label=${arg%%=*} src=${arg#*=}
    make -s -C "$src/qubes-rpc" qubes-fs-tree-check >/dev/null 2>&1 || { echo "$label: build failed"; continue; }
    t=$(mktemp -d); mkdir -p "$t/bin" "$t/files"
    printf '#!/bin/sh\necho "zenity $*" >> %s/calls\n' "$t" > "$t/bin/zenity"
    printf '#!/bin/sh\necho "qrexec-client-vm $*" >> %s/calls\n' "$t" > "$t/bin/qrexec-client-vm"
    chmod +x "$t/bin/zenity" "$t/bin/qrexec-client-vm"
    sed -e "s|/usr/lib/qubes/qubes-fs-tree-check|$src/qubes-rpc/qubes-fs-tree-check|g" \
        -e "s|/usr/lib/qubes/qrexec-client-vm|$t/bin/qrexec-client-vm|" \
        "$src/qubes-rpc/qvm-copy-to-vm.gnome" > "$t/qvm-copy-to-vm.gnome"
    ln -s /dev/null "$t/files/foo"; echo data > "$t/files/plain"
    run() { : > "$t/calls"; PATH="$t/bin:$PATH" "$@" bash "$t/qvm-copy-to-vm.gnome" "$f" 2>"$t/err"; rc=$?
        echo "$label | $case | exit $rc | stderr: $(tr '\n' ' ' < "$t/err") | calls: $(tr '\n' ' ' < "$t/calls")"; }
    case="symlink to /dev/null" f=$t/files/foo; run env
    case="plain file" f=$t/files/plain; run env
    case="plain file, loader warning" f=$t/files/plain; run env LD_PRELOAD=/nonexistent-lib.so
    rm -rf "$t"
done
