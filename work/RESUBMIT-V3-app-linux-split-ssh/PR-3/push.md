# push.md: QubesOS/qubes-app-linux-split-ssh#3 (pr-revision)

Two new commits replace the PR's single commit, along with a new title, a new body and a reply to DemiMarie's request.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3 |
| head branch | `selinux-option-files` on the fork `faycalbaklouti/qubes-app-linux-split-ssh` |
| base | `main`, upstream `b7082e9c22cffe763833c6125bdcd1c89332e749` (`git ls-remote`, 16 Dec 17:38Z); the parent of the first commit |
| PR head seen | `b17a6d9a2db27edecdd5b4801ae63ccee47fce07` (`git ls-remote` 16 Dec 17:38Z, GitHub snapshot of 17:01Z) |
| new commits | `cc44824fef4daedd70d8dd0ae9f070b07a5f3a8a` `Read .ssh-add-option whenever it exists` (src/ only), then `541cc52ebb4a846547a6b351a07f92963a253d29` `tests: cover unreadable .ssh-add-option files`; unsigned, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers |
| tree | `e519a7d4912ea96868ddf7c09f0b683fe887975f`, the tree of the clean shape round (`COUNCIL/RESUBMIT-V3-app-linux-split-ssh-PR-3-shape/round-1`) |
| bundle | `selinux-option-files.bundle` (sha256 `7bac5db387dc542ef672b7b20afbdb816481b96fe57c03a1551550b01e2a03a7`): `refs/heads/selinux-option-files` at `541cc52`, prerequisite `b7082e9`; verified in a fresh clone of upstream, `git merge-tree --write-tree main` clean |
| title | `title.txt`: `Read .ssh-add-option whenever it exists [sec:mid]` (was `start-agent: read .ssh-add-option without a -r test [bug:mid]`) |
| body | `body.md`, replaces the whole description; `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3a7279bd7efd1a147ce30c8a97d8501663e9226e/proofs/QubesOS__qubes-app-linux-split-ssh__3-r3/README.md` is the proof folder's permalink |
| reply | `reply.txt`, one top-level comment answering DemiMarie's comment of 2026-12-14 (https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3#issuecomment-7707738891) |

Before the push, check that nothing moved:

```
git ls-remote https://github.com/QubesOS/qubes-app-linux-split-ssh refs/pull/3/head   # still b17a6d9a2db27edecdd5b4801ae63ccee47fce07
git ls-remote https://github.com/QubesOS/qubes-app-linux-split-ssh refs/heads/main      # still b7082e9c..., or src/ and tests/ unchanged
```

Also check that no new comment or review was added after DemiMarie's comment of 2026-12-14T17:23:45Z (the PR's `updatedAt` in the snapshot). If one was, hold the item.

The push: sign both commits with the same trees and messages, then push with `--force-with-lease=refs/heads/selinux-option-files:b17a6d9a2db27edecdd5b4801ae63ccee47fce07`. After the push, `git rev-parse HEAD^{tree}` on the branch must be `e519a7d4912ea96868ddf7c09f0b683fe887975f` and `HEAD~1^{tree}` must be `5ce03235f593e4c19e55dfe9feb0b78d51a3d92c` (the fix commit's tree). Then set the title and the body in place, and post `reply.txt` as one top-level comment.
