#!/bin/bash
# Packages the test server needs on top of the openQA web UI image, and a
# Python 3.12 environment for the trigger API (the file needs 3.12 syntax;
# the distribution's uwsgi plugin is built for Python 3.6).
set -e
zypper --non-interactive --gpg-auto-import-keys in -y unzip nginx python312 \
    python312-pip python312-devel gcc make git-core openssl curl util-linux \
    iproute2 > /tmp/zypper.log 2>&1 || { tail -40 /tmp/zypper.log; exit 1; }
python3.12 -m venv /opt/gitlab-api-venv
/opt/gitlab-api-venv/bin/pip -q install flask pyjwt python-dateutil requests \
    pyflakes uwsgi > /tmp/pip.log 2>&1 || { tail -40 /tmp/pip.log; exit 1; }
echo install done
