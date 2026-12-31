#!/bin/bash
# usage: mesa_vdrm.sh TREE   (a qubes-mesa checkout)
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
TREE=$(cd "$1" && pwd)
CACHE=${CACHE_DIR:-$HERE/../../_cache}
mkdir -p "$CACHE"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

TGZ=$CACHE/mesa-26.3.3.tar.xz
want=$(cut -d' ' -f1 "$TREE/mesa-26.3.3.tar.xz.sha512")
if ! { [ -f "$TGZ" ] && [ "$(sha512sum "$TGZ" | cut -d' ' -f1)" = "$want" ]; }; then
    curl -fsSL -o "$TGZ" https://archive.mesa3d.org/mesa-26.3.3.tar.xz
fi
[ "$(sha512sum "$TGZ" | cut -d' ' -f1)" = "$want" ] || { echo "mesa tarball checksum mismatch"; exit 2; }

SRC=$WORK/mesa
mkdir -p "$SRC"
tar -xJf "$TGZ" -C "$SRC" --strip-components=1 \
    mesa-26.3.3/include mesa-26.3.3/src/util mesa-26.3.3/src/c11 \
    mesa-26.3.3/src/virtio/vdrm mesa-26.3.3/src/virtio/virtio-gpu \
    mesa-26.3.3/src/amd/common/ac_gpu_info.c \
    mesa-26.3.3/src/amd/vulkan/winsys/amdgpu/radv_amdgpu_bo.c
(cd "$SRC" && patch -p1 -s < "$TREE/0001-vdrm-client-buffer-support.patch") \
    || { echo "0001-vdrm-client-buffer-support.patch does not apply to mesa-26.3.3"; exit 2; }

INC=(-isystem include -isystem src -isystem src/virtio/vdrm -isystem src/virtio/virtio-gpu
     -isystem include/drm-uapi -isystem src/util -I/usr/include/libdrm)
DEFS=(-DHAVE_STRUCT_TIMESPEC -DHAVE_PTHREAD -DHAVE_THRD_CREATE -D_GNU_SOURCE
      -DUTIL_ARCH_LITTLE_ENDIAN=1 -DUTIL_ARCH_BIG_ENDIAN=0)
WARN=(-std=gnu11 -g -Wall -Wextra -Wno-unused-parameter -Werror -fsanitize=address,undefined
      -fno-sanitize-recover=undefined)

build() {
    (cd "$SRC" && gcc -std=gnu11 -w -c "${DEFS[@]}" $2 "${INC[@]}" src/util/simple_mtx.c -o "$WORK/simple_mtx-$1.o" &&
        gcc -std=gnu11 -w -c "${DEFS[@]}" $2 "${INC[@]}" src/util/u_call_once.c -o "$WORK/u_call_once-$1.o" &&
        gcc "${WARN[@]}" "${DEFS[@]}" $2 "${INC[@]}" \
            src/virtio/vdrm/vdrm_virtgpu.c "$HERE/mesa_vdrm_test.c" \
            "$WORK/simple_mtx-$1.o" "$WORK/u_call_once-$1.o" \
            -o "$WORK/test-$1" -lpthread) > "$WORK/build-$1.log" 2>&1
}
build asserts "" && build ndebug -DNDEBUG || { cat "$WORK"/build-*.log; exit 2; }
echo "built with -Wall -Wextra -Werror -fsanitize=address,undefined (asserts on and NDEBUG)"

run() {
    local id=$1 what=$2 scenario=$3 variant
    for variant in asserts ndebug; do
        if timeout 20 "$WORK/test-$variant" "$scenario" > "$WORK/out" 2>&1; then
            pass "$id" "$what ($variant)"
        else
            fail "$id" "$what ($variant)"
        fi
        grep -E '^(connect|offset|alignment|rsp_mem_len|shmem|bo_create)|ERROR: |runtime error|Assertion' "$WORK/out" | head -3 | sed 's/^/    /'
    done
}

run mesa-vdrm "waits for a host that sets the offset late and then connects" offset-late
run mesa-vdrm "connects with a valid response offset" offset-valid
run mesa-vdrm "gives up when the host never sets the response offset" offset-never
run mesa-vdrm "rejects a response offset past the end of the buffer" offset-too-large
run mesa-vdrm "rejects a response offset at the end of the buffer" offset-at-end
run mesa-vdrm "rejects a response offset one byte before the end of the buffer" offset-last-byte
run mesa-vdrm "rejects a response offset inside the shmem header" offset-in-header
run mesa-vdrm "rejects a blob alignment that is not a power of two" alignment-not-pot
run mesa-vdrm "creates the shmem blob aligned and unmaps all of it on close" shmem-aligned
run mesa-vdrm "does not wrap the size of a huge buffer to zero" bo-create-wraps
run mesa-vdrm "still creates an ordinary buffer rounded to the alignment" bo-create-normal

finish
