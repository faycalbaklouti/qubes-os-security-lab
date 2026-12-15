# OPS-RESUBMIT-APPLY-REPLY

Internal tooling, not a submission. `resubmit_apply.py` can now post one reply comment that goes with a
revision or a body edit. Nothing was pushed, posted or queued, and no queue item or file in `OPS-RESUBMIT-APPLY/`
was touched.

| file | what |
|---|---|
| `resubmit_apply.py` | the executor with the optional `reply_file` / `reply_sha256` keys |
| `test_resubmit_apply.py` | the 28 original cases plus 11 new ones (39 in total) |
| `pytest-output.txt` | full run: 39 passed |
| `README.md` | steps 1 to 7 with the reply checks, the post, the "only the reply is missing" hold |
| `TEMPLATE-NOTES.md` | the new keys and the sentences for the RESUBMIT code template and the pre-judge template |

What changed in the tool:
- Step 1 refuses `reply_file` without `reply_sha256` (or the other way round) and a reply whose sha256 differs.
- Step 2 reads the PR's issue comments once (the list the activity check already fetched) and holds if a comment
  by `faycalbaklouti` with exactly the reply body exists.
- Step 3 runs `style-check --kind reply --repo <owner/name>` on the reply bytes through the same helper as the body
  check. On QubesOS/* the reply's last line must start `Written with AI assistance`.
- After the PATCH and its read-back, the push and PATCH are logged first. Then the tool posts the comment, reads it
  back by id and compares the bytes, and logs a second line. Any failure there writes a held note saying the
  commits and body are already live and only the reply is missing (or, if the POST went through, giving the URL
  and saying not to post it again).
- The done note records the reply sha256 and the comment URL.
- The dry run covers the hash, style and duplicate checks and stops before any change.

One behavior differs from before. The push/PATCH log line is now written before the reply step, so a failed reply
still leaves the public change logged. Its done-step text now reads "logged with log_action.sh: <what>".

Models: all steps (code, tests, README, template notes, this summary) by Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`
in this session). No refusal fallback answered. This is internal tooling, so the Fable-writes-patches rule for
submitted code doesn't apply.

Skills: the description and code-quality skills were not loaded. Nothing here is submitted text or a patch to a
Qubes repository, and no style-check run was needed for internal docs.
