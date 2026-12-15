# QubesOS/qubes-linux-utils#157: keep

Decision: keep the code. The PR head 3f04e1ca (one commit on main 3272160, `qrexec-lib/unpack.c` +1/-1, tree
cd1730110f24dfa5f99a86127268b8d899b9b833) is the change I would write.

## Why

- It changes the owner and nothing else. `process_one_file_link()` decides which name an error reports; its refused-link
  branch passed the link's target (`untrusted_content`) to `do_exit()`, while every other `do_exit()` in that function
  and in `process_one_file_reg()` passes `untrusted_name`, and the sender's `wait_for_result()` (pack.c) prints that
  name as the link's location. The commit passes `untrusted_name` there too.
- Every refusal from `qubes_pure_validate_symbolic_link_v2()` goes through that one call (EINVAL for bad flags, EILSEQ
  for a bad link name or a forbidden character in the target, ENOLINK for a top-level link or a target that escapes), so
  each of them now names the link. The receiver accepts and refuses the same links with the same error codes.
- No second place does the same job (C3.7): one argument changed, no helper, no new branch. No unit fixture reaches
  `unpack.c`'s error path (`make check` builds only validator-test for libqubes-pure), so the behaviour is checked end to
  end (proof QubesOS__qubes-issues__10936: official 4.3.19 and stock 4.3.20 receivers print the target, the patched
  receiver prints the link, exit status 67 in all three; regressions R2-R5 and `make -C qrexec-lib check` pass).
  The stock 4.3.20 build is release4.3 without the commit, the same tree as the reverted arm.
- Commit message: subject 51 characters, imperative, the reported message quoted, `Fixes QubesOS/qubes-issues#10936`
  last; author faycalbaklouti noreply; no Co-authored-by trailer. The `qrexec-lib:` prefix is within this directory's
  history (`qrexec-lib/pack:` and `qrexec-lib/unpack:` in 13a0ede, 71f5b04, 3ee5516), so no force-push for the subject.
- The issue is user-reported (unman, #10936), so it passes marmarek's steer on non-security work (msg06016).

## Who wrote what

The commit: written on 13 Dec by lane IF2 (see RESUBMIT-ATTRIB for the model record), signed and posted by judge JQ-IF2.
This decision, the plan and the council answers: Claude Opus 5.5 (this lane, 15 Dec).
