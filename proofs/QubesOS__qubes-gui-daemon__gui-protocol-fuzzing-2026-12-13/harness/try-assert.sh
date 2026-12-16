#!/bin/bash
mkdir -p /tmp/t
python3 /work/harness/mk-assert-seed.py /tmp/t/a1 -16384 -6144
python3 /work/harness/mk-assert-seed.py /tmp/t/a2 -16384 100
python3 /work/harness/mk-assert-seed.py /tmp/t/a3 100 -6144
python3 /work/harness/mk-assert-seed.py /tmp/t/a4 -16000 -6000
for f in a1 a2 a3 a4; do
  for TAG in mainwm r43wm; do
    echo "=========== $f $TAG wm=1"
    U22_WM_ON=1 bash /work/harness/replay.sh $TAG verbose /tmp/t/$f 2>&1 | grep -E "U22-|replay rc|XMoveResizeWindow|process_xevent_configure|force_on_screen|reparent|SUMMARY|deadly|Assertion" | cut -c1-230 | tail -9
  done
done
echo "=========== a1 mainwm wm=1 FAITHFUL"
U22_WM_ON=1 bash /work/harness/replay.sh mainwm default /tmp/t/a1 faithful 2>&1 | grep -E "U22-|replay rc|SUMMARY|deadly" | cut -c1-200
echo "=========== a1 main without WM"
bash /work/harness/replay.sh main verbose /tmp/t/a1 2>&1 | grep -E "U22-|replay rc|XMoveResizeWindow|SUMMARY" | cut -c1-200 | tail -5
cp /tmp/t/a1 /out/assert-seed-a1 2>/dev/null
