# Shape review context: QubesOS/qubes-builderv2#274

Item `RESUBMIT-CODE-builderv2-274`. The exact tree that will ship: `e3435757cf79e68340a39cc7dfcee6dab0c663b4` (commit `96b935628feacd8eafaea53c746802760a5e46ba` on `main` `12fc331`). Code, tests and commit message by Claude Opus 5.5 (Anthropic); the shape review must come from another model family. Artifacts: the patch, and `qubes.py` and `tests/test_executors.py` as they are on that tree.

The symptom: with the Qubes executor, a disposable that the builder copies one path out of can send more top-level entries, and `qfile-unpacker` writes all of them into the destination directory; for the fetch stage that directory holds every component's source.

`git diff --shortstat 12fc331`: PR head now `3 files changed, 152 insertions(+), 32 deletions(-)`; this tree `2 files changed, 58 insertions(+), 11 deletions(-)`.

Shape checker (`style_check.py --kind shape`) on this tree:

```
INFO tree: e3435757cf79e68340a39cc7dfcee6dab0c663b4 (record this hash with the shape review; push only this tree)
WARN size: 33 changed non-test code lines (above 30 needs a written reason, C3.1)
INFO test-ratio: 22 test code lines for 15 non-test lines
WARN prod-copy: qubesbuilder/executors/qubes.py:140-144 also at qubesbuilder/executors/qubes.py:102, qubesbuilder/executors/qubes.py:177 (one place per idea, C3.7)
WARN same-stmt: qubesbuilder/executors/qubes.py:153 `raise ExecutorError(msg, name=self.dispvm)` written 3 or more times (C3.7)
INFO review-gap: no review to wait for (pass --last-review or --pr for a revision)
result: 0 failures, 3 warnings
```

Owner note: `QubesExecutor.copy_out()` owns the destination (it hands it to `qfile-unpacker`); `LinuxQubesExecutor` and `WindowsQubesExecutor` inherit it. Searched for an existing helper: `rpc/qubesbuilder.FileCopyIn` stages into `/builder/incoming` in the disposable (other direction, other side); `qubesbuilder/common.py` has name validators (`is_filename_valid`, `sanitize_line`) that don't apply to a directory listing; `container.py` and `local.py` name the copied entry on the builder's side. The other places in the diff that compute the same thing: none (one listing check, one rename, one `except`). Tests: two functions next to `test_qubes_clean_on_error`, with the module's preamble (`LinuxQubesExecutor(os.environ.get("QUBES_EXECUTOR_DISPVM", "builder-dvm"))`), no fixture class, no mock.
