# PATCH-SPEC: EXP-U62-01 (`qui/updater/progress_page.py` safe bounded line reading)

Author note: This lane ran on Gemini 4 Neon, so no submitted patch or user-facing prose was generated. A Claude Fable 5.2 implementation lane should author the actual commit if this tracker-only bug is ever scheduled for submission.

## Owner note (`qubes-code-quality` C1.2)

1. **Owner:** `ProgressPage` in `QubesOS/qubes-desktop-linux-manager` (`qui/updater/progress_page.py`), specifically the stream readers `read_stdouts()` (`:290-314`) and `read_stderrs()` (`:261-267`) consuming the `asyncio.create_subprocess_exec` pipes (`:224-239`).
2. **Existing helpers and fixtures:** `ProgressPage._sanitize_line()` in `qui/updater/progress_page.py:315-319`; tests and fixtures in `qui/updater/tests/test_progress_page.py` (`real_builder`, `updateable_vms_list`, `ProgressPage` without `unittest.mock.Mock` for Qubes objects). Follow `qubes-code-quality/references/repos/qubes-desktop-linux-manager.md` (`black -l88`, `pylint`, `mypy`, `xvfb-run ./run-tests.sh`).
3. **Sibling entry points:** Both `proc.stdout` (`read_stdouts`) and `proc.stderr` (`read_stderrs`) use `asyncio.StreamReader.readline()` on the same `create_subprocess_exec` process. Both should share one small line-reading helper.
4. **Places to change:** `qui/updater/progress_page.py` (one static helper `_readline_limited(stream, max_bytes)` called by `read_stdouts` and `read_stderrs`, plus optional `limit=` on `create_subprocess_exec` if desired) and `qui/updater/tests/test_progress_page.py` (one test covering a line > 64 KiB and verifying the dropped tail cannot spoof another qube's prefix).

## Required design (important security pitfall to avoid)

Do **not** simply wrap `await proc.stdout.readline()` in `try: ... except ValueError: continue`.
In Python's `asyncio.StreamReader.readline()`, when a line longer than `limit` has no `\n` in the current buffer, `readline()` clears only the bytes already buffered (`self._buffer.clear()`) and leaves the remainder of that line on the pipe. A subsequent `readline()` call would treat the tail of an overlong line as a fresh line. When paired with `qubes-core-dom0-linux-4.3.26` (which has no `MAX_LINE_BYTES`), a qube printing `b"A" * 65536 + b"other-vm:out: SPOOFED\n"` would have the tail parsed as `other-vm:out:` and attributed to `other-vm`'s details pane.

Instead, read with `stream.readuntil(b"\n")`:
- On `asyncio.IncompleteReadError as exc`: return `exc.partial`.
- On `asyncio.LimitOverrunError as exc`:
  1. Read at most `max_bytes` (for example `64 * 1024`) from the stream using `head = await stream.read(min(exc.consumed, max_bytes))`.
  2. Drain and discard all remaining bytes up to and including the next `b"\n"` (looping `readuntil(b"\n")`, catching `LimitOverrunError` to `await stream.read(inner.consumed)` and `IncompleteReadError` to stop at EOF).
  3. Return `head + b"\n"`.

This guarantees bounded memory per line, prevents `ValueError` / `LimitOverrunError` crashes regardless of which `qubes-core-dom0-linux` version is installed, and guarantees that the remainder of a truncated line can never be re-parsed as a new `<qube>:out:` header.

## Must-keep-working list (`qubes-code-quality` C1.5)

- Normal short stdout/stderr lines during multi-qube updates (both templates and standalones) still display verbatim in each qube's Details pane and update progress bars cleanly.
- Partial final line without trailing `\n` at EOF is still returned (`IncompleteReadError.partial`).
- Cancelling updates mid-run (`self.exit_triggered`) and restarting a failed qube still work.
- Existing `qui/updater/tests/test_progress_page.py` suite passes cleanly under `xvfb-run ./run-tests.sh`, `black -l88 --check`, and `pylint`.
