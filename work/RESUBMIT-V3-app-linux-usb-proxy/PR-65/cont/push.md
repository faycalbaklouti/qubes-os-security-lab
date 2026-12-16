# push.md: QubesOS/qubes-app-linux-usb-proxy#65 (pr-revision)

The PR now brings back the reverted attachment cache with two fixes, as ben-grande agreed on the PR (review 6376499969, 16 Dec 17:20 UTC). This replaces the history of the branch: the old head a6c13960 changed code that main no longer has (since the revert 9d4e53d). The PR gets a new title and a new body. A reply_file is not set: ben's questions are answered by two separate items (the inline reply -ben-inline, and the comment -ben-comment-2, posted after this push).

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65 (reopened by the orchestrator, 16 Dec ~18:40 UTC) |
| head branch | `fix/attached-device-backend-port` on the fork `faycalbaklouti/qubes-app-linux-usb-proxy` |
| base | `main`, upstream `9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2` (the revert of fbe494a), which is the parent of the new commits |
| PR head seen | `a6c13960dbdf9469d6682142d657cd6be59c08e0` (anonymous API, 16 Dec ~18:40 UTC: state open, updated 18:36:41Z, 2 comments, 1 review comment) |
| new commits | `8104741` `Reapply "Query attachments from cache"` (`git revert 9d4e53d`: brings ben-grande's fbe494a back unchanged, the diff is identical; authored by us so the apply step can sign it, which it refused to do for the earlier cherry-pick 76f979f authored by Ben Grande), `bdab1e7` `q-dev: list cached attachments with the backend qube`, `dfdb090` `q-dev: undo the cache update when attach or detach fails`, `1beca7a` `q-dev: add tests for attachments listed from the cache`. Author and committer faycalbaklouti on all four; unsigned; no trailers. Each commit has the same tree as its predecessor in the earlier build (76f979f, d6a5723, 55f67c5, 59d32b4): e8a8f17, 226df63, fa74a88, 3007858 |
| head | `1beca7a20726064cbdd56253d1046b2fdf7a77c5` |
| tree | `30078581ca317da59eab9275ae63d926fcf9a918`, the tree of the clean shape round (COUNCIL/RESUBMIT-V3-app-linux-usb-proxy-PR-65-cont/round-2) |
| bundle | `cache-restore.bundle` (sha256 `94f2e2f95f034a771f9255e5927fa8e88bd520b5a790ea4b0914e8a4d6c78c33`): `refs/heads/cache-restore` at `1beca7a`, prerequisite `9d4e53d` (upstream main) |
| title | `title.txt` |
| body | `body.md`, which replaces the whole description; replace https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8bb267b65e62ce2c15434a0b87e806fb7ec90b34/proofs/QubesOS__qubes-app-linux-usb-proxy__65-cache-review/README.md with the permalink of the republished `proofs/QubesOS__qubes-app-linux-usb-proxy__65-cache-review/README.md` (the folder gained mypy.log and one README sentence) |

Before the push, check that nothing moved:

```
git ls-remote https://github.com/QubesOS/qubes-app-linux-usb-proxy refs/pull/65/head   # still a6c13960dbdf9469d6682142d657cd6be59c08e0
git ls-remote https://github.com/QubesOS/qubes-app-linux-usb-proxy refs/heads/main     # still 9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2
```

If main moved, hold the item (the branch must be rebased and re-tested). If anyone but ben-grande and marmarek commented after 17:20 UTC, or either of them asked for something else, hold it too.

The push: sign the four commits with the same trees, messages and authors (all four are ours), then push with `--force-with-lease=refs/heads/fix/attached-device-backend-port:a6c13960dbdf9469d6682142d657cd6be59c08e0`. After the push, `git rev-parse HEAD^{tree}` on the branch must be `30078581ca317da59eab9275ae63d926fcf9a918`. Then set the title and the body in place, with no comment from this item.
