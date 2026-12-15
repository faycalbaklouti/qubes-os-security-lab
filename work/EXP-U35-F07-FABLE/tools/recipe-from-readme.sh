git clone https://gitlab.freedesktop.org/virgl/virglrenderer.git vr
mkdir -p run/src run/harness run/t-main run/t-patched
cp harness/run-harness.sh run/
cp harness/fuzz_drm.c harness/verify_virgl.c run/harness/
xxd -r harness/fuzzer-input-blob-size.bin.hex run/harness/fuzzer-input-blob-size.bin
cd run
echo registry.freedesktop.org/mesa/mesa/debian/x86_64_build:20260923-rust-cross--20261111-sccache--7415b871--aec7a6ce7bb38902c70641526f6611e27141784a > IMAGE
uname -srm > HOSTINFO
git -C ../vr archive 8b5ac358b3cb | tar -x -C t-main
cp -a t-main/. t-patched/
patch -d t-patched -p1 < ../patch/0001-drm-amdgpu-Validate-blob-size-of-GEM-buffers.patch
for t in main patched; do tar --owner=0 --group=0 -C t-$t -cf src/$t.tar . && echo "$t tree" > src/$t.commit; done
podman run --rm --cap-add SYS_PTRACE -v "$PWD:/w" \
  -e TREES="main patched" -e CASE_TREES="main patched" -e LSAN_TREES="main patched" \
  "$(cat IMAGE)" bash /w/run-harness.sh
