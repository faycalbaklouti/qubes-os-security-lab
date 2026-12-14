#!/bin/bash
# On the lab host: start a throwaway container, set it up, run all cases,
# copy the logs out and remove the container. host-run.sh MAIN FIX
set -e
cd "$(dirname "$0")"
MAIN=$1
FIX=$2
C=openqa-test-server
IMAGE=registry.opensuse.org/devel/openqa/containers15.6/openqa_webui:latest
mkdir -p out
podman rm -f $C > /dev/null 2>&1 || true
nice -n 19 podman run -d --name $C --hostname openqa-server $IMAGE sleep 86400 > /dev/null
trap 'podman rm -f $C > /dev/null 2>&1' EXIT
podman image inspect $IMAGE --format 'image {{.Id}} created {{.Created}}' > out/image.txt
podman exec $C mkdir -p /opt/e2e/archives /opt/e2e/out
for f in install.sh setup.sh start-api.sh run-cases.sh run-all.sh fake_forge.py mkzip.py; do
    podman cp $f $C:/opt/e2e/$f
done
for f in archives/*.zip; do podman cp $f $C:/opt/e2e/$f; done
nice -n 19 podman exec $C bash /opt/e2e/install.sh > out/install.log 2>&1
nice -n 19 podman exec $C bash /opt/e2e/setup.sh > out/setup.log 2>&1
podman exec $C rm -rf /var/lib/openqa/share/tests/qubesos
podman cp repo $C:/var/lib/openqa/share/tests/qubesos
podman exec $C bash -c 'chown -R geekotest /var/lib/openqa/share/tests/qubesos && git config --system --add safe.directory "*"'
nice -n 19 podman exec $C bash /opt/e2e/run-all.sh $MAIN $FIX /opt/e2e/out > out/run-all.log 2>&1
podman cp $C:/opt/e2e/out/. out/
podman exec $C bash -c 'for f in /var/log/openqa-webui.log /var/log/nginx/error.log /var/log/apache2/error_log; do echo "== $f"; tail -n 5 $f; done' > out/server-logs-tail.log 2>&1 || true
echo host run done
