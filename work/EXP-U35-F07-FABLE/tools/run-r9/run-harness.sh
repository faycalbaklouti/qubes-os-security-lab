#!/bin/bash
# Runs inside the project's CI build image with the run dir mounted at /w.
# Builds libvirglrenderer.a (clang, ASan+UBSan) for each tree, links the
# blob-size cases of verify_virgl.c and the fuzzer target against it (libdrm and
# libdrm_amdgpu replaced by the mock in fuzz_drm.c, no GPU), and runs them.
set -u
W=/w
TREES="${TREES:-main patched reverted 1.3.0 1.3.0-patched draft-no-free}"
CASE_TREES="${CASE_TREES:-main patched reverted 1.3.0 1.3.0-patched}"
LSAN_TREES="${LSAN_TREES:-main patched draft-no-free 1.3.0-patched}"
JOBS="${JOBS:-8}"
mkdir -p $W/build $W/logs/harness
echo "date=$(date -u +%FT%TZ) $(cat $W/HOSTINFO)"
echo "image=$(cat $W/IMAGE)"
echo "compiler=$(clang-19 --version | head -1)"
for t in $TREES; do echo "tree $t = $(cat $W/src/$t.commit)"; done

# The mock in fuzz_drm.c, with its sparse memfds enlarged and the mock allocator's
# 256 MiB cap raised so a GEM buffer over 4 GiB can
# be created (the mock stores the size only; nothing is allocated for it).
sed -e 's/ftruncate(g_dev_memfd, 1 << 20)/ftruncate(g_dev_memfd, 512LL << 20)/' \
    -e 's/ftruncate(g_dmabuf_memfd, 65536)/ftruncate(g_dmabuf_memfd, 512LL << 20)/' \
    -e 's/alloc_buffer->alloc_size > (256ULL << 20)/alloc_buffer->alloc_size > (8ULL << 30)/' \
    $W/harness/fuzz_drm.c > $W/build/fuzz_drm.c
grep -q '(8ULL << 30)' $W/build/fuzz_drm.c || { echo "mock size cap not raised"; exit 1; }
cp $W/harness/verify_virgl.c $W/build/verify_virgl.c
CFLAGS_PKG="$(pkg-config --cflags libdrm libdrm_amdgpu epoxy gbm)"
LIBS_PKG="$(pkg-config --libs epoxy gbm x11) -lm -lpthread -ldl"

for t in $TREES; do
  S=$W/build/src-$t
  rm -rf "$S" "$W/build/$t"
  mkdir -p "$S"
  tar -C "$S" -xf "$W/src/$t.tar"
  echo "=== build $t"
  VREND_OPT=
  grep -q "'vrend'" "$S/meson_options.txt" && VREND_OPT=-Dvrend=true
  CC=clang-19 CXX=clang++-19 meson setup "$W/build/$t" "$S" -Ddefault_library=static \
    -Db_sanitize=address,undefined -Db_lundef=false \
    -Ddrm-renderers=amdgpu-experimental \
    $VREND_OPT -Dvenus=false -Dtests=false > "$W/logs/harness/meson-$t.log" 2>&1 ||
    { echo "BUILD FAIL meson $t"; tail -20 "$W/logs/harness/meson-$t.log"; exit 1; }
  ninja -j "$JOBS" -C "$W/build/$t" src/libvirglrenderer.a > "$W/logs/harness/ninja-$t.log" 2>&1 ||
    { echo "BUILD FAIL ninja $t"; tail -30 "$W/logs/harness/ninja-$t.log"; exit 1; }
  INCS="$(python3 - "$W/build/$t" <<'PY'
import json, os, shlex, sys
build = sys.argv[1]
for e in json.load(open(os.path.join(build, 'compile_commands.json'))):
    if not e['file'].endswith('drm/amdgpu/amdgpu_renderer.c'):
        continue
    args = e.get('arguments') or shlex.split(e['command'])
    dirs = []
    for i, a in enumerate(args):
        if a.startswith('-I'):
            d = a[2:] or args[i + 1]
            dirs.append('-I' + os.path.normpath(os.path.join(e['directory'], d)))
    print(' '.join(dict.fromkeys(dirs)))
    break
PY
) -I$S/src/drm/amdgpu -I$S/src/drm/drm-uapi $CFLAGS_PKG"
  echo "include flags $t: $INCS" >> "$W/logs/harness/incs.log"
  clang-19 -O1 -g -fsanitize=address,undefined $INCS "$W/build/verify_virgl.c" \
    "$W/build/$t/src/libvirglrenderer.a" $LIBS_PKG -o "$W/build/verify_$t" \
    > "$W/logs/harness/cc-verify-$t.log" 2>&1 ||
    { echo "BUILD FAIL verify $t"; tail -30 "$W/logs/harness/cc-verify-$t.log"; exit 1; }
  clang-19 -O1 -g -fsanitize=fuzzer,address,undefined $INCS "$W/build/fuzz_drm.c" \
    "$W/build/$t/src/libvirglrenderer.a" $LIBS_PKG -o "$W/build/fuzz_$t" \
    > "$W/logs/harness/cc-fuzz-$t.log" 2>&1 ||
    { echo "BUILD FAIL fuzz $t"; tail -30 "$W/logs/harness/cc-fuzz-$t.log"; exit 1; }
done

run() {
  local t=$1 label=$2
  shift 2
  local out="$W/logs/harness/$t-$label.log"
  (cd "$W/build" && ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 \
     UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1 FUZZ_DRM_DRIVER=amdgpu \
     timeout 60 "$@") > "$out" 2>&1
  local rc=$?
  local key
  key=$(grep -m2 -E '^RESULT|ERROR: AddressSanitizer|runtime error|^Executed|in drm_timeline_fini' "$out" | tr '\n' ' ')
  printf '  %-13s %-28s rc=%-4s %s\n' "$t" "$label" "$rc" "$key"
}

echo
echo "=== cases (rc 0 = clean exit, 3 = page after the mapping unmapped, 4 = canary past the slot overwritten; RESULT lines come from verify_virgl.c)"
for t in $CASE_TREES; do
  for c in oversize-unmap oversize-unmap-touch undersize-map-fixed unaligned-blob \
           huge-blob shareable-oversize large-buffer-mismatch \
           control-exact control-page-rounded control-map-fixed-exact \
           control-shareable-exact control-large-buffer-exact; do
    run "$t" "$c" ./verify_$t "$c"
  done
  run "$t" fuzzer-input-157B ./fuzz_$t "$W/harness/fuzzer-input-blob-size.bin" -runs=1
done

echo
echo "=== leak check: LeakSanitizer on, blobs the fix rejects (control: an accepted blob)"
for t in $LSAN_TREES; do
  for c in oversize-unmap shareable-oversize control-exact; do
    out="$W/logs/harness/lsan-$t-$c.log"
    (cd "$W/build" && ASAN_OPTIONS=detect_leaks=1 FUZZ_DRM_DRIVER=amdgpu \
       timeout 60 ./verify_$t "$c") > "$out" 2>&1
    rc=$?
    res=$(grep -m1 '^RESULT' "$out" | sed 's/^RESULT [^:]*: //')
    sum=$(grep -m1 'SUMMARY: AddressSanitizer' "$out" || echo 'no leak reported')
    printf '  %-13s %-24s rc=%-3s %s | %s | amdgpu_object_create in leak stacks: %s\n' \
      "$t" "$c" "$rc" "$res" "$sum" "$(grep -c amdgpu_object_create "$out")"
  done
done

echo
echo "=== strace: mappings of the GPU device fd and what happens to them"
for t in $CASE_TREES; do
  for c in oversize-unmap undersize-map-fixed; do
    tr_out="$W/logs/harness/strace-$t-$c.txt"
    (cd "$W/build" && ASAN_OPTIONS=detect_leaks=0 FUZZ_DRM_DRIVER=amdgpu \
       timeout 60 strace -f -e trace=mmap,munmap -o "$tr_out" ./verify_$t "$c" > /dev/null 2>&1)
    echo "--- $t $c"
    python3 - "$tr_out" <<'PY'
import re, sys
shared = set()
for line in open(sys.argv[1]):
    body = line.split(None, 1)[1].rstrip() if line[:1].isdigit() else line.rstrip()
    m = re.match(r'mmap\((\w+), (\d+), .*MAP_SHARED.* = (0x[0-9a-f]+)$', body)
    if m:
        shared.add(m.group(3))
        print('    ' + body)
        continue
    m = re.match(r'munmap\((0x[0-9a-f]+), (\d+)\)', body)
    if m and m.group(1) in shared:
        print('    ' + body)
        continue
    if body.startswith('--- SIGSEGV') or body.startswith('+++'):
        print('    ' + body)
PY
  done
done
echo "end=$(date -u +%FT%TZ)"
