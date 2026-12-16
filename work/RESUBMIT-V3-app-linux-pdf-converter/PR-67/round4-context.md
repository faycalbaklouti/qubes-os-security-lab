# Context for shape round 4 (tree 3129662b451d79b8e9bc961f60b7a1553baf9aca)

Round 3 (tree 4fe8cdf, `shutil.move()` replacing `Path.rename()` in `Job._archive()`) said shrink: `shutil.move()`
changed behaviour beyond EXDEV (a read-only archive directory holding a same-name file was overwritten where main
raised PermissionError; an existing directory of the same name received the file instead of IsADirectoryError).
The orchestrator granted round 4 and chose the critic's option: keep the rename, and only when it fails with
errno.EXDEV move the file across filesystems; re-raise every other error as main does. Fix commit first, then the
test commit (tests stay in the existing TC_ClientCancel class).

This tree is that change, written fresh from main 7ea66b6. `git diff --shortstat 7ea66b6`: round 3 tree
16 insertions(+), 1 deletion(-); this tree 38 insertions(+), 1 deletion(-) (8+/1- in client.py, 30+ in tests).
The growth is the requested EXDEV-only branch and one test that pins the old behaviour for other rename errors.

## Mechanical shape check (style_check.py --kind shape)
INFO tree: 3129662b451d79b8e9bc961f60b7a1553baf9aca (record this hash with the shape review; push only this tree)
INFO size: 9 changed non-test code lines (above 30 needs a written reason, C3.1)
INFO test-ratio: 24 test code lines for 5 non-test lines
INFO review-gap: no review to wait for (pass --last-review or --pr for a revision)
result: 0 failures, 0 warnings

## CI test command as user nobody on each arm
# CI test command as user nobody, Python 3.12.3, 2026-12-16T07:25:00Z
# python3 -m coverage run -m unittest discover -p test_\*.py -v -s qubespdfconverter -t .
# base = main 7ea66b6; fix = a581ed8; head = a44608d (tree 3129662b451d79b8e9bc961f60b7a1553baf9aca)
# revert = head with client.py from main; r3move = head with client.py from the earlier shutil.move()-only revision
## arm base
Ran 95 tests in 0.152s
OK
## arm fix
Ran 95 tests in 0.164s
OK
## arm head
Ran 97 tests in 0.174s
OK
## arm revert
ERROR: test_014_archive_from_other_filesystem (qubespdfconverter.tests.test_client.TC_ClientCancel.test_014_archive_from_other_filesystem)
OSError: [Errno 18] Invalid cross-device link
Ran 97 tests in 0.167s
FAILED (errors=1)
## arm r3move
test_015_archive_keeps_other_rename_errors (qubespdfconverter.tests.test_client.TC_ClientCancel.test_015_archive_keeps_other_rename_errors) ... 
 /tmp/tmp7yfu66i0/test.pdf...0/?FAIL
FAIL: test_015_archive_keeps_other_rename_errors (qubespdfconverter.tests.test_client.TC_ClientCancel.test_015_archive_keeps_other_rename_errors)
AssertionError: PermissionError not raised
Ran 97 tests in 0.166s
FAILED (failures=1)
## pylint base (--rcfile=.pylintrc)
qubespdfconverter/server.py:366:11: E1101: Module 'magic' has no 'detect_from_filename' member (no-member)
Your code has been rated at 9.95/10 -- below fail-under threshold (10)
## pylint head (--rcfile=.pylintrc)
qubespdfconverter/server.py:366:11: E1101: Module 'magic' has no 'detect_from_filename' member (no-member)
Your code has been rated at 9.95/10 -- below fail-under threshold (10)

