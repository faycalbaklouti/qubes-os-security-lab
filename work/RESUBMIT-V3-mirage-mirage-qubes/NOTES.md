# Lane notes RESUBMIT-V3-mirage-mirage-qubes
skills loaded: qubes-code-quality qubes-description-quality qubes-submission-council clear-human-communication 2026-12-16T05:13Z
guide read: no references/repos/mirage-qubes.md and no Mirage family guide exist (checked skill references and STYLE-*/repos on the lab host); used the repository's own log and files instead, 2026-12-16T05:20Z
writer model: Claude Opus 5.5 (PI_MODEL=claude-opus-5-5)

## Code (16 Dec)
- Owner note: read_line -> RExec.Flow.read_line (stdin_buf); clipboard -> GUI.decode_CLIPBOARD_DATA; path -> DB.recv; negative size -> Msg_chan.Make.recv. Reuse: RExec.split (after shape round 2), String.index_opt, Msg_chan's Failure for read errors. Places changed: those four functions.
- Duplication: `String.sub s (i + 1) (String.length s - i - 1)` 1 on base, 1 on head (only in split). body_size_from_header call sites 1 on base, 1 on head. Negative-size checks 0 -> 1.
- Review triage: plan round 1 (5 blocking): all answered, text changes, code unchanged. Shape round 2 (1 blocking): (a) fixed in owner (read_line uses split). Shape round 3: clean, ship.
- shortstat vs origin/main: PR head 2660400 4 files +8/-14; round-2 tree 415f0f9c +8/-14; final db789b82 +11/-22.
- Per-commit dune build @install / dune runtest: all rc=0 for main and the 4 commits (OCaml 5.5.2, logs PR-84/percommit-build.log and work/build/percommit2.log).
- comment-checker hook notices: they fired on upstream files I unpacked with git archive (existing upstream comments) and on the usage line of my scratch build script uk.sh; no comment was added to the patch beyond the existing one-line clipboard note.
