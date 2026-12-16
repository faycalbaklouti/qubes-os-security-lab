#!/bin/sh
set -u
. /root/e2e/U45A2/env.sh
exec > "$d/logs/tests.log" 2>&1
export PYTHONDONTWRITEBYTECODE=1
. "$d/prefs.sh"
trap mdvm_restore EXIT
qubes-prefs management_dispvm "$DVM"
cd /usr/share/ansible
swap() {
    rpm -Uvh --oldpackage --replacepkgs "$d/rpms/$1"
    rpm -q qubes-ansible qubes-ansible-tests
    python3 -c 'import sys; sys.path.append("/usr/share/ansible/collections"); from ansible_collections.qubesos.security.plugins.strategy import qubes_proxy as m; print(m.__file__)'
    sha256sum /usr/share/ansible/collections/ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py
}
NEW='ignores_existing_qube_named_as_mgmt_dispvm or stops_mgmt_dispvm_when_policy_setup_fails'
for arm in shipped:qubes-ansible-1.4.3-1.fc41.noarch.rpm main-before:qubes-ansible-1.4.3-1.fc41.main.noarch.rpm fix:qubes-ansible-1.4.3-1.fc41.fix.noarch.rpm main-after-revert:qubes-ansible-1.4.3-1.fc41.main.noarch.rpm; do
    echo "===== new tests, $arm"
    swap "${arm#*:}"
    echo "\$ python3 -m pytest -v -p no:cacheprovider tests/qubes/test_proxy.py -k '$NEW'"
    python3 -m pytest -v -p no:cacheprovider tests/qubes/test_proxy.py -k "$NEW"
    echo "PYTEST_RC=$?"
done
for arm in main:qubes-ansible-1.4.3-1.fc41.main.noarch.rpm fix:qubes-ansible-1.4.3-1.fc41.fix.noarch.rpm; do
    echo "===== whole tests/qubes/test_proxy.py, $arm"
    swap "${arm#*:}"
    echo "\$ python3 -m pytest -v -p no:cacheprovider tests/qubes/test_proxy.py"
    python3 -m pytest -v -p no:cacheprovider tests/qubes/test_proxy.py
    echo "PYTEST_RC=$?"
done
qvm-ls --raw-data --fields NAME,CLASS,STATE | grep -E '^(disp-mgmt-|test-)' || echo "no disp-mgmt-* or test-* qube left"
