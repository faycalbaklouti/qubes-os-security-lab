#!/bin/bash
# usage: [EXTRA_LIBS=...] build-harness.sh <builddir> <test-name> <object-relpath> <outdir>
# Compiles the harness with the exact flags meson used for the real QEMU
# object, then links it against that real object and the build's libqemuutil.a.
set -e
bld=$1; name=$2; obj=$3; out=$4
src=$(cd "$(dirname "$0")" && pwd)/$name.c
mkdir -p "$out"
cd "$bld"
mapfile -d '' flags < <(python3 - "$obj" <<'PY'
import json, shlex, sys
obj = sys.argv[1]
for e in json.load(open('compile_commands.json')):
    if e['output'] == obj:
        a = shlex.split(e['command'])[1:]
        out, skip = [], False
        for x in a:
            if skip:
                skip = False
                continue
            if x in ('-MQ', '-MF', '-o', '-c'):
                skip = True
                continue
            if x == '-MD':
                continue
            out.append(x)
        sys.stdout.write('\0'.join(out) + '\0')
        break
else:
    sys.exit("no compile command for " + obj)
PY
)
cc "${flags[@]}" -Wno-missing-prototypes -c "$src" -o "$out/$name.o"
cc -m64 -fsanitize=address -fsanitize=undefined -o "$out/$name" "$out/$name.o" "$bld/$obj" \
   ${EXTRA_LIBS:-"$bld/libqemuutil.a"} $(pkg-config --libs glib-2.0 gmodule-2.0 gio-2.0) -lm -lpthread -lrt
echo "built $out/$name from $bld/$obj (sha256 $(sha256sum "$bld/$obj" | cut -c1-16))"
