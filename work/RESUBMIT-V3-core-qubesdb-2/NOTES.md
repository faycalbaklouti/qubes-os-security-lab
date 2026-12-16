# RESUBMIT-V3-core-qubesdb-2 lane notes

writer model: anthropic/claude-opus-5-5 (lane.conf; family.note 2026-12-16T07:09:26Z: Fable unavailable at lane start)
skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council 2026-12-16T07:20Z
guide read: qubes-core-qubesdb 2026-12-16T07:20Z (references/repos/qubes-core-qubesdb.md)

PR #89 head seen: 26bc7ef913453ddc8dfcb338031f9e4edf47df81 (snapshot taken 2026-12-16T06:16:18Z; no comments, no reviews, no labels)
Head branch: fix/zero-freed-entries-and-init-vchan, base main.
Base: main ec6e82998c4a86d99ad7bd0ba1173a75c0029ba9 (version 4.3.4; still main on 16 Dec, git clone).
Diff on the PR: 9 files changed, 581 insertions(+), 64 deletions(-), one commit (fix and 395-line test together).

Earlier records:
- RESUBMIT-ATTRIB/attribution.json (DEEP-ATTRIB): patch of 26bc7ef written by Gemini 4 Carbon
  (session ses_d9bcb358cffeGlD4mPj4xPMRqu, 208 of 329 added lines); finding: no record; verification
  (e2e proof of 12 Dec): Claude Opus 5.5 (lane L3-e2e-ipc); text: Gemini 4 Neon (original body), Claude
  Opus 5.5 (L3 edit). So the code must not be reused: every line that ships is written in this lane.
- RESUBMIT-CODE-core-qubesdb-w2/PR-89 (15 Dec, openai/gpt-6.3-astra): internal review, "rewrite required",
  no code, held. Nothing reused as code.
- RESUBMIT-V3-core-qubesdb (PR #88 lane, 16 Dec): narrowed #88; its TRACKER-NOTES item 6 leaves the
  qubesdb_write() copy-before-check defect to #89. The #88 revision (tree f8f46463) does not touch
  qubesdb_write(), so no overlap.
- Duplicate check: pull heads 76-88 fetched by git; none moves the qubesdb_write() check except #88's old
  head d6b5e283, which the queued #88 revision replaces.

## What the head of #89 changes, and the effect on main

| Part | Effect on main ec6e829 |
|---|---|
| zero freed entry structs, watches, client, db, buffer structs; calloc instead of malloc | none visible: freed heap of the daemon's own process; values were already zeroed (e6c1516) |
| scrub drained buffer bytes, stack buffers in handle_write / multiread / discard_data | none visible, same reason |
| init_vchan(): reset remote_connected, free vchan_buffer on failure, skip buffer for dom0-to-dom0 | none on Linux: every failed init_vchan() call in mainloop() leads to break/return 0 and the daemon exits (db-daemon.c:515, :532, :547); the next init_vchan() frees the buffer anyway |
| qubesdb_destroy() frees watches | only caller is fuzz/db-daemon_fuzzer.c:140; the daemon never calls it |
| free everything at the end of main() | process exit |
| casts and (void) for -Wextra | the daemon builds with -Wall -Werror only; these only served the new test's -Wextra |
| buffer_append(b, NULL, 0) guard | memcpy(dst, NULL, 0) is formally UB; reached only when a queued write meets EAGAIN; no observed effect |
| tests/ dir, make test, rpm %check | new test infrastructure; open PR #80 (starius) proposes tests in RPM builds too |
| qubesdb_write(): check the allocation before memcpy() | real defect: 31038b5 ("Fix an unchecked malloc. Abort instead of dereferencing NULL.") put the check after memcpy(), so a failed malloc() still dereferences NULL |

## Owner note (C1.2)

1. Owner: qubesdb_write() in daemon/db-core.c allocates and fills an entry's value.
2. Existing helper: the check already in that function (`if (!db_entry->value) { fputs("malloc(3) failed\n"); _exit(1); }`, 31038b5).
3. Siblings: the only callers are handle_write() (db-cmds.c:429) and handle_vchan_multiread_resp() (db-cmds.c:689); both pass a stack array, never NULL, so memcpy(value, data, 0) after strdup("") is defined.
4. Places this patch will change: qubesdb_write() only.

## Duplication count (C3.7)

- allocation-failure check for an entry value: 1 place on base, 1 on head (the existing check is reused, the copy moves after it).
