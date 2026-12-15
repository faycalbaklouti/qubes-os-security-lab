#!/bin/bash
set -u
rm -rf /srv/lanes/EXP-U35-F07-FABLE/tmp/recipe-r9 && mkdir -p /srv/lanes/EXP-U35-F07-FABLE/tmp/recipe-r9/folder
cp -r /srv/lanes/EXP-U35-F07-FABLE/work/pf-r9/virgl__virglrenderer__amdgpu-gem-blob-size/harness /srv/lanes/EXP-U35-F07-FABLE/work/pf-r9/virgl__virglrenderer__amdgpu-gem-blob-size/patch /srv/lanes/EXP-U35-F07-FABLE/tmp/recipe-r9/folder/
cp /srv/lanes/EXP-U35-F07-FABLE/work/recipe-r9/recipe.sh /srv/lanes/EXP-U35-F07-FABLE/tmp/recipe-r9/recipe.sh
(cd /srv/lanes/EXP-U35-F07-FABLE/work/pf-r9/virgl__virglrenderer__amdgpu-gem-blob-size && sha256sum harness/* patch/*) > /srv/lanes/EXP-U35-F07-FABLE/work/recipe-r9/folder.sha256
(cd /srv/lanes/EXP-U35-F07-FABLE/tmp/recipe-r9/folder && sha256sum -c --quiet /srv/lanes/EXP-U35-F07-FABLE/work/recipe-r9/folder.sha256) && echo STAGED-IDENTICAL
cd /srv/lanes/EXP-U35-F07-FABLE/tmp/recipe-r9/folder
echo "start $(date -u +%FT%TZ) $(. /etc/os-release; echo $PRETTY_NAME) $(podman --version) user=$(whoami) load=$(cut -d' ' -f1-3 /proc/loadavg)"
nice -n 19 bash -e ../recipe.sh
echo "RECIPE-EXIT $? $(date -u +%FT%TZ)"
ls run/logs/harness | wc -l
podman ps -a --format '{{.Names}}' | grep -c virgl || true
