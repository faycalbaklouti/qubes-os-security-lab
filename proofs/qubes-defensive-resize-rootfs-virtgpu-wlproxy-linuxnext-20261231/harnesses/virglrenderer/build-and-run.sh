#!/bin/bash
# Builds virglrenderer with the amdgpu and i915 renderers from a source tree,
# then builds test-shmem-attach.c against it with the sanitizers and runs it.
#
#   build-and-run.sh VIRGLRENDERER-SOURCE-DIR BUILD-DIR
#
# Needs meson, ninja, gcc and the libdrm, libepoxy, gbm and X11 development
# files.

set -e
SRC=$(readlink -f "${1:?usage: $0 VIRGLRENDERER-SOURCE-DIR BUILD-DIR}")
BUILD=$2
HERE=$(cd "$(dirname "$0")" && pwd)

meson setup -Dbuildtype=debug -Ddrm-renderers=amdgpu-experimental,i915-experimental \
    "$BUILD" "$SRC" > "$BUILD.meson.log" 2>&1
ninja -C "$BUILD" > "$BUILD.ninja.log" 2>&1 || { tail -n 30 "$BUILD.ninja.log"; exit 2; }
echo "virglrenderer builds with the amdgpu and i915 renderers"

cd "$BUILD"
FLAGS=$(python3 - <<'PY'
import json, shlex
for entry in json.load(open("compile_commands.json")):
    if entry["file"].endswith("src/drm/i915/i915_resource.c"):
        print(" ".join(shlex.quote(a) for a in shlex.split(entry["command"])
                       if a.startswith(("-I", "-D"))))
        break
PY
)
# shellcheck disable=SC2086
eval gcc -g -O1 -Wall -Wextra -Werror -fsanitize=address,undefined \
    -fno-sanitize-recover=undefined $FLAGS -o test-shmem-attach \
    "$HERE/test-shmem-attach.c" \
    -Wl,--start-group src/mesa/libmesa.a src/gallium/libgallium.a src/libvirgl.a \
    -lm -pthread -ldrm -lepoxy -lgbm -lX11 -ldrm_amdgpu -Wl,--end-group
ASAN_OPTIONS=detect_leaks=1 UBSAN_OPTIONS=print_stacktrace=0 ./test-shmem-attach 2>&1
