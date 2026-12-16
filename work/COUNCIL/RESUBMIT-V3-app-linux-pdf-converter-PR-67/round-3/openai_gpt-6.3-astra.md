BLOCKING:
- `qubespdfconverter/client.py:805` | `shutil.move()` changes behavior beyond `EXDEV`. I reproduced two regressions as an unprivileged user on one filesystem. With a read-only archive directory and a writable existing `test.pdf`, the original raised `PermissionError` and preserved both files. The patch overwrote the archived copy and removed the source. With an existing directory named `test.pdf`, the original raised `IsADirectoryError`; the patch silently archived to `test.pdf/test.pdf`. | Narrow the replacement to cross-filesystem moves. Preserve the original destination and failure semantics for other cases.

NON-BLOCKING:
- The smallest fix lets `Job._archive()` move the original across filesystems while preserving other rename behavior. The diff does more than that. | Keep `Job._archive()` as the sole owner at `client.py:802-805`. `Job._start()` schedules it once at `client.py:746-750`. The trusted output move at `client.py:730-735` serves a different purpose.
- I searched the package for `_archive`, `shutil.move`, `EXDEV`, `QubesUntrustedPDFs` and archive fixtures. The existing trusted output move shares the primitive, but no helper implements the required archive semantics. `tests/integ.py:373-388` already checks the archived original's location and contents. | No additional helper or fixture to remove.
- `qubespdfconverter/tests/test_client.py:358-370` checks that the source disappears and the archived bytes match. It exercises behavior rather than a guard. I also confirmed that the patched method successfully moved a real file between separate filesystems. | Keep the test and its `errno` import. No existing tests, operators or defaults changed.
- Tree `4fe8cdf6356a6ac0ceeb9794bc265fa761d67c4b` passed the supplied mechanical shape check with zero failures and warnings. | The check does not cover the reproduced changes in collision and permission handling.

CHOICE: n/a

VERDICT: shrink
