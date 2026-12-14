#!/bin/bash
# One-time setup of the test server inside the openQA web UI container image.
set -e

# The image keeps openQA's data and config behind links to a /data volume.
# Put real directories and files there, with the owners and modes the
# openQA package gives them (rpm -qlv openQA).
rm -f /etc/openqa/openqa.ini /etc/openqa/database.ini /etc/openqa/client.conf
rm -rf /var/lib/openqa/share/factory /var/lib/openqa/share/tests \
    /var/lib/openqa/images /var/lib/openqa/testresults
mkdir -p /var/lib/openqa/share/factory/{iso,hdd,repo,other} \
    /var/lib/openqa/share/tests /var/lib/openqa/images /var/lib/openqa/testresults
chown -R geekotest:root /var/lib/openqa/share /var/lib/openqa/images \
    /var/lib/openqa/testresults
printf '[global]\n[auth]\nmethod = Fake\n' > /etc/openqa/openqa.ini
printf '[production]\ndsn = DBI:Pg:dbname=openqa\n' > /etc/openqa/database.ini
printf '[localhost]\nkey = 1122334455667788\nsecret = AABBCCDDEEFF0011\n' \
    > /etc/openqa/client.conf
chown geekotest:root /etc/openqa/openqa.ini /etc/openqa/database.ini \
    /etc/openqa/client.conf
chmod 644 /etc/openqa/openqa.ini
chmod 640 /etc/openqa/database.ini /etc/openqa/client.conf

# PostgreSQL and the openQA database
mkdir -p /var/lib/pgsql /run/postgresql
chown -R postgres:postgres /var/lib/pgsql /run/postgresql
su postgres -c '/usr/share/postgresql/postgresql-script start'
su postgres -c /usr/bin/openqa-setup-db

# Apache as openqa_vm_setup.md sets it up (port 80). The image turns on
# Apache's SSL vhost; turn it off, port 443 is used by fake_forge.py below.
rm -f /etc/apache2/vhosts.d/openqa-ssl.conf
sed -i 's/^APACHE_SERVER_FLAGS=.*/APACHE_SERVER_FLAGS=""/' /etc/sysconfig/apache2
/usr/share/openqa/script/configure-web-proxy -p apache
apache2ctl -t
apache2ctl start

# nginx as openQA's script sets it up (port 8080): /assets goes to the web UI
/usr/share/openqa/script/configure-web-proxy -p nginx -P 8080
# The same with the optional /assets location of openqa-locations.inc
# enabled (port 8081): nginx serves the asset directory itself
cat > /etc/nginx/vhosts.d/openqa-assets-by-nginx.conf <<'EOF'
server {
    listen       8081;
    server_name  openqa-assets-by-nginx;

    location /assets {
        include vhosts.d/openqa-assets.inc;
    }

    include vhosts.d/openqa-endpoints.inc;
}
EOF
# The trigger API behind nginx (port 8082). The repository ships the uwsgi
# service, not the proxy part, so this block is the test's own.
cat > /etc/nginx/vhosts.d/gitlab-api.conf <<'EOF'
server {
    listen       8082;
    server_name  gitlab-api;

    location /api/ {
        include uwsgi_params;
        uwsgi_pass unix:/var/run/gitlab-api/api.sock;
    }
}
EOF
usermod -a -G www nginx
nginx -t
nginx

# openQA web UI
su geekotest -c /usr/share/openqa/script/openqa-webui-daemon \
    < /dev/null > /var/log/openqa-webui.log 2>&1 &
for i in $(seq 1 120); do
    curl -sf http://127.0.0.1:9526/api/v1/jobs > /dev/null 2>&1 && break
    sleep 0.5
done
curl -sf -o /dev/null http://127.0.0.1:9526/api/v1/jobs

# an API key for openqa-cli, and one product so that "isos" schedules a job
su postgres -c 'psql -q openqa' <<'SQL'
INSERT INTO users (username, email, fullname, nickname, is_operator, is_admin, t_created, t_updated)
VALUES ('geekotest', 'geekotest@localhost', 'Geekotest', 'geekotest', 1, 1, NOW(), NOW())
ON CONFLICT DO NOTHING;
INSERT INTO api_keys (key, secret, user_id, t_created, t_updated)
SELECT '1122334455667788', 'AABBCCDDEEFF0011', id, NOW(), NOW() FROM users WHERE username = 'geekotest'
ON CONFLICT DO NOTHING;
SQL
cat > /tmp/templates.json <<'JSON'
{
  "JobGroups": [{"group_name": "qubesos-pr", "template": "defaults:\n  x86_64:\n    machine: qemu\n    priority: 70\nproducts:\n  qubesos-devel-pull-requests-x86_64:\n    distri: qubesos\n    flavor: pull-requests\n    version: devel\nscenarios:\n  x86_64:\n    qubesos-devel-pull-requests-x86_64:\n      - system_tests_basic\n"}],
  "Machines": [{"backend": "qemu", "name": "qemu", "settings": [{"key": "QEMUCPU", "value": "qemu64"}]}],
  "Products": [{"arch": "x86_64", "distri": "qubesos", "flavor": "pull-requests", "settings": [], "version": "devel"}],
  "TestSuites": [{"description": "basic test", "name": "system_tests_basic", "settings": []}]
}
JSON
su geekotest -c 'openqa-load-templates --host http://localhost /tmp/templates.json'

# api.github.com and gitlab.com are answered by fake_forge.py on this host
mkdir -p /etc/fake-forge /run/fake-forge
cd /etc/fake-forge
openssl req -x509 -newkey rsa:2048 -nodes -days 7 -subj '/CN=test CA' \
    -keyout ca.key -out ca.pem 2> /dev/null
openssl req -newkey rsa:2048 -nodes -subj '/CN=gitlab.com' \
    -keyout server.key -out server.csr 2> /dev/null
printf 'subjectAltName=DNS:gitlab.com,DNS:api.github.com\n' > san.cnf
openssl x509 -req -in server.csr -CA ca.pem -CAkey ca.key -CAcreateserial \
    -days 7 -extfile san.cnf -out server.pem 2> /dev/null
echo '127.0.0.1 gitlab.com api.github.com' >> /etc/hosts
python3.12 /opt/e2e/fake_forge.py /run/fake-forge /etc/fake-forge/server.pem \
    /etc/fake-forge/server.key < /dev/null > /var/log/fake-forge.log 2>&1 &

# environment of the trigger API (EnvironmentFile of api/gitlab-api.service)
cat > /etc/default/gitlab-api <<'EOF'
GITHUB_WEBHOOK_KEY=test-webhook-key
USER_ALLOWLIST=maintainer
GITLAB_API_KEY=test
REQUESTS_CA_BUNDLE=/etc/fake-forge/ca.pem
VIRTUAL_ENV=/opt/gitlab-api-venv
HOME=/var/lib/openqa
EOF
echo setup done
