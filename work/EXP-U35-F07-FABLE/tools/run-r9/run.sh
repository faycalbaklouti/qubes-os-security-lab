#!/bin/bash
# Final proof run r9: run the staged inputs once with the existing driver (run-all.sh) on aws4 or aws3 when their
# capacity check says OK, otherwise on aws2 at the lowest CPU priority (a few minutes of small builds).
set -u
L=/srv/lanes/EXP-U35-F07-FABLE
S=$L/work/run-r9
OUT=$L/work/run-copy-r9
SSH="ssh -o BatchMode=yes -o ConnectTimeout=20 -o ServerAliveInterval=30"
FILES="IMAGE run-all.sh run-ci.sh run-harness.sh src harness"
H=
for h in aws4 aws3; do
  o=$(timeout 90 $SSH "$h" 'sh /srv/e2e/scripts/lab-capacity.sh 8' 2>&1 | head -1)
  echo "CHECK $(date -u +%FT%TZ) $h $o"
  case "$o" in "CAPACITY OK"*) H=$h; break;; esac
done
rm -rf "$OUT" && mkdir -p "$OUT"
if [ -n "$H" ]; then
  RUN=/srv/e2e/runs/EXP-U35-F07-FABLE-r9
  timeout 120 $SSH "$H" "rm -rf $RUN && mkdir -p $RUN" || { echo "STAGE-FAILED mkdir"; exit 1; }
  (cd "$S" && timeout 900 scp -q -r $FILES "$H:$RUN/") || { echo "STAGE-FAILED scp"; exit 1; }
  timeout 120 $SSH "$H" "cd $RUN && sha256sum -c --quiet && echo STAGED-OK" < "$S/inputs.sha256" ||
    { echo "STAGE-FAILED sha256"; exit 1; }
  timeout 7200 $SSH "$H" "cd $RUN && chmod +x run-*.sh && nice -n 10 bash ./run-all.sh $RUN; echo \"run-all exit=\$?\"; cat HOSTINFO"
  timeout 600 scp -q -r "$H:$RUN/logs" "$H:$RUN/HOSTINFO" "$OUT/" || { echo "COPY-FAILED"; exit 1; }
  timeout 300 $SSH "$H" "rm -rf $RUN; ls -d $RUN 2>/dev/null; podman ps -a --format '{{.Names}}' | grep -c virgl-blob-size"
else
  RUN=$L/tmp/run-r9
  echo "RUN-ON aws2 (aws4 and aws3 both CAPACITY WAIT)"
  rm -rf "$RUN" && mkdir -p "$RUN" || exit 1
  (cd "$S" && cp -r $FILES "$RUN/") || exit 1
  (cd "$RUN" && sha256sum -c --quiet "$S/inputs.sha256") && echo "STAGED-OK" || { echo "STAGE-FAILED"; exit 1; }
  (cd "$RUN" && chmod +x run-*.sh && nice -n 19 bash ./run-all.sh "$RUN"; echo "run-all exit=$?"; cat HOSTINFO)
  cp -r "$RUN/logs" "$RUN/HOSTINFO" "$OUT/" || { echo "COPY-FAILED"; exit 1; }
  rm -rf "$RUN"
  podman ps -a --format '{{.Names}}' | grep -c virgl-blob-size
fi
cp -r "$S/IMAGE" "$S/inputs.sha256" "$OUT/" && mkdir -p "$OUT/src" && cp "$S"/src/*.commit "$OUT/src/"
echo "RUN-DONE $(date -u +%FT%TZ) host=${H:-aws2}"
