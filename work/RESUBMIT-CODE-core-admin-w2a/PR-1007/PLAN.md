# Plan: QubesOS/qubes-core-admin#1007 (our open PR): withdraw or revise

Base: main 54618967 (the PR still merges cleanly). Current PR head 5ba01b24: `qubes/tarwriter.py` +9,
`qubes/tests/tarwriter.py` +86 (three tests and two helpers). No maintainer has commented on or reviewed the PR.

## Problem

Before `qvm-backup` writes a volume, `qubes.tarwriter` scans all of it for zero blocks to build the sparse map.
`get_sparse_map()` compares every 512-byte block with a zero block in a Python loop, also in the all-zero parts.
On bare-metal Qubes OS 4.3.2 I timed seven scans per build. A fedora-44-xfce root volume (20 GiB, 6.1 GB of data)
took a median of 7.97 s of CPU and 11.1 s of wall time, with the PR 4.48 s and 7.4 s. An empty 20 GiB volume took
7.45 s of CPU before and 2.30 s after. The sparse maps were equal in those runs; separate runs gave identical tar
streams.

## Should the change exist (qubes-code-quality C0)

Against:
- On 11 Dec maintainers turned down this kind of change from us three times. marmarek on a shortcut in our #999:
  "This looks like excessive micro-optimization."
  (https://github.com/QubesOS/qubes-core-admin/pull/999#discussion_r4892909983). marmarta on a start-up gain of
  under 1 s: "not worth it, thanks"
  (https://github.com/QubesOS/qubes-desktop-linux-manager/pull/364#issuecomment-7630112800). marmarek: "please do
  not open minor pull request, as you are basically doing denial of service on our review"
  (https://github.com/QubesOS/qubes-vmm-xen/pull/230#issuecomment-7637522476).
- I found no user report that names the scan as the cause of slow backups. The open user issues about backup speed
  are about other things: #1652 temporary files on `/`, #6362 encryption, #8211 compression
  (dupcheck/search-*backup*.json).
- I timed seven scans per build and one backup per build. The `qvm-backup` runs (a 2 GiB private volume) took
  15.0 s before and 15.4 s after, which shows neither a gain nor a loss. A shorter backup is not established.
- marmarek wrote this code and considered the Python implementation fast enough when he added it in 2016
  (https://github.com/QubesOS/qubes-core-admin/commit/36eb7f923fdde034965e91037eb88ab33674db33): "it's much easier
  to read, much less error-prone, and still process 1GB image under 1s (CPU time, leaving along actual disk
  reads). So, it's acceptable." The commit sets no threshold for today, but it shows which way he traded speed
  against readability here. The PR adds a third place that ends a data extent (2 on main, 3 on the PR head).
- A reviewer has to check the buffer-boundary and partial-read cases of code that writes backups.
- marmarek on qubes-devel (http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html): "Please
  priority existing issues (things users reported as practical problems) over issues you (or your agent) find by
  code analysis."
- ben-grande, when we filed a backup finding (https://github.com/QubesOS/qubes-issues/issues/11402, 12 Dec):
  "There are many backup issues opened by other users. Could you also please check that?" His follow-up welcomed
  diagnoses and PRs for those issues. He did not ask for this withdrawal.

For:
- The docstring of `get_sparse_map()` says "This function is performance critical."
- The code change is 9 lines in one function and the output is unchanged.
- The PR is already open. But ben-grande's "prefer PRs that were already submitted"
  (http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06014.html) is about PRs that were reviewed; #1007
  has no review.
- marmarek merged a 2-line fix of ours that stopped a write every 100 ms
  (https://github.com/QubesOS/qubes-linux-utils/pull/155). That one removed a defect in new code; this one speeds
  up code he called acceptable.

## Owner of the state

`qubes.tarwriter.get_sparse_map()` alone computes the sparse map; `main()` consumes it.

## Options

A. Keep the PR as it is. Rejected whatever else is decided: `test_022` replaces `range` in the module, so it tests
   the loop and not the result, and `test_021` fixes an incidental result for a partial last read as expected
   behaviour.

B. Revise: one commit (a split only if a maintainer asks for it on this PR). First try sending only the first
   block of a full zero buffer through the existing loop, so that one place ends an extent; `bytearray` like the
   neighbouring buffers; a comment that says why only full buffers take the shortcut. One test in
   `TC_00_TarWriter` in the style of its neighbours: data that ends at a buffer boundary, two whole zero buffers,
   more data, a whole zero buffer before the end; it compares the map and runs `main()` with the existing
   `assertTarExtractable()`. `./run-tests`, black, pylint and mypy on main and on the branch, the scan benchmark
   and a backup and restore with the built package, a new commit message and description.

C. Withdraw the PR. The patch and its measurements stay in our tracker.

## Trade-offs

- B keeps a measured gain of 44% (root volume) to 69% (empty volume) of the scan's median CPU time. It asks for
  review time in backup code for something nobody requested, and its benefit to a user's backup is not shown.
- C avoids another review and leaves the measured scan cost unchanged. It can be undone.

## Which option the maintainers would prefer

C. The evidence is what maintainers told us on 11 Dec about gains of this size, the request to put user-reported
problems first, and the absence of any report or measurement that ties the scan to a slow backup. The docstring
says where speed matters; it does not say that this speed is a problem.

## Decision

C, withdraw (14 Dec 2026). Round 1's critics split (GPT: C; Gemini Neon and Gemini Carbon: B; Opus returned no
review). Round 2 was clean: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 all chose C with no blocking point.
Their points are answered in round-2/RESPONSES.md and worked into this file.

No code is written and no tree ships, so there is no patch round and no shape round. PR-1007/FACTS.md gives the
prose step the facts of a closing note. Before closing, the judge re-reads #1007 and searches QubesOS/qubes-issues
for a user report about a slow scan before a backup. A maintainer comment in favour, or such a report, stops the
closing: the item then goes to an implementation lane for option B, and the 24-hour wait applies.
