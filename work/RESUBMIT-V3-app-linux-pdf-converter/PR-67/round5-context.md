# Context for shape round 5 (tree 3d0ea89bf6362d75cf4c95656b0252b6faf711e7)

Round 4 (tree 3129662, EXDEV-only fallback with `shutil.move(self.path, target)`) said shrink: across filesystems
it still overwrote a same-name file and moved the original into a same-name directory. The critic's line was
`shutil.move(self.path, archive)`, dropping the `target` binding. The orchestrator chose that change (option C,
2026-12-16T07:44Z). This tree is round 4's tree with exactly that edit; the test commit is unchanged.
Commits on main 7ea66b6: 812e1f9 fix, 2e523a5 tests.

`git diff --shortstat 7ea66b6`: round 4 tree 38 insertions(+), 1 deletion(-); this tree 37 insertions(+), 1 deletion(-)
(client.py 7+/1-, tests 30+).

## Mechanical shape check (style_check.py --kind shape)
INFO tree: 3d0ea89bf6362d75cf4c95656b0252b6faf711e7 (record this hash with the shape review; push only this tree)
INFO size: 8 changed non-test code lines (above 30 needs a written reason, C3.1)
INFO test-ratio: 24 test code lines for 4 non-test lines
INFO review-gap: no review to wait for (pass --last-review or --pr for a revision)
result: 0 failures, 0 warnings

## CI test command as user nobody on each arm
# CI test command as user nobody, Python 3.12.3, 2026-12-16T08:08:54Z
# python3 -m coverage run -m unittest discover -p test_\*.py -v -s qubespdfconverter -t .
# base = main 7ea66b6; fix = 812e1f9; head = 2e523a5 (tree 3d0ea89bf6362d75cf4c95656b0252b6faf711e7)
# revert = head with client.py from main
## arm base
Ran 95 tests in 0.147s
OK
## arm fix
Ran 95 tests in 0.145s
OK
## arm head
Ran 97 tests in 0.159s
OK
## arm revert
ERROR: test_014_archive_from_other_filesystem (qubespdfconverter.tests.test_client.TC_ClientCancel.test_014_archive_from_other_filesystem)
OSError: [Errno 18] Invalid cross-device link
Ran 97 tests in 0.152s
FAILED (errors=1)
## pylint base (--rcfile=.pylintrc)
qubespdfconverter/server.py:366:11: E1101: Module 'magic' has no 'detect_from_filename' member (no-member)
Your code has been rated at 9.95/10 -- below fail-under threshold (10)
## pylint head (--rcfile=.pylintrc)
qubespdfconverter/server.py:366:11: E1101: Module 'magic' has no 'detect_from_filename' member (no-member)
Your code has been rated at 9.95/10 -- below fail-under threshold (10)

## Collision check with the exact method bodies (source /dev/shm tmpfs or /tmp, archive /var/tmp ext4)
src=/dev/shm main          free  -> OSError                source kept, archive/a.pdf=-
src=/dev/shm main          file  -> OSError                source kept, archive/a.pdf=old
src=/dev/shm main          dir   -> OSError                source kept, archive/a.pdf=dir:
src=/dev/shm tree 3129662  free  -> ok                     source gone, archive/a.pdf=new
src=/dev/shm tree 3129662  file  -> ok                     source gone, archive/a.pdf=new
src=/dev/shm tree 3129662  dir   -> ok                     source gone, archive/a.pdf=dir:a.pdf
src=/dev/shm tree 3d0ea89  free  -> ok                     source gone, archive/a.pdf=new
src=/dev/shm tree 3d0ea89  file  -> Error                  source kept, archive/a.pdf=old
src=/dev/shm tree 3d0ea89  dir   -> Error                  source kept, archive/a.pdf=dir:
src=/tmp     main          free  -> ok                     source gone, archive/a.pdf=new
src=/tmp     main          file  -> ok                     source gone, archive/a.pdf=new
src=/tmp     main          dir   -> IsADirectoryError      source kept, archive/a.pdf=dir:
src=/tmp     tree 3129662  free  -> ok                     source gone, archive/a.pdf=new
src=/tmp     tree 3129662  file  -> ok                     source gone, archive/a.pdf=new
src=/tmp     tree 3129662  dir   -> IsADirectoryError      source kept, archive/a.pdf=dir:
src=/tmp     tree 3d0ea89  free  -> ok                     source gone, archive/a.pdf=new
src=/tmp     tree 3d0ea89  file  -> ok                     source gone, archive/a.pdf=new
src=/tmp     tree 3d0ea89  dir   -> IsADirectoryError      source kept, archive/a.pdf=dir:

## Live RPM run, bare-metal Qubes OS 4.3.2, 16 Dec 08:12-08:20Z, Fedora 44 throwaway template, KSM off
Phases: main 7ea66b6 RPM, this tree's RPM, main RPM again (revert). Main and revert agree on every case.

| case | main | this tree |
|---|---|---|
| A1 PDF in /tmp | 0/1 Errno 18, original left in /tmp | 1/1, archived |
| A2 PDF on loop-mounted ext4 | 0/1 Errno 18 | 1/1, archived |
| R1 PDF in home | 1/1 | 1/1 |
| R2 --in-place on /tmp file | 1/1 | 1/1 |
| R3 --archive ~/myarchive /tmp/custom.pdf | 0/1 Errno 18 | 1/1, archived |
| R4 same-name file in archive: home file; /tmp file | 1/1 overwrites; 0/1 Errno 18, old kept | 1/1 overwrites; 0/1 "Destination path ... already exists", old kept (same sha256) |
| R5 ~/m1.pdf /tmp/m2.pdf ~/dir | 3/4 | 4/4 |
| R6 read-only archive with same-name file | 0/1 Errno 13, old kept | 0/1 Errno 13, old kept |
| R7 same-name dir in archive, home file | 0/1 Errno 21 | 0/1 Errno 21 |
| R8 same-name dir in archive, /tmp file | 0/1 Errno 18, both kept | 0/1 "already exists", both kept, dir empty |

The packaged client.py in the branch RPM is byte-identical to 2e523a5:qubespdfconverter/client.py.
