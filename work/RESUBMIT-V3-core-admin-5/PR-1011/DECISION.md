# QubesOS/qubes-core-admin#1011: decision

Keep the rewrite of lane RESUBMIT-CODE-core-admin-w2a and split it into fix and tests commits. Written by Claude
Opus 5.5 (this lane), 16 Dec 2026.

- PR head read: `a64b06faa969526518283c7f308504b3cb766ddb` (open, only the codecov comment, no review). Its
  patch was written by Gemini 4 Carbon (RESUBMIT-ATTRIB); none of its lines survive in the rewrite.
- Final branch `fix/refuse-running-duplicate-ip` on `a9419362`: `3173299f` "Refuse to start a qube with an
  IP in use on its netvm" (`qubes/vm/mix/net.py` +22, `Fixes` line), then `17885ad0` "tests: start a qube with
  an IP address in use" (+23). Head `17885ad070b11a79b26e5a34073904bff0eca13b`, tree
  `1639582a813d90a49a97c4634d232844aa784698`, the tree of w2a's tested and shape-reviewed `1f6843f5`.
- Writers: design and first code Claude Fable 5.2, later changes Claude Opus 5.5, both in lane w2a (transcripts on
  aws2, /srv/lanes/RESUBMIT-CODE-core-admin-w2a/attempt-*/out.jsonl; its Gemini span of 14 Dec 16:09-16:19 UTC
  wrote no code). The split and the tests commit message by Claude Opus 5.5 in this lane.
- Owner: `NetVMMixin`, which writes the net qube's per-IP firewall entries; a `domain-pre-start` handler is how
  the repository refuses starts.
- `git diff --shortstat`: PR head 3 files, +1093 -31; final 2 files, +45.
- Checks per commit: black, pylint 10.00/10, mypy exit 0; `qubes/tests/vm/mix/net.py` and
  `qubes/tests/vm/qubesvm.py` 117 passed on main and on the fix commit, 118 with the test.
- style-check: commit messages 0 failures 0 warnings; shape 0 failures 0 warnings (22 non-test code lines).
- No new end-to-end run: the tree is unchanged.
- Council: RESUBMIT-V3-core-admin-5-PR-1011 round 1 (plan, blocking, answered), round 2 (shape, clean, `ship`,
  tree `1639582a`). Body: RESUBMIT-V3-core-admin-5-PR-1011-body.
- Title: "Refuse to start a qube with an IP in use on its netvm [bug:low]" (was "vm/net: refuse two running qubes
  with one IP on a NetVM [bug:low]").
- Owed after the push, not in this item: a correction of our 11 Dec comment on QubesOS/qubes-issues#11365, which
  says running-qube `netvm`/`ip` changes are checked (unman answered it); the revision checks starts only.
