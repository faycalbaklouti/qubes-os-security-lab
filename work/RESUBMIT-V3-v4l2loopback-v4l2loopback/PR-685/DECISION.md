# PR 685 decision: keep the code

PR: https://github.com/v4l2loopback/v4l2loopback/pull/685, head `clamp-qbuf-bytesused` at 1df4bfc9d129a1bc5c2f36ac5888a0faf12de1e0, base `main` at 10231486c47a (unchanged since the PR was opened). No reviews; the only comment is Codacy's bot report.

Kind: pr-revision with the code unchanged. The diff and the tree stay as they are (tree 5337f4216520a8b88a04355833ed2c3db30b5720). Only the commit subject changes: the old one has 61 characters and `style-check --kind commit-msg` fails above 60 characters (its fallback limit: the checker has no v4l2loopback entry and prints the QubesOS figures median 38, p90 58; v4l2loopback's own last 100 subjects have median 39 and p90 57, per the round-1 critic). New subject: "Clamp bytesused of queued output buffers to buffer length" (57). The commit body is kept word for word. New head 8cf747c706b26478e2bd905b425028f1fa1bb34e, unsigned (the judge signs). The PR title follows the subject, so it changes too. The body is rewritten.

Why keep:
- The owner of the state is `vidioc_qbuf()`: it is the only place a user-supplied `bytesused` of an output buffer is stored. `read()` copies `b->bytesused` bytes, so the bound has to be on the stored value, which also makes QUERYBUF/DQBUF report a sane value to mmap readers. Clamping in `read()` instead would leave the reported value wrong.
- It reuses what exists: the kernel `min()`, and the same bound `write()` already applies (`count` limited to `dev->buffer_size`, which `init_buffers()` sets as each buffer's `length`). No helper, no new branch.
- The sibling clamp in the same function came from 175adaf (Hans de Goede, "v4l2loopback: Fixup bytesused field when writer sends a too large value"); this change covers the branch it left out. Both `min()` operands are `__u32` fields of `struct v4l2_buffer`, so the strict-type `min()` of older kernels accepts them.
- 2 insertions, 1 deletion. The commit message matches the repository's plain sentence-case subjects ("Set buffers to zero when allocating them", "Make sure that user-provided max_buffers does not exceed MAX_BUFFERS").
- Code author: Claude Opus 5.5, session ses_d96e78124ffepBXtHHkopN4abk (lane "L3b: kits community misc repos", OpenCode store 9-12 Dec), per RESUBMIT-ATTRIB/attribution.json (DEEP-ATTRIB, transcript evidence, share 1.0). That is a Claude model with a readable transcript, so the code doesn't need to be rewritten.

Tests: none added, so the "tests in their own commit" rule has nothing to split. The repository has no automated test suite: `tests/` holds manual programs (producer, consumer, checkformat.sh, test_dqbuf.c) that CI never runs, and the maintainer's fix commits carry no tests (git log -- tests: the last change to tests/ is from 2023, by the maintainer). CI runs clang-format, codespell and kernel-header builds. Adding the reproducer as a new test program would be machinery nobody asked for (code skill C3.2). The reproducer stays on the proof page.

Per-commit check: one commit; it builds against 6.8.0-155 headers and is clang-format clean (lane build.log). Base builds the same.

End-to-end proof: not re-run; the tree is unchanged (5337f4216520a8b88a04355833ed2c3db30b5720), so the 12 Dec proof of this exact patch holds (tracker proofs/v4l2loopback__v4l2loopback__qbuf-bytesused, commit 99d80af).

Tag: [bug:mid], as the orchestrator set it and as the PR already carries. A local user with access to the device can trigger a kernel BUG that kills the reading process; no disclosure of kernel memory was shown (with hardened usercopy off, `read()` failed with EFAULT, and whether bytes were copied wasn't checked), so there is no `sec` ground.

What changes: the body (the 12 Dec body was written by Gemini 4 Carbon and carries full traces; the new one is written by prose_writer.py from FACTS.md, with decisive lines only) and the disclosure sentence.
