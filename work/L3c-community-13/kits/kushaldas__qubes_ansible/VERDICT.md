# kushaldas/qubes_ansible: VERDICT

Recommendation: DO_NOT_SEND (reason: superseded; the code now lives in QubesOS/qubes-ansible).
`[low priority]`: n/a here.

- Upstream https://github.com/kushaldas/qubes_ansible `main` HEAD
  `9fdbedde7b5b1943a3bb86f93cbdab2ebcf493e4` (2024-02-07), unchanged since the audit. No commits since
  Feb 2024.
- The official `QubesOS/qubes-ansible` repository is a continuation of this one: its history contains
  `9fdbedd` (this repo's HEAD) and later commits by fepitre (2025-03-02, matching closed PR #34
  "Devel20250302" here) and others up to 2026-11. Users are better served by the QubesOS copy.
- The finding (`put_file` sends `cat > "<path>"` followed by the file bytes on the same stdin; if the
  redirection fails, `bash` reads the rest of the upload as commands) is still present here
  (`ansible_module/conns/qubes.py`), and the same pattern exists in
  `QubesOS/qubes-ansible` `ansible_collections/qubesos/core/plugins/connection/qubes.py` line 177
  (`81a852b5e8b4`, 2026-11-06). That copy is covered by the S5 lane (advisory 42, "`put_file` `/bin/bash`
  `|| exit 1` in `qubes-ansible`"), so any submission belongs there, not here.
- Practical trigger is narrow: Ansible creates the remote temp dir before uploading, so the redirect only
  fails for a missing/unwritable explicit destination. The uploaded bytes come from the operator
  (trusted), so this is a reliability bug, not a security boundary issue.
- Tracker note: "Not sent upstream: superseded by QubesOS/qubes-ansible; handled there."
