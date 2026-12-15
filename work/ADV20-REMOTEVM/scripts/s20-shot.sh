set -u
W=/srv/qubes-lab/runs/ADV20-REMOTEVM; mkdir -p $W/shots
which convert pnmtopng ffmpeg magick 2>&1 | head; python3 -c 'import PIL; print("PIL", PIL.__version__)' 2>&1
/srv/e2e/scripts/qmp.py adv20a screendump $W/shots/a-000-greeter.ppm
sleep 1; ls -la $W/shots/
if which pnmtopng >/dev/null 2>&1; then pnmtopng $W/shots/a-000-greeter.ppm > $W/shots/a-000-greeter.png; else ffmpeg -loglevel error -y -i $W/shots/a-000-greeter.ppm $W/shots/a-000-greeter.png; fi
ls -la $W/shots/
