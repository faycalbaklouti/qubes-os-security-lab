#!/bin/bash
# usage: shot.sh <name>  -> full-screen QMP screendump to /srv/e2e/if2/shots/<name>.png
mkdir -p /srv/e2e/if2/shots
/srv/e2e/scripts/qmp.py if2 screendump /srv/e2e/if2/vm/tmp.ppm >/dev/null && ffmpeg -loglevel error -y -i /srv/e2e/if2/vm/tmp.ppm /srv/e2e/if2/shots/$1.png && rm -f /srv/e2e/if2/vm/tmp.ppm && echo "shot $1 $(date -u +%FT%TZ) $(stat -c %s /srv/e2e/if2/shots/$1.png)B"
