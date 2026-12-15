#!/bin/bash
# shot.sh <name>: full-screen QMP screendump of lab exp-u14-r2 as PNG (lane EXP-U14-VER-R2)
set -eu
mkdir -p /srv/e2e/exp-u14-r2/work/shots
OUT=/srv/e2e/exp-u14-r2/work/shots/$1.png
python3 /srv/e2e/scripts/qmp.py exp-u14-r2 cmd "{\"execute\":\"screendump\",\"arguments\":{\"filename\":\"$OUT\",\"format\":\"png\"}}" >/dev/null
echo "$(date -u +%FT%TZ) $1 $(python3 -c "from PIL import Image; im=Image.open('$OUT'); print(im.size, len(set(im.convert('RGB').resize((160,100)).getdata())), 'colors')")" | tee -a /srv/e2e/exp-u14-r2/work/shots/index.txt
