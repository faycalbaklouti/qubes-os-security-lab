# push.md: QubesOS/qubes-app-linux-usb-proxy#65 (pr-revision)

The PR now brings back the reverted attachment cache with two fixes, as ben-grande agreed on the PR (review 6376499969, 16 Dec 17:20 UTC). This replaces the history of the branch: the old head a6c13960 changed code that main no longer has (since the revert 9d4e53d). The PR gets a new title and a new body. A reply_file is not set: ben's questions are answered by two separate items (the inline reply -ben-inline, and the comment -ben-comment-2, posted after this push).

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65 (reopened by the orchestrator, 16 Dec ~18:40 UTC) |
| head branch | `fix/attached-device-backend-port` on the fork `faycalbaklouti/qubes-app-linux-usb-proxy` |
| base | `main`, upstream `9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2` (the revert of fbe494a), which is the parent of the new commits |
| PR head seen | `a6c13960dbdf9469d6682142d657cd6be59c08e0` (anonymous API, 16 Dec ~18:40 UTC: state open, updated 18:36:41Z, 2 comments, 1 review comment) |
| new commits | `76f979f` `Query attachments from cache` (ben-grande's fbe494a cherry-picked unchanged, author Ben Grande <ben@invisiblethingslab.com>, keep his authorship), `d6a5723` `q-dev: list cached attachments with the backend qube`, `55f67c5` `q-dev: undo the cache update when attach or detach fails`, `59d32b4` `q-dev: add tests for attachments listed from the cache`. Committer faycalbaklouti on all four; author faycalbaklouti on the last three; unsigned; no trailers |
| head | `59d32b42d2754887fd6c359dbb74dc1fa86131eb` |
| tree | `30078581ca317da59eab9275ae63d926fcf9a918`, the tree of the clean shape round (COUNCIL/RESUBMIT-V3-app-linux-usb-proxy-PR-65-cont/round-2) |
| bundle | `cache-restore.bundle` (sha256 `ec43f62c2b9e92716cae24e73afffa89af00916f81a6e9b3fe6f05c4487406f2`): `refs/heads/cache-restore` at `59d32b4`, prerequisite `9d4e53d` (upstream main) |
| title | `title.txt` |
| body | `body.md`, which replaces the whole description; replace https://github.com/faycalbaklouti/qubes-os-security-lab/blob/363c5b68ebf348712384b72b32b67eb405dec078/proofs/QubesOS__qubes-app-linux-usb-proxy__65-cache-review/README.md with the permalink of the republished `proofs/QubesOS__qubes-app-linux-usb-proxy__65-cache-review/README.md` (the folder gained mypy.log and one README sentence) |

Before the push, check that nothing moved:

```
git ls-remote https://github.com/QubesOS/qubes-app-linux-usb-proxy refs/pull/65/head   # still a6c13960dbdf9469d6682142d657cd6be59c08e0
git ls-remote https://github.com/QubesOS/qubes-app-linux-usb-proxy refs/heads/main     # still 9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2
```

If main moved, hold the item (the branch must be rebased and re-tested). If anyone but ben-grande and marmarek commented after 17:20 UTC, or either of them asked for something else, hold it too.

The push: sign the four commits with the same trees, messages and authors (ben-grande stays the author of the first), then push with `--force-with-lease=refs/heads/fix/attached-device-backend-port:a6c13960dbdf9469d6682142d657cd6be59c08e0`. After the push, `git rev-parse HEAD^{tree}` on the branch must be `30078581ca317da59eab9275ae63d926fcf9a918`. Then set the title and the body in place, with no comment from this item.
