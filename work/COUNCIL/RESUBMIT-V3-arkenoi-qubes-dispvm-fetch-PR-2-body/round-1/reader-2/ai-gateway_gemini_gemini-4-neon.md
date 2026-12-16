1. This is a one-line PR title proposing to tighten `--file` mode in `qubes-dispvm-fetch` so dom0 accepts only the single requested file from the disposable's tar stream, marked with a `[sec:low]` tag. Based on the current code, `receive()` accepts arbitrary files and directories regardless of mode, so this looks aimed at closing that gap for single-file downloads. Because the file contains only the title line and no body, the exact behavior, threat scenario, and scope are left unstated.

2. Not stated. The text is only a single title line; it implies `--file` mode currently accepts more than the requested file and tags the issue `[sec:low]`, without saying what fails, how a hostile disposable exploits it, or which users and flags (such as `--sha256`) are affected.

3. Only the high-level goal is stated: accepting only the requested file in `--file` mode. Everything else about what the change actually does is not stated, including whether extra files, directories, symlinks, hardlinks, or `.git` entries are rejected versus skipped, how the archive root `.` entry is handled, whether it enforces an exact match against the sanitized `name`, or whether `--sha256` and `auto` mode are affected.

4. Not stated.

5. Before merging, I would ask for a PR description explaining the concrete threat scenario and why it is rated `[sec:low]`, then check the diff for several details in `qubes-dispvm-fetch`:
- Whether the restriction keys off `mode == "file"` rather than only the `--file` CLI flag, since `--sha256` also sets `mode = "file"` and is the main case where extra files alongside the hashed file would break user expectations.
- Whether `receive()` still permits the archive root `.` directory emitted by `tar -C out -cf - .` while rejecting any subdirectory, non-matching filename, duplicate entry, or extra file, and guarantees exactly one regular file matching `name` is written.
- Whether symlinks, hardlinks, and `.git` entries are rejected outright in file mode instead of taking the existing skip path in `receive()`.
- Whether `auto` mode (which can fall back to `curl` inside the disposable without dom0 knowing ahead of time) stays unaffected, and whether `looks_like_html()` and `--sha256` verification still work cleanly.
- Whether `tests/run-tests.sh` adds hostile-disposable cases for `--file` and `--sha256` (extra files, wrong filename, a directory named `name`, a symlink alongside the file) plus a normal single-file regression test.

6. None. The file contains only one ten-word title line, so I read all of it without skimming or skipping anything.

7. There is no "Testing and verification" section in the provided text, collapsed or otherwise, because the file contains only the title line. If the PR body included one, I would open it to see whether hostile tar-stream cases for `--file` and `--sha256` and a normal download were tested, and whether the run used only the local stand-in harness or a real Qubes dom0.
