mkdir -p /tmp/rh/e
echo '$ freebsd-version -ku'; freebsd-version -ku
echo '$ chflags -fRh schg -- /tmp/rh/e   (form used by PR #14 head 86d7cc8 in exec.poststart)'
chflags -fRh schg -- /tmp/rh/e 2>&1; echo "exit=$?"
ls -lod /tmp/rh/e
