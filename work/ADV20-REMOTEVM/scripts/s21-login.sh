set -u
W=/srv/qubes-lab/runs/ADV20-REMOTEVM
/srv/e2e/scripts/qmp.py adv20a type 'qubeslab\n'
sleep 25
/srv/e2e/scripts/qmp.py adv20a screendump $W/shots/a-001-after-login.ppm
sleep 1
ffmpeg -loglevel error -y -i $W/shots/a-001-after-login.ppm $W/shots/a-001-after-login.png && rm -f $W/shots/a-001-after-login.ppm $W/shots/a-000-greeter.ppm
ls -la $W/shots/
