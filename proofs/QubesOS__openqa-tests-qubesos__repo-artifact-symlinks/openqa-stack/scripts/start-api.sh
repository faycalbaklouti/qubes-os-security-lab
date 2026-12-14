#!/bin/bash
# Start the trigger API the way api/gitlab-api.service does: User=geekotest,
# Group=www, WorkingDirectory=/var/lib/openqa/tests/qubesos/api,
# EnvironmentFile=/etc/default/gitlab-api, ExecStart=uwsgi --ini gitlab-api.ini
pkill -x uwsgi 2> /dev/null
for i in $(seq 1 100); do
    [ -S /var/run/gitlab-api/api.sock ] || break
    sleep 0.2
done
mkdir -p /var/run/gitlab-api
chown geekotest /var/run/gitlab-api
cd /var/lib/openqa/tests/qubesos/api || exit 1
set -a
. /etc/default/gitlab-api
set +a
setpriv --reuid=geekotest --regid=www --init-groups --inh-caps=-all \
    /opt/gitlab-api-venv/bin/uwsgi --ini gitlab-api.ini \
    < /dev/null > /var/log/gitlab-api.log 2>&1 &
for i in $(seq 1 100); do
    [ -S /var/run/gitlab-api/api.sock ] && break
    sleep 0.2
done
[ -S /var/run/gitlab-api/api.sock ]
