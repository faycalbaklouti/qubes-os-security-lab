#!/bin/bash
# Run qubes-core-qrexec's own socket test suite on stock main and on main + the finding-01 fix,
# as an unprivileged user (like upstream CI), at most 15 minutes per tree.
set -u
OUT=/srv/audit/qrexec-fuzz/work/upstream-tests
mkdir -p "$OUT"
for v in qubes-core-qrexec-main qrexec-fix-main; do
  stage=$OUT/stage-$v; rm -rf "$stage"
  git clone -q "/srv/audit/qrexec-fuzz/work/wt/$v" "$stage"
  git -C "$stage" checkout -q --detach "$(git -C "/srv/audit/qrexec-fuzz/work/wt/$v" rev-parse HEAD)"
  chown -R 2000:2000 "$stage"
  {
    echo "# $v $(git -C "$stage" rev-parse HEAD) host=$(hostname) date=$(date -u +%FT%TZ) user=2000"
    timeout 900 podman run --rm --cpuset-cpus 0-7 --user 2000:2000 -e HOME=/tmp -v "$stage":/src:Z \
      localhost/u21-qrexec-tests bash -c 'cat /opt/vchan-socket.rev; cd /src && ./run-tests -v qrexec/tests/socket 2>&1 | tail -80'
    echo "# exit=$? end=$(date -u +%FT%TZ)"
  } > "$OUT/$v.log" 2>&1
  rm -rf "$stage"
  echo "== $v: $(grep -E '[0-9]+ (passed|failed)|# exit=' "$OUT/$v.log" | tail -2 | tr '\n' ' ')"
done
