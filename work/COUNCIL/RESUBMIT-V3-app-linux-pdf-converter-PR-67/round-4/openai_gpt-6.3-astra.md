BLOCKING:
- `qubespdfconverter/client.py:806-812` | The fallback still changes collision handling. I ran the exact `_archive()` method across `/dev/shm` and `/tmp` on Python 3.12.3. An existing `a.pdf` was overwritten, and an existing directory `a.pdf` received `a.pdf/a.pdf`. Both runs removed the source. | Drop the `target` binding, retain the original rename expression and the `EXDEV` check, and use `shutil.move(self.path, archive)`. I verified that this moves the original when the name is free and preserves both sides on either collision. No new branch is needed.

NON-BLOCKING:
- The smallest fix is to retain rename and fall back to moving into the archive directory only on `EXDEV`. The current diff goes beyond that on collisions. | Keep the error filter at `client.py:809-811`.
- `Job._archive()` owns the destination and move at `client.py:803-812`. `_start()` schedules it once at `client.py:747-751`. The move at `client.py:731-736` handles the trusted output. | Keep those responsibilities separate.
- I searched the package for `_archive`, `QubesUntrustedPDFs`, `.rename(`, `shutil.move`, `EXDEV` and `TemporaryDirectory`. There is no other archive helper. `shutil.move` already derives the basename when given a directory. | Reuse that behavior and the existing `TC_ClientCancel` fixture.
- `tests/test_client.py:358-370` checks source removal and archived contents. `:372-385` checks that permission failure preserves both files. The supplied revert and unconditional-move runs fail their respective tests. | Keep both. Neither tests only a guard.
- No existing tests, CLI defaults, in-place behavior or unrelated operators change. The new `!= errno.EXDEV` comparison preserves other rename failures. | No further deletion.

CHOICE: n/a

VERDICT: shrink
