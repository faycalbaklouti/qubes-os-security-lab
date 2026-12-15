# Context for the council: QubesOS/qubes-builderv2#274, revision

Item `RESUBMIT-CODE-builderv2-274`. This is our own open PR. Nobody has reviewed it or commented on it except the Codecov bot. The revision applies the 14 Dec rules (one problem per PR, the owner of the state, no duplication, tests in the module's fixtures). It does not answer a reviewer.

## Read on this host

- `main` at `12fc331b832e7384ceeba902a2af6978464857cc`: `/srv/lanes/RESUBMIT-CODE-builderv2/work/ref-main`
- PR head `dc43204f47f6e94535057a897007963252c76d66`: `/srv/lanes/RESUBMIT-CODE-builderv2/work/ref-pr274`
- The PR's diff: `pr274-head.diff`. The reasons for rewriting and the owner note: `DECISION.md`.
- The PR's live proof on stock `main` (already published): `live-qubes-4.3.2-e2e.log`.

## Facts, with file and line on `main` 12fc331

- `QubesExecutor.copy_out()` is at `qubesbuilder/executors/qubes.py:109-162`. It removes `dst / src.name` (119-125), then calls `qrexec_call()` with `qfile-unpacker <uid> <dst>` (136-146).
- `LinuxQubesExecutor.run()` loops over the copy-outs at `qubes.py:329-353` and catches only `ExecutorError` there. It cleans up the disposable on `(subprocess.CalledProcessError, ExecutorError)` at 354-357.
- `WindowsQubesExecutor` (`qubes.py:363-477`) inherits `copy_out()`.
- The fetch stage copies out into the directory all components share: `qubesbuilder/plugins/fetch/__init__.py:148`, `copy_out = [(source_dir, self.config.sources_dir)]`.
- The copy-in service in the disposable, `rpc/qubesbuilder.FileCopyIn:58-71`, unpacks into an empty `/builder/incoming` and moves the one expected name from there.
- The copy-out service in the disposable, `rpc/qubesbuilder.FileCopyOut`, runs `qfile-agent` on the requested path. Root in the disposable can replace it; the published proof did that to emulate a compromised disposable.
- `ContainerExecutor` creates its containers with `privileged=True` (`qubesbuilder/executors/container.py:227-234`). Its `copy_out()` (140-157) runs `<client> cp <id>:<src> <dst>`, so the builder names the entry.
- Existing temp-directory idiom: `container.py:115`, `tempfile.TemporaryDirectory()` in `copy_in()`.
- Tests: `tests/test_executors.py`. The `executor` fixture (132-150) skips its `qubes` case outside Qubes. `test_qubes_clean_on_error` (360-378) and `test_qubes_on_error_noclean` (381-411) run a real disposable and don't skip. The CI job `pytest` (`.gitlab-ci.yml:352-357`) has the tag `qubes` and runs `tests/test_executors.py` with `--cov qubesbuilder`.
- `qfile-unpacker` (qubes-core-agent-linux `4f3a093e`, `qubes-rpc/qfile-unpacker.c:130`): default flags `COPY_ALLOW_SYMLINKS | COPY_ALLOW_DIRECTORIES | COPY_ALLOW_NON_CANONICAL_SYMLINKS`, unsafe symlinks off. The builder uses the legacy arguments `<uid> <dir>`. The symlink rule is in qubes-linux-utils `a760ba7`, `qrexec-lib/unicode.c`, `qubes_pure_validate_symbolic_link_v2()`: no top-level symlink, and no link that points out of its top-level directory (excerpt in `qubes-linux-utils-unicode.c-262-300.txt`).
- The Windows sender names the top-level entry after the requested path: qubes-core-agent-windows `src/qubes-rpc-services/file-sender/file-sender.c:427-447` (`PathStripPath()` of the absolute path, then `ProcessDirectory(baseName)`).
- Shape checker on the PR head (tree `ca40a51a`): 130 changed non-test lines, 4 `prod-copy` warnings, 0 failures.

## Constraints from the rules

- Patches are written by Claude Fable 5.2. Prose for the PR is written in a later step from a fact list; this round judges the plan only.
- Non-security submissions are stopped (user, 14 Dec). Anything outside the demonstrated problem becomes a tracker note, not part of this PR.
- No fixed waiting period before a revision is pushed.
