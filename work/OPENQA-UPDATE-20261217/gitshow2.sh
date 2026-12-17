
set -u
cd /srv/qubes-lab/repos/qubes-core-admin
echo "=== commits touching dispvm/dvmtemplate/qubesvm/tests init"
git log --format='%h %an | %s' v4.3.53..v4.3.55 -- qubes/vm/dispvm.py qubes/vm/mix/dvmtemplate.py qubes/vm/qubesvm.py qubes/tests/__init__.py qubes/app.py qubes/events.py
echo "=== diff dvmtemplate + qubesvm (non-dispvm parts)"
git diff v4.3.53 v4.3.55 -- qubes/vm/mix/dvmtemplate.py qubes/vm/qubesvm.py qubes/tests/__init__.py
echo "=== test_016 source at v4.3.55"
git show v4.3.55:qubes/tests/integ/dispvm.py > /tmp/dispvm_integ_4355.py
grep -n "def test_01[5-9]\|def _test_01[5-9]\|def wait_preload\|def _on_domain_add\|def cleanup_preload\|def tearDown\|class TC_21\|def setUp\|def _test_event_was_handled\|def _test_event_handler" /tmp/dispvm_integ_4355.py
