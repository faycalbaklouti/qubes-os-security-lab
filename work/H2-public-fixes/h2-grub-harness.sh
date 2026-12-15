set -u
L=/srv/qubes-lab/runs/completion-20261212/H2-public-fixes
H=$L/harness/grub
mkdir -p $H/fake/grub $H/pre $H/post
for h in env err misc mm xen; do : > $H/fake/grub/$h.h; done
cp $L/h2-grub_harness.c $H/grub_harness.c
git -C $L/grub show fdo/master:grub-core/kern/xen/cmdline.c > $H/pre/cmdline.c
git -C $L/grub show h2/xen-cmdline:grub-core/kern/xen/cmdline.c > $H/post/cmdline.c
echo "fdo/master: $(git -C $L/grub rev-parse --short=12 fdo/master)  patched: $(git -C $L/grub rev-parse --short=12 h2/xen-cmdline)"
for v in pre post; do
  gcc -std=gnu11 -Wall -Wextra -Werror -Wno-unused-function -Wno-unused-parameter -Wno-sign-compare \
      -fsanitize=address,undefined -fno-omit-frame-pointer -g -I$H/$v -I$H/fake \
      -o $H/test-$v $H/grub_harness.c > $H/build-$v.log 2>&1 || { echo "BUILD_FAILED $v"; head -30 $H/build-$v.log; continue; }
  echo "== $v"
  ASAN_OPTIONS=detect_leaks=0 $H/test-$v > $H/run-$v.log 2>&1
  echo "exit=$?"
  grep -E "allocation|GRUB_|SUMMARY" $H/run-$v.log
done
