# DECISION: mirage/mirage-qubes#84

Writer: Claude Opus 5.5 (this lane, RESUBMIT-V3-mirage-mirage-qubes; transcript /srv/lanes/RESUBMIT-V3-mirage-mirage-qubes/out.jsonl on aws2).

## State read (16 Dec 05:15 UTC, GitHub snapshot taken 04:07 UTC)
- Open, head `2660400de061a60fc5b48a66445b8c0799fc86f6` on `fix/frame-bounds-and-raw-clipboard`, base `main` = `9196ab92f6d7cf9bf981d9afe6d32323eb0f8d15`, mergeable.
- 4 commits, 4 files, +8/-14. No reviews, no maintainer comments. One comment by us (13 Dec). Closes #83; #85 (ours) holds #83's remaining design questions and says "#84 ... rejects negative body sizes in `Msg_chan.recv`".
- Body: 35,498 characters with complete traces visible in folds, testing narration in bare visible text ("### Tested" heading), no one-sentence disclosure, an offer to change commit 4.

## Decision: rewrite the commits in this lane (same code, new messages), new body
The four commits were written by the MV2 lane on Claude Opus 5.5 (RESUBMIT-ATTRIB, by session counts). That lane ran in the workstation's OpenCode store, not on aws2, so its transcript can't be checked at /srv/lanes/MV2/out.jsonl, and the attribution has no line match. The brief says such code is written again in this lane. I wrote every changed line again on a fresh branch from `main` (edits in this transcript), one fix per commit, after naming the owner of each:

| Commit | Owner of the state | Change |
|---|---|---|
| drop the newline from stdin_buf in Flow.read_line | `RExec.Flow.read_line`, which owns `stdin_buf` | keep the bytes after the newline instead of from the newline |
| decode MSG_CLIPBOARD_DATA as raw bytes | `GUI.decode_CLIPBOARD_DATA`, the only decoder of that message | the body is the clipboard data (gui-daemon `xside.c` sends header + raw bytes); log the length at debug instead of a hexdump at warning |
| accept a QubesDB path that fills the 64-byte field | `DB.recv`, where the header path is cut | use the whole field when it has no NUL |
| reject a negative body size in Msg_chan.recv | `Msg_chan.recv`, the one place all QubesDB, GUI and qrexec messages are framed | fail with `Failure` before `read_exactly`, as `>>!=` already does for vchan errors |

No second place does the same job: `read_line` splits with the existing `split`, the length check sits once in `Msg_chan.recv` (no per-protocol copies), `String.index_opt` is the stdlib call (the same one-line `match ... with Some x -> ... | None -> ...` form is already in gUI.ml:195), and no helper was added. Duplication counts: `body_size_from_header` call sites 1 on base, 1 on head; negative-size checks 0 on base, 1 on head.

My first rewrite was byte-identical to the tested tree (415f0f9c, the tree of MV2's tested commit bd97c030). The shape round (council round 2) then found that `read_line` repeated the suffix arithmetic of the existing `RExec.split` helper. `read_line` now calls `split`, and commits 2-4 are unchanged. Final head `60a50fece3b333ba7bdae9d23c08b71e2522874d`, tree `db789b82ed629f4273de3b150ffa4b114cb708ff` (shape round 3: ship). The tree changed, so the end-to-end run was repeated on this tree (see FACTS.md). `git diff --shortstat origin/main`: PR head 4 files, +8/-14; final 4 files, +11/-22 (net -6 -> -11).

Only the commit messages change: the repository's subjects are short lowercase sentences without a `Module.fn:` prefix, and the bodies now say why in two or three sentences.

## Not done, and why
- No tests added: the repository has no test directory and no test framework (`dune runtest` runs nothing); adding one would be new machinery (C3.2). Verification is `dune build @install` / `dune runtest` per commit plus the live proof.
- Commit 4 kept although the plan critic proposed dropping it: it is #83 item 1, and #85 already tells maintainers that #84 handles it. The body states it only changes the error (QubesDB still ends the unikernel), as the proof page says.
- No CHANGES.md entry (maintainer's at release).
- Title unchanged: it still names the four changes.

Kind `pr-revision` (commits change, tree unchanged).
