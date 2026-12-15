set -u
cd /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/qubes-core-qrexec
echo "### spec BuildRequires / packages"
grep -n -E '^(Name|Version|Release|BuildRequires|%package|Requires|Source0|%files)' rpm_spec/qubes-qrexec.spec.in | head -80
ls rpm_spec/ ; cat .qubesbuilder 2>/dev/null | head -30
echo "### tests: class layout around RemoteVM tests"
git show origin/main:qrexec/tests/policy/parser.py > /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/tests-parser-main.py
grep -n -E '^class |    def test_1[0-9][0-9]|    def gen_req|def patch_system_info|_SYSTEM_INFO =' /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/tests-parser-main.py | sed -n '1,200p' | awk -F: '$1>1900 && $1<2700 || /class |gen_req|patch_system_info|_SYSTEM_INFO/'
echo "### dom0-target tests with requested_source (is the missing policy_source deliberate?)"
grep -n -B3 -A28 'def _test_13[0-9]\|def _test_129' /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/tests-parser-main.py | sed -n '1,140p'
