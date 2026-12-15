# Round 10 (shape) responses, EXP-U35-F07

RESULT: clean (2 valid critiques, 0 blocking points; both say "ship").

Reviewed and shipping tree: 16a0432ce6a57363b9a2a393eabfedb1cbe25702, commit ff1e0496d8c4d99d081c75479b01227925a0dec2 on virglrenderer main 00f0626ffb5f93f7b5afbb082f2cae5ac98f6c18 (the upstream head, `git ls-remote` at 13:44 UTC on 15 Dec 2026), recorded in TREE.txt in this folder. The code was written by Claude Opus 5.5 and derived again unchanged by Claude Fable 5.2, so the shape verdicts come from the two other families: GPT 6.3 Astra and Gemini 4 Neon. The Gemini 4 Carbon slot timed out after 900 s and counts as not done. No edit after this round. Any later edit needs a new shape round.

`git diff --shortstat 00f0626f ff1e0496`: 1 file changed, 11 insertions(+), the same as rounds 4, 5, 6 and 9.

Written 15 Dec 2026 14:30 UTC by Claude Opus 5.5.

## GPT 6.3 Astra (ship)

1-4 and 6. The five questions: the one hunk does only the fix, `amdgpu_renderer_get_blob()` owns it, `ALIGN_POT` and the file's own free helper are reused, nothing to delete, and the one behaviour beyond the described effect is that mismatched shareable blobs are rejected too (kept visible in the MR). No change.
5. Optionally cut "If the blob is larger than its buffer, virgl_renderer_resource_map() reports more memory than it mapped." Rejected. The sentence before it states the general split (the renderer maps one size, the common code reports another). This one names the observable a VMM maintainer checks first: the size handed back to the VMM, which the harness records as 65536 for a 4096-byte mapping. It also carries the condition that the next sentence's "then" depends on.

## Gemini 4 Neon (ship)

1-5. The five questions: same answers as Astra, with the searched files listed (no shared GEM blob-size validator in `drm_context.[ch]`, no amdgpu fixture under `tests/`). No change.
NB. Delete "Found by fuzzing." Rejected. Upstream credits how a bug was found with a "Found by ..." line in the same position (9368c896, 375e6cb9, 1b4259cc: "Found by Claude Opus 4.8."). The finder's report shows a libFuzzer campaign found the input first, so the line is true, and patch round 9 (Astra) asked to keep it. The models that found and verified the bug are named in the merge request's `Models used:` line.

## Gemini 4 Carbon

Timed out after 900 s without an answer. Counted as not done.
