# Context: QubesOS/qubes-core-agent-linux#716, patch round on the single-run design

Commit 32140389 (tree c0f2137a0c3ef8ac87b494b63ce2514ea5607e93) on main 573c5c05, written by Claude Opus 5.5.
It replaces tree 1ece608c (second checker run after a refusal), which rounds 1 to 3 of item
RESUBMIT-V3-core-agent-linux-2-PR-716 blocked; the orchestrator chose a single run with stderr in a private temporary
file, removed on every exit path before the move name's EXIT trap is installed.

Symptom (QubesOS/qubes-issues#10621): "Copy/Move to other qube" from a file manager does nothing visible when
qubes-fs-tree-check refuses a file (a symlink to /dev/null): the script exits before dom0 is asked for a target, and the
message goes only to stderr.

Facts the reviewer can check in the source:
- In `--machine` mode the checker writes to stderr only when it refuses a path and exits 1 (`errx`/`err`); the
  "not safe for display" `warnx` runs only without `--machine` (qubes-fs-tree-check.c:101-111). Exit 2 (names that
  need +allow-all-names) and exit 0 write nothing there. So on exit 0 or 2 the temporary file can only hold text from
  other code (a dynamic loader warning), which main printed to stderr and this version drops.
- The move name sets `trap '[[ $? == 0 ]] && rm -rf -- "$@"' EXIT` after the check block; `trap` replaces an earlier
  EXIT trap, so the temporary file is removed explicitly before that line. The copy name keeps the cleanup trap, where
  `rm -f` of the removed file is a no-op.
- `mktemp` creates the file with mode 0600; other scripts of the package call plain `mktemp` (qubes.ShowInTerminal,
  qubes.RestoreById, qvm-template-repo-query).

Results (CI image Fedora 44, logs in logs-a/):
- `./run-tests`: 35 tests OK; shellcheck -e SC1117 on CI's 113 files: clean.
- Scratch check with the real checker built from each tree, stubs for zenity and qrexec-client-vm, private TMPDIR
  (main, 1ece608c, this tree; copy and move names): symlink to /dev/null exits 1 with
  `zenity --error --no-markup --text=qubes-fs-tree-check: Refusing to copy unsafe symbolic link ".../foo"` and no
  qrexec call, the source stays for the move name; a plain file is copied (moved: source removed); with
  LD_PRELOAD=/nonexistent-lib.so the copy still runs and the captured size is `5` for a 5-byte file; nothing left in
  TMPDIR in any case.
- The live GUI run on bare-metal Qubes OS 4.3.2 follows this round.
