#!/bin/bash
# Harness check for patch 3 (error reporting). Not a live test.
cd "$(dirname "$0")"
python3 -c "import socket,os,time; s=socket.socket(socket.AF_UNIX); p=\"agent.sock\"; os.path.exists(p) and os.unlink(p); s.bind(p); s.listen(5); time.sleep(20)" &
sleep 1
echo "## $(python3 -V)"
for v in 12 123; do
  echo "== filter from patches $( [ $v = 12 ] && echo "1+2" || echo "1+2+3")"
  echo "-- agent socket missing:"; python3 filter-$v /nonexistent.sock </dev/null 2>err; echo "exit $?"; cat err | tail -1; echo "stderr lines: $(wc -l < err)"
  echo "-- client closes in the middle of a message:"; printf "\0\0\0\x10\x0b" | python3 filter-$v agent.sock 2>err; echo "exit $?"; tail -1 err; echo "stderr lines: $(wc -l < err)"
done
kill %1; rm -f agent.sock err
