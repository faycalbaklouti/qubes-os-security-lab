#!/bin/bash
# EXP-U23 finding 04: protect backup-restore-* tags from non-dom0 callers (qubes-core-admin main), three-arm unit test.
set -u
cd /srv/e2e/u23/unit/qubes-core-admin || exit 1
echo "=== f04 unit run $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(python3 --version 2>&1)"
git checkout -q -B fix/protect-backup-restore-tags origin/main 2>/dev/null || git checkout -q -B fix/protect-backup-restore-tags d6f47cb
git checkout -q -- . ; git log -1 --format='base: %H %cd %s'
grep -n "PROTECTED_TAG_PREFIXES" qubes/ext/admin.py
python3 - <<'PY'
p = "qubes/tests/ext_admin.py"
s = open(p).read()
anchor = "    def test_001_derived_tags_permission(self):"
assert anchor in s and "test_002_backup_restore_tags_permission" not in s
new = '''    def test_002_backup_restore_tags_permission(self):
        dom0 = mock.MagicMock(spec=qubes.vm.adminvm.AdminVM)
        for tag in (
            "backup-restore-mgmt",
            "backup-restore-in-progress",
            "backup-restore-storage",
        ):
            for event in (
                "admin-permission:admin.vm.tag.Set",
                "admin-permission:admin.vm.tag.Remove",
            ):
                with self.subTest(tag=tag, event=event):
                    with self.assertRaises(qubes.exc.PermissionDenied):
                        self.ext.on_tag_set_or_remove("test-vm1", event, tag)
                    # Dom0 manages them during a restore
                    self.ext.on_tag_set_or_remove(dom0, event, tag)

'''
s = s.replace(anchor, new + anchor, 1)
open(p, "w").write(s)
PY
rm -rf test-packages/qubes.egg-info; git checkout -q -- test-packages; python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1
run() { PYTHONPATH=test-packages:../qubes-core-qrexec QUBES_TEST=1 timeout 900 python3 -m pytest -q -p no:cacheprovider -rf "$@" 2>&1; }
echo "=== ARM 1: main + new test only"
run qubes/tests/ext_admin.py | grep -E "^FAILED|passed|failed" | head -5
echo "=== ARM 2: with the fix"
sed -i 's/^PROTECTED_TAG_PREFIXES = ("created-by-", "guivm-", "audiovm-", "relayvm-")$/PROTECTED_TAG_PREFIXES = (\n    "created-by-",\n    "guivm-",\n    "audiovm-",\n    "relayvm-",\n    "backup-restore-",\n)/' qubes/ext/admin.py
grep -n -A7 "^PROTECTED_TAG_PREFIXES" qubes/ext/admin.py
run qubes/tests/ext_admin.py | tail -1
run qubes/tests/api_admin.py qubes/tests/ext_gui.py qubes/tests/ext_audio.py | grep -E "^FAILED" | sed 's/ - .*//' | sort > /tmp/u23f04-fixed.txt
git stash -q; run qubes/tests/api_admin.py qubes/tests/ext_gui.py qubes/tests/ext_audio.py | grep -E "^FAILED" | sed 's/ - .*//' | sort > /tmp/u23f04-stock.txt; git stash pop -q
echo "regression suites: stock $(wc -l < /tmp/u23f04-stock.txt) failing, fixed $(wc -l < /tmp/u23f04-fixed.txt) failing; difference:"; diff /tmp/u23f04-stock.txt /tmp/u23f04-fixed.txt && echo "(no difference)"
rm -f /tmp/u23f04-stock.txt /tmp/u23f04-fixed.txt
echo "=== ARM 3: fix reverted"
cp qubes/ext/admin.py /tmp/u23f04-admin.py; git checkout -q -- qubes/ext/admin.py
run qubes/tests/ext_admin.py | grep -E "^FAILED|passed|failed" | head -3
cp /tmp/u23f04-admin.py qubes/ext/admin.py; rm -f /tmp/u23f04-admin.py
echo "=== lint"; ../../venv/bin/black -l 80 --check qubes/ext/admin.py qubes/tests/ext_admin.py 2>&1 | tail -1
PYTHONPATH=test-packages:../qubes-core-qrexec ../../venv/bin/pylint --rcfile=.pylintrc --disable=import-error qubes/ext/admin.py qubes/tests/ext_admin.py 2>&1 | tail -2
cat > ../COMMITMSG-F04 <<'MSG'
ext/admin: let only dom0 change backup-restore-* tags

The backup-restore-* tags select the 85-admin-backup-restore policy:
backup-restore-mgmt grants admin.vm.Create.*, admin.vm.List of all qubes
and write access to the qubes being restored, backup-restore-storage
gives the restore DisposableVM access to the backup. Only dom0 sets them
(qvm-backup-restore --paranoid-mode); restored qubes get
backup-restore-in-progress through tag-created-vm-with.

Any qube allowed admin.vm.tag.Set on itself or on its own qubes, such as a
GUI domain with the formula's local rwx permissions, could add
backup-restore-mgmt and gain those permissions. Protect the prefix like
created-by-, guivm-, audiovm- and relayvm-.
MSG
git add qubes/ext/admin.py qubes/tests/ext_admin.py
GIT_COMMITTER_NAME=faycalbaklouti GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com git -c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com -c commit.gpgsign=false commit -q -F ../COMMITMSG-F04 && git log -1 --format='%H %an <%ae> | %s' && git show --stat --format= HEAD
mkdir -p ../out-f04; rm -f ../out-f04/*; git format-patch -q -1 -o ../out-f04 HEAD; git bundle create -q ../out-f04/fix-protect-backup-restore-tags.bundle HEAD~1..HEAD; ls -la ../out-f04
echo "=== f04 unit run end $(date -u +%FT%TZ)"
