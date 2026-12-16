
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq >/dev/null
apt-get install -y -qq make gcc clang-format linux-headers-generic kmod git curl >/dev/null
KV=$(ls /lib/modules | sort -V | tail -1); echo "headers: $KV"; clang-format --version
git config --global --add safe.directory '*'
for ref in origin/main pr685; do
  rm -rf /b && git clone -q /src /b && cd /b && git checkout -q $ref
  echo "=== $ref $(git rev-parse --short HEAD) tree $(git rev-parse HEAD^{tree})"
  make KERNELRELEASE=$KV KERNEL_DIR=/lib/modules/$KV/build v4l2loopback.ko 2>&1 | grep -E 'warning|error|LD \[M\]|CC \[M\]' || true
  ls -l v4l2loopback.ko
  # CI lint: make clang-format && git diff --exit-code (kernel .clang-format)
  make clang-format >/dev/null 2>&1 && git diff --stat --exit-code && echo "clang-format: clean" || echo "clang-format: DIFF"
  cd /
done
