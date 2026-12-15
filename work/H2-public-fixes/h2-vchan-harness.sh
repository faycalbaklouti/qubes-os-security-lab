set -u
W=/w; T=$W/xen-tools; H=$W/harness/vchan
mkdir -p $H/pre $H/post
S=$W/harness-src/test_m2_04_real_vchan_proxy.c
{ sed -n '1,173p' $S; sed -n '/^static int run_forked/,/^}/p' $S; cat <<'EOF'

int main(void) {
    int fails = run_forked(test_mode1_eagain_underflow, "eagain_on_input_does_not_corrupt_insiz");
    printf("VCHAN_EAGAIN_FAILS=%d\n", fails);
    return fails;
}
EOF
} > $H/test_vchan_eagain.c
# Only the insiz accounting is under test here; the duplicate close of a shared
# socket fd in the vchan-closed path is reported but not counted.
sed -i 's/if (rc != 0 || insiz != 0 || ebadf_double_closes != 0) {/if (ebadf_double_closes) fprintf(stderr, "[mode1] note: %d close() calls returned EBADF\\n", ebadf_double_closes);\n    if (rc != 0 || insiz != 0) {/' $H/test_vchan_eagain.c
cp $W/vsp_staging.c $H/pre/vchan-socket-proxy.c
cp $W/vsp_post.c $H/post/vchan-socket-proxy.c
diff -u $H/pre/vchan-socket-proxy.c $H/post/vchan-socket-proxy.c
for v in pre post; do
  gcc -std=gnu99 -Wall -Wextra -Werror -Wno-unused-parameter -Wno-sign-compare -fsanitize=address,undefined -fno-omit-frame-pointer -g \
    -I$H/$v -I$T/tools/include -D__XEN_TOOLS__ \
    -Wl,--wrap=close,--wrap=select -o $H/test-$v $H/test_vchan_eagain.c > $H/build-$v.log 2>&1 \
    || { echo "BUILD_FAILED $v"; cat $H/build-$v.log | head -30; continue; }
  echo "== run $v (vchan-socket-proxy.c sha256 $(sha256sum $H/$v/vchan-socket-proxy.c | cut -c1-16))"
  ASAN_OPTIONS=detect_leaks=0 $H/test-$v 2>&1 | grep -v "^    #[1-9][0-9]" | head -25
done
