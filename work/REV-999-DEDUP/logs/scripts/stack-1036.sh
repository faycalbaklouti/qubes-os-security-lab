#!/bin/bash
# qubes-core-admin#1036 (api/internal: drop expired firewall rules on resume) on top of the revised #999 and on main:
# its commit must apply and its test must pass in both places. usage: stack-1036.sh (on the host; tests in the container)
set -u
W=/srv/lanes/REV-999-DEDUP/tmp/work
C=rev999-fc41-b
echo "revision:            $(git -C $W/rev log -1 --format='%H %s')"
echo "#1036 as submitted:  $(git -C $W/qca log -1 --format='%H %s' origin/pr/1036)  (parent $(git -C $W/qca rev-parse --short origin/pr/1036~1))"
echo "#1036 on revision:   $(git -C $W/stack1036 log -1 --format='%H %s')  (parent $(git -C $W/stack1036 rev-parse --short HEAD~1))"
echo "#1036 on main:       $(git -C $W/main1036 log -1 --format='%H %s')  (parent $(git -C $W/main1036 rev-parse --short HEAD~1))"
echo "patch-id as submitted / on the revision / on main:"
for d in "$W/qca origin/pr/1036" "$W/stack1036 HEAD" "$W/main1036 HEAD"; do set -- $d; git -C $1 show $2 | git patch-id --stable | cut -d' ' -f1; done
echo "git apply --check of the PR's diff: on the revision: $(git -C $W/rev apply --check $W/live/pr1036.diff && echo ok); on main: $(git -C $W/main apply --check $W/live/pr1036.diff && echo ok)"
for arm in stack1036 main1036; do
  echo "===== $arm: ./run-tests -q qubes/tests/api_internal.py qubes/tests/firewall.py qubes/tests/vm/mix/net.py"
  podman exec -w /w/$arm -e QUBES_TEST_SKIP_DEP=1 -e PYTHONPATH=test-packages:/opt/qubes-core-qrexec $C \
    timeout 900 ./run-tests -q -rfE -p no:cacheprovider qubes/tests/api_internal.py qubes/tests/firewall.py qubes/tests/vm/mix/net.py 2>&1 | grep -E 'passed|failed|^FAILED|^ERROR'
  echo "===== $arm: #1036's own test, from a run of its whole module"
  podman exec -w /w/$arm -e QUBES_TEST_SKIP_DEP=1 -e PYTHONPATH=test-packages:/opt/qubes-core-qrexec $C \
    timeout 900 ./run-tests -rfE -p no:cacheprovider -v qubes/tests/api_internal.py 2>&1 | grep -E 'suspend_post|passed|failed'
done
echo STACK-DONE
