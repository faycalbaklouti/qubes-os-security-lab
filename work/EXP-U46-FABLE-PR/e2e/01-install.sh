set -e
echo "== install $(date -u +%FT%TZ)"
zypper --non-interactive --gpg-auto-import-keys in -y unzip nginx python312 python312-pip python312-devel gcc make git-core openssl curl util-linux iproute2 > /tmp/zypper.log 2>&1 || { tail -40 /tmp/zypper.log; exit 1; }
tail -5 /tmp/zypper.log
rpm -q openQA openQA-client apache2 nginx unzip python312 postgresql-server git-core
python3.12 -m venv /opt/gitlab-api-venv
/opt/gitlab-api-venv/bin/pip -q install flask pyjwt python-dateutil requests pyflakes cryptography > /tmp/pip.log 2>&1 || { tail -30 /tmp/pip.log; exit 1; }
/opt/gitlab-api-venv/bin/pip -q install uwsgi > /tmp/pip-uwsgi.log 2>&1 || { tail -40 /tmp/pip-uwsgi.log; exit 1; }
/opt/gitlab-api-venv/bin/pip freeze | grep -i -E 'flask|jwt|dateutil|requests|uwsgi|pyflakes|werkzeug'
/opt/gitlab-api-venv/bin/uwsgi --version
rpm -qf /etc/openqa/client.conf 2>&1; rpm -qlv openQA-client 2>/dev/null | grep -E 'client.conf'; rpm -qa | grep -i -E '^openQA' | sort
echo "== install done $(date -u +%FT%TZ)"
